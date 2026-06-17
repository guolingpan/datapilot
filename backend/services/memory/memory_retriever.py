"""
Memory retrieval module: Hybrid search engine for agent memory.

Responsible for:
1. Semantic search via Qdrant with user_id isolation
2. Composite scoring: 0.5*semantic + 0.3*temporal + 0.2*importance, multiplied by strength
3. Ranking and deduplication
4. Async access count update for Ebbinghaus curve
"""

import logging
import math
from datetime import datetime, timedelta
from typing import List, Optional
from dataclasses import dataclass

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession
from qdrant_client import AsyncQdrantClient
from qdrant_client.models import FieldCondition, MatchValue, Range

from backend.db.memory_models import UserMemory, MemoryAccessLog

logger = logging.getLogger(__name__)


@dataclass
class RetrievedMemory:
    """Retrieved memory record with scoring metadata."""
    memory_id: str
    user_id: str
    content: str
    memory_type: str  # "episodic", "semantic", "procedural"
    importance_score: float
    strength: float
    composite_score: float  # Final ranking score
    days_old: int
    last_accessed_at: Optional[datetime] = None
    related_memory_ids: List[str] = None

    def __post_init__(self):
        if self.related_memory_ids is None:
            self.related_memory_ids = []


class MemoryRetriever:
    """Hybrid memory search engine combining semantic and temporal relevance."""

    # Scoring weights
    WEIGHT_SEMANTIC = 0.5
    WEIGHT_TEMPORAL = 0.3
    WEIGHT_IMPORTANCE = 0.2

    # Temporal decay rate
    TEMPORAL_DECAY_RATE = 0.01  # exp(-0.01 * age_days)

    # Min composite score to include in results
    MIN_RELEVANCE_THRESHOLD = 0.3

    def __init__(
        self,
        db_session: AsyncSession,
        qdrant_client: AsyncQdrantClient,
        collection_name: str = "user_memories",
    ):
        """
        Initialize retriever.

        Args:
            db_session: AsyncSession for MySQL queries
            qdrant_client: AsyncQdrantClient for vector search
            collection_name: Qdrant collection name
        """
        self.db = db_session
        self.qdrant = qdrant_client
        self.collection_name = collection_name

    async def retrieve(
        self,
        query: str,
        embedding: List[float],
        user_id: str,
        top_k: int = 5,
        memory_types: Optional[List[str]] = None,
        min_days_old: Optional[int] = None,
        max_days_old: Optional[int] = None,
    ) -> List[RetrievedMemory]:
        """
        Retrieve relevant memories using hybrid search.

        Args:
            query: User query text (for logging)
            embedding: Query embedding (1536-dim for text-embedding-3-small)
            user_id: User ID for privacy isolation
            top_k: Number of results to return (3-8 typical)
            memory_types: Filter by type ("episodic", "semantic", "procedural")
            min_days_old: Filter memories older than N days
            max_days_old: Filter memories newer than N days

        Returns:
            List of RetrievedMemory sorted by composite_score descending
        """
        try:
            # 1. Qdrant semantic search with filters
            search_results = await self._qdrant_search(
                embedding=embedding,
                user_id=user_id,
                top_k=top_k * 2,  # Get more candidates for rescoring
                memory_types=memory_types,
            )

            if not search_results:
                logger.debug(f"No memories found for user {user_id} in Qdrant")
                return []

            # 2. Fetch full records from MySQL
            memory_ids = [r.id for r in search_results]
            memories = await self._fetch_memories_from_db(memory_ids, user_id)

            if not memories:
                return []

            # 3. Calculate composite scores
            retrieved = []
            now = datetime.utcnow()

            for memory in memories:
                semantic_score = self._find_semantic_score(memory.id, search_results)

                # Calculate temporal score
                temporal_score = self._calculate_temporal_score(
                    memory.created_at,
                    memory.last_accessed_at,
                    now,
                )

                # Filter by date range if specified
                days_old = (now - memory.created_at).days
                if min_days_old is not None and days_old < min_days_old:
                    continue
                if max_days_old is not None and days_old > max_days_old:
                    continue

                # Calculate composite score
                importance_normalized = min(1.0, memory.importance_score / 10.0)
                composite = (
                    self.WEIGHT_SEMANTIC * semantic_score
                    + self.WEIGHT_TEMPORAL * temporal_score
                    + self.WEIGHT_IMPORTANCE * importance_normalized
                ) * memory.strength

                # Filter by threshold
                if composite < self.MIN_RELEVANCE_THRESHOLD:
                    continue

                retrieved.append(RetrievedMemory(
                    memory_id=memory.id,
                    user_id=memory.user_id,
                    content=memory.content,
                    memory_type=memory.memory_type,
                    importance_score=memory.importance_score,
                    strength=memory.strength,
                    composite_score=composite,
                    days_old=days_old,
                    last_accessed_at=memory.last_accessed_at,
                    related_memory_ids=memory.related_memory_ids or [],
                ))

            # 4. Sort by composite score and return top_k
            retrieved.sort(key=lambda m: m.composite_score, reverse=True)
            result = retrieved[:top_k]

            logger.info(
                f"Retrieved {len(result)} memories for user {user_id} "
                f"(query: {query[:50]}, top scores: {[f'{m.composite_score:.2f}' for m in result[:3]]})"
            )

            # 5. Async update access counts (non-blocking)
            import asyncio
            asyncio.create_task(self._update_access_logs(
                memory_ids=[m.memory_id for m in result],
                user_id=user_id,
                query=query,
            ))

            return result

        except Exception as e:
            logger.error(f"Memory retrieval failed: {e}", exc_info=True)
            return []

    async def _qdrant_search(
        self,
        embedding: List[float],
        user_id: str,
        top_k: int,
        memory_types: Optional[List[str]] = None,
    ) -> List:
        """
        Perform semantic search in Qdrant with privacy isolation.

        Returns: List of search results with id, score, payload
        """
        # Build filter conditions
        must_conditions = [
            FieldCondition(
                key="user_id",
                match=MatchValue(value=user_id),
            )
        ]

        # Optional: filter by memory type
        if memory_types:
            type_conditions = [
                FieldCondition(
                    key="memory_type",
                    match=MatchValue(value=mem_type),
                )
                for mem_type in memory_types
            ]
            must_conditions.extend(type_conditions)

        try:
            results = await self.qdrant.search(
                collection_name=self.collection_name,
                query_vector=embedding,
                query_filter={
                    "must": must_conditions,
                } if len(must_conditions) > 1 else {"must": [must_conditions[0]]},
                limit=top_k,
                with_payload=True,
            )
            return results
        except Exception as e:
            logger.error(f"Qdrant search failed: {e}", exc_info=True)
            return []

    async def _fetch_memories_from_db(
        self,
        memory_ids: List[str],
        user_id: str,
    ) -> List[UserMemory]:
        """
        Fetch full memory records from MySQL (source of truth).
        Apply user_id isolation check (3-layer isolation).
        """
        try:
            stmt = select(UserMemory).where(
                (UserMemory.id.in_(memory_ids))
                & (UserMemory.user_id == user_id)  # 2nd layer: MySQL WHERE
                & (UserMemory.is_deleted == False)  # Exclude soft-deleted
            )
            result = await self.db.execute(stmt)
            memories = result.scalars().all()

            # 3rd layer: Python assertion
            for mem in memories:
                assert mem.user_id == user_id, f"user_id mismatch: {mem.user_id} != {user_id}"

            logger.debug(f"Fetched {len(memories)} full records from MySQL")
            return memories

        except Exception as e:
            logger.error(f"Failed to fetch memories from MySQL: {e}", exc_info=True)
            return []

    @staticmethod
    def _find_semantic_score(memory_id: str, qdrant_results: List) -> float:
        """Extract Qdrant similarity score for a given memory_id."""
        for result in qdrant_results:
            if result.id == memory_id:
                return result.score  # Cosine similarity [0, 1]
        return 0.0

    @staticmethod
    def _calculate_temporal_score(
        created_at: datetime,
        last_accessed_at: Optional[datetime],
        now: datetime,
    ) -> float:
        """
        Calculate temporal decay score using exponential decay.

        Formula: exp(-0.01 * age_days)
        Accessed memories get bonus: +0.3 * exp(-0.05 * days_since_access)

        Returns: Temporal score [0, 1]
        """
        # Base decay from creation time
        age_days = (now - created_at).days
        base_score = math.exp(-MemoryRetriever.TEMPORAL_DECAY_RATE * age_days)

        # Bonus for recently accessed memories
        if last_accessed_at:
            days_since_access = (now - last_accessed_at).days
            access_bonus = 0.3 * math.exp(-0.05 * days_since_access)
            return min(1.0, base_score + access_bonus)

        return base_score

    async def _update_access_logs(
        self,
        memory_ids: List[str],
        user_id: str,
        query: str,
    ) -> None:
        """
        Update access logs and memory strength asynchronously.

        This runs non-blocking after retrieval to track:
        - Access frequency (for Ebbinghaus curve)
        - Query context
        """
        try:
            now = datetime.utcnow()

            # 1. Insert access log records
            access_logs = [
                MemoryAccessLog(
                    memory_id=memory_id,
                    user_id=user_id,
                    accessed_at=now,
                    context={"query": query[:200]},  # Store query context
                )
                for memory_id in memory_ids
            ]

            for log in access_logs:
                self.db.add(log)

            # 2. Update memory access counts
            for memory_id in memory_ids:
                stmt = (
                    update(UserMemory)
                    .where(
                        (UserMemory.id == memory_id)
                        & (UserMemory.user_id == user_id)
                    )
                    .values(
                        access_count=UserMemory.access_count + 1,
                        last_accessed_at=now,
                    )
                )
                await self.db.execute(stmt)

            await self.db.commit()
            logger.debug(f"Updated access logs for {len(memory_ids)} memories")

        except Exception as e:
            await self.db.rollback()
            logger.warning(f"Failed to update access logs (non-blocking): {e}")

    async def retrieve_by_type(
        self,
        embedding: List[float],
        user_id: str,
        memory_type: str,
        top_k: int = 3,
    ) -> List[RetrievedMemory]:
        """
        Retrieve memories of a specific type (episodic/semantic/procedural).

        Useful for context-specific retrieval.
        """
        return await self.retrieve(
            query=f"[{memory_type}]",
            embedding=embedding,
            user_id=user_id,
            top_k=top_k,
            memory_types=[memory_type],
        )

    async def retrieve_recent(
        self,
        embedding: List[float],
        user_id: str,
        days: int = 30,
        top_k: int = 5,
    ) -> List[RetrievedMemory]:
        """Retrieve recent memories (last N days)."""
        return await self.retrieve(
            query=f"[recent:{days}d]",
            embedding=embedding,
            user_id=user_id,
            top_k=top_k,
            max_days_old=days,
        )

    async def retrieve_important(
        self,
        embedding: List[float],
        user_id: str,
        min_importance: float = 7.0,
        top_k: int = 5,
    ) -> List[RetrievedMemory]:
        """
        Retrieve high-importance memories.

        Filters memories with importance_score >= min_importance.
        """
        all_results = await self.retrieve(
            query=f"[important:{min_importance}+]",
            embedding=embedding,
            user_id=user_id,
            top_k=top_k * 2,  # Get more candidates
        )

        # Filter by importance
        important = [
            m for m in all_results
            if m.importance_score >= min_importance
        ]

        return important[:top_k]
