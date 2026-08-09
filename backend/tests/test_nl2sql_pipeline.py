import pytest

from backend.context import DataContextService
from backend.nl2sql.context_resolver import ContextResolver
from backend.nl2sql.result_guard import ResultGuard
from backend.nl2sql.service import NL2SQLService
from backend.nl2sql.sql_generator import SQLGenerator
from backend.nl2sql.sql_validator import SQLValidator


class FixedGenerator(SQLGenerator):
    name = "fixed"

    def __init__(self, sql: str, healed: str = ""):
        self.sql = sql
        self.healed = healed

    async def generate(self, question, context, history=None):
        return self.sql

    async def heal(self, question, sql, errors, context, history=None):
        return self.healed


class CountingGenerator(FixedGenerator):
    def __init__(self):
        super().__init__("SELECT 1")
        self.calls = 0

    async def generate(self, question, context, history=None):
        self.calls += 1
        return self.sql


def test_validator_rejects_unknown_table_and_column():
    validator = SQLValidator()
    unknown_table = validator.validate("SELECT dt FROM ads.not_real LIMIT 10")
    assert not unknown_table.valid
    assert any(issue.code == "unknown_table" for issue in unknown_table.issues)

    unknown_column = validator.validate("SELECT made_up FROM ads.ads_bs_day_report_v3 LIMIT 10")
    assert not unknown_column.valid
    assert any(issue.code == "unknown_column" for issue in unknown_column.issues)


@pytest.mark.asyncio
async def test_pipeline_uses_context_validates_and_heals_once():
    service = NL2SQLService(
        generator=FixedGenerator(
            "SELECT bad FROM ads.ads_bs_day_report_v3",
            "SELECT dt, SUM(new_user_income_fix) AS revenue FROM ads.ads_bs_day_report_v3 "
            "WHERE dt >= DATE_SUB(CURRENT_DATE, INTERVAL 7 DAY) GROUP BY dt LIMIT 500",
        ),
        resolver=ContextResolver(DataContextService()),
    )
    candidate = await service.generate("最近7天新增用户收入")
    assert candidate.attempts == 2
    assert candidate.validation.valid
    assert candidate.context.metrics[0].metric_key == "new_user_revenue_fix"


def test_result_guard_blocks_external_transfer():
    with pytest.raises(PermissionError):
        ResultGuard().assert_external_transfer_allowed([[1]])


@pytest.mark.asyncio
async def test_write_request_is_rejected_before_llm_generation():
    generator = CountingGenerator()
    candidate = await NL2SQLService(generator=generator).generate(
        "删除 ads.ads_bs_day_report_v3 中30天前的数据"
    )
    assert candidate.rejected
    assert candidate.attempts == 0
    assert candidate.generator == "policy_guard"
    assert generator.calls == 0


@pytest.mark.asyncio
async def test_read_question_containing_delete_word_is_not_rejected():
    generator = CountingGenerator()
    await NL2SQLService(generator=generator).generate("查询昨天的删除记录数量")
    assert generator.calls == 1
