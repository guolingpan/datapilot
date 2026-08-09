from __future__ import annotations

from .glossary_repository import GlossaryRepository
from .lineage_repository import LineageRepository
from .metadata_repository import MetadataRepository
from .metric_repository import MetricRepository
from .schemas import DataContext, DataContextRequest
from .sql_example_repository import SQLExampleRepository


class ContextBuilder:
    def __init__(self) -> None:
        self.metadata = MetadataRepository()
        self.metrics = MetricRepository()
        self.glossary = GlossaryRepository()
        self.lineage = LineageRepository()
        self.sql_examples = SQLExampleRepository()

    def build(self, request: DataContextRequest) -> DataContext:
        glossary = self.glossary.search(request.question)
        metrics = self.metrics.search(request.question, request.max_metrics)
        enriched_question = " ".join([
            request.question,
            *(item.key for item in glossary),
            *(item.source_table for item in metrics),
        ])
        tables = self.metadata.search(enriched_question, request.max_tables)
        known = {table.table_name for table in tables}
        for metric in metrics:
            if metric.source_table not in known and len(tables) < request.max_tables:
                table = self.metadata.get(metric.source_table)
                if table:
                    tables.append(table)
                    known.add(table.table_name)
        lineage = []
        for table in tables:
            lineage.extend(self.lineage.get_upstream(table.table_name, request.max_lineage_edges))
            if len(lineage) >= request.max_lineage_edges:
                break
        warnings = []
        if not tables:
            warnings.append("⚠️ 未找到有 DDL 证据的候选表")
        if any(metric.lifecycle_status != "published" for metric in metrics):
            warnings.append("⚠️ 候选指标尚未发布")
        business_rules = sorted({rule for term in glossary for rule in term.rules})
        return DataContext(
            question=request.question,
            purpose=request.purpose,
            tables=tables,
            metrics=metrics,
            glossary=glossary,
            business_rules=business_rules,
            lineage=lineage[:request.max_lineage_edges],
            sql_examples=self.sql_examples.search(request.question),
            warnings=warnings,
        )
