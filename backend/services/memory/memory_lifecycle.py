"""
Memory lifecycle manager with LangGraph-style Write state machine.

Provides structured decision-making for memory Write operations with full traceability:
1. Extract embedding
2. Query similar memories
3. Deduplication decision (ADD/UPDATE/DELETE/NOOP)
4. Execute operation
5. Build relationships

This implements the Write pipeline from the planning doc as a state machine.
"""

import logging
from dataclasses import dataclass, field
from enum import Enum
from typing import List, Optional, Dict, Any
from datetime import datetime

from sqlalchemy.ext.asyncio import AsyncSession
from qdrant_client import AsyncQdrantClient

from backend.services.memory.memory_extractor import ExtractedMemory
from backend.services.memory.memory_deduplicator import MemoryDeduplicator
from backend.services.memory.memory_writer import MemoryWriter

logger = logging.getLogger(__name__)


class WriteNodeType(str, Enum):
    """State machine node types."""
    EXTRACT = "extract_embedding"
    QUERY = "query_similar"
    DEDUP = "dedup_decision"
    EXECUTE = "execute_operation"
    BUILD_RELATION = "build_relationships"


@dataclass
class WriteState:
    """
    State machine state for memory Write operation.

    Tracks all intermediate results and decisions for traceability.
    """
    # Input
    new_memory: ExtractedMemory
    new_embedding: Optional[List[float]] = None
    user_id: str = ""
    session_id: Optional[str] = None

    # Stage 1: Extract Embedding
    embedding_generated_at: Optional[datetime] = None
    embedding_error: Optional[str] = None

    # Stage 2: Query Similar
    similar_memories: List[Dict[str, Any]] = field(default_factory=list)
    query_executed_at: Optional[datetime] = None
    query_error: Optional[str] = None

    # Stage 3: Dedup Decision
    dedup_decision: Optional[str] = None  # ADD/UPDATE/DELETE/NOOP
    existing_memory_id: Optional[str] = None
    similarity_score: float = 0.0
    dedup_executed_at: Optional[datetime] = None
    dedup_error: Optional[str] = None
    dedup_reason: str = ""

    # Stage 4: Execute
    written_memory_id: Optional[str] = None
    execute_executed_at: Optional[datetime] = None
    execute_error: Optional[str] = None

    # Stage 5: Build Relationships
    relationships_created: List[str] = field(default_factory=list)
    relation_executed_at: Optional[datetime] = None
    relation_error: Optional[str] = None

    # Final status
    succeeded: bool = False
    total_duration_ms: float = 0.0

    def to_dict(self) -> Dict[str, Any]:
        """Convert state to dict for logging/serialization."""
        return {
            "new_memory": {
                "type": self.new_memory.memory_type,
                "content": self.new_memory.content[:100],
                "importance": self.new_memory.importance_score,
            },
            "stages": {
                "extract": {
                    "status": "done" if self.embedding_generated_at else "pending",
                    "error": self.embedding_error,
                },
                "query": {
                    "status": "done" if self.query_executed_at else "pending",
                    "similar_count": len(self.similar_memories),
                    "error": self.query_error,
                },
                "dedup": {
                    "status": "done" if self.dedup_executed_at else "pending",
                    "decision": self.dedup_decision,
                    "similarity": self.similarity_score,
                    "reason": self.dedup_reason,
                    "error": self.dedup_error,
                },
                "execute": {
                    "status": "done" if self.execute_executed_at else "pending",
                    "memory_id": self.written_memory_id,
                    "error": self.execute_error,
                },
                "relations": {
                    "status": "done" if self.relation_executed_at else "pending",
                    "count": len(self.relationships_created),
                    "error": self.relation_error,
                },
            },
            "succeeded": self.succeeded,
            "duration_ms": self.total_duration_ms,
        }


