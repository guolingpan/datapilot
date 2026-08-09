from backend.evaluation.filter_evaluator import FilterEvaluator


def test_string_equality_filter_is_extracted_from_where_ast():
    result = FilterEvaluator().evaluate(
        "SELECT * FROM ads.t WHERE country_code = 'US'",
        {"country_code": "us"},
    )
    assert result.passed
    assert len(result.matched_filters) == 1


def test_numeric_business_enum_matches_business_label():
    result = FilterEvaluator().evaluate(
        "SELECT * FROM ads.t WHERE platform = 1",
        {"platform": "Android"},
    )
    assert result.passed
    assert result.matched_filters[0]["actual"]["values"] == (1,)


def test_date_between_filter_is_compared_as_normalized_values():
    result = FilterEvaluator().evaluate(
        "SELECT * FROM ads.t WHERE dt BETWEEN '2026-08-01' AND '2026-08-07'",
        {"dt": {"between": ["2026-08-01", "2026-08-07"]}},
    )
    assert result.passed


def test_range_operators_are_extracted_independently():
    result = FilterEvaluator().evaluate(
        "SELECT * FROM ads.t WHERE dt >= '2026-08-01' AND dt <= '2026-08-07'",
        {"dt": {">=": "2026-08-01", "<=": "2026-08-07"}},
    )
    assert result.passed
    assert len(result.matched_filters) == 2


def test_in_filter_uses_normalized_set_comparison():
    result = FilterEvaluator().evaluate(
        "SELECT * FROM ads.t WHERE country_code IN ('ca', 'US')",
        {"country_code": {"in": ["US", "CA"]}},
    )
    assert result.passed


def test_missing_filter_is_reported_and_select_text_does_not_count():
    result = FilterEvaluator().evaluate(
        "SELECT 'country_code = US' AS description FROM ads.t WHERE platform = 1",
        {"country_code": "US", "platform": "Android"},
    )
    assert not result.passed
    assert result.missing_filters[0]["field"] == "country_code"
    assert len(result.matched_filters) == 1


def test_wrong_filter_value_is_reported():
    result = FilterEvaluator().evaluate(
        "SELECT * FROM ads.t WHERE platform = 2",
        {"platform": "Android"},
    )
    assert not result.passed
    assert not result.missing_filters
    assert result.wrong_filters[0]["expected"]["values"] == (1,)
    assert result.wrong_filters[0]["actual"][0]["values"] == (2,)
