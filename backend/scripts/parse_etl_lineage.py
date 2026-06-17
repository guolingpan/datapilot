"""
ETL SQL 字段级血缘解析器
- 解析每个 SQL 文件：提取 CTE、来源表、用到的字段、过滤条件、JOIN 关系
- 输出 JSON 结构，供后续写入 ChromaDB 或展示用

用法：
  python parse_etl_lineage.py                      # 解析全部，输出到 output/
  python parse_etl_lineage.py --file xxx.sql       # 解析单个文件
  python parse_etl_lineage.py --enrich             # 解析 + 调用 LLM 补语义描述
"""

import json
import re
import os
import sys
import argparse
from pathlib import Path
from typing import Optional
import sqlglot
import sqlglot.expressions as exp

ETL_ROOT = Path("/Users/mac/Desktop/bigcode/realtimedatawarehouse/starrocks")
OUTPUT_DIR = Path("/Users/mac/Desktop/code/db_nl2sql/backend/data/metric_lineage")

# ─────────────────────────────────────────────
# 工具函数
# ─────────────────────────────────────────────

def strip_comments_and_old_versions(sql: str) -> str:
    """移除 /* ... */ 块注释（通常是旧版本），保留 -- 行注释内容（有业务含义）"""
    # 移除多行块注释
    sql = re.sub(r'/\*.*?\*/', '', sql, flags=re.DOTALL)
    # 移除 SET 语句（不影响逻辑）
    sql = re.sub(r'^\s*SET\s+\w[^;]*;', '', sql, flags=re.MULTILINE | re.IGNORECASE)
    sql = re.sub(r'^\s*set\s+\w[^;]*;', '', sql, flags=re.MULTILINE | re.IGNORECASE)
    # 移除 TRUNCATE 语句（数据清理，不含血缘信息）
    sql = re.sub(r'^\s*truncate\s+[^;]+;', '', sql, flags=re.MULTILINE | re.IGNORECASE)
    return sql.strip()


def extract_inline_comments(sql: str) -> dict[str, str]:
    """提取行内注释 -- xxx，按行号存储，供后续关联字段语义"""
    comments = {}
    for i, line in enumerate(sql.split('\n'), 1):
        m = re.search(r'--\s*(.+)$', line)
        if m:
            comments[i] = m.group(1).strip()
    return comments


def get_target_table(sql: str) -> str:
    """从 INSERT OVERWRITE / CREATE TABLE / CREATE VIEW 提取目标表名"""
    for pattern in [
        r'insert\s+(?:overwrite|into)\s+([\w.`]+)',
        r'create\s+(?:or\s+replace\s+)?(?:view|table)\s+([\w.`]+)',
    ]:
        m = re.search(pattern, sql, re.IGNORECASE)
        if m:
            return m.group(1).replace('`', '')
    return ''


def parse_sql_safe(sql: str) -> Optional[exp.Expression]:
    """尝试用 StarRocks/MySQL 方言解析，失败时返回 None"""
    for dialect in ('starrocks', 'mysql', None):
        try:
            stmts = sqlglot.parse(sql, dialect=dialect, error_level=sqlglot.ErrorLevel.IGNORE)
            for stmt in stmts:
                if stmt and isinstance(stmt, (exp.Insert, exp.Select, exp.Create, exp.With)):
                    return stmt
                # 裸 WITH 可能被解析为 Select 含 with_ 属性
                if stmt and isinstance(stmt, exp.Select) and stmt.args.get('with_'):
                    return stmt
        except Exception:
            continue
    return None


# ─────────────────────────────────────────────
# 核心提取逻辑
# ─────────────────────────────────────────────

def extract_table_ref(node) -> str:
    """从 Table 节点提取 schema.table 格式"""
    if isinstance(node, exp.Table):
        db = node.args.get('db')
        name = node.args.get('this')
        db_str = db.name if db else ''
        name_str = name.name if name else str(node)
        return f"{db_str}.{name_str}" if db_str else name_str
    return ''