class MemoryWriteStateMachine:
    """
    State machine for memory Write operation.

    Orchestrates the 5-stage process with error handling and logging.
    """

    def __init__(
        self,
        db_session: AsyncSession,
        qdrant_client: AsyncQdrantClient,
        deduplicator: MemoryDeduplicator,
        writer: MemoryWriter,
    ):
        """
        Initialize state machine.

        Args:
            db_session: Database session
            qdrant_client: Qdrant client
            deduplicator: Deduplicator instance
            writer: Writer instance
        """
        self.db = db_session
        self.qdrant = qdrant_client
        self.dedup = deduplicator
        self.writer = writer

    async def execute(
        self,
        new_memory: ExtractedMemory,
        new_embedding: List[float],
        user_id: str,
        session_id: Optional[str] = None,
    ) -> WriteState:
        """
        Execute complete Write state machine.

        Args:
            new_memory: Extracted memory
            new_embedding: Vector embedding
            user_id: User ID
            session_id: Optional session context

        Returns:
            Final state with all results and decisions
        """
        start_time = datetime.utcnow()
        state = WriteState(
            new_memory=new_memory,
            new_embedding=new_embedding,
            user_id=user_id,
            session_id=session_id,
        )

        try:
            # Stage 1: Extract Embedding (already have it, just validate)
            await self._stage_extract(state)
            if state.embedding_error:
                return state

            # Stage 2: Query Similar Memories
            await self._stage_query_similar(state)
            if state.query_error:
                return state

            # Stage 3: Deduplication Decision
            await self._stage_dedup_decision(state)
            if state.dedup_error:
                return state

            # Stage 4: Execute Operation
            await self._stage_execute(state)
            if state.execute_error:
                return state

            # Stage 5: Build Relationships
            await self._stage_build_relations(state)

            state.succeeded = True

        except Exception as e:
            logger.error(f"State machine execution failed: {e}", exc_info=True)

        finally:
            state.total_duration_ms = (
                datetime.utcnow() - start_time
            ).total_seconds() * 1000
            logger.info(f"Write state machine completed: {state.to_dict()}")

        return state

    async def _stage_extract(self, state: WriteState) -> None:
        """Stage 1: Validate embedding (already extracted)."""
        try:
            if not state.new_embedding or len(state.new_embedding) != 1536:
                state.embedding_error = "Invalid embedding dimension (expected 1536)"
                return

            state.embedding_generated_at = datetime.utcnow()

        except Exception as e:
            state.embedding_error = str(e)

    async def _stage_query_similar(self, state: WriteState) -> None:
        """Stage 2: Query similar memories from Qdrant."""
        try:
            results = await self.qdrant.search(
                collection_name="user_memories",
                query_vector=state.new_embedding,
                query_filter={
                    "must": [
                        {
                            "key": "user_id",
                            "match": {"value": state.user_id},
                        }
                    ]
                },
                limit=3,
            )

            state.similar_memories = [
                {
                    "id": r.id,
                    "score": r.score,
                    "payload": r.payload or {},
                }
                for r in results
            ]

            state.query_executed_at = datetime.utcnow()

        except Exception as e:
            state.query_error = str(e)

    async def _stage_dedup_decision(self, state: WriteState) -> None:
        """Stage 3: Make deduplication decision."""
        try:
            # Use deduplicator to check for duplicates
            dedup_result = await self.dedup.check_duplicate(
                new_memory=state.new_memory,
                new_embedding=state.new_embedding,
                user_id=state.user_id,
            )

            state.dedup_decision = dedup_result.decision.value
            state.existing_memory_id = dedup_result.existing_memory_id
            state.similarity_score = dedup_result.similarity_score
            state.dedup_reason = dedup_result.reason

            state.dedup_executed_at = datetime.utcnow()

        except Exception as e:
            state.dedup_error = str(e)

    async def _stage_execute(self, state: WriteState) -> None:
        """Stage 4: Execute the dedup decision."""
        try:
            if not state.dedup_decision:
                state.execute_error = "No dedup decision made"
                return

            # Create dedup result for writer
            from backend.services.memory.memory_deduplicator import DeduplicationResult, DeduplicationDecision

            dedup_result = DeduplicationResult(
                decision=DeduplicationDecision(state.dedup_decision),
                new_memory=state.new_memory,
                existing_memory_id=state.existing_memory_id,
                similarity_score=state.similarity_score,
                reason=state.dedup_reason,
            )

            # Write to MySQL and Qdrant
            memory_id = await self.writer.write_memory(
                dedup_result=dedup_result,
                embedding=state.new_embedding,
                user_id=state.user_id,
                conversation_id=state.session_id,
            )

            state.written_memory_id = memory_id
            state.execute_executed_at = datetime.utcnow()

        except Exception as e:
            state.execute_error = str(e)

    async def _stage_build_relations(self, state: WriteState) -> None:
        """Stage 5: Build relationships if applicable."""
        try:
            if state.dedup_decision in ["ADD", "UPDATE"]:
                if state.existing_memory_id:
                    from backend.db.memory_models import MemoryRelationship

                    # Create bidirectional relationship
                    rel = MemoryRelationship(
                        user_id=state.user_id,
                        source_memory_id=state.written_memory_id,
                        target_memory_id=state.existing_memory_id,
                        relationship_type="related",
                        strength=state.similarity_score,
                    )
                    self.db.add(rel)

                    rel_reverse = MemoryRelationship(
                        user_id=state.user_id,
                        source_memory_id=state.existing_memory_id,
                        target_memory_id=state.written_memory_id,
                        relationship_type="related",
                        strength=state.similarity_score,
                    )
                    self.db.add(rel_reverse)

                    await self.db.commit()

                    state.relationships_created = [
                        state.existing_memory_id,
                        state.written_memory_id,
                    ]

            state.relation_executed_at = datetime.utcnow()

        except Exception as e:
            state.relation_error = str(e)
            await self.db.rollback()


