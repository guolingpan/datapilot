import pytest

from backend.agent.orchestrator import AgentOrchestrator
from backend.agent.skills.dwm_expert_skill import (
    _extract_dwm_tables, _render_catalog, _render_sql_example, _render_table_evidence,
    classify_dwm_question,
)
from backend.services.dwm_expert_service import DwmTableEvidence, classify_columns, infer_dwm_theme


def test_dwm_table_extraction_does_not_capture_layer_name():
    assert _extract_dwm_tables("dwm 层有哪些表？") == []
    assert _extract_dwm_tables("分析 dwm.dwm_trade_user_order_1d") == ["dwm.dwm_trade_user_order_1d"]
    assert classify_dwm_question("给我一个典型查询 SQL") == "sql_example"


def test_column_classification_uses_grain_type_and_names():
    dimensions, metrics = classify_columns([
        {"name": "dt", "type": "date", "comment": "日期"},
        {"name": "user_id", "type": "bigint", "comment": "用户"},
        {"name": "order_count", "type": "bigint", "comment": "订单数"},
        {"name": "pay_amt", "type": "decimal(18,2)", "comment": "金额"},
    ], ["dt", "user_id"])
    assert [item["name"] for item in dimensions] == ["dt", "user_id"]
    assert [item["name"] for item in metrics] == ["order_count", "pay_amt"]


def test_catalog_marks_inference_and_table_answer_reports_coverage():
    evidence = DwmTableEvidence(
        table="dwm.dwm_watch_user_play_1d", theme=infer_dwm_theme("dwm_watch_user_play_1d"),
        grain=["dt", "user_id"], dimensions=[{"name": "dt", "type": "date", "comment": ""}],
        metrics=[{"name": "play_count", "type": "bigint", "comment": "播放次数"}],
        upstream=["dwd.dwd_watch_event"], missing=["指标/业务报告"],
    )
    assert "命名规则推断" in _render_catalog([evidence])
    answer = _render_table_evidence(evidence)
    assert "直接上游" in answer
    assert "覆盖率" in answer
    assert "dwd.dwd_watch_event" in answer
    sql_answer = _render_sql_example(evidence)
    assert "SUM(`play_count`)" in sql_answer
    assert "未执行 EXPLAIN" in sql_answer


@pytest.mark.asyncio
async def test_dwm_expert_id_forces_dedicated_skill():
    calls = []

    class FakeSkill:
        def __init__(self, name):
            self.name = name

        async def handle(self, **kwargs):
            calls.append(self.name)
            yield "handled"

    orchestrator = AgentOrchestrator.__new__(AgentOrchestrator)
    orchestrator._fallback_intent = "chat"
    orchestrator._skills = {
        "chat": FakeSkill("chat"),
        "schema": FakeSkill("schema"),
        "dwm_expert": FakeSkill("dwm_expert"),
    }
    chunks = [chunk async for chunk in orchestrator.execute_resolved_intent(
        intent="schema", user_message="有哪些表", context=[], session_id="s1",
        expert_id="starrocks_dwm",
    )]
    assert chunks == ["handled"]
    assert calls == ["dwm_expert"]
