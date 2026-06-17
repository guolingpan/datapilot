#!/bin/bash

# 简化版启动脚本 - 直接前台运行，便于看日志

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🚀 Agent 记忆系统启动"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 参数处理
MODE=${1:-"both"}

if [ "$MODE" == "qdrant" ]; then
    echo "启动: Qdrant HTTP 服务器"
    python scripts/qdrant_http_server.py
elif [ "$MODE" == "fastapi" ]; then
    echo "启动: FastAPI 应用"
    python -m uvicorn backend.main:app --reload
elif [ "$MODE" == "both" ]; then
    echo "启动: 两个服务（后台）"
    echo ""

    # 后台启动 Qdrant
    python scripts/qdrant_http_server.py > /tmp/qdrant.log 2>&1 &
    QDRANT_PID=$!
    echo "✅ Qdrant 已启动 (PID: $QDRANT_PID)"

    sleep 2

    # 后台启动 FastAPI
    python -m uvicorn backend.main:app --reload > /tmp/fastapi.log 2>&1 &
    FASTAPI_PID=$!
    echo "✅ FastAPI 已启动 (PID: $FASTAPI_PID)"

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  ✅ 所有服务已启动！"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "📍 服务地址:"
    echo "   🌐 Qdrant:   http://localhost:6333"
    echo "   🚀 FastAPI:  http://localhost:8000"
    echo ""
    echo "📋 查看日志:"
    echo "   Qdrant:  tail -f /tmp/qdrant.log"
    echo "   FastAPI: tail -f /tmp/fastapi.log"
    echo ""
    echo "🛑 停止服务:"
    echo "   kill $QDRANT_PID $FASTAPI_PID"
    echo ""

    # 等待进程
    wait
else
    echo "❌ 不支持的参数: $MODE"
    echo "用法: ./start_simple.sh [qdrant|fastapi|both]"
    exit 1
fi
