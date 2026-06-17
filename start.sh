#!/bin/bash

# Agent 记忆系统 — 一键启动脚本
# 启动 Qdrant HTTP 服务 + FastAPI 应用

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🚀 Agent 记忆系统启动脚本"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 检查依赖
echo -e "${BLUE}📋 检查依赖...${NC}"

# 优先用 python，fallback 到 python3
PYTHON=$(command -v python || command -v python3)
if [ -z "$PYTHON" ]; then
    echo "❌ Python 未安装"
    exit 1
fi
echo -e "${GREEN}✅ Python 已安装 ($PYTHON)${NC}"

if ! command -v mysql &> /dev/null; then
    echo "❌ MySQL 客户端未安装"
    exit 1
fi
echo -e "${GREEN}✅ MySQL 客户端已安装${NC}"

# 检查 MySQL 连接
echo -e "${BLUE}🔗 检查 MySQL 连接...${NC}"
if ! mysql -u root -p123456 -e "SELECT 1 FROM nl2sql.user_memories LIMIT 1;" &>/dev/null 2>&1; then
    echo "❌ MySQL 连接失败"
    exit 1
fi
echo -e "${GREEN}✅ MySQL 已连接${NC}"

# 检查 Qdrant 数据目录
echo -e "${BLUE}📂 检查 Qdrant 数据目录...${NC}"
mkdir -p "$PROJECT_DIR/data/qdrant"
echo -e "${GREEN}✅ Qdrant 数据目录就绪${NC}"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🎯 启动服务"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 参数处理
if [ "$1" == "--qdrant-only" ]; then
    echo -e "${YELLOW}⚠️  仅启动 Qdrant${NC}"
    echo ""
    $PYTHON scripts/qdrant_http_server.py
    exit 0
fi

if [ "$1" == "--fastapi-only" ]; then
    echo -e "${YELLOW}⚠️  仅启动 FastAPI${NC}"
    echo ""
    $PYTHON -m uvicorn backend.main:app --reload
    exit 0
fi

# 默认：启动两个服务
echo -e "${BLUE}1️⃣  启动 Qdrant HTTP 服务...${NC}"
echo ""
$PYTHON scripts/qdrant_http_server.py &
QDRANT_PID=$!

sleep 2

if ! kill -0 $QDRANT_PID 2>/dev/null; then
    echo "❌ Qdrant 启动失败"
    exit 1
fi

echo -e "${GREEN}✅ Qdrant 已启动 (PID: $QDRANT_PID)${NC}"
echo ""

echo -e "${BLUE}2️⃣  启动 FastAPI 应用...${NC}"
echo ""

$PYTHON -m uvicorn backend.main:app --reload &
FASTAPI_PID=$!

sleep 2

if ! kill -0 $FASTAPI_PID 2>/dev/null; then
    echo "❌ FastAPI 启动失败，杀死 Qdrant"
    kill $QDRANT_PID 2>/dev/null || true
    exit 1
fi

echo -e "${GREEN}✅ FastAPI 已启动 (PID: $FASTAPI_PID)${NC}"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}  ✅ 所有服务已启动！${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "${BLUE}📍 服务地址：${NC}"
echo -e "  🌐 Qdrant:   ${YELLOW}http://localhost:6333${NC}"
echo -e "  🚀 FastAPI:  ${YELLOW}http://localhost:8000${NC}"
echo -e "  📚 文档:     ${YELLOW}http://localhost:8000/docs${NC}"
echo ""
echo -e "${BLUE}🧪 快速测试：${NC}"
echo -e "  ${YELLOW}curl http://localhost:8000/health${NC}"
echo ""
echo -e "${BLUE}🛑 关闭服务：${NC}"
echo -e "  ${YELLOW}kill $QDRANT_PID $FASTAPI_PID${NC}"
echo "  或按 Ctrl+C"
echo ""

trap "kill $QDRANT_PID $FASTAPI_PID 2>/dev/null || true" EXIT

wait $QDRANT_PID $FASTAPI_PID
