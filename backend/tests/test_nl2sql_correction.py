"""
NL2SQL 纠错链路测试 — 使用 Fake Vanna / Fake StarRocks，覆盖：

  1. _explain_and_correct：EXPLAIN 预校验 + LLM 自我纠错循环
     （一次通过 / 纠错后通过 / 重试耗尽 / 笛卡尔积拦截 / SR 不可达跳过 /
       纠错结果含写操作被拒）
  2. _validate_and_heal_sql：幻觉表检测 + Auto-Heal
     （表齐全不触发 / 缺表触发注入 DDL 重生成 / DDL 拉取失败 / SR 不可达跳过）
  3. handle() 离线模式全链路（SSE 事件序列 + 只读拒绝 + 注释 SQL 降级）

运行：
    cd /Users/mac/Desktop/code/datapilot
    .venv/bin/python -m pytest backend/tests/test_nl2sql_correction.py -q
"""
from __future__ import annotations

import json
import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", ".."))

from backend.agent.skills.nl2sql_skill import NL2SQLSkill
from backend.config import Settings


# ---------------------------------------------------------------------------
# Fakes
# ---------------------------------------------------------------------------

class FakeVanna:
    def __init__(self, generate_results=None, feedback_results=None):
        self.generate_results = list(generate_results or [])
        self.feedback_results = list(feedback_results or [])
        self.trained_ddls = None
        self.train_sql_calls = []

    async def generate_sql(self, question, context):
        if not self.generate_results:
            raise AssertionError("generate_sql 被调用次数超出预期")
        return self.generate_results.pop(0)

    async def generate_sql_with_feedback(self, question, prev_sql, error_msg, context):
        if not self.feedback_results:
            raise AssertionError("generate_sql_with_feedback 被调用次数超出预期")
        return self.feedback_results.pop(0)

    async def batch_train_ddl(self, ddls):
        self.trained_ddls = list(ddls)
        return len(ddls)

    async def train_sql(self, question, sql):
        self.train_sql_calls.append((question, sql))


class FakeStarRocks:
    def __init__(self, explain_results=None, exist_map=None, ddl_map=None,
                 ddl_raises: Exception | None = None, check_raises: Exception | None = None):
        self.explain_results = list(explain_results or [])
        self.exist_map = exist_map if exist_map is not None else {}
        self.ddl_map = ddl_map or {}
        self.ddl_raises = ddl_raises
        self.check_raises = check_raises
        self.explained_sqls = []

    async def explain_query(self, sql):
        self.explained_sqls.append(sql)
        if not self.explain_results:
            raise AssertionError("explain_query 被调用次数超出预期")
        return self.explain_results.pop(0)

    async def check_tables_exist(self, names):
        if self.check_raises:
            raise self.check_raises
        return {n: self.exist_map.get(n, True) for n in names}

    async def get_all_ddls(self):
        if self.ddl_raises:
            raise self.ddl_raises
        return self.ddl_map


def make_skill(vanna, starrocks, offline: bool = True) -> NL2SQLSkill:
    settings = Settings(starrocks_offline_mode=offline)
    return NL2SQLSkill(
        vanna=vanna,
        starrocks=starrocks,
        store=object(),
        settings=settings,
        llm=object(),  # 离线链路不会真正调用 LLM
    )


def parse_events(chunks) -> list[tuple[str, dict]]:
    """把 SSE 字符串流解析为 [(event_name, data), ...]"""
    events = []
    for chunk in chunks:
        name = None
        for line in chunk.strip().split("\n"):
            if line.startswith("event:"):
                name = line.split(":", 1)[1].strip()
            elif line.startswith("data:") and name:
                events.append((name, json.loads(line.split(":", 1)[1])))
                name = None
    return events


async def collect(gen) -> list[str]:
    return [c async for c in gen]


# ---------------------------------------------------------------------------
# 1. EXPLAIN 预校验 + 自我纠错
# ---------------------------------------------------------------------------

class TestExplainAndCorrect:
    @pytest.mark.asyncio
    async def test_explain_pass_first_try(self):
        skill = make_skill(FakeVanna(), FakeStarRocks(explain_results=[(True, "", [])]))
        sql, chunks = await skill._explain_and_correct("SELECT a FROM t", "q", [])
        assert sql == "SELECT a FROM t"
        assert chunks == []

    @pytest.mark.asyncio
    async def test_explain_fail_then_corrected(self):
        sr = FakeStarRocks(explain_results=[
            (False, "Unknown column 'usre_id' in t", []),
            (True, "", []),
        ])
        vanna = FakeVanna(feedback_results=["SELECT user_id FROM t"])
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._explain_and_correct("SELECT usre_id FROM t", "q", [])
        assert sql == "SELECT user_id FROM t"
        joined = "".join(chunks)
        assert "sql_generated" in joined
        assert "SELECT user_id FROM t" in joined

    @pytest.mark.asyncio
    async def test_explain_exhausts_retries(self):
        sr = FakeStarRocks(explain_results=[
            (False, "syntax error near 'FROM'", []),
            (False, "syntax error near 'FROM'", []),
            (False, "syntax error near 'FROM'", []),
        ])
        vanna = FakeVanna(feedback_results=["SELECT 2 FROM t", "SELECT 3 FROM t"])
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._explain_and_correct("SELECT FROM", "q", [], max_retries=2)
        assert sql == ""
        joined = "".join(chunks)
        assert "event: error" in joined
        assert "3 次修正" in joined

    @pytest.mark.asyncio
    async def test_cross_join_blocked(self):
        sr = FakeStarRocks(explain_results=[(True, "", ["警告：检测到 CROSS JOIN 笛卡尔积"])])
        skill = make_skill(FakeVanna(), sr)
        sql, chunks = await skill._explain_and_correct("SELECT * FROM a, b", "q", [])
        assert sql == ""
        assert "笛卡尔积" in "".join(chunks)

    @pytest.mark.asyncio
    async def test_starrocks_unreachable_skips_explain(self):
        sr = FakeStarRocks()

        async def boom(sql):
            raise ConnectionError("connection refused")

        sr.explain_query = boom
        skill = make_skill(FakeVanna(), sr)
        sql, chunks = await skill._explain_and_correct("SELECT a FROM t", "q", [])
        assert sql == "SELECT a FROM t"
        assert chunks == []

    @pytest.mark.asyncio
    async def test_corrected_sql_with_write_op_rejected(self):
        sr = FakeStarRocks(explain_results=[(False, "err", [])])
        vanna = FakeVanna(feedback_results=["DELETE FROM t WHERE id = 1"])
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._explain_and_correct("SELECT a FROM t", "q", [])
        assert sql == ""
        assert "写操作" in "".join(chunks)


