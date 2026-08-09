from __future__ import annotations

import re

from backend.context.schemas import MetricContext


_IDENTIFIER = re.compile(r"^[a-zA-Z_][a-zA-Z0-9_]*$")
_TABLE = re.compile(r"^[a-zA-Z_][a-zA-Z0-9_]*\.[a-zA-Z_][a-zA-Z0-9_]*$")
_SUM_FORMULA = re.compile(r"^SUM\(\s*`?([a-zA-Z_][a-zA-Z0-9_]*)`?\s*\)$", re.IGNORECASE)
_BITMAP_FORMULA = re.compile(
    r"^BITMAP_COUNT\(\s*BITMAP_UNION\(\s*`?([a-zA-Z_][a-zA-Z0-9_]*)`?\s*\)\s*\)$",
    re.IGNORECASE,
)
_FRESHNESS = re.compile(r"^T\+(\d+)\s+([01]\d|2[0-3]):([0-5]\d)$", re.IGNORECASE)
_TIMEZONE = re.compile(r"^[A-Za-z_+\-]+(?:/[A-Za-z0-9_+\-]+)+$")


class AnalysisQueryBuilder:
    """Build comparison queries from approved metric metadata, never from free text."""

    def build_comparison(
        self,
        metric: MetricContext,
        dimension: str | None = None,
        filters: dict[str, str | int | float] | None = None,
    ) -> str:
        if not _TABLE.fullmatch(metric.source_table):
            raise ValueError("指标来源表名称不合法")
        if len(metric.measure_columns) != 1 or not _IDENTIFIER.fullmatch(metric.measure_columns[0]):
            raise ValueError(f"第一版分析不支持指标公式或多度量字段：{metric.formula}")
        if dimension and (dimension not in metric.dimensions or not _IDENTIFIER.fullmatch(dimension)):
            raise ValueError(f"指标不支持维度 {dimension}")
        filters = filters or {}
        for field in filters:
            if field not in metric.dimensions or not _IDENTIFIER.fullmatch(field):
                raise ValueError(f"指标不支持过滤维度 {field}")
        if not _IDENTIFIER.fullmatch(metric.date_column):
            raise ValueError("指标日期字段名称不合法")
        if metric.default_comparison != "day_over_day":
            raise ValueError(f"第一版分析不支持比较方式：{metric.default_comparison}")
        latest_date = self._latest_complete_date_expression(metric)
        baseline_date = f"DATE_SUB({latest_date}, INTERVAL 1 DAY)"
        current_expression = self._conditional_metric_expression(
            metric, f"`{metric.date_column}` = {latest_date}",
        )
        baseline_expression = self._conditional_metric_expression(
            metric, f"`{metric.date_column}` = {baseline_date}",
        )
        dimension_select = f"`{dimension}` AS dimension_value," if dimension else "'__total__' AS dimension_value,"
        group_by = f" GROUP BY `{dimension}`" if dimension else ""
        governed_filters = "".join(
            f" AND `{field}` = {self._literal(value)}" for field, value in sorted(filters.items())
        )
        return (
            f"SELECT {dimension_select} "
            f"{current_expression} AS current_value, "
            f"{baseline_expression} AS baseline_value "
            f"FROM `{metric.source_table.split('.')[0]}`.`{metric.source_table.split('.')[1]}` "
            f"WHERE `{metric.date_column}` BETWEEN {baseline_date} "
            f"AND {latest_date}{governed_filters}{group_by} LIMIT 200"
        )

    @staticmethod
    def _literal(value: str | int | float) -> str:
        if isinstance(value, bool):
            raise ValueError("布尔值不能作为第一版分析过滤值")
        if isinstance(value, (int, float)):
            return str(value)
        # Values originate from a governed query result, but still escape them
        # before they are used in the next deterministic drill-down query.
        return "'" + str(value).replace("'", "''") + "'"

    @staticmethod
    def _latest_complete_date_expression(metric: MetricContext) -> str:
        """Resolve the latest complete partition from governed timezone/freshness."""
        if not _TIMEZONE.fullmatch(metric.timezone):
            raise ValueError(f"指标时区不合法：{metric.timezone}")
        match = _FRESHNESS.fullmatch(metric.freshness.strip())
        if not match:
            raise ValueError(f"第一版分析无法识别数据新鲜度：{metric.freshness}")
        lag_days, hour, minute = int(match.group(1)), match.group(2), match.group(3)
        local_now = f"CONVERT_TZ(UTC_TIMESTAMP(), 'UTC', '{metric.timezone}')"
        before_ready = lag_days + 1
        return (
            f"CASE WHEN TIME({local_now}) >= '{hour}:{minute}:00' "
            f"THEN DATE_SUB(DATE({local_now}), INTERVAL {lag_days} DAY) "
            f"ELSE DATE_SUB(DATE({local_now}), INTERVAL {before_ready} DAY) END"
        )

    @staticmethod
    def _conditional_metric_expression(metric: MetricContext, condition: str) -> str:
        """Compile only explicitly supported governed formulas into conditional SQL."""
        sum_match = _SUM_FORMULA.fullmatch(metric.formula.strip())
        bitmap_match = _BITMAP_FORMULA.fullmatch(metric.formula.strip())
        match = sum_match or bitmap_match
        if not match or match.group(1) not in metric.measure_columns:
            raise ValueError(f"第一版分析不支持指标公式：{metric.formula}")
        measure = match.group(1)
        if sum_match:
            return f"SUM(CASE WHEN {condition} THEN `{measure}` ELSE 0 END)"
        return f"BITMAP_COUNT(BITMAP_UNION(CASE WHEN {condition} THEN `{measure}` ELSE NULL END))"
