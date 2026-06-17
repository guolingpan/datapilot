import asyncio
import json
from pathlib import Path
from backend.db.starrocks import get_starrocks

async def main():
    sr = get_starrocks()
    dbs = await sr.get_databases()
    system = {"information_schema", "mysql", "sys", "__internal_schema"}
    dbs = [d for d in dbs if d not in system]

    all_ddls = {}
    print(f"databases={dbs}")

    for i, db in enumerate(dbs, 1):
        tables = await sr.get_tables(db)
        print(f"[{i}/{len(dbs)}] {db}: {len(tables)} tables")
        for j, t in enumerate(tables, 1):
            full = f"{db}.{t}"
            ddl = await sr.get_create_table_ddl(full)
            if ddl:
                all_ddls[full] = ddl
            if j % 20 == 0 or j == len(tables):
                print(f"  - {db}: {j}/{len(tables)}")

    out = Path("/Users/mac/Desktop/code/db_nl2sql/backend/data/all_ddls.json")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(all_ddls, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"saved: {out}")
    print(f"tables: {len(all_ddls)}")

asyncio.run(main())
