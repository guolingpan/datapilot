"""
Memory TTL and lifecycle manager: Scheduled cleanup of expired memories.

Responsible for:
1. Soft delete: Mark deletion, actual removal after 7 days (2-phase delete)
2. TTL expiry: Remove memories past their type-specific TTL
3. Strength decay: Apply Ebbinghaus forgetting curve decay
4. Scheduled execution: APScheduler integration
"""

import logging
from datetime import datetime, timedelta
from typing import Optional, Tuple

from sqlalchemy import select, delete
from sqlalchemy.ext.asyncio import AsyncSession
from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.cron import CronTrigger

from backend.db.memory_models import UserMemory, MemoryAccessLog

logger = logging.getLogger(__name__)


class MemoryTTLManager:
    """Manage memory expiration, cleanup, and strength decay."""

    # Type-specific TTL (days)
    TTL_BY_TYPE = {
        "episodic": 90,       # Events: 3 months
        "semantic": 365,      # Facts: 1 year
        "procedural": 730,    # Workflows: 2 years
    }

    # Soft delete final cleanup delay
    SOFT_DELETE_RETENTION_DAYS = 7

    def __init__(self, db_session: AsyncSession):
        """
        Initialize TTL manager.

        Args:
            db_session: AsyncSession for database operations
        """
        self.db = db_session
        self.scheduler: Optional[AsyncIOScheduler] = None

    async def initialize_scheduler(
        self,
        hour: int = 2,
        minute: int = 0,
    ) -> None:
        """
        Initialize APScheduler for periodic cleanup.

        Args:
            hour: Hour to run cleanup (24-hour format, default 02:00)
            minute: Minute to run cleanup
        """
        if self.scheduler is None:
            self.scheduler = AsyncIOScheduler()

        # Schedule TTL cleanup: daily at 02:00
        self.scheduler.add_job(
            self.cleanup_expired_memories,
            trigger=CronTrigger(hour=hour, minute=minute),
            id="memory_ttl_cleanup",
            name="Memory TTL Cleanup",
            replace_existing=True,
        )

        # Schedule strength decay: daily at 03:00
        self.scheduler.add_job(
            self.apply_forgetting_curve,
            trigger=CronTrigger(hour=hour + 1, minute=minute),
            id="memory_strength_decay",
            name="Memory Strength Decay",
            replace_existing=True,
        )

        logger.info(
            f"Memory TTL scheduler initialized: "
            f"cleanup at {hour:02d}:{minute:02d}, decay at {hour+1:02d}:{minute:02d}"
        )

    async def start_scheduler(self) -> None:
        """Start the APScheduler."""
        if self.scheduler and not self.scheduler.running:
            self.scheduler.start()
            logger.info("Memory TTL scheduler started")

    async def shutdown_scheduler(self) -> None:
        """Shutdown the APScheduler."""
        if self.scheduler and self.scheduler.running:
            self.scheduler.shutdown()
            logger.info("Memory TTL scheduler shutdown")

    async def cleanup_expired_memories(self) -> Tuple[int, int]:
        """
        Clean up expired memories in two phases:
        1. Mark recent soft-deletes for finalization
        2. Permanently delete memories past retention period

        Returns: (soft_deleted, hard_deleted)
        """
        try:
            now = datetime.utcnow()

            # Phase 1: Mark memories past their TTL as deleted
            soft_deleted = await self._mark_expired_as_deleted(now)

            # Phase 2: Hard delete soft-deleted memories past retention
            hard_deleted = await self._hard_delete_retained(now)

            logger.info(
                f"Memory cleanup completed: "
                f"soft_deleted={soft_deleted}, hard_deleted={hard_deleted}"
            )

            return soft_deleted, hard_deleted

        except Exception as e:
            logger.error(f"Memory cleanup failed: {e}", exc_info=True)
            await self.db.rollback()
            return 0, 0

    async def _mark_expired_as_deleted(self, now: datetime) -> int:
        """
        Mark memories past their TTL as deleted (soft delete).

        Returns: Count of memories marked for deletion
        """
        total_marked = 0

        for mem_type, ttl_days in self.TTL_BY_TYPE.items():
            expiry_date = now - timedelta(days=ttl_days)

            stmt = select(UserMemory).where(
                (UserMemory.memory_type == mem_type)
                & (UserMemory.created_at < expiry_date)
                & (UserMemory.is_deleted == False)
                & (UserMemory.expires_at.is_(None) | (UserMemory.expires_at < now))
            )

            result = await self.db.execute(stmt)
            memories = result.scalars().all()

            if memories:
                for mem in memories:
                    mem.is_deleted = True
                    mem.deletion_marked_at = now
                    # Set hard-delete date 7 days from now
                    mem.expires_at = now + timedelta(days=self.SOFT_DELETE_RETENTION_DAYS)

                await self.db.flush()
                total_marked += len(memories)

                logger.info(
                    f"Marked {len(memories)} {mem_type} memories for deletion "
                    f"(older than {ttl_days} days)"
                )

        if total_marked > 0:
            await self.db.commit()

        return total_marked

    async def _hard_delete_retained(self, now: datetime) -> int:
        """
        Permanently delete soft-deleted memories past retention period.

        This is Phase 2: memories marked for deletion 7+ days ago are now deleted.

        Returns: Count of memories hard-deleted
        """
        try:
            # Find soft-deleted memories past retention
            stmt = select(UserMemory).where(
                (UserMemory.is_deleted == True)
                & (UserMemory.deletion_marked_at.isnot(None))
                & (UserMemory.deletion_marked_at < (now - timedelta(days=self.SOFT_DELETE_RETENTION_DAYS)))
            )

            result = await self.db.execute(stmt)
            expired_memories = result.scalars().all()

            if not expired_memories:
                return 0

            # Collect memory IDs for Qdrant deletion
            memory_ids = [mem.id for mem in expired_memories]

            # Delete from MySQL
            await self.db.execute(
                delete(UserMemory).where(UserMemory.id.in_(memory_ids))
            )
            await self.db.flush()

            # Delete from Qdrant
            await self._delete_from_qdrant(memory_ids)

            # Delete access logs (cleanup)
            await self.db.execute(
                delete(MemoryAccessLog).where(MemoryAccessLog.memory_id.in_(memory_ids))
            )

            await self.db.commit()

            logger.info(f"Hard deleted {len(memory_ids)} expired memories")
            return len(memory_ids)

        except Exception as e:
            logger.error(f"Hard delete failed: {e}", exc_info=True)
            await self.db.rollback()
            return 0

    async def _delete_from_qdrant(self, memory_ids: list[str]) -> None:
        """Delete memories from Qdrant collection."""
        try:
            # Import here to avoid circular dependency
            from backend.db.memory_models import get_memory_db_manager
            from qdrant_client import AsyncQdrantClient

            settings_import = __import__('backend.config', fromlist=['get_settings'])
            settings = settings_import.get_settings()

            client = AsyncQdrantClient(
                host=settings.qdrant_host,
                port=settings.qdrant_port,
            )

            # Delete points
            await client.delete(
                collection_name=settings.qdrant_collection,
                points_selector={"points": memory_ids},
            )

            await client.close()

            logger.debug(f"Deleted {len(memory_ids)} points from Qdrant")

        except Exception as e:
            logger.warning(f"Qdrant deletion error (non-critical): {e}")

    async def apply_forgetting_curve(self) -> int:
        """
        Apply Ebbinghaus forgetting curve decay to all memories.

        Strength decays based on: R = exp(-t / (stability * importance_factor))
        For each memory without recent access, reduce strength proportionally.

        Returns: Count of memories updated
        """
        try:
            now = datetime.utcnow()

            # Fetch all active memories
            stmt = select(UserMemory).where(UserMemory.is_deleted == False)
            result = await self.db.execute(stmt)
            memories = result.scalars().all()

            updated = 0

            for mem in memories:
                # Calculate days since last access
                if mem.last_accessed_at:
                    days_since_access = (now - mem.last_accessed_at).days
                else:
                    days_since_access = (now - mem.created_at).days

                # Calculate new strength using Ebbinghaus curve
                # Base stability by type
                stability_by_type = {
                    "episodic": 1.0,      # Events fade faster
                    "semantic": 2.0,      # Facts decay slower
                    "procedural": 3.0,    # Procedures retained longest
                }
                base_stability = stability_by_type.get(mem.memory_type, 2.0)

                # Importance factor (1-10 scale → normalized)
                importance_factor = mem.importance_score / 5.0

                # Apply forgetting curve: R = exp(-t / (S * I))
                import math
                denominator = base_stability * importance_factor
                if denominator > 0:
                    new_strength = math.exp(-days_since_access / denominator)
                else:
                    new_strength = 0.0

                # Ensure strength stays in [0, 1] range
                new_strength = max(0.0, min(1.0, new_strength))

                # Update if changed significantly (>0.01 delta)
                if abs(new_strength - mem.strength) > 0.01:
                    mem.strength = new_strength
                    updated += 1

                    # Log significant decays (strength < 0.2)
                    if new_strength < 0.2:
                        logger.debug(
                            f"Memory strength decayed below 0.2: "
                            f"{mem.id} ({mem.memory_type}, "
                            f"days_unused={days_since_access}, strength={new_strength:.3f})"
                        )

            if updated > 0:
                await self.db.commit()
                logger.info(f"Applied forgetting curve decay to {updated} memories")

            return updated

        except Exception as e:
            logger.error(f"Forgetting curve application failed: {e}", exc_info=True)
            await self.db.rollback()
            return 0

    async def get_cleanup_stats(self) -> dict:
        """
        Get statistics about memory cleanup state.

        Returns: Dict with counts of active, deleted, expired memories
        """
        try:
            # Count active memories
            stmt = select(UserMemory).where(UserMemory.is_deleted == False)
            result = await self.db.execute(stmt)
            active_count = len(result.scalars().all())

            # Count soft-deleted (pending hard delete)
            stmt = select(UserMemory).where(
                (UserMemory.is_deleted == True)
                & (UserMemory.deletion_marked_at.isnot(None))
            )
            result = await self.db.execute(stmt)
            soft_deleted_count = len(result.scalars().all())

            # Count weak memories (strength < 0.1)
            stmt = select(UserMemory).where(
                (UserMemory.is_deleted == False)
                & (UserMemory.strength < 0.1)
            )
            result = await self.db.execute(stmt)
            weak_count = len(result.scalars().all())

            return {
                "active_memories": active_count,
                "soft_deleted_pending": soft_deleted_count,
                "weak_memories": weak_count,
                "scheduler_running": self.scheduler.running if self.scheduler else False,
            }

        except Exception as e:
            logger.error(f"Failed to get cleanup stats: {e}")
            return {}

    async def manual_cleanup(self, dry_run: bool = False) -> dict:
        """
        Manually trigger cleanup (useful for testing/admin).

        Args:
            dry_run: If True, report what would be deleted without deleting

        Returns: Cleanup statistics
        """
        logger.info(f"Manual memory cleanup triggered (dry_run={dry_run})")

        if dry_run:
            # Count only
            now = datetime.utcnow()
            stmt = select(UserMemory).where(
                (UserMemory.is_deleted == False)
                & (UserMemory.expires_at < now)
            )
            result = await self.db.execute(stmt)
            would_delete = len(result.scalars().all())
            return {"would_delete": would_delete}
        else:
            # Execute
            soft_deleted, hard_deleted = await self.cleanup_expired_memories()
            return {
                "soft_deleted": soft_deleted,
                "hard_deleted": hard_deleted,
            }
