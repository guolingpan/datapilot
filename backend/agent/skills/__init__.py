"""
Skill registry — import all skill classes for easy registration.
"""
from backend.agent.skills.nl2sql_skill import NL2SQLSkill
from backend.agent.skills.lineage_skill import LineageSkill
from backend.agent.skills.chat_skill import ChatSkill
from backend.agent.skills.schema_skill import SchemaSkill
from backend.agent.skills.sql_explain_skill import SQLExplainSkill
from backend.agent.skills.knowledge_skill import KnowledgeSkill
from backend.agent.skills.ck2sr_modeling_skill import CK2SRModelingSkill
from backend.agent.skills.dw_requirement_skill import DWRequirementSkill
from backend.agent.skills.alert_skill import AlertSkill
from backend.agent.skills.dwm_expert_skill import DwmExpertSkill
from backend.agent.skills.analysis_skill import AnalysisSkill
from backend.agent.skills.expert_analysis_skill import ExpertAnalysisSkill

ALL_SKILLS = [
    NL2SQLSkill, LineageSkill, ChatSkill, SchemaSkill,
    SQLExplainSkill, KnowledgeSkill,
    CK2SRModelingSkill, DWRequirementSkill, AlertSkill, DwmExpertSkill, AnalysisSkill,
    ExpertAnalysisSkill,
]

__all__ = [
    "ALL_SKILLS",
    "NL2SQLSkill", "LineageSkill", "ChatSkill",
    "SchemaSkill", "SQLExplainSkill", "KnowledgeSkill",
    "CK2SRModelingSkill", "DWRequirementSkill", "AlertSkill",
    "DwmExpertSkill",
    "AnalysisSkill",
    "ExpertAnalysisSkill",
]