def collect_source_tables(select_node) -> list[dict]:
    """
    遍历 SELECT 的 FROM/JOIN，提取：
      - 表名（含 schema）
      - 别名
      - JOIN 类型
      - JOIN ON 条件（字段级）
      - WHERE/过滤条件
    """
    sources = []

    # sqlglot 30.x 将 from 存为 'from_'，旧版是 'from'
    from_clause = select_node.args.get('from_') or select_node.args.get('from')
    if from_clause:
        tbl = from_clause.args.get('this')
        _add_source(tbl, sources, join_type='MAIN')

    # 收集 JOIN
    for join in select_node.args.get('joins') or []:
        tbl = join.args.get('this')
        join_type = join.args.get('kind', 'LEFT') or 'JOIN'
        on_expr = join.args.get('on')
        on_str = on_expr.sql() if on_expr else ''
        _add_source(tbl, sources, join_type=str(join_type), on_condition=on_str)

    # 收集 WHERE 条件（挂在 MAIN 来源上）
    where = select_node.args.get('where')
    if where and sources:
        sources[0]['filter_condition'] = where.sql()

    return sources


def _is_in_union(node) -> bool:
    """判断节点是否位于 UNION ALL 的某个分支内"""
    parent = node.parent
    while parent:
        if isinstance(parent, (exp.Union, exp.Intersect, exp.Except)):
            return True
        if isinstance(parent, exp.Select):
            break
        parent = parent.parent
    return False


def _add_source(tbl_node, sources: list, join_type: str = 'JOIN', on_condition: str = ''):
    """处理单个来源节点（可能是 Table、Subquery、CTE 引用）"""
    if tbl_node is None:
        return

    # sqlglot 30.x: alias 直接挂在 Table/Subquery 节点上，不用 Alias 包装
    alias = ''
    if isinstance(tbl_node, exp.Alias):
        alias_node = tbl_node.args.get('alias')
        alias = alias_node.name if alias_node else ''
        tbl_node = tbl_node.args.get('this')

    if isinstance(tbl_node, exp.Table):
        # alias 可能在 Table 节点自身
        if not alias and hasattr(tbl_node, 'alias'):
            alias = tbl_node.alias or ''
        table_name = extract_table_ref(tbl_node)
        sources.append({
            'table': table_name,
            'alias': alias,
            'join_type': join_type,
            'on_condition': on_condition,
            'filter_condition': '',
            'is_cte_ref': False,
            'subquery_sql': '',
        })
    elif isinstance(tbl_node, exp.Subquery):
        if not alias and hasattr(tbl_node, 'alias'):
            alias = tbl_node.alias or ''
        inner = tbl_node.args.get('this')
        inner_sql = inner.sql() if inner else ''
        sources.append({
            'table': f'(subquery:{alias})',
            'alias': alias,
            'join_type': join_type,
            'on_condition': on_condition,
            'filter_condition': '',
            'is_cte_ref': False,
            'subquery_sql': inner_sql[:500],
        })


def collect_fields_used(select_node, alias_map: dict) -> dict[str, list[str]]:
    """
    从 SELECT 列表中提取每个来源表实际用到的字段
    返回: { 'table_alias': ['field1', 'field2', ...] }
    """
    fields_by_alias: dict[str, list[str]] = {}

    # 遍历所有 Column 引用
    for col in select_node.find_all(exp.Column):
        tbl_ref = col.args.get('table')
        col_name = col.args.get('this')
        if tbl_ref and col_name:
            alias = tbl_ref.name
            field = col_name.name
            fields_by_alias.setdefault(alias, [])
            if field not in fields_by_alias[alias]:
                fields_by_alias[alias].append(field)

    return fields_by_alias


def _find_main_select(parsed) -> Optional[exp.Select]:
    """找到最外层的 SELECT（可能在 INSERT 里，且带 WITH）"""
    if isinstance(parsed, exp.Insert):
        inner = parsed.args.get('expression')
        if isinstance(inner, exp.Select):
            return inner
    if isinstance(parsed, exp.Select):
        return parsed
    # fallback: 找第一个有 from_ 的 SELECT
    for node in parsed.walk():
        if isinstance(node, exp.Select) and (
            node.args.get('from_') or node.args.get('from')
        ):
            return node
    return None


