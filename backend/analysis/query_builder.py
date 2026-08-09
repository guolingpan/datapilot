from __future__ import annotations

import re

from backend.context.schemas import MetricContext


_IDENTIFIER = re.compile(r"^[a-zA-Z_][a-zA-Z0-9_]*$")
_TABLE = re.compile(r"^[a-zA-Z_][a-zA-Z0-9_]*\.[a-zA-Z_][a-zA-Z0-9_]*$")


class AnalysisQueryBuilder:
    """Build comparison queries from approved metric metadata, never from free text."""

    def build_comparison(self, metric: MetricContext, dimension: str | None = None) -> str:
        if not _TABLE.fullmatch(metric.source_table):
            raise ValueError("指标来源表名称不合法")
        if len(metric.measure_columns) != 1 or not _IDENTIFIER.fullmatch(metric.measure_columns[0]):
            raise ValueError("第一版分析只支持单一受治理度量字段")
        if dimension and (dimension not in metric.dimensions or not _IDENTIFIER.fullmatch(dimension)):
            raise ValueError(f"指标不支持维度 {dimension}")
        measure = metric.measure_columns[0]
        dimension_select = f"`{dimension}` AS dimension_value," if dimension else "'__total__' AS dimension_value,"
        group_by = f" GROUP BY `{dimension}`" if dimension else ""
        return (
            f"SELECT {dimension_select} "
            f"SUM(CASE WHEN `dt` = DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY) THEN `{measure}` ELSE 0 END) AS current_value, "
            f"SUM(CASE WHEN `dt` = DATE_SUB(CURRENT_DATE(), INTERVAL 2 DAY) THEN `{measure}` ELSE 0 END) AS baseline_value "
            f"FROM `{metric.source_table.split('.')[0]}`.`{metric.source_table.split('.')[1]}` "
            f"WHERE `dt` BETWEEN DATE_SUB(CURRENT_DATE(), INTERVAL 2 DAY) "
            f"AND DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY){group_by} LIMIT 200"
        )
