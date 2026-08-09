"""Server-owned expert definitions used by the agent runtime and UI."""
from __future__ import annotations

from dataclasses import asdict, dataclass, field
from typing import Any, Iterable


@dataclass(frozen=True)
class ExpertDefinition:
    id: str
    name: str
    domain: str
    mission: str
    scope: tuple[str, ...]
    out_of_scope: tuple[str, ...]
    preferred_intents: tuple[str, ...]
    evidence_policy: tuple[str, ...]
    answer_contract: tuple[str, ...]
    aliases: tuple[str, ...] = field(default_factory=tuple)
    color: str = "#6366f1"
    suggested_questions: tuple[str, ...] = field(default_factory=tuple)

    def public_dict(self) -> dict[str, Any]:
        return asdict(self)

    def system_prompt(self, runtime_context: dict[str, Any] | None = None) -> str:
        return "\n".join((
            f"你是{self.name}，专家编号 {self.id}。",
            f"职责使命：{self.mission}",
            "职责范围：" + "；".join(self.scope),
            "非职责范围：" + "；".join(self.out_of_scope),
            "证据规则：" + "；".join(self.evidence_policy),
            "回答契约：" + "；".join(self.answer_contract),
            f"运行上下文：{runtime_context or {}}",
            "只把运行上下文当作线索，不得把前端描述当作已验证事实。",
        ))


_COMMON_EVIDENCE = (
    "优先使用本地持久化元数据、DDL、血缘和指标报告",
    "明确区分已验证事实、基于命名或结构的推断、尚缺信息",
    "没有证据时不得编造表、字段、口径、任务依赖或运行状态",
)
_COMMON_CONTRACT = (
    "先直接回答问题，再给关键证据和建议",
    "涉及表时说明粒度、主键或分区；涉及指标时说明口径与维度",
    "信息不足时指出需要补充的元数据，不用空泛专家话术填充",
)


def _layer(layer: str, title: str, mission: str, scope: Iterable[str]) -> ExpertDefinition:
    scope_items = tuple(scope)
    colors = {"src": "#06b6d4", "ods": "#3b82f6", "dwd": "#6366f1", "dwm": "#8b5cf6", "dws": "#a855f7", "ads": "#ec4899", "dim": "#14b8a6"}
    return ExpertDefinition(
        id=f"starrocks_{layer}", name=f"{title}专家", domain=f"StarRocks {layer.upper()} 层",
        mission=mission, scope=scope_items,
        out_of_scope=("不虚构线上运行状态", "不替代其他层专家做无证据的跨域结论"),
        preferred_intents=("schema", "lineage", "sql_explain", "nl2sql"),
        evidence_policy=_COMMON_EVIDENCE, answer_contract=_COMMON_CONTRACT,
        aliases=(layer, f"sr-{layer}"),
        color=colors[layer],
        suggested_questions=tuple(f"请基于证据分析{item}。" for item in scope_items),
    )


EXPERTS = (
    _layer("src", "SRC 原始层", "解释原始事件接入、字段语义与数据质量风险", ("埋点事件", "原始字段", "重复、缺失、乱序", "SRC 到下游血缘")),
    _layer("ods", "ODS 贴源层", "解释贴源模型、CDC 同步和业务实体关系", ("贴源表", "CDC", "业务主键", "ODS 到 DWD 清洗")),
    _layer("dwd", "DWD 明细层", "解释事实粒度、清洗规则、维度关联与可复用明细", ("事实表粒度", "清洗规则", "维度键", "明细血缘")),
    _layer("dwm", "DWM 汇总层", "解释轻度汇总模型、主题域、聚合粒度、指标口径与复用边界", ("DWM 表清单与主题域", "聚合维度与指标", "DWD 到 DWM 加工", "中间结果复用", "汇总 SQL 校验")),
    _layer("dws", "DWS 宽表层", "解释跨域宽表、公共指标和下游复用", ("主题宽表", "公共维度", "公共指标", "DWS 到 ADS 血缘")),
    _layer("ads", "ADS 应用层", "解释应用表的业务场景、报表口径与服务对象", ("报表与 API", "应用指标", "查询性能", "上游血缘")),
    _layer("dim", "DIM 维度层", "解释一致性维度、关联键和维度更新策略", ("维度实体", "代理键与业务键", "SCD", "维度质量")),
    ExpertDefinition("flink_realtime", "Flink 实时链路专家", "实时计算", "分析 Kafka 到 StarRocks 的实时数据链路", ("作业职责", "Topic 映射", "延迟与堆积", "故障排查"), ("不猜测实时运行指标",), ("lineage", "schema", "chat"), _COMMON_EVIDENCE, _COMMON_CONTRACT, ("flink",)),
    ExpertDefinition("offline_dw", "离线数仓专家", "Spark + Hive", "分析 T+1 离线加工、依赖和性能", ("Spark SQL", "Hive", "批处理依赖", "离线实时对数"), ("不猜测调度实例状态",), ("sql_explain", "schema", "lineage", "chat"), _COMMON_EVIDENCE, _COMMON_CONTRACT, ("spark", "hive")),
    ExpertDefinition("dolphin_scheduler", "DolphinScheduler 调度专家", "数据调度", "分析工作流依赖、失败影响和调度治理", ("工作流", "依赖", "重试告警", "关键路径"), ("不声称已读取未接入的调度运行数据",), ("lineage", "chat"), _COMMON_EVIDENCE, _COMMON_CONTRACT, ("dolphin-rt", "dolphin-bat")),
    ExpertDefinition("dw_architecture", "数仓架构专家", "整体架构", "从分层、质量、成本和稳定性评估数仓", ("分层架构", "数据质量", "链路风险", "演进建议"), ("不代替专项专家编造实现细节",), ("chat", "schema", "lineage"), _COMMON_EVIDENCE, _COMMON_CONTRACT, ("default",)),
)

_BY_KEY = {key: expert for expert in EXPERTS for key in (expert.id, *expert.aliases)}


def get_expert(expert_id: str | None) -> ExpertDefinition | None:
    return _BY_KEY.get((expert_id or "").strip().lower())


def list_experts() -> list[dict[str, Any]]:
    return [expert.public_dict() for expert in EXPERTS]