def extract_ctes(parsed) -> list[dict]:
    """提取所有 CTE（WITH 子句），返回每个 CTE 的名称 + 内部血缘"""
    ctes = []
    if not parsed:
        return ctes

    main_sel = _find_main_select(parsed)
    # sqlglot 30.x: with_ 在 Select 节点；旧版: with 在 Insert 或 Select 上
    with_clause = None
    if main_sel:
        with_clause = main_sel.args.get('with_') or main_sel.args.get('with')
    if not with_clause:
        # 兜底：走树
        for node in parsed.walk():
            if isinstance(node, exp.With):
                with_clause = node
                break

    if not with_clause:
        return ctes

    for cte_node in with_clause.args.get('expressions') or []:
        cte_name = cte_node.alias
        cte_body = cte_node.args.get('this')
        if not cte_body:
            continue

        cte_info = {
            'cte_name': cte_name,
            'sources': [],
            'fields_used': {},
            'raw_sql': cte_body.sql()[:800],
        }

        # 直接用 find_all 遍历 CTE 内全部 Table 节点（覆盖 UNION ALL / 子查询嵌套）
        seen_in_cte = set()
        for tbl_node in cte_body.find_all(exp.Table):
            tbl_name = extract_table_ref(tbl_node)
            if not tbl_name or tbl_name in seen_in_cte:
                continue
            seen_in_cte.add(tbl_name)

            # 找该 Table 最近的 Select 祖先，提取 WHERE 过滤
            parent_select = tbl_node.parent
            while parent_select and not isinstance(parent_select, exp.Select):
                parent_select = parent_select.parent

            filter_cond = ''
            fields_used = []
            if parent_select and isinstance(parent_select, exp.Select):
                where = parent_select.args.get('where')
                if where:
                    filter_cond = where.sql()
                # 字段：该 SELECT 所有 Column 引用
                tbl_alias = tbl_node.alias or tbl_name.split('.')[-1]
                for col in parent_select.find_all(exp.Column):
                    tbl_ref = col.args.get('table')
                    col_name = col.args.get('this')
                    if col_name:
                        ref = tbl_ref.name if tbl_ref else ''
                        if ref in (tbl_alias, tbl_name.split('.')[-1], '') :
                            fname = col_name.name
                            if fname not in fields_used:
                                fields_used.append(fname)

            cte_info['sources'].append({
                'table': tbl_name,
                'alias': tbl_node.alias or '',
                'join_type': 'UNION_PART' if _is_in_union(tbl_node) else 'MAIN',
                'filter_condition': filter_cond,
                'on_condition': '',
                'fields_used': fields_used,
            })

        ctes.append(cte_info)

    return ctes


def extract_final_select(parsed) -> dict:
    """提取最终 SELECT 的来源、字段使用、分组维度"""
    result = {
        'sources': [],
        'fields_used': {},
        'group_by': [],
        'output_metrics': [],
    }

    select = _find_main_select(parsed)
    if not isinstance(select, exp.Select):
        return result

    result['sources'] = collect_source_tables(select)
    result['fields_used'] = collect_fields_used(select, {})

    # GROUP BY
    group = select.args.get('group')
    if group:
        result['group_by'] = [expr.sql() for expr in group.args.get('expressions', [])]

    # 输出字段（指标定义）
    for sel_expr in select.args.get('expressions') or []:
        alias = sel_expr.alias if hasattr(sel_expr, 'alias') else ''
        raw = sel_expr.sql()
        is_metric = any(agg in raw.lower() for agg in
                        ['count(', 'sum(', 'avg(', 'max(', 'min(', 'bitmap_agg', 'bitmap_union', 'hll_'])
        result['output_metrics'].append({
            'name': alias or raw[:60],
            'expression': raw[:200],
            'is_aggregate': is_metric,
        })

    return result


# ─────────────────────────────────────────────
# 主解析入口
# ─────────────────────────────────────────────

