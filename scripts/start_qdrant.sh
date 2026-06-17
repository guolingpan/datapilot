#!/bin/bash

# Qdrant 启动脚本

QDRANT_BIN="${HOME}/.local/qdrant/qdrant"
QDRANT_DATA="$(pwd)/data/qdrant"

if [ ! -f "$QDRANT_BIN" ]; then
    echo "❌ Qdrant 未安装"
    echo "请先运行: ./scripts/setup_qdrant.sh"
    exit 1
fi

echo "🚀 启动 Qdrant..."
echo "   数据目录: $QDRANT_DATA"
echo ""
echo "💡 访问: http://localhost:6333"
echo "💡 关闭: Press Ctrl+C"
echo ""

mkdir -p "$QDRANT_DATA"

# 启动 Qdrant
"$QDRANT_BIN" --storage-path "$QDRANT_DATA"
