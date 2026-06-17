"""
获取 StarRocks 所有库的表结构并生成文档

用途：
1. 生成表清单文档（SCHEMA_SUMMARY.md）
2. 为血缘分析提供基础数据
3. 识别数仓分层（ODS/DWD/DWM/DWS/ADS/DIM）
"""
import asyncio
import sys
from pathlib import Path

# 添加项目根目录到 Python 路径
sys.path.insert(0, str(Path(__file__).parent.parent.parent))

from backend.db.starrocks import get_starrocks
from backend.config import get_settings


async def main():
    print("=" * 80)
    print("Step 1: 配置多库连接 - 获取所有库的表结构")
    print("=" * 80)

    sr = get_starrocks()
    settings = get_settings()

    # 1. 获取所有数据库
    print("\n[1/4] 正在获取数据库列表...")
    try:
        all_databases = await sr.get_databases()
        print(f"✓ 找到 {len(all_databases)} 个数据库")

        # 过滤掉系统库
        system_dbs = {'information_schema', 'mysql', 'sys', '__internal_schema'}
        user_databases = [db for db in all_databases if db not in system_dbs]
        print(f"✓ 用户数据库: {', '.join(user_databases)}")

    except Exception as e:
        print(f"✗ 获取数据库列表失败: {e}")
        return

    # 2. 获取所有表的 DDL
    print(f"\n[2/4] 正在获取所有表的 DDL（共 {len(user_databases)} 个库）...")
    try:
        all_ddls = await sr.get_all_ddls(databases=user_databases)
        print(f"✓ 成功获取 {len(all_ddls)} 个表的 DDL")
    except Exception as e:
        print(f"✗ 获取 DDL 失败: {e}")
        return

    # 3. 按库分组统计
    print("\n[3/4] 统计各库表数量...")
    db_stats = {}
    for full_table_name in all_ddls.keys():
        db_name = full_table_name.split('.')[0]
        db_stats[db_name] = db_stats.get(db_name, 0) + 1

    for db, count in sorted(db_stats.items()):
        print(f"  - {db}: {count} 张表")

    # 4. 识别数仓分层
    print("\n[4/4] 识别数仓分层...")
    layer_mapping = {}
    layer_stats = {
        'ODS': 0, 'DWD': 0, 'DWM': 0, 'DWS': 0, 'ADS': 0, 'DIM': 0, 'OTHER': 0
    }

    for full_table_name in all_ddls.keys():
        db_name, table_name = full_table_name.split('.', 1)

        # 根据库名或表名前缀推断分层
        layer = 'OTHER'
        db_lower = db_name.lower()
        table_lower = table_name.lower()

        if 'ods' in db_lower or table_lower.startswith('ods_'):
            layer = 'ODS'
        elif 'dwd' in db_lower or table_lower.startswith('dwd_'):
            layer = 'DWD'
        elif 'dwm' in db_lower or table_lower.startswith('dwm_'):
            layer = 'DWM'
        elif 'dws' in db_lower or table_lower.startswith('dws_'):
            layer = 'DWS'
        elif 'ads' in db_lower or table_lower.startswith('ads_'):
            layer = 'ADS'
        elif 'dim' in db_lower or table_lower.startswith('dim_'):
            layer = 'DIM'

        layer_mapping[full_table_name] = layer
        layer_stats[layer] += 1

    print("\n数仓分层统计:")
    for layer, count in layer_stats.items():
        if count > 0:
            print(f"  - {layer}: {count} 张表")

    # 5. 生成文档
    print("\n[5/5] 生成文档...")
    docs_dir = Path(__file__).parent.parent.parent / "docs"
    docs_dir.mkdir(exist_ok=True)

    output_file = docs_dir / "SCHEMA_SUMMARY.md"

    with open(output_file, 'w', encoding='utf-8') as f:
        f.write("# StarRocks 数仓表结构总览\n\n")
        f.write(f"**生成时间**: {asyncio.get_event_loop().time()}\n")
        f.write(f"**总表数**: {len(all_ddls)}\n")
        f.write(f"**数据库数**: {len(user_databases)}\n\n")

        f.write("---\n\n")
        f.write("## 一、数据库统计\n\n")
        f.write("| 数据库 | 表数量 |\n")
        f.write("|--------|--------|\n")
        for db, count in sorted(db_stats.items()):
            f.write(f"| {db} | {count} |\n")

        f.write("\n---\n\n")
        f.write("## 二、数仓分层统计\n\n")
        f.write("| 分层 | 表数量 | 说明 |\n")
        f.write("|------|--------|------|\n")
        f.write(f"| ODS | {layer_stats['ODS']} | 操作数据层（原始数据） |\n")
        f.write(f"| DWD | {layer_stats['DWD']} | 明细数据层（清洗后） |\n")
        f.write(f"| DWM | {layer_stats['DWM']} | 中间汇总层 |\n")
        f.write(f"| DWS | {layer_stats['DWS']} | 汇总数据层 |\n")
        f.write(f"| ADS | {layer_stats['ADS']} | 应用数据层 |\n")
        f.write(f"| DIM | {layer_stats['DIM']} | 维度表 |\n")
        f.write(f"| OTHER | {layer_stats['OTHER']} | 其他 |\n")

        f.write("\n---\n\n")
        f.write("## 三、表清单（按库分组）\n\n")

        for db in sorted(user_databases):
            f.write(f"### {db}\n\n")
            tables_in_db = [t for t in all_ddls.keys() if t.startswith(f"{db}.")]

            if not tables_in_db:
                f.write("*（无表）*\n\n")
                continue

            f.write("| 表名 | 数仓分层 |\n")
            f.write("|------|----------|\n")
            for full_name in sorted(tables_in_db):
                table_name = full_name.split('.', 1)[1]
                layer = layer_mapping.get(full_name, 'OTHER')
                f.write(f"| {table_name} | {layer} |\n")
            f.write("\n")

        f.write("\n---\n\n")
        f.write("## 四、分层映射配置\n\n")
        f.write("以下 JSON 配置可用于血缘图着色：\n\n")
        f.write("```json\n")
        f.write("{\n")
        for i, (table, layer) in enumerate(sorted(layer_mapping.items())):
            comma = "," if i < len(layer_mapping) - 1 else ""
            f.write(f'  "{table}": "{layer}"{comma}\n')
        f.write("}\n")
        f.write("```\n")

    print(f"✓ 文档已生成: {output_file}")

    # 6. 保存分层映射到 JSON
    import json
    mapping_file = Path(__file__).parent.parent / "data" / "table_layer_mapping.json"
    mapping_file.parent.mkdir(exist_ok=True)

    with open(mapping_file, 'w', encoding='utf-8') as f:
        json.dump(layer_mapping, f, ensure_ascii=False, indent=2)

    print(f"✓ 分层映射已保存: {mapping_file}")

    print("\n" + "=" * 80)
    print("✓ Step 1 完成！")
    print("=" * 80)
    print(f"\n总结:")
    print(f"  - 数据库数: {len(user_databases)}")
    print(f"  - 总表数: {len(all_ddls)}")
    print(f"  - 文档位置: {output_file}")
    print(f"  - 映射文件: {mapping_file}")
    print(f"\n请确认结果无误后，输入 'yes' 继续下一步")


if __name__ == "__main__":
    asyncio.run(main())
