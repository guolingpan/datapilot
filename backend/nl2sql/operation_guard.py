from __future__ import annotations

import re


_SQL_WRITE_PREFIX = re.compile(
    r"^\s*(?:```sql\s*)?(?:delete|update|insert|replace|truncate|drop|alter|create|grant|revoke)\b",
    re.IGNORECASE,
)
_CHINESE_WRITE_PREFIX = re.compile(
    r"^\s*(?:请|帮我|麻烦|立即|现在)?\s*"
    r"(?:删除|清空|更新|修改|写入|插入|覆盖|创建|新建|删除表|删表|修改表|授权|撤销权限|执行)"
)
_READ_INTENT_PREFIX = re.compile(r"^\s*(?:查询|统计|查看|分析|计算|解释|说明|找出|列出)")


def readonly_rejection_reason(question: str) -> str | None:
    """Reject explicit mutation requests before context retrieval or LLM calls.

    This is an early latency/safety guard only. Generated SQL must still pass
    the AST-based readonly validator because natural language is ambiguous.
    """
    normalized = question.strip()
    if not normalized or _READ_INTENT_PREFIX.search(normalized):
        return None
    if _SQL_WRITE_PREFIX.search(normalized) or _CHINESE_WRITE_PREFIX.search(normalized):
        return "DataPilot 只允许只读查询，不能执行写入、删除、DDL 或权限变更操作。"
    return None
