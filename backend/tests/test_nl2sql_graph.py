from __future__ import annotations

import pytest

from backend.nl2sql.context_resolver import ContextResolver
from backend.nl2sql.graph import NL2SQLWorkflow
from backend.nl2sql.service import NL2SQLService
from backend.nl2sql.sql_generator import SQLGenerator
from backend.nl2sql.sql_validator import SQLValidator


VALID_SQL = (
    "SELECT dt, SUM(new_user_income_fix) AS revenue "
    "FROM ads.ads_bs_day_report_v3 "
    "WHERE dt = CURRENT_DATE() GROUP BY dt LIMIT 500"
)


class SequenceGenerator(SQLGenerator):
    name = "sequence"

    def __init__(self, generated: str, healed: list[str] | None = None) -> None:
        self.generated = generated
        self.healed = list(healed or [])
        self.generate_calls = 0
        self.heal_calls = 0

    async def generate(self, question, context, history=None):
        self.generate_calls += 1
        return self.generated

    async def heal(self, question, sql, errors, context, history=None):
        self.heal_calls += 1
        return self.healed.pop(0) if self.healed else ""


class SequenceDatabase:
    def __init__(
        self, explains=None, rows=None, execute_error: Exception | None = None,
        existing_tables: set[str] | None = None,
    ):
        self.explains = list(explains or [(True, "", [])])
        self.rows = rows or [["2026-08-08", 12.5]]
        self.execute_error = execute_error
        self.explain_calls = 0
        self.execute_calls = 0
        self.existing_tables = existing_tables or set()

    async def check_tables_exist(self, table_names):
        return {name: name in self.existing_tables for name in table_names}

    async def explain_query(self, sql):
        self.explain_calls += 1
        return self.explains.pop(0)

    async def execute_query(self, sql, max_rows=500):
        self.execute_calls += 1
        if self.execute_error:
            raise self.execute_error
        return ["dt", "revenue"], self.rows


def workflow(generator, database=None):
    return NL2SQLWorkflow(
        resolver=ContextResolver(), generator=generator,
        validator=SQLValidator(), database=database,
    )


@pytest.mark.asyncio
async def test_langgraph_state_and_trace_for_valid_generation():
    state = await workflow(SequenceGenerator(VALID_SQL)).run("查询今天新增用户收入")
    assert state["status"] == "SUCCESS"
    assert state["validated_sql"] == VALID_SQL
    assert [step["node"] for step in state["trace"]] == [
        "resolve_context", "generate_sql", "validate_sql", "finalize",
    ]
    assert state["total_latency_ms"] >= 0


@pytest.mark.asyncio
async def test_retryable_schema_error_routes_to_heal_once():
    generator = SequenceGenerator(
        "SELECT made_up FROM ads.ads_bs_day_report_v3 LIMIT 500",
        healed=[VALID_SQL],
    )
    state = await workflow(generator).run("查询新增用户收入", max_retries=1)
    assert state["status"] == "SUCCESS"
    assert state["retry_count"] == 1
    assert generator.heal_calls == 1
    assert [step["node"] for step in state["trace"]].count("validate_sql") == 2


@pytest.mark.asyncio
async def test_safety_rejection_never_calls_generator_or_healer():
    generator = SequenceGenerator(VALID_SQL, healed=[VALID_SQL])
    state = await workflow(generator).run("删除30天前的数据", max_retries=2)
    assert state["status"] == "SAFETY_REJECTED"
    assert state["rejected"] is True
    assert generator.generate_calls == 0
    assert generator.heal_calls == 0
    assert [step["node"] for step in state["trace"]] == ["resolve_context", "finalize"]


@pytest.mark.asyncio
async def test_max_retry_stops_retryable_loop_gracefully():
    bad = "SELECT made_up FROM ads.ads_bs_day_report_v3 LIMIT 500"
    generator = SequenceGenerator(bad, healed=[bad, VALID_SQL])
    state = await workflow(generator).run("查询新增用户收入", max_retries=1)
    assert state["status"] == "NON_RETRYABLE_ERROR"
    assert state["retry_count"] == 1
    assert generator.heal_calls == 1
    assert state["error_codes"] == ["unknown_column"]


@pytest.mark.asyncio
async def test_explain_failure_heals_then_executes_and_summarizes():
    generator = SequenceGenerator(VALID_SQL, healed=[VALID_SQL])
    database = SequenceDatabase(explains=[
        (False, "temporary planner error", []),
        (True, "", []),
    ])
    state = await workflow(generator, database).run(
        "查询新增用户收入", max_retries=1,
        enable_explain=True, enable_execution=True,
    )
    assert state["status"] == "SUCCESS"
    assert database.explain_calls == 2
    assert database.execute_calls == 1
    assert generator.heal_calls == 1
    assert state["summary"].startswith("查询返回")
    assert "execute_sql" in [step["node"] for step in state["trace"]]


@pytest.mark.asyncio
async def test_dangerous_generated_sql_is_not_healed_or_executed():
    generator = SequenceGenerator(
        "DELETE FROM ads.ads_bs_day_report_v3 WHERE dt = CURRENT_DATE()",
        healed=[VALID_SQL],
    )
    database = SequenceDatabase()
    state = await workflow(generator, database).run(
        "运行一条SQL", max_retries=2,
        enable_explain=True, enable_execution=True,
    )
    assert state["status"] == "SAFETY_REJECTED"
    assert generator.heal_calls == 0
    assert database.explain_calls == 0
    assert database.execute_calls == 0


@pytest.mark.asyncio
async def test_execution_requires_explain():
    graph = workflow(SequenceGenerator(VALID_SQL), SequenceDatabase())
    with pytest.raises(ValueError, match="必须启用 EXPLAIN"):
        await graph.run("查询收入", enable_execution=True)


@pytest.mark.asyncio
async def test_live_table_check_allows_metadata_snapshot_lag():
    sql = "SELECT dt, SUM(revenue) FROM ads.live_only_table GROUP BY dt LIMIT 500"
    database = SequenceDatabase(existing_tables={"ads.live_only_table"})
    state = await workflow(SequenceGenerator(sql), database).run(
        "查询线上新表收入", enable_explain=True, enable_execution=True,
    )
    assert state["status"] == "SUCCESS"
    assert state["validated_sql"] == sql
    assert database.explain_calls == 1
    assert database.execute_calls == 1


@pytest.mark.asyncio
async def test_governed_metric_sql_still_crosses_safety_and_never_executes_write():
    database = SequenceDatabase()
    candidate = await NL2SQLService(
        generator=SequenceGenerator(VALID_SQL), database=database,
    ).run_governed_sql(
        "受治理指标测试",
        "DELETE FROM ads.ads_bs_day_report_v3 WHERE dt = CURRENT_DATE()",
    )
    assert candidate.workflow_status == "SAFETY_REJECTED"
    assert candidate.rejected is True
    assert database.explain_calls == 0
    assert database.execute_calls == 0
