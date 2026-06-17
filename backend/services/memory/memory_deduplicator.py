"""
Memory deduplication module.

Responsible for:
1. Querying Qdrant for similar memories
2. Calculating similarity scores
3. LLM-based deep comparison for borderline cases (0.85+ similarity)
4. Decision-making: ADD/UPDATE/DELETE/NOOP
"""

import json
import logging
from enum import Enum
from typing import Optional
from dataclasses import dataclass

from qdrant_client import AsyncQdrantClient
from qdrant_client.models import PointStruct
from openai import AsyncOpenAI

from backend.db.memory_models import UserMemory
from backend.services.memory.memory_extractor import ExtractedMemory

logger = logging.getLogger(__name__)


class DeduplicationDecision(str, Enum):
    """Memory deduplication decision outcomes."""
    ADD = "ADD"
    UPDATE = "UPDATE"
    DELETE = "DELETE"  # When new memory is clearly inferior to existing
    NOOP = "NOOP"


@dataclass
class DeduplicationResult:
    """Result of deduplication check."""
    decision: DeduplicationDecision
    new_memory: ExtractedMemory
    existing_memory_id: Optional[str] = None
    similarity_score: float = 0.0
    reason: str = ""


class MemoryDeduplicator:
    """Deduplication engine using Qdrant + LLM for semantic comparison."""

    # Similarity thresholds
    VERY_SIMILAR_THRESHOLD = 0.85  # Trigger LLM deep comparison
    SIMILAR_THRESHOLD = 0.60       # Still create relationship edge

    def __init__(
        self,
        qdrant_client: AsyncQdrantClient,
        llm_client: AsyncOpenAI,
        model: str,
        collection_name: str = "user_memories",
    ):
        """
        Initialize deduplicator.

        Args:
            qdrant_client: AsyncQdrantClient
            llm_client: AsyncOpenAI client for deep comparison
            model: LLM model name
            collection_name: Qdrant collection name
        """
        self.qdrant = qdrant_client
        self.llm = llm_client
        self.model = model
        self.collection_name = collection_name

    async def check_duplicate(
        self,
        new_memory: ExtractedMemory,
        new_embedding: list[float],
        user_id: str,
        existing_memories: Optional[list[UserMemory]] = None,
    ) -> DeduplicationResult:
        """
        Check if new memory is a duplicate and decide action.

        Args:
            new_memory: Extracted memory to check
            new_embedding: Vector embedding of the memory content
            user_id: User ID for privacy isolation
            existing_memories: Optional pre-fetched memories for context

        Returns:
            DeduplicationResult with decision (ADD/UPDATE/DELETE/NOOP)
        """
        try:
            # Query Qdrant for similar memories
            search_results = await self.qdrant.search(
                collection_name=self.collection_name,
                query_vector=new_embedding,
                query_filter={
                    "must": [
                        {
                            "key": "user_id",
                            "match": {"value": user_id}
                        },
                        {
                            "key": "memory_type",
                            "match": {"value": new_memory.memory_type}
                        }
                    ]
                },
                limit=3,  # Top 3 similar memories
            )

            if not search_results:
                # No similar memories found
                return DeduplicationResult(
                    decision=DeduplicationDecision.ADD,
                    new_memory=new_memory,
                    similarity_score=0.0,
                    reason="No similar memories found",
                )

            # Get best match
            best_match = search_results[0]
            similarity = best_match.score  # Cosine similarity already in [0, 1]

            logger.debug(f"Found similar memory with score {similarity:.3f}")

            if similarity >= self.VERY_SIMILAR_THRESHOLD:
                # High similarity - trigger LLM deep comparison
                return await self._llm_deep_compare(
                    new_memory=new_memory,
                    existing_id=best_match.id,
                    existing_content=best_match.payload.get("content_preview", ""),
                    similarity=similarity,
                    user_id=user_id,
                )
            elif similarity >= self.SIMILAR_THRESHOLD:
                # Moderate similarity - create relationship but still ADD
                return DeduplicationResult(
                    decision=DeduplicationDecision.ADD,
                    new_memory=new_memory,
                    existing_memory_id=best_match.id,
                    similarity_score=similarity,
                    reason=f"Similar but distinct memory (similarity={similarity:.3f}), creating relationship edge",
                )
            else:
                # Low similarity - completely independent
                return DeduplicationResult(
                    decision=DeduplicationDecision.ADD,
                    new_memory=new_memory,
                    similarity_score=similarity,
                    reason=f"Low similarity score {similarity:.3f}, independent memory",
                )

        except Exception as e:
            logger.error(f"Deduplication check failed: {e}", exc_info=True)
            # Safe default: ADD on error
            return DeduplicationResult(
                decision=DeduplicationDecision.ADD,
                new_memory=new_memory,
                reason=f"Deduplication check error: {str(e)}",
            )

    async def _llm_deep_compare(
        self,
        new_memory: ExtractedMemory,
        existing_id: str,
        existing_content: str,
        similarity: float,
        user_id: str,
    ) -> DeduplicationResult:
        """
        Perform LLM-based deep comparison for borderline cases (>0.85 similarity).

        Args:
            new_memory: New extracted memory
            existing_id: ID of existing similar memory
            existing_content: Content of existing memory
            similarity: Cosine similarity score
            user_id: User ID

        Returns:
            Decision with reason
        """
        try:
            comparison_prompt = f"""比较以下两条记忆，判断它们是否重复或有关联。

既有记忆：
{existing_content[:200]}

新记忆：
{new_memory.content}

向量相似度：{similarity:.3f}

请判断：
1. 是否几乎相同（应该 UPDATE）
2. 是否信息重叠但应该合并（应该 UPDATE）
3. 是否相关但独立（应该建立 related 关系，返回 ADD）
4. 是否完全不同，只是巧合相似（返回 ADD）
5. 新记忆比既有记忆更旧/无用，应该忽略（返回 NOOP）

返回 JSON：
{{
  "decision": "ADD" | "UPDATE" | "NOOP",
  "reason": "简短说明",
  "confidence": 0.0-1.0
}}

只返回 JSON。"""

            response = await self.llm.chat.completions.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": "You are a memory deduplication expert. Analyze semantic similarity and decide if memories should be merged, kept separate, or ignored.",
                    },
                    {
                        "role": "user",
                        "content": comparison_prompt,
                    }
                ],
                temperature=0.0,  # Deterministic
                timeout=15.0,
            )

            response_text = response.choices[0].message.content.strip()

            # Parse JSON response
            try:
                data = json.loads(response_text)
            except json.JSONDecodeError:
                import re
                json_match = re.search(r'\{.*\}', response_text, re.DOTALL)
                if json_match:
                    data = json.loads(json_match.group())
                else:
                    logger.warning(f"Could not parse deep compare response: {response_text}")
                    return DeduplicationResult(
                        decision=DeduplicationDecision.ADD,
                        new_memory=new_memory,
                        existing_memory_id=existing_id,
                        similarity_score=similarity,
                        reason="Deep compare parse error, defaulting to ADD",
                    )

            decision_str = data.get("decision", "ADD").upper()
            try:
                decision = DeduplicationDecision(decision_str)
            except ValueError:
                decision = DeduplicationDecision.ADD

            reason = data.get("reason", "LLM deep comparison")
            confidence = float(data.get("confidence", 0.5))

            logger.info(
                f"LLM deep compare: {decision} (confidence={confidence:.2f}, similarity={similarity:.3f})"
            )

            return DeduplicationResult(
                decision=decision,
                new_memory=new_memory,
                existing_memory_id=existing_id,
                similarity_score=similarity,
                reason=f"LLM deep compare: {reason}",
            )

        except Exception as e:
            logger.error(f"LLM deep comparison failed: {e}", exc_info=True)
            # Safe default: ADD on error
            return DeduplicationResult(
                decision=DeduplicationDecision.ADD,
                new_memory=new_memory,
                existing_memory_id=existing_id,
                similarity_score=similarity,
                reason=f"Deep compare error: {str(e)}, defaulting to ADD",
            )

    @staticmethod
    def calculate_composite_score(
        semantic_score: float,
        temporal_score: float,
        importance: float,
        strength: float = 1.0,
    ) -> float:
        """
        Calculate composite relevance score using weighted formula.

        Formula: 0.5×semantic + 0.3×temporal + 0.2×importance, multiplied by strength

        Args:
            semantic_score: Vector similarity [0, 1]
            temporal_score: Temporal weight [0, 1], exp(-0.01 * age_days)
            importance: Importance score [1, 10], normalized to [0.1, 1.0]
            strength: Memory strength [0, 1], from Ebbinghaus curve

        Returns:
            Composite score [0, 1]
        """
        importance_normalized = min(1.0, importance / 10.0)

        composite = (
            0.5 * semantic_score
            + 0.3 * temporal_score
            + 0.2 * importance_normalized
        ) * strength

        return min(1.0, composite)
