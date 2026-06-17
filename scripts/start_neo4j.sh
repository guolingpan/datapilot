#!/bin/bash

# Neo4j 启动脚本（macOS Homebrew）

if ! command -v neo4j &>/dev/null; then
    echo "❌ Neo4j 未安装，请先运行: ./scripts/install_neo4j.sh"
    exit 1
fi

echo "🚀 启动 Neo4j..."
brew services start neo4j

echo ""
echo "  管理界面:   http://localhost:7474"
echo "  Bolt 地址:  bolt://localhost:7687"
echo "  用户名:     neo4j"
echo "  密码:       neo4jpassword"
echo ""
echo "  停止服务:   brew services stop neo4j"
echo "  导入血缘:   python scripts/seed_flink_lineage.py"
echo ""