# ---------------------------------------------------------------------------
# 2. 幻觉表检测 + Auto-Heal
# ---------------------------------------------------------------------------

class TestValidateAndHeal:
    @pytest.mark.asyncio
    async def test_all_tables_exist_no_heal(self):
        vanna = FakeVanna()
        sr = FakeStarRocks(exist_map={"dwd.t": True})
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._validate_and_heal_sql("SELECT a FROM dwd.t", "q", [])
        assert sql == "SELECT a FROM dwd.t"
        assert chunks == []
        assert vanna.trained_ddls is None  # 未触发训练

    @pytest.mark.asyncio
    async def test_missing_table_triggers_auto_heal(self):
        vanna = FakeVanna(generate_results=["SELECT real_col FROM dwd.real"])
        sr = FakeStarRocks(
            exist_map={"dwd.hallucinated": False},
            ddl_map={"dwd.real": "CREATE TABLE dwd.real (real_col BIGINT)"},
        )
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._validate_and_heal_sql(
            "SELECT col FROM dwd.hallucinated", "q", []
        )
        assert sql == "SELECT real_col FROM dwd.real"
        assert vanna.trained_ddls == ["CREATE TABLE dwd.real (real_col BIGINT)"]
        joined = "".join(chunks)
        assert "不存在的表名" in joined
        assert "sql_generated" in joined

    @pytest.mark.asyncio
    async def test_heal_fails_when_ddl_fetch_errors(self):
        vanna = FakeVanna()
        sr = FakeStarRocks(
            exist_map={"dwd.ghost": False},
            ddl_raises=ConnectionError("sr down"),
        )
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._validate_and_heal_sql("SELECT a FROM dwd.ghost", "q", [])
        assert sql == ""
        assert "event: error" in "".join(chunks)

    @pytest.mark.asyncio
    async def test_check_unreachable_keeps_original_sql(self):
        vanna = FakeVanna()
        sr = FakeStarRocks(check_raises=ConnectionError("sr down"))
        skill = make_skill(vanna, sr)
        sql, chunks = await skill._validate_and_heal_sql("SELECT a FROM dwd.t", "q", [])
        assert sql == "SELECT a FROM dwd.t"
        assert chunks == []


# ---------------------------------------------------------------------------
# 3. handle() 离线模式全链路
# ---------------------------------------------------------------------------

class TestHandleOfflineFlow:
    @pytest.mark.asyncio
    async def test_offline_full_flow_events(self):
        vanna = FakeVanna(generate_results=[
            "SELECT dt FROM ads.ads_bs_day_report_v3 WHERE dt = CURRENT_DATE() LIMIT 10"
        ])
        sr = FakeStarRocks(explain_results=[(True, "", [])])
        skill = make_skill(vanna, sr, offline=True)
        events = parse_events(await collect(skill.handle("查用户数", [], session_id="s1")))
        names = [n for n, _ in events]
        assert "sql_generated" in names
        assert "query_result" in names
        # sql_generated 展示 LangGraph 验证后的 SQL candidate。
        sql_evt = next(d for n, d in events if n == "sql_generated")
        assert sql_evt["sql"].upper().startswith("SELECT DT FROM ADS.ADS_BS_DAY_REPORT_V3")
        assert sql_evt["dialect"] == "starrocks"
        # 离线模式结果提示
        result_evt = next(d for n, d in events if n == "query_result")
        assert result_evt["columns"] == ["notice"]

    @pytest.mark.asyncio
    async def test_write_sql_rejected_before_execution(self):
        vanna = FakeVanna(generate_results=["DELETE FROM dwd.user WHERE id = 1"])
        sr = FakeStarRocks()
        skill = make_skill(vanna, sr, offline=True)
        events = parse_events(await collect(skill.handle("删数据", [], session_id="s1")))
        names = [n for n, _ in events]
        # 安全契约：写操作 SQL 绝不被执行（无 query_result），并明确报错
        assert "query_result" not in names
        assert "error" in names
        assert "只读" in "".join(d.get("message", "") for n, d in events if n == "error")

    @pytest.mark.asyncio
    async def test_comment_only_sql_degrades_to_thinking(self):
        vanna = FakeVanna(generate_results=["-- 信息不足，无法生成"])
        sr = FakeStarRocks()
        skill = make_skill(vanna, sr, offline=True)
        events = parse_events(await collect(skill.handle("随便问问", [], session_id="s1")))
        names = [n for n, _ in events]
        assert names.count("thinking") >= 1
        assert "sql_generated" not in names
        assert "error" not in names
