"""
Memory extraction module: MemoryValueChecker + MemoryExtractionLLM.

Responsible for:
1. MemoryValueChecker: Rule-based filtering to determine if content is worth saving
2. MemoryExtractionLLM: LLM-based extraction of three memory types (episodic, semantic, procedural)
"""

import json
import logging
from typing import Optional
from datetime import datetime
from dataclasses import dataclass

from openai import AsyncOpenAI

logger = logging.getLogger(__name__)


@dataclass
class ExtractedMemory:
    """Extracted memory record."""
    content: str
    memory_type: str  # "episodic", "semantic", "procedural"
    importance_score: float  # 1-10
    expires_at: Optional[datetime] = None


class MemoryValueChecker:
    """Rule-based filtering to determine if content is worth saving to memory."""

    # Minimal content length to consider for saving
    MIN_CONTENT_LENGTH = 10

    # Keywords that indicate low-value content (noise, fluff, etc.)
    LOW_VALUE_KEYWORDS = {
        "thanks", "thank you", "ok", "okay", "yes", "no",
        "got it", "understood", "sure", "copy that",
        "hi", "hello", "bye", "goodbye",
        "please", "sorry", "excuse me",
    }

    # Keywords indicating user-specific information (high value)
    HIGH_VALUE_KEYWORDS = {
        "company", "team", "department", "role", "position",
        "preference", "like", "dislike", "want", "need",
        "industry", "domain", "field", "sector",
        "constraint", "requirement", "rule", "policy",
        "goal", "objective", "target", "plan",
        "process", "workflow", "procedure", "step",
    }

    @classmethod
    def should_extract(cls, message: str, is_assistant: bool = False) -> bool:
        """
        Determine if message content is worth extracting.

        Args:
            message: Message content
            is_assistant: Whether message is from assistant (typically lower value)

        Returns:
            True if should extract, False otherwise
        """
        # Filter by length
        if len(message) < cls.MIN_CONTENT_LENGTH:
            return False

        # Assistant messages are typically less valuable for memory
        if is_assistant:
            # Only extract assistant messages if they contain specific information
            if any(kw in message.lower() for kw in ["your", "my", "the database", "schema"]):
                pass  # Potentially valuable
            else:
                return False  # Generic assistant response

        # Filter out pure noise
        lower_msg = message.lower()
        if lower_msg in cls.LOW_VALUE_KEYWORDS:
            return False

        # Check for minimum information density
        # Count high-value keywords
        high_value_count = sum(
            1 for kw in cls.HIGH_VALUE_KEYWORDS
            if kw in lower_msg
        )
        if high_value_count > 0:
            return True  # Contains user-specific info

        # Generic heuristic: if message contains domain-specific keywords, likely valuable
        domain_keywords = {
            "sql", "query", "table", "column", "database", "schema",
            "mysql", "postgresql", "redis", "qdrant",
            "api", "endpoint", "request", "response",
            "error", "bug", "issue", "fix", "solution",
            "feature", "implement", "deploy", "release",
        }
        if any(kw in lower_msg for kw in domain_keywords):
            return True

        return False


class MemoryExtractionLLM:
    """LLM-based memory extraction with three types: episodic, semantic, procedural."""

    def __init__(self, llm_client: AsyncOpenAI, model: str):
        """
        Initialize extractor.

        Args:
            llm_client: AsyncOpenAI client
            model: LLM model name (e.g., "gpt-4", "qwen-plus")
        """
        self.client = llm_client
        self.model = model

    async def extract_memories(
        self,
        conversation_history: list[dict],
        user_id: str,
    ) -> list[ExtractedMemory]:
        """
        Extract memories from conversation history.

        Args:
            conversation_history: List of messages with 'role' and 'content'
            user_id: User ID for context

        Returns:
            List of extracted memories
        """
        if not conversation_history:
            return []

        # Build conversation context
        messages_text = "\n".join([
            f"{msg['role'].upper()}: {msg['content']}"
            for msg in conversation_history[-10:]  # Last 10 turns
        ])

        # LLM prompt for memory extraction
        extraction_prompt = f"""从以下对话历史中提取 3 种类型的记忆：

对话历史：
{messages_text}

请以 JSON 格式返回提取的记忆。每条记忆应包含：
- type: "episodic" | "semantic" | "procedural"
  * episodic: 具体事件、对话或用户所说的话（例如"用户在 2024-04-13 提到公司在金融行业"）
  * semantic: 用户相关的事实或背景知识（例如"用户所在公司是金融行业，500人规模"）
  * procedural: 用户的工作流程或偏好（例如"用户偏好通过 API 集成数据"）
- content: 记忆的具体内容（简洁，50-200 字）
- importance: 1-10 的重要性分数

返回格式：
{{
  "memories": [
    {{"type": "episodic", "content": "...", "importance": 7}},
    {{"type": "semantic", "content": "...", "importance": 8}},
    {{"type": "procedural", "content": "...", "importance": 6}}
  ]
}}

只返回 JSON，不要其他文字。如果没有可提取的记忆，返回 {{"memories": []}}。
"""

        try:
            response = await self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": "You are a memory extraction expert. Extract key facts, events, and preferences from conversations."
                    },
                    {
                        "role": "user",
                        "content": extraction_prompt,
                    }
                ],
                temperature=0.1,  # Low temperature for consistency
                timeout=30.0,
            )

            # Parse response
            response_text = response.choices[0].message.content.strip()

            # Try to extract JSON from response
            try:
                data = json.loads(response_text)
            except json.JSONDecodeError:
                # Try to find JSON in the response
                import re
                json_match = re.search(r'\{.*\}', response_text, re.DOTALL)
                if json_match:
                    data = json.loads(json_match.group())
                else:
                    logger.warning(f"Could not parse LLM response as JSON: {response_text}")
                    return []

            # Convert to ExtractedMemory objects
            memories = []
            for mem in data.get("memories", []):
                # Apply value checker to LLM results
                if not MemoryValueChecker.should_extract(mem.get("content", "")):
                    continue

                try:
                    extracted = ExtractedMemory(
                        content=mem["content"],
                        memory_type=mem["type"],
                        importance_score=float(mem.get("importance", 5.0)),
                    )
                    memories.append(extracted)
                except (KeyError, ValueError) as e:
                    logger.warning(f"Skipping malformed memory record: {mem}, error: {e}")

            logger.info(f"Extracted {len(memories)} memories for user {user_id}")
            return memories

        except Exception as e:
            logger.error(f"Memory extraction failed: {e}", exc_info=True)
            return []

    async def extract_from_exchange(
        self,
        user_message: str,
        assistant_message: str,
        user_id: str,
        conversation_history: Optional[list[dict]] = None,
    ) -> list[ExtractedMemory]:
        """
        Extract memories from a single user-assistant exchange.

        Args:
            user_message: User's message
            assistant_message: Assistant's response
            user_id: User ID
            conversation_history: Optional prior context

        Returns:
            List of extracted memories
        """
        # Check if worth extracting
        if not MemoryValueChecker.should_extract(user_message, is_assistant=False):
            logger.debug(f"User message filtered out by value checker")
            return []

        # Build conversation context
        history = conversation_history or []
        exchange = [
            {"role": "user", "content": user_message},
            {"role": "assistant", "content": assistant_message},
        ]
        full_history = history + exchange

        return await self.extract_memories(full_history, user_id)
