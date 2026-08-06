from unittest.mock import AsyncMock

import pytest

from backend.db.starrocks import StarRocksDB


@pytest.mark.asyncio
async def test_get_create_table_ddl_quotes_qualified_name_parts_separately():
    db = StarRocksDB()
    db.execute_query = AsyncMock(
        return_value=(["Table", "Create Table"], [["orders", "CREATE TABLE orders (id BIGINT)"]])
    )

    ddl = await db.get_create_table_ddl("ads.orders")

    assert ddl == "CREATE TABLE orders (id BIGINT)"
    db.execute_query.assert_awaited_once_with("SHOW CREATE TABLE `ads`.`orders`")


@pytest.mark.asyncio
async def test_get_create_table_ddl_keeps_unqualified_name_valid():
    db = StarRocksDB()
    db.execute_query = AsyncMock(return_value=(["Table", "Create Table"], []))

    ddl = await db.get_create_table_ddl("orders")

    assert ddl == ""
    db.execute_query.assert_awaited_once_with("SHOW CREATE TABLE `orders`")
