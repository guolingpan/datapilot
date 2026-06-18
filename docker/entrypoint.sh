#!/bin/bash
set -e

echo "▶ 初始化数据库表结构..."
python /scripts/init_memory_db.py || echo "  (已初始化，跳过)"

echo "▶ 启动应用..."
exec gunicorn backend.main:app \
    --worker-class uvicorn.workers.UvicornWorker \
    --workers "${APP_WORKERS:-2}" \
    --bind 0.0.0.0:8000 \
    --timeout 120 \
    --keep-alive 5 \
    --log-level info \
    --access-logfile - \
    --error-logfile -