def parse_sql_file(sql_path: Path) -> dict:
    """解析单个 SQL 文件，返回完整血缘结构"""
    raw_sql = sql_path.read_text(encoding='utf-8', errors='ignore')
    clean_sql = strip_comments_and_old_versions(raw_sql)
    inline_comments = extract_inline_comments(raw_sql)

    target_table = get_target_table(clean_sql)
    layer = sql_path.parent.name  # ads / dwm / dwd / dim

    result = {
        'file': str(sql_path.relative_to(ETL_ROOT)),
        'target_table': target_table,
        'layer': layer,
        'ctes': [],
        'final_select': {},
        'all_source_tables': [],  # 扁平化所有来源表，去重
        'parse_error': None,
        'inline_comments': inline_comments,
    }

    parsed = parse_sql_safe(clean_sql)
    if parsed is None:
        result['parse_error'] = 'SQL parse failed'
        # fallback: 用正则提取表名
        result['all_source_tables'] = _regex_extract_tables(clean_sql)
        return result

    try:
        result['ctes'] = extract_ctes(parsed)
        result['final_select'] = extract_final_select(parsed)
    except Exception as e:
        result['parse_error'] = str(e)

    # 汇总所有来源表
    seen = set()
    for cte in result['ctes']:
        for src in cte['sources']:
            t = src['table']
            if t and t not in seen and not t.startswith('(subquery'):
                seen.add(t)
                result['all_source_tables'].append(t)
    for src in result['final_select'].get('sources', []):
        t = src['table']
        if t and t not in seen and not t.startswith('(subquery'):
            seen.add(t)
            result['all_source_tables'].append(t)

    return result


def _regex_fallback_tables(sql: str) -> list[str]:
    """正则兜底：提取 FROM/JOIN 后的表名"""
    return _regex_extract_tables(sql)


def _regex_extract_tables(sql: str) -> list[str]:
    tables = set()
    for m in re.finditer(
        r'(?:from|join)\s+([\w]+\.[\w]+)',
        sql, re.IGNORECASE
    ):
        tables.add(m.group(1).lower())
    return sorted(tables)


# ─────────────────────────────────────────────
# 人类可读报告生成
# ─────────────────────────────────────────────

def render_lineage_report(meta: dict) -> str:
    """生成单个指标的人类可读血缘报告"""
    lines = []
    lines.append(f"# {meta['target_table']}")
    lines.append(f"文件：{meta['file']}")
    lines.append(f"层级：{meta['layer']}")
    lines.append("")

    if meta.get('parse_error'):
        lines.append(f"⚠️  解析警告：{meta['parse_error']}")
        lines.append(f"来源表（正则提取）：{', '.join(meta['all_source_tables'])}")
        return '\n'.join(lines)

    # CTEs
    if meta['ctes']:
        lines.append("## CTE 血缘")
        for cte in meta['ctes']:
            lines.append(f"\n### CTE: {cte['cte_name']}")
            for src in cte['sources']:
                _render_source(lines, src, cte['fields_used'])

    # 最终 SELECT
    fs = meta.get('final_select', {})
    if fs:
        lines.append("\n## 最终 SELECT 血缘")
        for src in fs.get('sources', []):
            _render_source(lines, src, fs.get('fields_used', {}))

        if fs.get('group_by'):
            lines.append(f"\n**分组维度**：{' / '.join(fs['group_by'])}")

        agg_metrics = [m for m in fs.get('output_metrics', []) if m['is_aggregate']]
        if agg_metrics:
            lines.append("\n**输出指标（聚合）**：")
            for m in agg_metrics:
                lines.append(f"  - `{m['name']}` = `{m['expression']}`")

    lines.append(f"\n**全部来源表**：{' | '.join(meta['all_source_tables'])}")
    return '\n'.join(lines)


def _render_source(lines: list, src: dict, fields_used: dict):
    tbl = src['table']
    alias = src['alias']
    jtype = src['join_type']
    on_cond = src.get('on_condition', '')
    filter_cond = src.get('filter_condition', '')
    subq = src.get('subquery_sql', '')

    # 字段优先从 src 自带（CTE 来源），其次从外部 fields_used 字典（按别名查）
    used_fields = src.get('fields_used', [])
    if not used_fields:
        # 按别名查（a/b/c），再按表名短名查
        used_fields = (
            fields_used.get(alias, []) or
            fields_used.get(tbl.split('.')[-1], []) or
            fields_used.get(tbl, [])
        )

    if tbl.startswith('(subquery'):
        lines.append(f"\n  [{jtype}] 内联子查询 `{alias}`")
        if subq:
            # 从子查询 sql 提取来源表和过滤
            inner_tables = re.findall(r'FROM\s+([\w.]+)', subq, re.IGNORECASE)
            inner_where = re.search(r'WHERE\s+(.+?)(?:GROUP|ORDER|LIMIT|$)', subq, re.IGNORECASE | re.DOTALL)
            if inner_tables:
                lines.append(f"    来源表：{', '.join(inner_tables)}")
            if inner_where:
                lines.append(f"    过滤条件：{inner_where.group(1).strip()[:200]}")
    else:
        lines.append(f"\n  [{jtype}] `{tbl}`" + (f"  别名 `{alias}`" if alias else ""))
        if used_fields:
            lines.append(f"    用到字段：{', '.join(used_fields)}")
        if filter_cond:
            lines.append(f"    过滤条件：{filter_cond}")
        if on_cond:
            lines.append(f"    JOIN ON：{on_cond}")


