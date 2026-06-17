#!/bin/bash

# Qdrant 本地一键安装
# 直接从 GitHub releases 下载预编译二进制

set -e

QDRANT_VERSION="v1.8.2"
QDRANT_DIR="${HOME}/.local/qdrant"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  📥 Qdrant 本地安装"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 检测 CPU 架构
ARCH=$(uname -m)
if [[ "$ARCH" == "arm64" ]]; then
    ARCH="aarch64"
    echo "✅ 检测到 Apple Silicon (ARM64)"
else
    echo "✅ 检测到 Intel (x86_64)"
fi

# 检查是否已安装
if [ -f "$QDRANT_DIR/qdrant" ]; then
    echo "✅ Qdrant 已安装在: $QDRANT_DIR/qdrant"
    echo ""
    echo "🚀 使用以下命令启动:"
    echo "   $QDRANT_DIR/qdrant --storage-path \$(pwd)/data/qdrant"
    exit 0
fi

# 创建目录
mkdir -p "$QDRANT_DIR"
mkdir -p "$(pwd)/data/qdrant"

# 下载
RELEASE_URL="https://github.com/qdrant/qdrant/releases/download/${QDRANT_VERSION}/qdrant-${QDRANT_VERSION}-${ARCH}-apple-darwin.zip"

echo "📦 正在下载 $QDRANT_VERSION ($ARCH)..."
echo "   从: $RELEASE_URL"
echo ""

cd "$QDRANT_DIR"
if ! curl -L "$RELEASE_URL" -o qdrant.zip; then
    echo "❌ 下载失败"
    echo "请手动访问: https://github.com/qdrant/qdrant/releases"
    exit 1
fi

# 验证下载
FILE_SIZE=$(stat -f%z "qdrant.zip" 2>/dev/null || stat -c%s "qdrant.zip" 2>/dev/null)
if [ "$FILE_SIZE" -lt 1000000 ]; then
    echo "❌ 下载文件过小，可能失败"
    rm qdrant.zip
    exit 1
fi

# 解压
echo "📂 正在解压..."
if ! unzip -o qdrant.zip; then
    echo "❌ 解压失败"
    rm qdrant.zip
    exit 1
fi

rm qdrant.zip
chmod +x "$QDRANT_DIR/qdrant"

echo ""
echo "✅ Qdrant $QDRANT_VERSION 安装成功!"
echo ""
echo "🚀 启动 Qdrant:"
echo "   $QDRANT_DIR/qdrant --storage-path $(pwd)/data/qdrant"
echo ""
echo "💡 或执行: ./scripts/start_qdrant.sh"
echo ""
