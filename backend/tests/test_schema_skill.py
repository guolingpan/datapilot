import json
from unittest.mock import AsyncMock

import pytest

from backend.agent.skills.schema_skill import SchemaSkill


@pytest.mark.asyncio
async def test_known_table_uses_local_metadata_without_starrocks_or_llm():
    starrocks = AsyncMock()
    llm = AsyncMock()
    skill = SchemaSkill(starrocks=starrocks, llm=llm)

    chunks = [chunk async for chunk in skill.handle(
        "ads.ads_bs_day_report_v3 有哪些字段？", [], "test-session"
    )]
    payload = "\n".join(chunks)

    assert "表结构" in payload
    assert "country_code" in payload
    starrocks.get_create_table_ddl.assert_not_awaited()
    llm.chat.completions.create.assert_not_awaited()


@pytest.mark.asyncio
async def test_design_question_uses_business_report_instead_of_raw_column_dump():
    starrocks = AsyncMock()
    llm = AsyncMock()
    skill = SchemaSkill(starrocks=starrocks, llm=llm)

    chunks = [chunk async for chunk in skill.handle(
        "ads.ads_bs_day_report_v3 表的字段设计思路是什么？", [], "test-session"
    )]
    payload = "\n".join(chunks)

    assert "每日买量成本与变现收入综合报表" in payload
    assert "数据粒度" in payload
    assert "指标体系" in payload
    assert "Primary Key 模型" in payload
    assert "表结构（" not in payload
    starrocks.get_create_table_ddl.assert_not_awaited()
    llm.chat.completions.create.assert_not_awaited()


@pytest.mark.asyncio
async def test_layer_catalog_with_domains_includes_domain_and_business_definition():
    llm = AsyncMock()
    # Reproduce the previous failure mode: if called, the extractor would
    # incorrectly treat the warehouse layer name as a concrete table.
    llm.chat.completions.create.return_value.choices = [
        type("Choice", (), {"message": type("Message", (), {"content": "dwm"})()})()
    ]
    skill = SchemaSkill(starrocks=AsyncMock(), llm=llm)

    chunks = [chunk async for chunk in skill.handle(
        "dwm 层有哪些表？各自的主题域是什么", [], "test-session"
    )]
    payload = "\n".join(chunks)

    assert "主题域" in payload
    assert "搜索行为域" in payload
    assert "内容消费域" in payload
    assert "统计用户每日搜索页面行为数据" in payload
    assert "dwm_watch_user_reel_play_1d_mid" in payload
    llm.chat.completions.create.assert_not_awaited()