class MemoryWritePipeline:
    """
    High-level Write pipeline combining all phases.

    Coordinates: Extraction → Deduplication → Writing → Relationships
    """

    def __init__(
        self,
        db_session: AsyncSession,
        qdrant_client: AsyncQdrantClient,
        deduplicator: MemoryDeduplicator,
        writer: MemoryWriter,
    ):
        """Initialize pipeline."""
        self.state_machine = MemoryWriteStateMachine(
            db_session,
            qdrant_client,
            deduplicator,
            writer,
        )

    async def write_memory(
        self,
        memory: ExtractedMemory,
        embedding: List[float],
        user_id: str,
        session_id: Optional[str] = None,
    ) -> WriteState:
        """
        Execute complete memory Write pipeline.

        Returns: WriteState with all decisions and results
        """
        return await self.state_machine.execute(
            new_memory=memory,
            new_embedding=embedding,
            user_id=user_id,
            session_id=session_id,
        )

    async def batch_write(
        self,
        memories: List[ExtractedMemory],
        embeddings: List[List[float]],
        user_id: str,
        session_id: Optional[str] = None,
    ) -> List[WriteState]:
        """
        Write multiple memories with state tracking.

        Returns: List of WriteState for each memory
        """
        states = []
        for memory, embedding in zip(memories, embeddings):
            state = await self.write_memory(
                memory=memory,
                embedding=embedding,
                user_id=user_id,
                session_id=session_id,
            )
            states.append(state)

        return states

    def get_execution_trace(self, states: List[WriteState]) -> Dict:
        """
        Get detailed execution trace for debugging/analytics.

        Returns: Detailed trace of all Write operations
        """
        return {
            "total": len(states),
            "succeeded": sum(1 for s in states if s.succeeded),
            "failed": sum(1 for s in states if not s.succeeded),
            "decisions": {
                "ADD": sum(1 for s in states if s.dedup_decision == "ADD"),
                "UPDATE": sum(1 for s in states if s.dedup_decision == "UPDATE"),
                "DELETE": sum(1 for s in states if s.dedup_decision == "DELETE"),
                "NOOP": sum(1 for s in states if s.dedup_decision == "NOOP"),
            },
            "avg_duration_ms": sum(s.total_duration_ms for s in states) / len(states) if states else 0,
            "states": [s.to_dict() for s in states],
        }
