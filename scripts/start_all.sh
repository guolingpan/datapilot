#!/bin/bash

# 一键启动全部服务的脚本

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🚀 启动完整的记忆系统"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 1. 检查 MySQL
echo "1️⃣  检查 MySQL 连接..."
mysql -u root -p123456 -e "SELECT COUNT(*) as tables FROM information_schema.tables WHERE table_schema='nl2sql';" 2>/dev/null | tail -1
echo "✅ MySQL 已就绪"
echo ""

# 2. 启动 Qdrant HTTP 服务器
echo "2️⃣  启动 Qdrant HTTP 服务器..."
echo "   运行: python scripts/qdrant_http_server.py &"
echo ""
echo "   在另一个终端执行上面的命令，或者在后台启动:"
echo "   nohup python scripts/qdrant_http_server.py > logs/qdrant.log 2>&1 &"
echo ""

# 3. 启动主应用
echo "3️⃣  启动主应用程序..."
echo "   运行: python -m uvicorn backend.main:app --reload"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 完整启动步骤："
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "# 终端 1: Qdrant HTTP 服务器"
echo "$ cd $PROJECT_DIR"
echo "$ python scripts/qdrant_http_server.py"
echo ""
echo "# 终端 2: 主应用程序"
echo "$ cd $PROJECT_DIR"
echo "$ python -m uvicorn backend.main:app --reload"
echo ""
echo "# 终端 3: 测试（可选）"
echo "$ curl http://localhost:8000/health"
echo ""
