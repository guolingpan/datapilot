from __future__ import annotations

from typing import Iterable, Optional

from backend.models.session import SessionMode

# 会话模式 → 强制意图：命中后跳过 LLM 意图分类，直接路由到对应技能。
# analytics（默认）/ prod_support 等无专属技能的模式返回 None，走正常分类。
MODE_TO_INTENT: dict[str, str] = {
    "ck2sr_modeling": "ck2sr_modeling",
    "dw_requirement": "dw_requirement",
}


def resolve_intent_from_mode(mode: Optional[SessionMode | str]) -> Optional[str]:
    """根据会话模式解析强制意图；无对应技能的模式返回 None（交给 LLM 分类）。"""
    if not mode:
        return None
    return MODE_TO_INTENT.get(str(mode).strip().lower())


def resolve_intent_from_rules(user_message: str) -> Optional[str]:
    """Resolve unambiguous metadata questions without an LLM round trip."""
    import re
    text = user_message.strip().lower()
    analysis_words = ("为什么", "下降原因", "上涨原因", "波动原因", "异常分析", "归因分析", "贡献度")
    if any(word in text for word in analysis_words):
        return "analysis"
    table_pattern = r"[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*)?|[a-z][a-z0-9]*(?:_[a-z0-9]+){2,}"
    has_table = bool(re.search(table_pattern, text))
    mutation_words = ("加字段", "新增字段", "修改字段", "改造", "需求落地", "加关联", "修改逻辑")
    if has_table and any(word in text for word in mutation_words):
        return None
    if has_table and any(word in text for word in ("血缘", "上游", "下游", "数据来源", "从哪来", "依赖")):
        return "lineage"
    if has_table and any(word in text for word in (
        "设计思路", "字段设计", "业务含义", "业务意义", "业务定位",
        "指标体系", "核心定位", "用途", "做什么的", "怎么设计",
    )):
        return "schema"
    if any(word in text for word in ("表结构", "有哪些字段", "哪些字段", "字段列表", "有哪些列", "建表语句", "ddl")):
        return "schema"
    if any(word in text for word in ("有哪些表", "表列表")):
        return "schema"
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
    # 容错：按"非意图名字符"切分后逐 token 匹配。意图名只含 [a-z0-9_]，
    # 因此任何 ASCII/全角标点（: 。 ， ** 加粗、换行等）都成为分隔符。
    import re
    tokens = re.split(r"[^a-z0-9_]+", normalized)
    for token in tokens:
        if token in registered:
            return token
    return fallback_intent
