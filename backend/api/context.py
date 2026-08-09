from __future__ import annotations

from fastapi import APIRouter, Depends, Query

from backend.api.auth import get_current_user
from backend.context import get_data_context_service


router = APIRouter(
    prefix="/api/context", tags=["data-context"],
    dependencies=[Depends(get_current_user)],
)


@router.get("/resolve")
async def resolve_context(
    question: str = Query(min_length=1, max_length=1000),
    purpose: str = Query(default="warehouse_qa", max_length=40),
):
    return get_data_context_service().get_context(question, purpose=purpose)


@router.get("/impact/{subject:path}")
async def impact_analysis(subject: str):
    return get_data_context_service().impact_analysis(subject)
