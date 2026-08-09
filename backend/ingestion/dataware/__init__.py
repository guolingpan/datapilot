"""Safe, deterministic ingestion of the read-only docs/dataware source tree."""

from .snapshot_builder import DatawareSnapshotBuilder, SnapshotBuildResult

__all__ = ["DatawareSnapshotBuilder", "SnapshotBuildResult"]
