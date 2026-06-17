"""
Memory prompt injector: Formats and injects memories into system prompt.

Responsible for:
1. Grouping memories by type (episodic, semantic, procedural)
2. Token-aware formatting with 500-token limit
3. Time-based relevance markers
4. Dynamic top_k based on available context window
"""

import logging
from datetime import datetime
from typing import List, Optional, Tuple
from dataclasses import dataclass

from backend.services.memory.memory_retriever import RetrievedMemory

logger = logging.getLogger(__name__)


@dataclass
class MemoryInjectionConfig:
    """Configuration for memory injection."""
    max_tokens: int = 500  # Max tokens for all memories
    base_system_prompt: str = ""
    include_timestamps: bool = True
    include_relevance_scores: bool = False
    memory_format_version: str = "v1"  # For future format changes


class DynamicContextWindowManager:
    """Manage dynamic top_k based on available context."""

    # Token budget mapping
    TOKEN_BUDGETS = {
        "very_large": (1000, 8),      # >= 1000 tokens available → up to 8 memories
        "large": (600, 5),             # 600-999 tokens → 5 memories
        "medium": (300, 3),            # 300-599 tokens → 3 memories
        "small": (100, 1),             # 100-299 tokens → 1 memory
    }

    @staticmethod
    def calculate_dynamic_top_k(available_tokens: int) -> int:
        """
        Calculate optimal top_k based on available context window.

        Args:
            available_tokens: Tokens available for memory injection

        Returns:
            Recommended top_k (1-8)
        """
        if available_tokens >= 1000:
            return 8
        elif available_tokens >= 600:
            return 5
        elif available_tokens >= 300:
            return 3
        else:
            return 1

    @staticmethod
    def estimate_budget_type(available_tokens: int) -> str:
        """Return human-readable budget category."""
        if available_tokens >= 1000:
            return "very_large"
        elif available_tokens >= 600:
            return "large"
        elif available_tokens >= 300:
            return "medium"
        else:
            return "small"


