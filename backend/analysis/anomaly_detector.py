from __future__ import annotations

import statistics


class AnomalyDetector:
    def zscore(self, values: list[float], threshold: float = 2.5) -> list[int]:
        if len(values) < 3:
            return []
        mean = statistics.mean(values)
        deviation = statistics.pstdev(values)
        if deviation == 0:
            return []
        return [index for index, value in enumerate(values) if abs((value - mean) / deviation) >= threshold]
