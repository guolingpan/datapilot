#!/bin/bash

# Qdrant 本地安装脚本（macOS）
# 直接从 GitHub releases 下载预编译二进制

set -e

QDRANT_VERSION="v1.9.0"
QDRANT_DIR="${HOME}/.local/qdrant"
QDRANT_DATA_DIR="$(pwd)/data/qdrant"

echo "📥 Downloading Qdrant $QDRANT_VERSION for macOS..."

# 检测 CPU 架构
if [[ $(uname -m) == "arm64" ]]; then
    ARCH="aarch64"
else
    ARCH="x86_64"
fi

echo "🔍 Detected architecture: $ARCH"

# 创建目录
mkdir -p "$QDRANT_DIR"
mkdir -p "$QDRANT_DATA_DIR"

# 下载二进制
RELEASE_URL="https://github.com/qdrant/qdrant/releases/download/${QDRANT_VERSION}/qdrant-${QDRANT_VERSION}-${ARCH}-apple-darwin.zip"

echo "📦 Downloading from: $RELEASE_URL"
cd "$QDRANT_DIR"
curl -L "$RELEASE_URL" -o qdrant.zip
unzip -o qdrant.zip
rm qdrant.zip

# 设置可执行权限
chmod +x "$QDRANT_DIR/qdrant"

echo ""
echo "✅ Qdrant installed to: $QDRANT_DIR"
echo ""
echo "🚀 启动 Qdrant (数据存储在 $QDRANT_DATA_DIR):"
echo ""
echo "   ~/.local/qdrant/qdrant --storage-path $(pwd)/data/qdrant"
echo ""
echo "💡 或者添加到你的 .env 或启动脚本中"
echo ""
