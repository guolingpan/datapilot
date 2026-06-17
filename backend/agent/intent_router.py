from __future__ import annotations

from typing import Iterable, Optional

from backend.models.session import SessionMode

def resolve_intent_from_mode(mode: Optional[SessionMode | str]) -> Optional[str]:
    return None


def normalize_intent(
    intent: Optional[str],
    registered_intents: Iterable[str],
    fallback_intent: str = "chat",
) -> str:
    registered = set(registered_intents)
    if not intent:
        return fallback_intent
    # 精确匹配
    normalized = intent.strip().lower()
    if normalized in registered:
        return normalized
    # 容错：去掉标点/markdown后逐 token 匹配（应对模型多输出换行、句点、**加粗**等情况）
    import re
    tokens = re.split(r"[\s\n\r\*\_\`\.\,\;:]+", normalized)
    for token in tokens:
        if token in registered:
            return token
    return fallback_intent
