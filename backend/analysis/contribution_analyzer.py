from __future__ import annotations


class ContributionAnalyzer:
    def calculate(self, current: dict[str, float], baseline: dict[str, float]) -> list[dict]:
        keys = set(current) | set(baseline)
        changes = {key: float(current.get(key, 0)) - float(baseline.get(key, 0)) for key in keys}
        total_change = sum(changes.values())
        rows = [{
            "dimension_value": key,
            "current": float(current.get(key, 0)),
            "baseline": float(baseline.get(key, 0)),
            "change": change,
            "contribution": change / total_change if total_change else 0.0,
        } for key, change in changes.items()]
        return sorted(rows, key=lambda row: abs(row["change"]), reverse=True)
