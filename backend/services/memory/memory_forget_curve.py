"""
Ebbinghaus Forgetting Curve implementation for adaptive memory strength.

Responsible for:
1. Strength calculation based on access history (Ebbinghaus-inspired)
2. Stability growth with repeated reviews
3. Batch strength updates
4. Weak memory detection (strength < 0.1)
"""

import math
import logging
from datetime import datetime, timedelta
from typing import Optional, List, Dict, Tuple

from sqlalchemy import select, update, func
from sqlalchemy.ext.asyncio import AsyncSession

from backend.db.memory_models import UserMemory, MemoryAccessLog

logger = logging.getLogger(__name__)


class EbbinghausForgetCurve:
    """
    Ebbinghaus forgetting curve model.

    Formula: R = e^(-t / (S * IF))
    where:
      R = retention/strength [0, 1]
      t = time since last access (days)
      S = stability (grows with repetitions)
      IF = importance factor = importance_score / 5.0
    """

    # Base stability by memory type (controls decay rate)
    BASE_STABILITY = {
        "episodic": 1.0,       # Events fade fastest (1 month half-life)
        "semantic": 2.0,       # Facts decay slower (2 month half-life)
        "procedural": 3.0,     # Procedures retained longest (3 month half-life)
    }

    # Stability growth factor with each review
    STABILITY_GROWTH_RATE = 1.3  # Each access: S' = S * 1.3

    # Thresholds
    STRENGTH_THRESHOLD_WEAK = 0.1      # Mark for TTL if < 0.1
    STRENGTH_THRESHOLD_FORGOTTEN = 0.01  # Hard delete if < 0.01

    # Min stability to prevent division by zero
    MIN_STABILITY = 0.5

    def __init__(self, db_session: AsyncSession):
        """
        Initialize forgetting curve manager.

        Args:
            db_session: AsyncSession for database operations
        """
        self.db = db_session

    async def calculate_strength(
        self,
        memory: UserMemory,
        current_time: Optional[datetime] = None,
    ) -> float:
        """
        Calculate memory strength using Ebbinghaus curve.

        Args:
            memory: Memory record with access history
            current_time: Reference time (default: now)

        Returns:
            Strength [0, 1]
        """
        if current_time is None:
            current_time = datetime.utcnow()

        # Time since last access (or creation if never accessed)
        if memory.last_accessed_at:
            days_since_access = (current_time - memory.last_accessed_at).days
        else:
            days_since_access = (current_time - memory.created_at).days

        # Get base stability for type
        base_stability = self.BASE_STABILITY.get(memory.memory_type, 2.0)

        # Grow stability based on access count
        # S = base_stability * (1.3 ^ access_count)
        stability = base_stability * (self.STABILITY_GROWTH_RATE ** memory.access_count)
        stability = max(stability, self.MIN_STABILITY)

        # Importance factor (1-10 → normalized 0.2-2.0)
        # Higher importance = slower decay
        importance_factor = memory.importance_score / 5.0

        # Apply Ebbinghaus formula: R = e^(-t / (S * IF))
        denominator = stability * importance_factor
        if denominator > 0 and days_since_access >= 0:
            strength = math.exp(-days_since_access / denominator)
        else:
            strength = 1.0

        # Clamp to [0, 1]
        return max(0.0, min(1.0, strength))

    async def batch_update_strengths(
        self,
        user_id: str,
    ) -> Tuple[int, int, int]:
        """
        Batch update all memories' strengths for a user.

        Returns:
            (updated_count, weak_count, forgotten_count)
        """
        try:
            now = datetime.utcnow()

            # Fetch all active memories for user
            stmt = select(UserMemory).where(
                (UserMemory.user_id == user_id)
                & (UserMemory.is_deleted == False)
            )
            result = await self.db.execute(stmt)
            memories = result.scalars().all()

            updated = 0
            weak = 0
            forgotten = 0

            for memory in memories:
                # Calculate new strength
                new_strength = await self.calculate_strength(memory, now)

                # Check for significant changes
                if abs(new_strength - memory.strength) > 0.01:
                    memory.strength = new_strength
                    updated += 1

                    # Track weak memories (strength < 0.1)
                    if new_strength < self.STRENGTH_THRESHOLD_WEAK:
                        weak += 1
                        logger.debug(
                            f"Memory weak: {memory.id} "
                            f"(type={memory.memory_type}, strength={new_strength:.3f})"
                        )

                    # Track forgotten memories (strength < 0.01)
                    if new_strength < self.STRENGTH_THRESHOLD_FORGOTTEN:
                        forgotten += 1

            if updated > 0:
                await self.db.commit()
                logger.info(
                    f"Updated strengths: user={user_id}, "
                    f"updated={updated}, weak={weak}, forgotten={forgotten}"
                )

            return updated, weak, forgotten

        except Exception as e:
            logger.error(f"Batch strength update failed: {e}", exc_info=True)
            await self.db.rollback()
            return 0, 0, 0

    async def update_on_access(
        self,
        memory_id: str,
        user_id: str,
        is_helpful: Optional[bool] = None,
    ) -> None:
        """
        Update memory after access (used by retriever).

        Args:
            memory_id: Memory to update
            user_id: User ID (for isolation)
            is_helpful: Whether memory was helpful (for feedback learning)
        """
        try:
            now = datetime.utcnow()

            # Fetch memory
            stmt = select(UserMemory).where(
                (UserMemory.id == memory_id)
                & (UserMemory.user_id == user_id)
            )
            result = await self.db.execute(stmt)
            memory = result.scalar_one_or_none()

            if not memory:
                return

            # Recalculate strength
            new_strength = await self.calculate_strength(memory, now)

            # Update memory
            memory.strength = new_strength
            memory.access_count += 1
            memory.last_accessed_at = now

            # Boost importance if helpful
            if is_helpful is True:
                memory.importance_score = min(10.0, memory.importance_score + 0.5)
            elif is_helpful is False:
                memory.importance_score = max(1.0, memory.importance_score - 0.5)

            await self.db.commit()

        except Exception as e:
            logger.warning(f"Update on access failed: {e}")
            await self.db.rollback()

    async def simulate_decay(
        self,
        user_id: str,
        days: int = 30,
    ) -> Dict[str, float]:
        """
        Simulate strength decay without updating database (for testing).

        Args:
            user_id: User ID
            days: Number of days to simulate

        Returns:
            Dict of memory_id → new_strength
        """
        try:
            future_time = datetime.utcnow() + timedelta(days=days)

            # Fetch memories
            stmt = select(UserMemory).where(
                (UserMemory.user_id == user_id)
                & (UserMemory.is_deleted == False)
            )
            result = await self.db.execute(stmt)
            memories = result.scalars().all()

            decay_simulation = {}
            for memory in memories:
                new_strength = await self.calculate_strength(memory, future_time)
                decay_simulation[memory.id] = new_strength

            return decay_simulation

        except Exception as e:
            logger.error(f"Decay simulation failed: {e}")
            return {}

    async def get_stability_stats(
        self,
        user_id: str,
    ) -> Dict:
        """
        Get stability statistics for a user's memories.

        Returns: Dict with stats
        """
        try:
            base_filter = (
                (UserMemory.user_id == user_id)
                & (UserMemory.is_deleted == False)
            )

            # Global aggregates in one query
            global_stmt = select(
                func.count().label("total"),
                func.avg(UserMemory.strength).label("avg_strength"),
                func.avg(UserMemory.access_count).label("avg_access_count"),
                func.count().filter(UserMemory.strength < self.STRENGTH_THRESHOLD_WEAK).label("weak_count"),
                func.count().filter(UserMemory.strength < self.STRENGTH_THRESHOLD_FORGOTTEN).label("forgotten_count"),
            ).where(base_filter)
            g = (await self.db.execute(global_stmt)).one()

            if not g.total:
                return {
                    "total": 0,
                    "avg_strength": 0.0,
                    "avg_access_count": 0,
                    "by_type": {},
                }

            # Per-type aggregates in one query
            type_stmt = (
                select(
                    UserMemory.memory_type,
                    func.count().label("count"),
                    func.avg(UserMemory.strength).label("avg_strength"),
                    func.avg(UserMemory.access_count).label("avg_access_count"),
                )
                .where(base_filter)
                .group_by(UserMemory.memory_type)
            )
            type_result = await self.db.execute(type_stmt)
            by_type = {
                row.memory_type: {
                    "count": row.count,
                    "avg_strength": float(row.avg_strength or 0),
                    "avg_access_count": float(row.avg_access_count or 0),
                }
                for row in type_result.all()
            }

            return {
                "total": g.total,
                "avg_strength": float(g.avg_strength or 0),
                "avg_access_count": float(g.avg_access_count or 0),
                "weak_count": g.weak_count or 0,
                "forgotten_count": g.forgotten_count or 0,
                "by_type": by_type,
            }

        except Exception as e:
            logger.error(f"Stats calculation failed: {e}")
            return {}

    @staticmethod
    def explain_strength(strength: float) -> str:
        """
        Get human-readable explanation of strength value.

        Returns: Description string
        """
        if strength >= 0.8:
            return "🟢 Strong: Recently accessed or frequently reviewed"
        elif strength >= 0.6:
            return "🟡 Good: Still relevant, some decay"
        elif strength >= 0.3:
            return "🟠 Fair: Noticeable decay, needs review"
        elif strength >= 0.1:
            return "🔴 Weak: Significant decay, marked for potential deletion"
        else:
            return "⚫ Forgotten: Will be purged soon"
