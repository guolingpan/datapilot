#!/bin/bash
# ============================================================
#  数仓智能助手 — 腾讯云一键部署脚本
#  系统要求：Ubuntu 22.04 LTS
#  用法：bash deploy.sh
# ============================================================

set -euo pipefail

# ╔══════════════════════════════════════════════════════════╗
# ║                  ★ 修改这里的配置 ★                      ║
# ╚══════════════════════════════════════════════════════════╝

# ── MySQL ──────────────────────────────────────────────────
MYSQL_ROOT_PASSWORD="Root@2024!"          # MySQL root 密码（首次安装时设置）
DB_USER="nl2sql"                          # 应用数据库用户
DB_PASSWORD="Nl2sql@2024!"               # 应用数据库密码
DB_NAME="nl2sql"                          # 数据库名

# ── 后台管理员账号 ──────────────────────────────────────────
ADMIN_USERNAME="admin"
ADMIN_PASSWORD="Admin123"             # 登录密码
ADMIN_EMAIL="admin@example.com"

# ── LLM 接口 ───────────────────────────────────────────────
LLM_API_KEY="QZgWLc0qKMxNqabFS6Cw3nzjfLIuU0ty"
LLM_MODEL="gemini-2.5-pro"
LLM_EXPERT_MODEL="gemini-3.1-pro-preview"
LLM_INTENT_MODEL="gemini-2.5-flash"
LLM_BASE_URL="https://text-aigc.vod-qcloud.com/v1"
LLM_TIMEOUT="60"

# ── StarRocks ───────────────────────────────────────────────
SR_HOST="10.10.6.52"
SR_PORT="9030"
SR_USER="root"
SR_PASSWORD="SM3p98"
SR_DATABASE="dwm"

# ── Nginx（填域名或留 _ 表示 IP 直接访问）────────────────────
SERVER_NAME="_"

# ── 部署路径（一般不用改）─────────────────────────────────────
PROJECT_DIR="/opt/datapilot"
APP_WORKERS="2"
APP_PORT="8000"

# ╔══════════════════════════════════════════════════════════╗
# ║                  以下无需修改                             ║
# ╚══════════════════════════════════════════════════════════╝

# ── 颜色 ───────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

log_step() { echo -e "\n${BOLD}${BLUE}▶ $1${NC}"; }
log_ok()   { echo -e "  ${GREEN}✓ $1${NC}"; }
log_warn() { echo -e "  ${YELLOW}⚠ $1${NC}"; }
log_info() { echo -e "  ${CYAN}• $1${NC}"; }
die()      { echo -e "\n${RED}✗ 错误：$1${NC}\n"; exit 1; }

# ── 检查 root ──────────────────────────────────────────────
[[ $EUID -ne 0 ]] && die "请用 root 用户运行：sudo bash deploy.sh"

# ── 检查系统 ───────────────────────────────────────────────
. /etc/os-release 2>/dev/null || true
[[ "${ID:-}" != "ubuntu" ]] && log_warn "当前脚本针对 Ubuntu，其他系统可能需要手动调整"

echo -e "\n${BOLD}╔══════════════════════════════════════════╗"
echo -e "║     数仓智能助手 — 一键部署脚本          ║"
echo -e "╚══════════════════════════════════════════╝${NC}"
echo -e "  项目目录：${CYAN}$PROJECT_DIR${NC}"
echo -e "  服务域名：${CYAN}$SERVER_NAME${NC}"
echo ""
read -r -p "  确认开始部署？[y/N] " confirm
[[ "$confirm" =~ ^[Yy]$ ]] || { echo "已取消"; exit 0; }

# ══════════════════════════════════════════════════════════════
# 1. 系统依赖
# ══════════════════════════════════════════════════════════════
log_step "1/8  安装系统依赖"

apt-get update -qq
apt-get install -y -qq \
    git curl wget vim unzip \
    build-essential libssl-dev libffi-dev \
    python3.11 python3.11-venv python3.11-dev \
    nginx \
    > /dev/null

log_ok "基础依赖安装完成"

# Node.js 20（仅用于构建前端）
if ! command -v node &>/dev/null; then
    log_info "安装 Node.js 20..."
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - > /dev/null 2>&1
    apt-get install -y -qq nodejs > /dev/null
fi
log_ok "Node.js $(node --version) 就绪"

# ══════════════════════════════════════════════════════════════
# 2. MySQL
# ══════════════════════════════════════════════════════════════
log_step "2/8  配置 MySQL 8.0"

if ! systemctl is-active --quiet mysql 2>/dev/null; then
    log_info "安装 MySQL..."
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq mysql-server > /dev/null

    # 设置 root 密码
    mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${MYSQL_ROOT_PASSWORD}';" 2>/dev/null || \
    mysql -u root -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${MYSQL_ROOT_PASSWORD}';"

    systemctl enable mysql --quiet
    systemctl start mysql
    log_ok "MySQL 安装完成"
