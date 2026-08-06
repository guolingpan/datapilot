"""
Session management REST API.

GET    /api/sessions          → list sessions
POST   /api/sessions          → create session
GET    /api/sessions/{id}     → get session
PATCH  /api/sessions/{id}     → rename session
DELETE /api/sessions/{id}     → delete session
GET    /api/sessions/{id}/messages → list messages
"""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from backend.api.auth import get_current_user
from backend.db.session_store import get_session_store
from backend.models.session import (
    CreateSessionRequest,
    MessageListResponse,
    Session,
    SessionListResponse,
    UpdateSessionRequest,
)

router = APIRouter(prefix="/api/sessions", tags=["sessions"])


@router.get("", response_model=SessionListResponse)
async def list_sessions(limit: int = 50, offset: int = 0, current_user: dict = Depends(get_current_user)):
    store = get_session_store()
    user_id = current_user["user_id"]
    sessions = await store.list_sessions(limit=limit, offset=offset, user_id=user_id)
    total = await store.count_sessions(user_id=user_id)
    return SessionListResponse(sessions=sessions, total=total)


@router.post("", response_model=Session, status_code=201)
async def create_session(req: CreateSessionRequest, current_user: dict = Depends(get_current_user)):
    store = get_session_store()
    return await store.create_session(
        title=req.title, mode=req.mode, user_id=current_user["user_id"],
        expert_id=req.expert_id, expert_context=req.expert_context,
    )


@router.get("/{session_id}", response_model=Session)
async def get_session(session_id: str, current_user: dict = Depends(get_current_user)):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    if session.user_id != current_user["user_id"]:
        raise HTTPException(status_code=403, detail="Forbidden")
    return session


@router.patch("/{session_id}", response_model=Session)
async def update_session(session_id: str, req: UpdateSessionRequest, current_user: dict = Depends(get_current_user)):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    if session.user_id != current_user["user_id"]:
        raise HTTPException(status_code=403, detail="Forbidden")
    await store.update_session(
        session_id, title=req.title, mode=req.mode,
        expert_id=req.expert_id, expert_context=req.expert_context,
    )
    return await store.get_session(session_id)


@router.delete("/{session_id}", status_code=204)
async def delete_session(session_id: str, current_user: dict = Depends(get_current_user)):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    if session.user_id != current_user["user_id"]:
        raise HTTPException(status_code=403, detail="Forbidden")
    deleted = await store.delete_session(session_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Session not found")


@router.get("/{session_id}/messages", response_model=MessageListResponse)
async def list_messages(session_id: str, limit: int = 100, offset: int = 0, current_user: dict = Depends(get_current_user)):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    if session.user_id != current_user["user_id"]:
        raise HTTPException(status_code=403, detail="Forbidden")
    messages = await store.get_messages(session_id, limit=limit, offset=offset)
    total = await store.count_messages(session_id)
    return MessageListResponse(messages=messages, total=total)
