from __future__ import annotations

from typing import Any, Awaitable, Callable

from backend.config import Settings, get_settings
from backend.context import DataContextService
from backend.db.starrocks import StarRocksDB
from backend.nl2sql import NL2SQLService
from backend.nl2sql.adapters import VannaSQLGenerator
from backend.nl2sql.executor import CachedStarRocksWorkflowDatabase

from .agent import DeepAgentsPlanner, DeterministicPlanner, ExpertDataAgent, ExpertPlanner
from .policies import ExpertGuardrails
from .schemas import ExpertResult
from .tools import GovernedExpertTools


class ExpertService:
    def __init__(
        self,
        database: StarRocksDB,
        *,
        settings: Settings | None = None,
        planner: ExpertPlanner | None = None,
        context_service: DataContextService | None = None,
        nl2sql_service: NL2SQLService | None = None,
    ) -> None:
        self.settings = settings or get_settings()
        guardrails = ExpertGuardrails(
            max_steps=self.settings.expert_max_steps,
            max_tool_calls=self.settings.expert_max_tool_calls,
            timeout_seconds=self.settings.expert_timeout_seconds,
            max_replans=self.settings.expert_max_replans,
        )
        workflow_database = CachedStarRocksWorkflowDatabase(database)
        nl2sql = nl2sql_service or NL2SQLService(
            generator=VannaSQLGenerator(), database=workflow_database,
        )
        tools = GovernedExpertTools(
            context_service=context_service,
            nl2sql_service=nl2sql,
            guardrails=guardrails,
        )
        if planner is None:
            planner = DeterministicPlanner() if self.settings.starrocks_offline_mode else DeepAgentsPlanner(self.settings)
        self.agent = ExpertDataAgent(tools, planner=planner, guardrails=guardrails)

    async def analyze(
        self,
        question: str,
        progress_callback: Callable[[dict[str, Any]], Awaitable[None]] | None = None,
    ) -> ExpertResult:
        return await self.agent.investigate(question, progress_callback=progress_callback)
