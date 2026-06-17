"""
Memory writer module for persistent storage.

Responsible for:
1. MySQL CRUD operations on memory tables
2. Qdrant upsert/delete for vectors
3. Dual-write consistency (MySQL as source of truth)
"""

import logging
from datetime import datetime, timedelta
from typing import Optional, List
from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from qdrant_client import AsyncQdrantClient
from qdrant_client.models import PointStruct

from backend.db.memory_models import UserMemory, MemoryRelationship
from backend.services.memory.memory_extractor import ExtractedMemory
from backend.services.memory.memory_deduplicator import DeduplicationResult, DeduplicationDecision

logger = logging.getLogger(__name__)


class MemoryWriter:
    """Persistent memory storage with dual-write consistency."""

    def __init__(
        self,
        db_session: AsyncSession,
        qdrant_client: AsyncQdrantClient,
        collection_name: str = "user_memories",
    ):
        """
        Initialize memory writer.

        Args:
            db_session: AsyncSession for MySQL operations
            qdrant_client: AsyncQdrantClient for vector operations
            collection_name: Qdrant collection name
        """
        self.db = db_session
        self.qdrant = qdrant_client
        self.collection_name = collection_name

    async def write_memory(
        self,
        dedup_result: DeduplicationResult,
        embedding: list[float],
        user_id: str,
        conversation_id: Optional[str] = None,
    ) -> Optional[str]:
        """
        Write memory to MySQL and Qdrant based on deduplication decision.

        Args:
            dedup_result: DeduplicationResult with decision and metadata
            embedding: Vector embedding
            user_id: User ID (for privacy isolation)
            conversation_id: Optional conversation context

        Returns:
            Memory ID if written, None if NOOP
        """
        decision = dedup_result.decision
        new_memory = dedup_result.new_memory

        logger.info(f"Processing memory: {decision} (similarity={dedup_result.similarity_score:.3f})")

        try:
            if decision == DeduplicationDecision.ADD:
                return await self._add_memory(
                    new_memory=new_memory,
                    embedding=embedding,
                    user_id=user_id,
                    conversation_id=conversation_id,
                    related_memory_id=dedup_result.existing_memory_id,
                )
            elif decision == DeduplicationDecision.UPDATE:
                return await self._update_memory(
                    existing_memory_id=dedup_result.existing_memory_id,
                    new_memory=new_memory,
                    embedding=embedding,
                    user_id=user_id,
                )
            elif decision == DeduplicationDecision.DELETE:
                await self._delete_memory(
                    memory_id=dedup_result.existing_memory_id,
                    user_id=user_id,
                )
                return None
            elif decision == DeduplicationDecision.NOOP:
                logger.info(f"Skipping memory (NOOP): {dedup_result.reason}")
                return None

        except Exception as e:
            logger.error(f"Memory write failed: {e}", exc_info=True)
            return None

    async def _add_memory(
        self,
        new_memory: ExtractedMemory,
        embedding: list[float],
        user_id: str,
        conversation_id: Optional[str] = None,
        related_memory_id: Optional[str] = None,
    ) -> str:
        """Add new memory to MySQL and Qdrant."""
        memory_id = str(uuid4())
        now = datetime.utcnow()

        # Calculate TTL based on memory type
        ttl_map = {
            "episodic": 90,
            "semantic": 365,
            "procedural": 730,
        }
        ttl_days = ttl_map.get(new_memory.memory_type, 90)
        expires_at = now + timedelta(days=ttl_days)

        try:
            # 1. Write to MySQL (source of truth)
            memory_record = UserMemory(
                id=memory_id,
                user_id=user_id,
                conversation_id=conversation_id,
                content=new_memory.content,
                memory_type=new_memory.memory_type,
                importance_score=new_memory.importance_score,
                strength=1.0,  # New memory starts with full strength
                access_count=0,
                expires_at=expires_at,
                related_memory_ids=[related_memory_id] if related_memory_id else [],
                metadata={},
            )
            self.db.add(memory_record)
            await self.db.flush()

            logger.info(f"Added memory to MySQL: {memory_id}")

            # 2. Create relationship edge if related
            if related_memory_id:
                relationship = MemoryRelationship(
                    user_id=user_id,
                    source_memory_id=memory_id,
                    target_memory_id=related_memory_id,
                    relationship_type="related",
                    strength=0.7,
                )
                self.db.add(relationship)
                logger.debug(f"Created relationship: {memory_id} -> {related_memory_id}")

            # 3. Write to Qdrant (vector index)
            point = PointStruct(
                id=memory_id,
                vector=embedding,
                payload={
                    "user_id": user_id,
                    "memory_type": new_memory.memory_type,
                    "created_at": int(now.timestamp()),
                    "importance_score": float(new_memory.importance_score),
                    "content_preview": new_memory.content[:200],  # For reference
                },
            )
            await self.qdrant.upsert(
                collection_name=self.collection_name,
                points=[point],
            )
            logger.info(f"Added memory to Qdrant: {memory_id}")

            await self.db.commit()
            return memory_id

        except Exception as e:
            await self.db.rollback()
            logger.error(f"Failed to add memory: {e}", exc_info=True)
            raise

    async def _update_memory(
        self,
        existing_memory_id: str,
        new_memory: ExtractedMemory,
        embedding: list[float],
        user_id: str,
    ) -> str:
        """Update existing memory content and embedding."""
        try:
            # 1. Fetch existing record
            stmt = select(UserMemory).where(
                (UserMemory.id == existing_memory_id)
                & (UserMemory.user_id == user_id)
            )
            result = await self.db.execute(stmt)
            existing = result.scalar_one_or_none()

            if not existing:
                logger.warning(f"Memory not found: {existing_memory_id}, treating as ADD")
                # Fallback to ADD with same ID
                memory_id = existing_memory_id
                now = datetime.utcnow()
                ttl_map = {"episodic": 90, "semantic": 365, "procedural": 730}
                ttl_days = ttl_map.get(new_memory.memory_type, 90)
                expires_at = now + timedelta(days=ttl_days)

                memory_record = UserMemory(
                    id=memory_id,
                    user_id=user_id,
                    content=new_memory.content,
                    memory_type=new_memory.memory_type,
                    importance_score=new_memory.importance_score,
                    strength=1.0,
                    access_count=0,
                    expires_at=expires_at,
                )
                self.db.add(memory_record)
            else:
                # 2. Update MySQL record
                existing.content = new_memory.content
                existing.importance_score = max(
                    existing.importance_score,
                    new_memory.importance_score,
                )  # Keep higher score
                existing.updated_at = datetime.utcnow()
                # Don't reset strength - UPDATE should compound knowledge
                memory_id = existing_memory_id

            await self.db.flush()
            logger.info(f"Updated memory in MySQL: {memory_id}")

            # 3. Update Qdrant vector
            point = PointStruct(
                id=memory_id,
                vector=embedding,
                payload={
                    "user_id": user_id,
                    "memory_type": new_memory.memory_type,
                    "created_at": int(datetime.utcnow().timestamp()),
                    "importance_score": float(new_memory.importance_score),
                    "content_preview": new_memory.content[:200],
                },
            )
            await self.qdrant.upsert(
                collection_name=self.collection_name,
                points=[point],
            )
            logger.info(f"Updated memory in Qdrant: {memory_id}")

            await self.db.commit()
            return memory_id

        except Exception as e:
            await self.db.rollback()
            logger.error(f"Failed to update memory: {e}", exc_info=True)
            raise

    async def _delete_memory(
        self,
        memory_id: str,
        user_id: str,
    ) -> None:
        """Soft delete memory (mark for deletion, purge after TTL)."""
        try:
            # 1. Soft delete in MySQL
            stmt = select(UserMemory).where(
                (UserMemory.id == memory_id)
                & (UserMemory.user_id == user_id)
            )
            result = await self.db.execute(stmt)
            memory = result.scalar_one_or_none()

            if memory:
                memory.is_deleted = True
                memory.deletion_marked_at = datetime.utcnow()
                # Set expiry to 7 days for final purge
                memory.expires_at = memory.deletion_marked_at + timedelta(days=7)
                await self.db.flush()
                logger.info(f"Soft deleted memory in MySQL: {memory_id}")

            # 2. Delete from Qdrant immediately (to prevent retrieval)
            await self.qdrant.delete(
                collection_name=self.collection_name,
                points_selector={
                    "points": [memory_id],
                },
            )
            logger.info(f"Deleted memory from Qdrant: {memory_id}")

            await self.db.commit()

        except Exception as e:
            await self.db.rollback()
            logger.error(f"Failed to delete memory: {e}", exc_info=True)
            raise

    async def batch_write(
        self,
        dedup_results: list[DeduplicationResult],
        embeddings: list[list[float]],
        user_id: str,
        conversation_id: Optional[str] = None,
    ) -> list[str]:
        """
        Write multiple memories in a batch operation.

        Args:
            dedup_results: List of deduplication results
            embeddings: Corresponding embeddings
            user_id: User ID
            conversation_id: Optional conversation context

        Returns:
            List of memory IDs that were written
        """
        memory_ids = []
        for dedup_result, embedding in zip(dedup_results, embeddings):
            try:
                memory_id = await self.write_memory(
                    dedup_result=dedup_result,
                    embedding=embedding,
                    user_id=user_id,
                    conversation_id=conversation_id,
                )
                if memory_id:
                    memory_ids.append(memory_id)
            except Exception as e:
                logger.error(f"Batch write error for one memory: {e}")
                continue

        logger.info(f"Batch wrote {len(memory_ids)}/{len(dedup_results)} memories")
        return memory_ids