else
    log_ok "MySQL 已运行，跳过安装"
fi

# 创建数据库和用户
mysql -u root -p"${MYSQL_ROOT_PASSWORD}" <<SQL 2>/dev/null || log_warn "数据库可能已存在，继续..."
CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'localhost';
FLUSH PRIVILEGES;
SQL
log_ok "数据库 ${DB_NAME} 就绪"

# ══════════════════════════════════════════════════════════════
# 3. 定位项目目录
# ══════════════════════════════════════════════════════════════
log_step "3/8  定位项目"

# 脚本自身所在目录即项目根目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$SCRIPT_DIR" != "$PROJECT_DIR" ]]; then
    log_info "复制项目到 $PROJECT_DIR ..."
    mkdir -p "$PROJECT_DIR"
    # 只在目标与源不同时复制
    rsync -a --exclude='.venv' --exclude='node_modules' --exclude='__pycache__' \
          --exclude='*.pyc' --exclude='.git' \
          "${SCRIPT_DIR}/" "${PROJECT_DIR}/"
    log_ok "项目已同步到 $PROJECT_DIR"
else
    log_ok "当前目录即项目目录：$PROJECT_DIR"
fi

cd "$PROJECT_DIR"

# ══════════════════════════════════════════════════════════════
# 4. Python 虚拟环境 + 依赖
# ══════════════════════════════════════════════════════════════
log_step "4/8  配置 Python 环境"

if [[ ! -d ".venv" ]]; then
    python3.11 -m venv .venv
    log_ok "虚拟环境创建完成"
fi

source .venv/bin/activate
pip install --quiet --upgrade pip
pip install --quiet -r backend/requirements.txt
log_ok "Python 依赖安装完成"

# ══════════════════════════════════════════════════════════════
# 5. 生成 .env
# ══════════════════════════════════════════════════════════════
log_step "5/8  写入环境配置"

# 生成随机 JWT 密钥
JWT_SECRET=$(python3 -c "import secrets; print(secrets.token_hex(32))")

cat > backend/.env <<ENV
# ── LLM ────────────────────────────────────────────────────
LLM_API_KEY=${LLM_API_KEY}
LLM_MODEL=${LLM_MODEL}
LLM_EXPERT_MODEL=${LLM_EXPERT_MODEL}
LLM_INTENT_MODEL=${LLM_INTENT_MODEL}
LLM_BASE_URL=${LLM_BASE_URL}
LLM_TIMEOUT=${LLM_TIMEOUT}

# ── StarRocks ───────────────────────────────────────────────
STARROCKS_HOST=${SR_HOST}
STARROCKS_PORT=${SR_PORT}
STARROCKS_USER=${SR_USER}
STARROCKS_PASSWORD=${SR_PASSWORD}
STARROCKS_DATABASE=${SR_DATABASE}

# ── JWT ────────────────────────────────────────────────────
JWT_SECRET_KEY=${JWT_SECRET}

# ── MySQL ──────────────────────────────────────────────────
MYSQL_HOST=${DB_HOST:-localhost}
MYSQL_PORT=${DB_PORT:-3306}
MYSQL_USER=${DB_USER}
MYSQL_PASSWORD=${DB_PASSWORD}
MYSQL_DATABASE=${DB_NAME}

# ── Qdrant（本地模式）──────────────────────────────────────
QDRANT_MODE=local
QDRANT_LOCAL_PATH=./data/qdrant

# ── OpenLineage（关闭）─────────────────────────────────────
OPENLINEAGE_ENABLED=false

# ── 其他 ───────────────────────────────────────────────────
DEBUG=false
ENV

log_ok ".env 配置写入完成"

# 初始化数据库表结构
log_info "初始化数据库表结构..."
cd "$PROJECT_DIR"
python3 scripts/init_memory_db.py 2>/dev/null || log_warn "init_memory_db 跳过（可能已初始化）"

# 创建 admin 账号
log_info "创建管理员账号 ${ADMIN_USERNAME}..."
python3 scripts/create_admin.py \
    --username "${ADMIN_USERNAME}" \
    --password "${ADMIN_PASSWORD}" \
    --email    "${ADMIN_EMAIL}" \
    2>/dev/null || log_warn "admin 账号可能已存在，跳过"

log_ok "管理员账号就绪"

# ══════════════════════════════════════════════════════════════
# 6. 构建前端
# ══════════════════════════════════════════════════════════════
log_step "6/8  构建前端"

cd "$PROJECT_DIR/frontend"

# API 地址留空（同域请求，Nginx 代理）
echo "VITE_API_BASE=" > .env.production

