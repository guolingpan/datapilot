from backend.models.sse_event import ExpertProgressData, SSEEventType, make_sse_message


def test_expert_progress_sse_contract():
    message = make_sse_message(SSEEventType.EXPERT, ExpertProgressData(
        phase="plan", status="updated", message="计划已生成",
        plan=[{"id": "overall", "description": "整体对比", "status": "pending"}],
    ))
    assert message.startswith("event: expert_progress\n")
    assert '"phase": "plan"' in message
    assert "计划已生成" in message
