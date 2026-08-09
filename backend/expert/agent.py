from __future__ import annotations

import asyncio
import time
from typing import Any, Awaitable, Callable, Protocol

from pydantic import BaseModel, Field

from backend.config import Settings, get_settings
from backend.context.schemas import MetricContext

from .policies import ExpertGuardrails
from .prompts import EXPERT_SYSTEM_PROMPT
from .schemas import (
    DimensionBreakdown,
    DrillDownTarget,
    Evidence,
    ExpertInsight,
    ExpertPlan,
    ExpertResult,
    ExpertTodo,
    ToolTrace,
)
from .tools import GovernedExpertTools


class PlanningDecision(BaseModel):
    objective: str
    dimensions: list[str] = Field(default_factory=list)
    rationale: str = ""


class ExpertPlanner(Protocol):
    async def plan(
        self, question: str, metric: MetricContext, available_dimensions: list[str], evidence: list[Evidence],
    ) -> PlanningDecision: ...


class DeepAgentsPlanner:
    """DeepAgents owns high-level planning; governed Python tools own execution."""

    def __init__(self, settings: Settings | None = None) -> None:
        settings = settings or get_settings()
        if not settings.llm_api_key:
            raise RuntimeError("Expert Mode requires LLM_API_KEY for DeepAgents planning")
        from deepagents import (
            GeneralPurposeSubagentProfile,
            HarnessProfile,
            create_deep_agent,
            register_harness_profile,
        )
        from langchain_openai import ChatOpenAI

        self.excluded_tools = frozenset({
            "ls", "read_file", "write_file", "edit_file", "delete", "glob", "grep", "execute", "task",
        })
        # DeepAgents is a planning harness here, not a coding agent. Its
        # built-in filesystem/shell/subagent suite is explicitly removed by
        # the supported HarnessProfile mechanism.
        register_harness_profile(
            f"openai:{settings.llm_expert_model or settings.llm_model}",
            HarnessProfile(
                excluded_tools=self.excluded_tools,
                general_purpose_subagent=GeneralPurposeSubagentProfile(enabled=False),
            ),
        )
        model = ChatOpenAI(
            model=settings.llm_expert_model or settings.llm_model,
            api_key=settings.llm_api_key,
            base_url=settings.llm_base_url,
            temperature=0,
            timeout=settings.llm_timeout,
        )
        # No subagents, filesystem, shell, or raw database tool is exposed.
        self._agent = create_deep_agent(
            model=model,
            tools=[],
            subagents=[],
            system_prompt=EXPERT_SYSTEM_PROMPT,
            response_format=PlanningDecision,
            name="datapilot_expert_planner",
        )

    async def plan(
        self, question: str, metric: MetricContext, available_dimensions: list[str], evidence: list[Evidence],
    ) -> PlanningDecision:
        prompt = (
            f"问题：{question}\n"
            f"受治理指标：{metric.metric_key}；定义：{metric.definition}\n"
            f"可用维度：{available_dimensions}\n"
            f"已有证据：{[item.statement for item in evidence]}\n"
            "只规划下一轮调查维度，不能生成 SQL。维度必须来自可用维度。"
        )
        result = await self._agent.ainvoke({"messages": [{"role": "user", "content": prompt}]})
        decision = result.get("structured_response")
        return decision if isinstance(decision, PlanningDecision) else PlanningDecision.model_validate(decision)


class DeterministicPlanner:
    """Explicit fallback for offline/test environments; never invents dimensions."""

    async def plan(
        self, question: str, metric: MetricContext, available_dimensions: list[str], evidence: list[Evidence],
    ) -> PlanningDecision:
        order = [item for item in ("country_code", "platform", "channel") if item in available_dimensions]
        return PlanningDecision(objective=question, dimensions=order, rationale="governed default drill-down order")