npm install --silent
npm run build
log_ok "前端构建完成 → frontend/dist/"

cd "$PROJECT_DIR"

# ══════════════════════════════════════════════════════════════
# 7. Nginx
# ══════════════════════════════════════════════════════════════
log_step "7/8  配置 Nginx"

cat > /etc/nginx/sites-available/datapilot <<NGINX
upstream datapilot_backend {
    server 127.0.0.1:${APP_PORT};
    keepalive 32;
}

server {
    listen 80;
    server_name ${SERVER_NAME};

    gzip on;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml;
    gzip_min_length 1024;

    # SSE 流式接口：必须关闭缓冲
    location /api/chat/stream {
        proxy_pass         http://datapilot_backend;
        proxy_http_version 1.1;
        proxy_set_header   Host              \$host;
        proxy_set_header   X-Real-IP         \$remote_addr;
        proxy_set_header   X-Forwarded-For   \$proxy_add_x_forwarded_for;
        proxy_set_header   Connection        '';
        proxy_buffering    off;
        proxy_cache        off;
        proxy_read_timeout 180s;
        proxy_send_timeout 180s;
        add_header X-Accel-Buffering no;
    }

    # 其他 API
    location /api/ {
        proxy_pass         http://datapilot_backend;
        proxy_http_version 1.1;
        proxy_set_header   Host            \$host;
        proxy_set_header   X-Real-IP       \$remote_addr;
        proxy_set_header   X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_read_timeout 60s;
    }

    location /health {
        proxy_pass http://datapilot_backend;
        proxy_read_timeout 10s;
    }

    location ~ ^/(docs|redoc|openapi.json) {
        proxy_pass http://datapilot_backend;
    }

    # Vue SPA 静态文件
    root ${PROJECT_DIR}/frontend/dist;
    index index.html;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location ~* \.(js|css|woff2?|ttf|svg|png|jpg|ico)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
        try_files \$uri =404;
    }

    add_header X-Frame-Options         "SAMEORIGIN"    always;
    add_header X-Content-Type-Options  "nosniff"       always;
    add_header Referrer-Policy         "strict-origin"  always;
}
NGINX

# 启用站点
ln -sf /etc/nginx/sites-available/datapilot /etc/nginx/sites-enabled/datapilot
rm -f /etc/nginx/sites-enabled/default

nginx -t && systemctl reload nginx
log_ok "Nginx 配置完成"

# ══════════════════════════════════════════════════════════════
# 8. systemd 服务
# ══════════════════════════════════════════════════════════════
log_step "8/8  注册系统服务"

mkdir -p /var/log/datapilot

cat > /etc/systemd/system/datapilot.service <<SERVICE
[Unit]
Description=数仓助手
After=network.target mysql.service
Wants=mysql.service

[Service]
Type=exec
User=root
WorkingDirectory=${PROJECT_DIR}/backend
Environment="PATH=${PROJECT_DIR}/.venv/bin:/usr/local/bin:/usr/bin:/bin"
ExecStart=${PROJECT_DIR}/.venv/bin/gunicorn main:app \\
    --worker-class uvicorn.workers.UvicornWorker \\
    --workers ${APP_WORKERS} \\
    --bind 127.0.0.1:${APP_PORT} \\
    --timeout 120 \\
    --keep-alive 5 \\
    --log-level info \\
    --access-logfile /var/log/datapilot/access.log \\
    --error-logfile /var/log/datapilot/error.log
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable datapilot --quiet
systemctl restart datapilot

# 等待启动
sleep 3
if systemctl is-active --quiet datapilot; then
    log_ok "后端服务启动成功"
else
    log_warn "服务启动异常，查看日志：journalctl -u datapilot -n 30"
fi

# ══════════════════════════════════════════════════════════════
# 完成
# ══════════════════════════════════════════════════════════════
echo ""
echo -e "${BOLD}${GREEN}╔══════════════════════════════════════════╗"
echo -e "║           部署完成！                     ║"
echo -e "╚══════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${CYAN}访问地址：${NC}  http://$(curl -s ifconfig.me 2>/dev/null || echo '服务器IP')"
echo -e "  ${CYAN}管理账号：${NC}  ${ADMIN_USERNAME} / ${ADMIN_PASSWORD}"
echo -e "  ${CYAN}健康检查：${NC}  curl http://localhost/health"
echo ""
echo -e "  ${YELLOW}常用命令：${NC}"
echo -e "    查看日志：  journalctl -u datapilot -f"
echo -e "    重启后端：  systemctl restart datapilot"
echo -e "    查看状态：  systemctl status datapilot"
echo -e "    更新部署：  bash ${PROJECT_DIR}/update.sh"
echo ""