# ─────────────────────────────────────────────
# LLM 语义增强（可选）
# ─────────────────────────────────────────────

def enrich_with_llm(meta: dict, report: str) -> str:
    """
    调用 Claude/OpenAI API 为每个来源表的字段和过滤条件添加业务语义注释。
    需要设置环境变量 OPENAI_API_KEY 或 ANTHROPIC_API_KEY
    """
    try:
        from openai import OpenAI
        import os
        client = OpenAI(
            api_key=os.environ.get('DASHSCOPE_API_KEY', ''),
            base_url=os.environ.get('OPENAI_BASE_URL', 'https://api.openai.com/v1')
        )
        prompt = f"""你是数据仓库专家。以下是一个 ETL SQL 的结构化血缘报告，
请为每个来源表的"过滤条件"和"JOIN ON 条件"添加一句业务含义说明（中文，15字以内）。
直接在原文对应行后追加"→ [含义]"，其他内容不变。

{report}"""

        resp = client.chat.completions.create(
            model=os.environ.get('VANNA_MODEL', 'qwen-plus'),
            messages=[{'role': 'user', 'content': prompt}],
            temperature=0,
            max_tokens=2000,
        )
        return resp.choices[0].message.content
    except Exception as e:
        return report + f"\n\n[LLM 增强失败: {e}]"


# ─────────────────────────────────────────────
# CLI 入口
# ─────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(description='ETL SQL 字段级血缘解析器')
    parser.add_argument('--file', help='指定单个 SQL 文件路径')
    parser.add_argument('--layer', help='只解析某层 (ads/dwm/dwd/dim/dws)')
    parser.add_argument('--enrich', action='store_true', help='调用 LLM 补语义')
    parser.add_argument('--output', default=str(OUTPUT_DIR), help='输出目录')
    args = parser.parse_args()

    out_dir = Path(args.output)
    out_dir.mkdir(parents=True, exist_ok=True)

    if args.file:
        files = [Path(args.file)]
    elif args.layer:
        files = sorted((ETL_ROOT / args.layer).glob('*.sql'))
    else:
        files = sorted(ETL_ROOT.rglob('*.sql'))

    print(f"共发现 {len(files)} 个 SQL 文件")
    all_results = []

    for i, f in enumerate(files, 1):
        print(f"[{i}/{len(files)}] 解析 {f.name} ...", end=' ', flush=True)
        try:
            meta = parse_sql_file(f)
            report = render_lineage_report(meta)

            if args.enrich:
                report = enrich_with_llm(meta, report)

            # 保存 JSON（机器用）
            json_path = out_dir / f.with_suffix('.json').name
            json_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2))

            # 保存 MD 报告（人类用）
            md_path = out_dir / f.with_suffix('.md').name
            md_path.write_text(report, encoding='utf-8')

            all_results.append({
                'file': meta['file'],
                'target_table': meta['target_table'],
                'layer': meta['layer'],
                'source_tables': meta['all_source_tables'],
                'parse_error': meta['parse_error'],
            })
            print("✓" if not meta['parse_error'] else f"⚠ {meta['parse_error'][:50]}")
        except Exception as e:
            print(f"✗ {e}")
            all_results.append({'file': str(f), 'error': str(e)})

    # 输出汇总索引
    index_path = out_dir / '_index.json'
    index_path.write_text(json.dumps(all_results, ensure_ascii=False, indent=2))

    # 打印指标分类汇总
    print(f"\n{'='*60}")
    print(f"解析完成，输出目录：{out_dir}")
    print(f"成功：{sum(1 for r in all_results if not r.get('parse_error') and not r.get('error'))}")
    print(f"警告：{sum(1 for r in all_results if r.get('parse_error'))}")
    print(f"失败：{sum(1 for r in all_results if r.get('error'))}")


if __name__ == '__main__':
    main()
