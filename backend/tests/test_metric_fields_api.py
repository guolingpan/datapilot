import pytest

from backend.api.lineage import _parse_columns, get_table_metric_fields


@pytest.mark.asyncio
async def test_metric_fields_are_fields_not_metric_tables():
    result = await get_table_metric_fields("ads.ads_bs_day_report_v3")

    assert result["table"] == "ads.ads_bs_day_report_v3"
    assert {d["name"] for d in result["dimensions"]} >= {
        "dt", "country_code", "campaign_id", "platform"
    }
    by_name = {metric["name"]: metric for metric in result["metrics"]}
    assert by_name["new_user_count"]["aggregation"] == "MAX"
    assert "新增" in by_name["new_user_count"]["definition"]
    assert by_name["new_user_income"]["source_fields"]
    assert all("table" not in metric for metric in result["metrics"])


def test_corrupt_ddl_comment_is_not_returned_as_mojibake():
    columns = _parse_columns('CREATE TABLE t (\n `dt` date COMMENT "����"\n)')

    assert "�" not in columns[0]["comment"]
    assert "编码异常" in columns[0]["comment"]
