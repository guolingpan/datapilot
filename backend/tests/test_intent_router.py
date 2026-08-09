"""
intent_router 测试：mode 强制路由 + 意图归一化。
"""
from __future__ import annotations

from backend.agent.intent_router import MODE_TO_INTENT, normalize_intent, resolve_intent_from_mode, resolve_intent_from_rules
from backend.agent.orchestrator import resolve_execution_intent

REGISTERED = ["nl2sql", "chat", "schema", "ck2sr_modeling", "dw_requirement", "alert"]


class TestResolveIntentFromMode:
    def test_dedicated_modes_force_intent(self):
        assert resolve_intent_from_mode("ck2sr_modeling") == "ck2sr_modeling"
        assert resolve_intent_from_mode("dw_requirement") == "dw_requirement"

    def test_modes_without_skill_fall_through(self):
        # 无专属技能 → 返回 None，交给 LLM 分类
        assert resolve_intent_from_mode("analytics") is None
        assert resolve_intent_from_mode("prod_support") is None

    def test_none_and_unknown(self):
        assert resolve_intent_from_mode(None) is None
        assert resolve_intent_from_mode("") is None
        assert resolve_intent_from_mode("not_a_mode") is None

    def test_case_and_whitespace_tolerant(self):
        assert resolve_intent_from_mode("  CK2SR_Modeling ") == "ck2sr_modeling"

    def test_mapping_consistent_with_session_modes(self):
        # 强制映射的每个意图都必须真实存在于技能注册表
        from backend.agent.skills import ALL_SKILLS
        intents = {getattr(cls, "intent", None) for cls in ALL_SKILLS}
        for intent in MODE_TO_INTENT.values():
            assert intent in intents


class TestNormalizeIntent:
    def test_exact_match(self):
        assert normalize_intent("nl2sql", REGISTERED) == "nl2sql"

    def test_case_and_strip(self):
        assert normalize_intent("  NL2SQL \n", REGISTERED) == "nl2sql"

    def test_empty_falls_back(self):
        assert normalize_intent(None, REGISTERED) == "chat"
        assert normalize_intent("", REGISTERED) == "chat"

    def test_messy_llm_output_token_match(self):
        # 模型常见脏输出：markdown 加粗、前后缀文字、标点
        assert normalize_intent("**nl2sql**", REGISTERED) == "nl2sql"
        assert normalize_intent("意图：schema。", REGISTERED) == "schema"
        assert normalize_intent("答案是 alert, 因为...", REGISTERED) == "alert"

    def test_unknown_falls_back(self):
        assert normalize_intent("make_me_a_coffee", REGISTERED) == "chat"

    def test_custom_fallback(self):
        assert normalize_intent("???", REGISTERED, fallback_intent="schema") == "schema"


class TestRuleIntent:
    def test_schema_questions_skip_llm(self):
        assert resolve_intent_from_rules("ads.ads_bs_day_report_v3 有哪些字段？") == "schema"
        assert resolve_intent_from_rules("dwm 层有哪些表") == "schema"
        assert resolve_intent_from_rules("ads.ads_bs_day_report_v3 的设计思路") == "schema"

    def test_lineage_questions_skip_llm(self):
        assert resolve_intent_from_rules("ads.ads_bs_day_report_v3 的上游血缘") == "lineage"

    def test_mutation_request_is_not_misrouted(self):
        assert resolve_intent_from_rules("给 ads.report 加字段并修改逻辑") is None


class TestExpertModeBoundary:
    def test_standard_analysis_stays_deterministic(self):
        assert resolve_execution_intent("analysis") == "analysis"

    def test_explicit_expert_analysis_uses_expert_agent(self):
        assert resolve_execution_intent("analysis", expert=True) == "expert_analysis"

    def test_expert_does_not_capture_simple_nl2sql(self):
        assert resolve_execution_intent("nl2sql", expert=True) == "nl2sql"

    def test_existing_dwm_expert_keeps_precedence(self):
        assert resolve_execution_intent("analysis", expert=True, expert_id="starrocks_dwm") == "dwm_expert"
