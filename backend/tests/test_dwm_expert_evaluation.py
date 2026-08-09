import pytest

from backend.scripts.evaluate_dwm_expert import evaluate


@pytest.mark.asyncio
async def test_dwm_expert_offline_evaluation():
    assert await evaluate() == []
