#!/bin/bash
# ============================================================
#  数仓智能助手 — 代码更新脚本
#  用法：bash update.sh
# ============================================================

set -euo pipefail

PROJECT_DIR="/opt/datapilot"
GREEN='\033[0;32m'; BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'

log_step() { echo -e "\n${BOLD}${BLUE}▶ $1${NC}"; }
log_ok()   { echo -e "  ${GREEN}✓ $1${NC}"; }

cd "$PROJECT_DIR"
source .venv/bin/activate

log_step "1/3  更新 Python 依赖"
pip install --quiet -r backend/requirements.txt
log_ok "依赖已更新"

log_step "2/3  重新构建前端"
cd frontend
npm install --silent
npm run build
cd ..
log_ok "前端已构建"

log_step "3/3  重启后端服务"
systemctl restart datapilot
sleep 2
systemctl is-active --quiet datapilot && log_ok "服务重启成功" || echo "  ⚠ 请检查：journalctl -u datapilot -n 20"

echo -e "\n${BOLD}${GREEN}✓ 更新完成${NC}\n"
