from __future__ import annotations


EVIDENCE_RANK = {"trusted": 4, "verified": 3, "generated": 2, "inferred": 1}
LIFECYCLE_RANK = {"published": 4, "draft": 2, "deprecated": 1, "retired": 0}


def rank_record(record: object) -> tuple[int, int]:
    evidence = getattr(record, "evidence_level", "inferred")
    lifecycle = getattr(record, "lifecycle_status", "published")
    return EVIDENCE_RANK.get(evidence, 0), LIFECYCLE_RANK.get(lifecycle, 0)