class MemoryPromptInjector:
    """Formats memories into structured prompt injections."""

    # Template for memory injection section
    MEMORY_INJECTION_TEMPLATE = """## 用户历史信息（来自长期记忆）

{memory_sections}"""

    # Per-type section templates
    TYPE_SECTION_TEMPLATE = """### {section_title}
{memories_list}

"""

    # Individual memory format (v1)
    MEMORY_ITEM_TEMPLATE_V1 = "- {content} [{timestamp}] (相关性: {relevance_score}%)"
    MEMORY_ITEM_SIMPLE = "- {content}"

    # Type to section title mapping
    TYPE_TO_SECTION = {
        "episodic": "相关事件记录",
        "semantic": "用户信息和背景",
        "procedural": "工作流程和偏好",
    }

    def __init__(self, config: Optional[MemoryInjectionConfig] = None):
        """
        Initialize injector.

        Args:
            config: Injection configuration
        """
        self.config = config or MemoryInjectionConfig()

    def inject(
        self,
        memories: List[RetrievedMemory],
        available_tokens: int = 500,
        base_system_prompt: Optional[str] = None,
    ) -> str:
        """
        Inject memories into system prompt.

        Args:
            memories: Retrieved memories to inject
            available_tokens: Tokens available for memory section
            base_system_prompt: Original system prompt (will be prepended)

        Returns:
            Enhanced system prompt with memory section
        """
        if not memories:
            return base_system_prompt or self.config.base_system_prompt

        try:
            # 1. Group by type
            grouped = self._group_by_type(memories)

            # 2. Format each group
            memory_sections = []
            tokens_used = 0

            for mem_type in ["episodic", "semantic", "procedural"]:
                if mem_type not in grouped or tokens_used >= available_tokens:
                    continue

                section_text, tokens = self._format_section(
                    mem_type=mem_type,
                    memories=grouped[mem_type],
                    available_tokens=available_tokens - tokens_used,
                )

                if section_text:
                    memory_sections.append(section_text)
                    tokens_used += tokens

            if not memory_sections:
                return base_system_prompt or self.config.base_system_prompt

            # 3. Build final injection
            injection = self.MEMORY_INJECTION_TEMPLATE.format(
                memory_sections="\n".join(memory_sections)
            )

            # 4. Combine with base prompt
            final_prompt = (base_system_prompt or self.config.base_system_prompt) + "\n\n" + injection
            final_prompt = final_prompt.strip()

            logger.info(
                f"Injected {len(memories)} memories "
                f"(sections: {list(grouped.keys())}, tokens: {tokens_used})"
            )

            return final_prompt

        except Exception as e:
            logger.warning(f"Memory injection error: {e}", exc_info=True)
            return base_system_prompt or self.config.base_system_prompt

    def _group_by_type(
        self,
        memories: List[RetrievedMemory],
    ) -> dict[str, List[RetrievedMemory]]:
        """Group memories by type."""
        grouped = {
            "episodic": [],
            "semantic": [],
            "procedural": [],
        }

        for mem in memories:
            if mem.memory_type in grouped:
                grouped[mem.memory_type].append(mem)

        # Remove empty groups
        return {k: v for k, v in grouped.items() if v}

    def _format_section(
        self,
        mem_type: str,
        memories: List[RetrievedMemory],
        available_tokens: int,
    ) -> Tuple[str, int]:
        """
        Format a single type section with token budget.

        Returns: (formatted_section, tokens_used)
        """
        section_title = self.TYPE_TO_SECTION.get(mem_type, mem_type)

        # Format individual memories with token accounting
        formatted_items = []
        tokens_used = 0

        for i, mem in enumerate(memories, 1):
            item_text = self._format_memory_item(mem, i)
            item_tokens = self._estimate_tokens(item_text)

            # Stop if exceeds budget
            if tokens_used + item_tokens > available_tokens:
                break

            formatted_items.append(item_text)
            tokens_used += item_tokens

        if not formatted_items:
            return "", 0

        memories_list = "\n".join(formatted_items)

        section_text = self.TYPE_SECTION_TEMPLATE.format(
            section_title=section_title,
            memories_list=memories_list,
        )

        # Account for section overhead
        section_tokens = self._estimate_tokens(section_text)

        return section_text, section_tokens

    def _format_memory_item(
        self,
        memory: RetrievedMemory,
        index: int = 0,
    ) -> str:
        """Format a single memory item."""
        if self.config.memory_format_version == "v1":
            if self.config.include_timestamps and memory.last_accessed_at:
                timestamp = memory.last_accessed_at.strftime("%Y-%m-%d")
            else:
                timestamp = memory.created_at.strftime("%Y-%m-%d")

            relevance = int(memory.composite_score * 100)

            if self.config.include_relevance_scores:
                return self.MEMORY_ITEM_TEMPLATE_V1.format(
                    content=memory.content,
                    timestamp=timestamp,
                    relevance_score=relevance,
                )
            else:
                return f"- {memory.content} [{timestamp}]"
        else:
            # Default: simple format
            return self.MEMORY_ITEM_SIMPLE.format(content=memory.content)

    @staticmethod
    def _estimate_tokens(text: str) -> int:
        """
        Rough estimate of tokens (Chinese: ~0.33 tokens per char, English: ~0.25 tokens per word).

        Returns: Estimated token count
        """
        # Simple heuristic: ~3.5 characters per token on average
        # This is conservative for safety
        return max(1, len(text) // 4)

    def inject_with_dynamic_k(
        self,
        memories: List[RetrievedMemory],
        available_tokens: int = 500,
        base_system_prompt: Optional[str] = None,
    ) -> Tuple[str, int]:
        """
        Inject memories with dynamic top_k optimization.

        Returns: (injected_prompt, actual_top_k_used)
        """
        if not memories:
            return (base_system_prompt or self.config.base_system_prompt, 0)

        # Calculate optimal top_k
        optimal_k = DynamicContextWindowManager.calculate_dynamic_top_k(available_tokens)
        selected_memories = memories[:optimal_k]

        # Inject selected memories
        prompt = self.inject(
            memories=selected_memories,
            available_tokens=available_tokens,
            base_system_prompt=base_system_prompt,
        )

        return prompt, len(selected_memories)

    def build_memory_aware_system_prompt(
        self,
        base_prompt: str,
        memories: List[RetrievedMemory],
        available_tokens: int = 500,
        add_memory_instructions: bool = True,
    ) -> str:
        """
        Build a memory-aware system prompt with optional memory-handling instructions.

        Args:
            base_prompt: Original system prompt
            memories: Retrieved memories
            available_tokens: Token budget for memory section
            add_memory_instructions: Whether to add instructions about memory usage

        Returns:
            Enhanced system prompt
        """
        # Add memory handling instructions
        instructions = ""
        if add_memory_instructions:
            instructions = """

注意：以下"用户历史信息"部分来自我对你的长期记忆。请：
1. 在回答时自然地融入这些信息，体现你记住了用户
2. 如果用户提供新的个人信息与历史信息相关，应该关联起来
3. 对历史信息中的内容要体现持续关注，而不是重复询问
"""

        base_with_instructions = base_prompt + instructions

        return self.inject(
            memories=memories,
            available_tokens=available_tokens,
            base_system_prompt=base_with_instructions,
        )

    def create_memory_summary(
        self,
        memories: List[RetrievedMemory],
        max_length: int = 200,
    ) -> str:
        """
        Create a brief summary of memories for logging/display.

        Returns: Text summary suitable for display or logging
        """
        if not memories:
            return "No memories"

        grouped = self._group_by_type(memories)
        parts = []

        for mem_type, mems in grouped.items():
            section = self.TYPE_TO_SECTION.get(mem_type, mem_type)
            count = len(mems)
            avg_score = sum(m.composite_score for m in mems) / count
            parts.append(f"{section}({count} items, avg score: {avg_score:.2f})")

        summary = " | ".join(parts)
        return summary[:max_length]
