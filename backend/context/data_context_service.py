from __future__ import annotations

from functools import lru_cache

from .context_builder import ContextBuilder
from .schemas import DataContext, DataContextRequest, ImpactAnalysis


class DataContextService:
    def __init__(self, builder: ContextBuilder | None = None) -> None:
        self.builder = builder or ContextBuilder()

    def get_context(self, question: str, *, purpose: str = "warehouse_qa", user_id: str | None = None) -> DataContext:
        return self.builder.build(DataContextRequest(question=question, purpose=purpose, user_id=user_id))

    def impact_analysis(self, subject: str) -> ImpactAnalysis:
        upstream = self.builder.lineage.get_upstream(subject)
        downstream = self.builder.lineage.get_downstream(subject)
        metrics = self.builder.metrics.for_table(subject)
        warnings = [] if upstream or downstream or metrics else ["⚠️ 未找到可验证的影响关系"]
        return ImpactAnalysis(
            subject=subject.lower(), upstream=upstream, downstream=downstream,
            impacted_metrics=metrics, warnings=warnings,
        )


@lru_cache(maxsize=1)
def get_data_context_service() -> DataContextService:
    return DataContextService()
