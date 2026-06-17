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

from fastapi import APIRouter, HTTPException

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
async def list_sessions(limit: int = 50, offset: int = 0):
    store = get_session_store()
    sessions = await store.list_sessions(limit=limit, offset=offset)
    total = await store.count_sessions()
    return SessionListResponse(sessions=sessions, total=total)


@router.post("", response_model=Session, status_code=201)
async def create_session(req: CreateSessionRequest):
    store = get_session_store()
    return await store.create_session(title=req.title, mode=req.mode)


@router.get("/{session_id}", response_model=Session)
async def get_session(session_id: str):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    return session


@router.patch("/{session_id}", response_model=Session)
async def update_session(session_id: str, req: UpdateSessionRequest):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    await store.update_session(session_id, title=req.title, mode=req.mode)
    return await store.get_session(session_id)


@router.delete("/{session_id}", status_code=204)
async def delete_session(session_id: str):
    store = get_session_store()
    deleted = await store.delete_session(session_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Session not found")


@router.get("/{session_id}/messages", response_model=MessageListResponse)
async def list_messages(session_id: str, limit: int = 100, offset: int = 0):
    store = get_session_store()
    session = await store.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    messages = await store.get_messages(session_id, limit=limit, offset=offset)
    total = await store.count_messages(session_id)
    return MessageListResponse(messages=messages, total=total)
