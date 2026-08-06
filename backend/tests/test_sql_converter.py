from backend.services.sql_converter import convert_sql_text


def test_clickhouse_common_functions_are_rewritten_for_starrocks():
    sql = """
        SELECT toDate(dt), uniqExact(new_user_count), uniq(new_user_count),
               sumIf(all_income, platform = 1), toString(campaign_id),
               JSONExtractString(campaign_name, 'name')
        FROM ads.ads_bs_day_report_v3
    """

    result, warnings, report = convert_sql_text(sql, "clickhouse", "starrocks")

    upper = result.upper()
    assert "DATE(DT)" in upper
    assert "COUNT(DISTINCT NEW_USER_COUNT)" in upper
    assert "APPROX_COUNT_DISTINCT(NEW_USER_COUNT)" in upper
    assert "SUM(CASE WHEN PLATFORM = 1 THEN ALL_INCOME ELSE 0 END)" in upper
    assert "CAST(CAMPAIGN_ID AS VARCHAR)" in upper
    assert "GET_JSON_STRING(CAMPAIGN_NAME, '$.NAME')" in upper
    assert not report.residual_syntax
    assert report.source_parse == "passed"
    assert report.target_parse == "passed"
    assert report.metadata_check == "passed"
    assert not warnings


def test_array_join_requires_manual_review():
    result, _, report = convert_sql_text(
        "SELECT arrayJoin(tags) FROM ads.ads_bs_day_report_v3",
        "clickhouse",
        "starrocks",
    )

    assert "EXPLODE" in result
    assert report.manual_review
    assert not report.runnable


def test_invalid_source_sql_stops_conversion():
    result, _, report = convert_sql_text(
        "SELECT ( FROM broken", "clickhouse", "starrocks"
    )

    assert result == ""
    assert report.source_parse == "failed"
    assert report.manual_review


def test_unknown_target_table_fails_metadata_check():
    _, warnings, report = convert_sql_text(
        "SELECT id FROM no_such_db.no_such_table", "hive", "starrocks"
    )

    assert report.metadata_check == "failed"
    assert report.missing_tables == ["no_such_db.no_such_table"]
    assert any("未找到表" in warning for warning in warnings)


def test_unknown_column_fails_metadata_check_for_single_table():
    _, warnings, report = convert_sql_text(
        "SELECT definitely_missing_column FROM ads.ads_bs_day_report_v3",
        "hive",
        "starrocks",
    )

    assert report.metadata_check == "failed"
    assert report.missing_columns == [
        "ads.ads_bs_day_report_v3.definitely_missing_column"
    ]
    assert any("未找到字段" in warning for warning in warnings)


def test_cte_alias_is_not_reported_as_missing_table():
    _, _, report = convert_sql_text(
        "WITH base AS (SELECT dt FROM ads.ads_bs_day_report_v3) SELECT dt FROM base",
        "hive",
        "starrocks",
    )

    assert "base" not in report.missing_tables
