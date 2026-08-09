from backend.evaluation.evaluator import NL2SQLEvaluator


def test_nl2sql_benchmark_has_30_cases_and_meets_offline_gates():
    report = NL2SQLEvaluator().run()
    assert report["case_count"] == 30
    assert report["context_recall"] >= 0.90
    assert report["table_accuracy"] >= 0.90
    assert report["metric_accuracy"] >= 0.85
    assert report["static_sql_validation"] >= 0.90
    assert "Executable SQL" in report["note"]
