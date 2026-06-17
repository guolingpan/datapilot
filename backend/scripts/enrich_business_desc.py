"""
指标业务描述富化脚本
读取 metric_lineage/ 下的 JSON+MD，调用 LLM 生成业务描述，写回原文件。

每个指标生成：
  - summary:         一句话业务定义（面向业务人员）
  - use_case:        谁用、用来做什么决策
  - metric_meanings: 每个输出指标的业务含义
  - filter_meanings: 每个过滤条件的业务含义
  - source_roles:    每个来源表在这个指标里的作用

用法：
  python enrich_business_desc.py                     # 全量（跳过已有描述）
  python enrich_business_desc.py --force             # 全量强制重写
  python enrich_business_desc.py --file ads_bi_user_dau_composition_1d.json
  python enrich_business_desc.py --layer ads         # 只处理 ads 层
"""
from __future__ import annotations
import json, argparse, sys, os, time, re
from pathlib import Path

ROOT = Path(__file__).parent.parent.parent
sys.path.insert(0, str(ROOT))
os.chdir(ROOT)

from dotenv import load_dotenv
load_dotenv(ROOT / "backend/.env")

from openai import OpenAI

LINEAGE_DIR = ROOT / "backend/data/metric_lineage"

# ── LLM 客户端 ────────────────────────────────────────────────────────────────

def get_client():
    return OpenAI(
        api_key=os.environ["LLM_API_KEY"],
        base_url=os.environ.get("LLM_BASE_URL", "https://dashscope.aliyuncs.com/compatible-mode/v1"),
    )

MODEL = os.environ.get("LLM_MODEL", "qwen-plus")

# ── Prompt 设计 ───────────────────────────────────────────────────────────────

SYSTEM_PROMPT = """你是一位数据仓库业务分析师，擅长将技术 SQL 翻译为业务人员能看懂的描述。
输出严格的 JSON，不要 markdown 代码块，不要多余解释。"""

def build_prompt(meta: dict, md_text: str) -> str:
    target = meta.get("target_table", "")
    layer  = meta.get("layer", "")

    # 提取关键信息放进 prompt（控制长度）
    metrics = [
        f"{m['name']}: {m['expression'][:120]}"
        for m in meta.get("final_select", {}).get("output_metrics", [])
        if m.get("is_aggregate")
    ][:10]

    cte_info = []
    for cte in meta.get("ctes", [])[:6]:
        srcs = [
            f"  - {s['table']} 过滤={s['filter_condition'][:80] if s['filter_condition'] else '无'}"
            for s in cte["sources"] if not s["table"].startswith("(")
        ]
        cte_info.append(f"CTE {cte['cte_name']}:\n" + "\n".join(srcs))

    final_srcs = []
    for s in meta.get("final_select", {}).get("sources", [])[:6]:
        if not s["table"].startswith("("):
            final_srcs.append(
                f"  - {s['table']} 过滤={s['filter_condition'][:80] if s['filter_condition'] else '无'}"
            )

    prompt = f"""分析以下数仓指标表，生成业务描述。

目标表：{target}
数据层：{layer}（ads=应用层报表，dwm=汇总中间层，dwd=明细层）

输出指标（聚合字段）：
{chr(10).join(metrics) if metrics else "见 MD 报告"}

CTE 中间逻辑：
{chr(10).join(cte_info) if cte_info else "无 CTE"}

最终 SELECT 来源：
{chr(10).join(final_srcs) if final_srcs else "见 MD 报告"}

MD 血缘报告（摘要）：
{md_text[:1500]}

请输出如下 JSON（字段含义见说明，所有值用中文）：
{{
  "summary": "一句话：这张表统计什么，面向什么业务场景（30字以内）",
  "use_case": "谁在用这个表，用来做什么业务决策（50字以内）",
  "metric_meanings": {{
    "指标字段名": "该指标的业务含义，包括计算口径说明（30字以内）"
  }},
  "filter_meanings": [
    {{
      "table": "来源表名",
      "condition": "过滤条件原文",
      "meaning": "这个过滤条件的业务含义（20字以内）"
    }}
  ],
  "source_roles": {{
    "来源表名": "该表在此指标计算中的作用（20字以内）"
  }}
}}

注意：
- metric_meanings 只列出 is_aggregate=true 的指标
- filter_meanings 只列出有实际业务意义的过滤条件（排除纯分区过滤 dt=xxx）
- 如果表名含义不明确，根据字段和过滤条件推断业务含义
"""
    return prompt


# ── 调用 LLM ──────────────────────────────────────────────────────────────────

