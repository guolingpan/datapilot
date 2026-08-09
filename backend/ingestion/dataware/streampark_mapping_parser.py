"""Parse the manually maintained StreamPark mapping table as unverified runtime evidence."""
from __future__ import annotations


def parse_streampark_mapping(text: str) -> list[dict[str, str | bool]]:
    rows: list[dict[str, str | bool]] = []
    for line in text.splitlines():
        if not line.strip().startswith("|"):
            continue
        cells = [cell.strip().strip("`") for cell in line.strip().strip("|").split("|")]
        if len(cells) < 2 or all(set(cell) <= {"-", ":"} for cell in cells):
            continue
        if any(token in cells[0].lower() for token in ("任务", "job", "序号")):
            continue
        if not any(cells):
            continue
        rows.append({
            "streampark_job": cells[0],
            "implementation": cells[1] if len(cells) > 1 else "",
            "mapping_source": "manual_mapping",
            "runtime_verified": False,
        })
    return rows
