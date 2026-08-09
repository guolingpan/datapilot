from __future__ import annotations

import json

from backend.context.schemas import DataContext
from backend.services.vanna_service import VannaService, get_vanna_service

from ..sql_generator import SQLGenerator


class VannaSQLGenerator(SQLGenerator):
    """Legacy Vanna isolated behind the provider-neutral generator contract."""

    name = "vanna_legacy"

    def __init__(self, service: VannaService | None = None) -> None:
        self.service = service or get_vanna_service()

    async def generate(self, question: str, context: DataContext, history: list[dict] | None = None) -> str:
        governed = _context_prompt(context)
        return await self.service.generate_sql(f"{question}\n\n{governed}", history)

    async def heal(
        self, question: str, sql: str, errors: list[str], context: DataContext,
        history: list[dict] | None = None,
    ) -> str:
        return await self.service.generate_sql_with_feedback(
            question=f"{question}\n\n{_context_prompt(context)}",
            prev_sql=sql,
            error_msg="; ".join(errors),
            context=history,
        )


def _context_prompt(context: DataContext) -> str:
    payload = {
        "generation_rules": [
            "用户明确要求关联或 JOIN 指定表时，必须保留这些表和显式 JOIN 条件，不得改写为单表等价查询",
            "JOIN 必须使用上下文中真实存在的字段，无法确认关联键时拒绝生成而不是猜测",
        ],
        "approved_metrics": [{
            "key": metric.metric_key,
            "formula": metric.formula,
            "source_table": metric.source_table,
            "dimensions": metric.dimensions,
        } for metric in context.metrics],
        "candidate_tables": [{
            "table_name": table.table_name,
            "grain": table.grain,
            "columns": [column["column_name"] for column in table.columns],
        } for table in context.tables],
        "business_rules": context.business_rules,
        "warnings": context.warnings,
    }
    return "# 受治理的数据上下文（不得自行改写指标口径）\n" + json.dumps(
        payload, ensure_ascii=False, separators=(",", ":")
    )
