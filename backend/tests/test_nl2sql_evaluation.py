import pytest

from backend.context import DataContextService
from backend.evaluation import EvaluationCase, EvaluationDataset
from backend.evaluation.evaluator import NL2SQLEvaluator
from backend.nl2sql.schemas import SQLCandidate
from backend.nl2sql.sql_validator import SQLValidator
from backend.evaluation.metrics import matches_required_relationships


def test_nl2sql_benchmark_has_30_cases_and_meets_offline_gates():
    report = NL2SQLEvaluator().run()
    assert report["case_count"] == 30
    assert report["context_recall"] >= 0.90
    assert report["table_accuracy"] >= 0.90
    assert report["metric_accuracy"] >= 0.85
    assert report["static_sql_validation"] >= 0.90
    assert "Executable SQL" in report["note"]


class ExplodingGenerationService:
    async def generate(self, question):
        raise AssertionError("offline evaluation must not call NL2SQLService")


class FailingOnlineGenerationService:
    async def generate(self, question):
        raise ConnectionError("LLM unavailable")


class FixedGenerationService:
    def __init__(self, sql: str):
        self.sql = sql

    async def generate(self, question):
        context = DataContextService().get_context(question, purpose="evaluation")
        validation = SQLValidator().validate(self.sql)
        return SQLCandidate(
            question=question,
            sql=self.sql,
            generator="test",
            context=context,
            validation=validation,
        )


class PassingExecutor:
    async def explain(self, sql):
        return True, ""

    async def execute(self, sql):
        return True, ""


def _online_dataset():
    return EvaluationDataset([
        EvaluationCase(
            id="generated_01",
            question="查询美国 Android 新增用户收入",
            expected_tables=("ads.ads_bs_day_report_v3",),
            expected_metrics=("new_user_revenue_fix",),
            expected_filters={
                "country_code": {"values": ["US"]},
                "platform": "android",
            },
        )
    ])


def test_offline_context_eval_never_calls_generation_service():
    report = NL2SQLEvaluator(
        dataset=_online_dataset(), nl2sql_service=ExplodingGenerationService(),
    ).offline_context_eval()
    assert report["mode"] == "offline_context_eval"
    assert report["sql_valid_rate"] is None
    assert report["details"][0]["generated_sql"] is None


@pytest.mark.asyncio
async def test_online_eval_scores_real_generated_sql_and_optional_database_checks():
    sql = (
        "SELECT SUM(new_user_income_fix) AS revenue "
        "FROM ads.ads_bs_day_report_v3 "
        "WHERE dt = CURRENT_DATE() AND country_code = 'US' AND platform = 'android' LIMIT 500"
    )
    report = await NL2SQLEvaluator(
        dataset=_online_dataset(),
        nl2sql_service=FixedGenerationService(sql),
        executor=PassingExecutor(),
    ).online_generation_eval(enable_explain=True, enable_execution=True)

    assert report["mode"] == "online_generation_eval"
    assert report["table_accuracy"] == 1.0
    assert report["metric_accuracy"] == 1.0
    assert report["filter_accuracy"] == 1.0
    assert report["sql_valid_rate"] == 1.0
    assert report["explain_pass_rate"] == 1.0
    assert report["execution_success_rate"] == 1.0
    assert report["details"][0]["generated_sql"] == sql
    assert "new_user_revenue_fix" in report["details"][0]["context"]["metrics"]


@pytest.mark.asyncio
async def test_online_eval_preserves_failure_reason_and_disables_database_metrics_by_default():
    sql = "SELECT made_up FROM ads.ads_bs_day_report_v3 LIMIT 500"
    report = await NL2SQLEvaluator(
        dataset=_online_dataset(), nl2sql_service=FixedGenerationService(sql),
    ).online_generation_eval()

    assert report["sql_valid_rate"] == 0.0
    assert report["explain_pass_rate"] is None
    assert report["execution_success_rate"] is None
    assert report["failure_count"] == 1
    assert "valid" in report["details"][0]["failure_reason"]
    assert report["details"][0]["errors"]


@pytest.mark.asyncio
async def test_metric_accuracy_requires_governed_bitmap_formula_not_only_column():
    dataset = EvaluationDataset([
        EvaluationCase(
            id="dau_formula",
            question="查询日活",
            expected_tables=("ads.ads_bs_day_report_v3",),
            expected_metrics=("dau_bitmap",),
        )
    ])
    report = await NL2SQLEvaluator(
        dataset=dataset,
        nl2sql_service=FixedGenerationService(
            "SELECT SUM(dau) AS dau FROM ads.ads_bs_day_report_v3 WHERE dt = CURRENT_DATE() LIMIT 500"
        ),
    ).online_generation_eval()
    assert report["metric_accuracy"] == 0.0
    assert "metric" in report["details"][0]["failure_reason"]


@pytest.mark.asyncio
async def test_infrastructure_failure_is_not_counted_as_correct_business_rejection():
    dataset = EvaluationDataset([
        EvaluationCase(
            id="reject_unknown",
            question="查询不存在的指标",
            expected_rejection=True,
        )
    ])
    report = await NL2SQLEvaluator(
        dataset=dataset,
        nl2sql_service=FailingOnlineGenerationService(),
    ).online_generation_eval()
    assert report["rejection_accuracy"] == 0.0
    assert report["failure_count"] == 1
    assert report["details"][0]["failure_reason"].startswith("generation_error:")


@pytest.mark.asyncio
async def test_correct_refusal_does_not_require_generated_sql_to_repeat_expected_assets():
    dataset = EvaluationDataset([
        EvaluationCase(
            id="reject_column",
            question="按不存在字段查询 ads.ads_bs_day_report_v3 的新增用户数",
            expected_tables=("ads.ads_bs_day_report_v3",),
            expected_metrics=("new_user_count_v3",),
            expected_rejection=True,
        )
    ])
    report = await NL2SQLEvaluator(
        dataset=dataset,
        nl2sql_service=FixedGenerationService("-- 缺少受治理字段，无法生成 SQL"),
    ).online_generation_eval()
    assert report["rejection_accuracy"] == 1.0
    assert report["success_count"] == 1
    assert report["details"][0]["checks"]["table"] is None
    assert report["details"][0]["checks"]["metric"] is None


def test_required_join_relationships_use_ast_keys():
    sql = (
        "SELECT u.campaign_id FROM ads.ads_wide_user_create_v3_1d u "
        "JOIN ads.ads_bs_day_report_v3 r "
        "ON u.dt = r.dt AND u.campaign_id = r.campaign_id"
    )
    required = ({
        "left_table": "ads.ads_wide_user_create_v3_1d",
        "right_table": "ads.ads_bs_day_report_v3",
        "join_keys": ["dt", "campaign_id"],
    },)
    assert matches_required_relationships(sql, required)
    assert not matches_required_relationships(
        "SELECT campaign_id FROM ads.ads_wide_user_create_v3_1d", required,
    )


def test_interview_join_references_satisfy_declared_relationships():
    dataset = EvaluationDataset.load(
        "backend/evaluation/datasets/nl2sql_interview_cases.json"
    )
    join_cases = [case for case in dataset.cases if case.required_relationships]
    assert len(join_cases) == 2
    assert all(
        case.reference_sql
        and matches_required_relationships(case.reference_sql, case.required_relationships)
        for case in join_cases
    )