def call_llm(client: OpenAI, prompt: str) -> dict:
    resp = client.chat.completions.create(
        model=MODEL,
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user",   "content": prompt},
        ],
        temperature=0.2,
        max_tokens=8192,   # thinking 模型需要更多预算（含推理 token）
    )
    choice = resp.choices[0]
    if choice.finish_reason == "length":
        raise ValueError(f"LLM 输出被截断 (finish_reason=length)，请增大 max_tokens")

    raw = choice.message.content or ""
    # 清理 markdown 代码块
    raw = re.sub(r"```json\s*", "", raw)
    raw = re.sub(r"```\s*", "", raw)
    raw = raw.strip()

    # 找到第一个 { 开始解析（防止前缀文字）
    start = raw.find("{")
    if start > 0:
        raw = raw[start:]

    return json.loads(raw)


# ── 写回 JSON + MD ────────────────────────────────────────────────────────────

def write_back(json_path: Path, md_path: Path, meta: dict, biz: dict):
    """将业务描述写入 JSON（business_enrichment 字段）并在 MD 头部插入"""
    # 更新 JSON
    meta["business_enrichment"] = biz
    json_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2))

    # 生成 MD 业务描述段落
    biz_section = _build_biz_section(biz)

    # 插入到 MD 文件头部（在 # 标题后面）
    old_md = md_path.read_text(encoding="utf-8")
    # 找到第一行标题后插入
    lines = old_md.split("\n")
    insert_at = 1
    for i, line in enumerate(lines):
        if line.startswith("#"):
            insert_at = i + 1
            break
    lines.insert(insert_at, "\n" + biz_section)
    md_path.write_text("\n".join(lines), encoding="utf-8")


def _build_biz_section(biz: dict) -> str:
    lines = ["## 业务说明\n"]

    if biz.get("summary"):
        lines.append(f"**定义**：{biz['summary']}\n")

    if biz.get("use_case"):
        lines.append(f"**使用场景**：{biz['use_case']}\n")

    if biz.get("metric_meanings"):
        lines.append("\n### 指标含义\n")
        for k, v in biz["metric_meanings"].items():
            lines.append(f"- `{k}` — {v}")
        lines.append("")

    if biz.get("filter_meanings"):
        real_filters = [f for f in biz["filter_meanings"] if f.get("meaning")]
        if real_filters:
            lines.append("\n### 过滤条件含义\n")
            for f in real_filters:
                lines.append(f"- `{f['condition']}` → {f['meaning']}")
            lines.append("")

    if biz.get("source_roles"):
        lines.append("\n### 来源表作用\n")
        for tbl, role in biz["source_roles"].items():
            lines.append(f"- `{tbl}` — {role}")
        lines.append("")

    lines.append("---\n")
    return "\n".join(lines)


# ── 主流程 ────────────────────────────────────────────────────────────────────

def load_files(layer: str | None, single_file: str | None):
    if single_file:
        p = LINEAGE_DIR / single_file
        return [(p, p.with_suffix(".md"))] if p.exists() else []
    pairs = []
    for jp in sorted(LINEAGE_DIR.glob("*.json")):
        if jp.name.startswith("_"):
            continue
        mp = jp.with_suffix(".md")
        if not mp.exists():
            continue
        meta = json.loads(jp.read_text())
        if not meta.get("target_table"):
            continue
        if layer and meta.get("layer") != layer:
            continue
        pairs.append((jp, mp))
    return pairs


def enrich(force=False, layer=None, single_file=None, batch_size=5):
    client = get_client()
    pairs  = load_files(layer, single_file)
    print(f"待处理：{len(pairs)} 个文件")

    ok = skip = fail = 0
    for i, (jp, mp) in enumerate(pairs, 1):
        meta = json.loads(jp.read_text())
        name = meta.get("target_table", jp.stem)

        # 跳过已有描述的（除非 --force）
        if not force and meta.get("business_enrichment"):
            skip += 1
            continue

        print(f"[{i}/{len(pairs)}] {name} ...", end=" ", flush=True)
        md_text = mp.read_text(encoding="utf-8")

        try:
            prompt = build_prompt(meta, md_text)
            biz    = call_llm(client, prompt)
            write_back(jp, mp, meta, biz)
            ok += 1
            print("✓")
        except json.JSONDecodeError as e:
            fail += 1
            print(f"✗ JSON解析失败 {e}")
        except Exception as e:
            fail += 1
            print(f"✗ {e}")

        # 限速：每 batch_size 条暂停 1s，避免 QPS 超限
        if i % batch_size == 0:
            time.sleep(1)

    print(f"\n完成：✓{ok}  跳过:{skip}  失败:{fail}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--force",  action="store_true", help="强制重写已有描述")
    ap.add_argument("--layer",  help="只处理某层 ads/dwm/dwd")
    ap.add_argument("--file",   help="只处理单个 JSON 文件名（如 ads_core_metrics.json）")
    ap.add_argument("--batch",  type=int, default=5, help="每N条限速（默认5）")
    args = ap.parse_args()
    enrich(force=args.force, layer=args.layer, single_file=args.file, batch_size=args.batch)
