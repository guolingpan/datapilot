#!/usr/bin/env bash
# DataPilot production deployment entrypoint.
# Secrets are supplied by the host environment or a root-readable env file.

set -euo pipefail
umask 077

die() { printf 'ERROR: %s\n' "$1" >&2; exit 1; }
info() { printf '==> %s\n' "$1"; }

[[ ${EUID} -eq 0 ]] || die "请使用 root 执行 deploy.sh"

PROJECT_DIR="${PROJECT_DIR:-/opt/datapilot}"
APP_PORT="${APP_PORT:-8000}"
APP_WORKERS="${APP_WORKERS:-2}"
SERVER_NAME="${SERVER_NAME:-_}"
DATAPILOT_ENV_FILE="${DATAPILOT_ENV_FILE:-/etc/datapilot/datapilot.env}"

[[ -f "$DATAPILOT_ENV_FILE" ]] || die "缺少部署配置：$DATAPILOT_ENV_FILE"
[[ $(stat -c '%a' "$DATAPILOT_ENV_FILE") =~ ^(400|600)$ ]] \
  || die "$DATAPILOT_ENV_FILE 权限必须为 400 或 600"

set -a
# shellcheck disable=SC1090
source "$DATAPILOT_ENV_FILE"
set +a

for required_name in \
  JWT_SECRET_KEY LLM_API_KEY LLM_BASE_URL \
  STARROCKS_HOST STARROCKS_USER STARROCKS_PASSWORD; do
  [[ -n "${!required_name:-}" ]] || die "缺少必填配置：$required_name"
done

[[ "$STARROCKS_USER" != "root" ]] || die "生产环境禁止使用 StarRocks root 账号"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ "$SCRIPT_DIR" != "$PROJECT_DIR" ]]; then
  info "同步项目到 $PROJECT_DIR"
  install -d -m 0755 "$PROJECT_DIR"
  rsync -a --delete \
    --exclude='.git' --exclude='.venv' --exclude='node_modules' \
    --exclude='backend/.env' --exclude='backend/data/sessions.db' \
    --exclude='backend/data/chroma' --exclude='backend/data/qdrant' \
    "$SCRIPT_DIR/" "$PROJECT_DIR/"
fi

cd "$PROJECT_DIR"

info "创建 Python 3.11 环境"
python3.11 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r backend/requirements.txt
.venv/bin/python -m pip check

info "构建前端"
(
  cd frontend
  npm ci
  VITE_API_BASE= npm run build
)

info "安装后端配置"
install -d -m 0700 "$PROJECT_DIR/backend"
install -m 0600 "$DATAPILOT_ENV_FILE" "$PROJECT_DIR/backend/.env"

info "安装 systemd 服务"
cat >/etc/systemd/system/datapilot.service <<SERVICE
[Unit]
Description=DataPilot API
After=network.target

[Service]
Type=exec
User=root
WorkingDirectory=${PROJECT_DIR}
Environment=DATAPILOT_ENV=production
EnvironmentFile=${DATAPILOT_ENV_FILE}
ExecStart=${PROJECT_DIR}/.venv/bin/gunicorn backend.main:app --worker-class uvicorn.workers.UvicornWorker --workers ${APP_WORKERS} --bind 127.0.0.1:${APP_PORT} --timeout 180 --access-logfile - --error-logfile -
Restart=always
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
SERVICE

info "安装 Nginx 配置"
cat >/etc/nginx/sites-available/datapilot <<NGINX
upstream datapilot_backend { server 127.0.0.1:${APP_PORT}; }
server {
  listen 80;
  server_name ${SERVER_NAME};
  root ${PROJECT_DIR}/frontend/dist;
  index index.html;

  location /api/chat/stream {
    proxy_pass http://datapilot_backend;
    proxy_http_version 1.1;
    proxy_buffering off;
    proxy_cache off;
    proxy_read_timeout 180s;
    add_header X-Accel-Buffering no;
  }
  location /api/ {
    proxy_pass http://datapilot_backend;
    proxy_http_version 1.1;
    proxy_read_timeout 90s;
  }
  location /health { proxy_pass http://datapilot_backend; }
  location / { try_files \$uri \$uri/ /index.html; }

  add_header X-Frame-Options SAMEORIGIN always;
  add_header X-Content-Type-Options nosniff always;
  add_header Referrer-Policy strict-origin always;
}
NGINX

ln -sfn /etc/nginx/sites-available/datapilot /etc/nginx/sites-enabled/datapilot
nginx -t
systemctl daemon-reload
systemctl enable --now datapilot
systemctl reload nginx

info "部署完成。凭据未写入脚本或终端输出。"