class ExpertDataAgent:
    """Bounded autonomous investigation over governed tools.

    DeepAgents plans/replans. This controller enforces tool permissions, budgets,
    deterministic contribution calculations, and the SQL safety boundary.
    """

    def __init__(
        self,
        tools: GovernedExpertTools,
        *,
        planner: ExpertPlanner | None = None,
        guardrails: ExpertGuardrails | None = None,
    ) -> None:
        self.tools = tools
        self.guardrails = guardrails or tools.guardrails
        self.planner = planner or DeepAgentsPlanner()

    async def investigate(
        self,
        question: str,
        progress_callback: Callable[[dict[str, Any]], Awaitable[None]] | None = None,
    ) -> ExpertResult:
        return await asyncio.wait_for(
            self._investigate(question, progress_callback), timeout=self.guardrails.timeout_seconds,
        )

    async def _investigate(
        self,
        question: str,
        progress_callback: Callable[[dict[str, Any]], Awaitable[None]] | None,
    ) -> ExpertResult:
        started = time.perf_counter()
        trace: list[ToolTrace] = []
        evidence: list[Evidence] = []
        breakdowns: list[DimensionBreakdown] = []
        drivers: list[DrillDownTarget] = []
        unresolved: list[str] = []
        suggestions: list[str] = []
        calls = 0
        replans = 0

        async def call(tool: str, args: dict, operation):
            nonlocal calls
            self.guardrails.authorize(tool)
            if calls >= min(self.guardrails.max_tool_calls, self.guardrails.max_steps):
                raise RuntimeError("EXPERT_BUDGET_EXHAUSTED")
            calls += 1
            call_started = time.perf_counter()
            try:
                value = operation()
                if hasattr(value, "__await__"):
                    value = await value
                trace.append(ToolTrace(
                    step=calls, tool=tool, status="success", input_summary=args,
                    output_summary=self._summarize_output(value),
                    latency_ms=round((time.perf_counter() - call_started) * 1000, 2),
                ))
                if progress_callback:
                    await progress_callback({
                        "phase": "tool", "status": "completed",
                        "message": self._progress_message(tool, value),
                        "tool": trace[-1].model_dump(),
                    })
                return value
            except Exception as exc:
                trace.append(ToolTrace(
                    step=calls, tool=tool, status="failed", input_summary=args,
                    output_summary=str(exc)[:200],
                    latency_ms=round((time.perf_counter() - call_started) * 1000, 2),
                ))
                if progress_callback:
                    await progress_callback({
                        "phase": "tool", "status": "failed",
                        "message": f"{tool} 执行失败", "tool": trace[-1].model_dump(),
                    })
                raise

        metrics = await call("search_metric", {"question": question}, lambda: self.tools.search_metric(question))
        if not metrics:
            return self._failed(question, trace, started, "未识别到已发布指标")
        metric = metrics[0]
        evidence.append(Evidence(
            id="metric", kind="metric",
            statement=f"使用受治理指标 {metric.display_name}：{metric.definition}",
            source=f"metric:{metric.metric_key}",
            data={"formula": metric.formula, "source_table": metric.source_table},
        ))

        freshness = await call("check_freshness", {"metric": metric.metric_key}, lambda: self.tools.check_freshness(metric))
        evidence.append(Evidence(
            id="freshness", kind="freshness",
            statement=f"时间语义：{metric.timezone}，{metric.freshness}，按 {metric.default_comparison} 比较",
            source=f"metric:{metric.metric_key}", data=freshness,
            verified=False,
        ))
        unresolved.append("尚未接入最新分区运行态探针，当前只验证了 freshness 配置")

        decision = await self.planner.plan(question, metric, metric.dimensions, evidence)
        planned = [item for item in decision.dimensions if item in metric.dimensions]
        dimensions = list(dict.fromkeys([
            *planned,
            *(item for item in ("country_code", "platform", "channel") if item in metric.dimensions),
        ]))[:3]
        for missing in ("country_code", "platform", "channel"):
            if missing not in metric.dimensions:
                unresolved.append(f"指标 {metric.metric_key} 未治理 `{missing}` 维度，不能执行该层下钻")
        plan = self._build_plan(question, metric, dimensions)
        async def emit_plan(message: str) -> None:
            if progress_callback:
                await progress_callback({
                    "phase": "plan", "status": "updated", "message": message,
                    "plan": [item.model_dump() for item in plan.todos],
                })

        await emit_plan("专家调查计划已生成")

        total = await call("compare_period", {"metric": metric.metric_key}, lambda: self.tools.compare_period(metric))
        breakdowns.append(total)
        total_row = total.rows[0] if total.rows else None
        if total_row:
            evidence.append(Evidence(
                id="total", kind="comparison",
                statement=f"整体当前值 {total_row.current:.2f}，基准值 {total_row.baseline:.2f}，变化 {total_row.change:.2f}",
                source="tool:compare_period", data=total_row.model_dump(),
            ))
        self._complete(plan, "overall")
        await emit_plan("整体周期对比已完成")

        filters: dict[str, str | int | float] = {}
        for dimension in dimensions:
            if calls >= self.guardrails.max_tool_calls or calls >= self.guardrails.max_steps:
                break
            result = await call(
                "drill_down", {"metric": metric.metric_key, "dimension": dimension, "filters": filters},
                lambda dimension=dimension, filters=dict(filters): self.tools.drill_down(metric, dimension, filters),
            )
            breakdowns.append(result)
            self._complete(plan, dimension)
            await emit_plan(f"{dimension} 下钻已完成")
            if result.selected_target:
                target = result.selected_target
                drivers.append(target)
                filters = dict(target.filters)
                evidence.append(Evidence(
                    id=f"breakdown_{dimension}", kind="breakdown",
                    statement=(f"{dimension} 最大下降来源为 {target.value}："
                               f"变化 {target.change:.2f}，贡献 {target.contribution:.2%}"),
                    source="tool:drill_down", data=result.model_dump(),
                ))
                continue

            # Minimal replan: if this dimension is stable, stop narrowing by it
            # and inspect the next governed dimension without an invented filter.
            if replans < self.guardrails.max_replans:
                replans += 1
                filters = {}
                plan.revision += 1
                unresolved.append(f"{dimension} 未发现下降项，已重新规划为不带该维度过滤继续调查")

        budget_limit = min(self.guardrails.max_tool_calls, self.guardrails.max_steps)
        if calls < budget_limit:
            lineage = await call("get_lineage", {"table": metric.source_table}, lambda: self.tools.get_lineage(metric.source_table))
            evidence.append(Evidence(
                id="lineage", kind="lineage",
                statement=f"指标来源表存在 {len(lineage['upstream'])} 条直接上游、{len(lineage['downstream'])} 条直接下游证据",
                source="tool:get_lineage", data=lineage,
                verified=bool(lineage["upstream"] or lineage["downstream"]),
            ))
            self._complete(plan, "lineage")
            await emit_plan("指标来源血缘检查已完成")
        else:
            unresolved.append("达到 Expert 执行预算，未完成血缘检查")

        if drivers:
            chain = " → ".join(f"{item.dimension}={item.value}" for item in drivers)
            summary = f"指标下降的首要证据链为：{chain}。"
            suggestions.append(f"优先核查 {drivers[-1].dimension}={drivers[-1].value} 对应业务配置和流量变化")
        elif total_row and total_row.change >= 0:
            summary = "当前对比窗口内指标没有下降，无法支持‘下降’这一前提。"
        else:
            summary = "已确认整体变化，但治理维度中尚未找到稳定的主要下降来源。"
        confidence = "high" if len(drivers) >= 2 and len(evidence) >= 5 else "medium" if evidence else "low"
        status = "completed" if calls < budget_limit else "guard_exhausted"
        self._complete(plan, "insight")
        await emit_plan("证据链和业务洞察已生成")
        return ExpertResult(
            question=question, status=status, plan=plan,
            insight=ExpertInsight(
                summary=summary, confidence=confidence, evidence=evidence,
                key_drivers=drivers, suggestions=suggestions,
                unresolved_questions=list(dict.fromkeys(unresolved)),
            ),
            breakdowns=breakdowns, tool_trace=trace, steps_used=len(trace),
            tool_calls_used=calls, elapsed_ms=round((time.perf_counter() - started) * 1000, 2),
            replan_count=replans,
        )

    @staticmethod
    def _progress_message(tool: str, value: Any) -> str:
        labels = {
            "search_metric": "已识别受治理指标",
            "check_freshness": "已确认指标时间语义",
            "compare_period": "已完成整体周期对比",
            "drill_down": "已完成一层动态下钻",
            "get_lineage": "已检查指标来源血缘",
        }
        if isinstance(value, DimensionBreakdown) and value.selected_target:
            return f"{labels.get(tool, tool)}：选择 {value.dimension}={value.selected_target.value}"
        return labels.get(tool, f"{tool} 已完成")

    @staticmethod
    def _build_plan(question: str, metric: MetricContext, dimensions: list[str]) -> ExpertPlan:
        todos = [
            ExpertTodo(id="metric", description="确认指标定义", status="completed", tool="search_metric"),
            ExpertTodo(id="freshness", description="确认时间语义和新鲜度", status="completed", tool="check_freshness"),
            ExpertTodo(id="overall", description="比较最近两个完整日", tool="compare_period"),
        ]
        todos.extend(ExpertTodo(id=item, description=f"按 {item} 动态下钻", tool="drill_down") for item in dimensions)
        todos.extend([
            ExpertTodo(id="lineage", description="检查指标来源血缘", tool="get_lineage"),
            ExpertTodo(id="insight", description="汇总证据并输出洞察"),
        ])
        return ExpertPlan(goal=question, metric_key=metric.metric_key, todos=todos)

    @staticmethod
    def _complete(plan: ExpertPlan, todo_id: str) -> None:
        for todo in plan.todos:
            if todo.id == todo_id:
                todo.status = "completed"
                return

    @staticmethod
    def _summarize_output(value) -> str:
        if isinstance(value, list):
            return f"returned {len(value)} items"
        if isinstance(value, DimensionBreakdown):
            target = value.selected_target.value if value.selected_target else "none"
            return f"{value.dimension}: {len(value.rows)} rows; selected={target}"
        if isinstance(value, dict):
            return f"returned fields: {', '.join(value.keys())}"
        return type(value).__name__

    @staticmethod
    def _failed(question: str, trace: list[ToolTrace], started: float, reason: str) -> ExpertResult:
        evidence = Evidence(id="failure", kind="limitation", statement=reason, source="expert_policy", verified=True)
        return ExpertResult(
            question=question, status="failed", plan=ExpertPlan(goal=question, todos=[]),
            insight=ExpertInsight(summary=reason, confidence="low", evidence=[evidence], unresolved_questions=[reason]),
            tool_trace=trace, steps_used=len(trace), tool_calls_used=len(trace),
            elapsed_ms=round((time.perf_counter() - started) * 1000, 2),
        )
