from backend.nl2sql.result_summarizer import LocalResultSummarizer


def test_local_summary_reports_shape_without_values():
    summary = LocalResultSummarizer().summarize(["country", "revenue"], [["US", 123.45]])
    assert "1" in summary
    assert "2" in summary
    assert "123.45" not in summary
    assert "未发送给外部 LLM" in summary
