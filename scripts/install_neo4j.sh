#!/bin/bash

# Neo4j 本地安装脚本（macOS，通过 Homebrew）
# 与项目其他服务保持一致：原生二进制，无 Docker

set -e

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  📦 安装 Neo4j（Homebrew）"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 检查 Homebrew
if ! command -v brew &>/dev/null; then
    echo "❌ 未检测到 Homebrew，请先安装："
    echo "   /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    exit 1
fi
echo "✅ Homebrew 已就绪"

# 安装 Neo4j
if brew list neo4j &>/dev/null; then
    echo "✅ Neo4j 已安装，跳过"
else
    echo "⏬ 正在安装 Neo4j..."
    brew install neo4j
    echo "✅ Neo4j 安装完成"
fi

# 检测配置文件路径（Apple Silicon vs Intel）
if [[ $(uname -m) == "arm64" ]]; then
    NEO4J_CONF="/opt/homebrew/etc/neo4j/neo4j.conf"
    NEO4J_HOME="/opt/homebrew/opt/neo4j"
else
    NEO4J_CONF="/usr/local/etc/neo4j/neo4j.conf"
    NEO4J_HOME="/usr/local/opt/neo4j"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🔑 设置初始密码"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

NEO4J_PASSWORD="neo4jpassword"

# 设置初始密码（避免首次启动强制改密的交互）
neo4j-admin dbms set-initial-password "$NEO4J_PASSWORD" 2>/dev/null || true
echo "✅ 初始密码已设置为: $NEO4J_PASSWORD"

# 安装 Python 驱动
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🐍 安装 Neo4j Python 驱动"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -f "$PROJECT_DIR/.venv/bin/pip" ]; then
    "$PROJECT_DIR/.venv/bin/pip" install "neo4j>=5.0,<6.0" --quiet
    echo "✅ neo4j Python 驱动已安装到 .venv"
else
    pip install "neo4j>=5.0,<6.0" --quiet
    echo "✅ neo4j Python 驱动已安装"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  ✅ 安装完成！"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  启动 Neo4j:   ./scripts/start_neo4j.sh"
echo "  管理界面:     http://localhost:7474"
echo "  连接地址:     bolt://localhost:7687"
echo "  用户名:       neo4j"
echo "  密码:         $NEO4J_PASSWORD"
echo ""
echo "  导入血缘数据: python scripts/seed_flink_lineage.py"
echo ""
