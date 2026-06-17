# 数仓智能血缘分析系统 — 上线部署指南

> 本文档指导如何在生产环境中部署和运行系统。适用于 **MySQL + Redis + AsyncLLM + 多 Worker 模式**。

---

## 📋 目录

1. [系统要求](#系统要求)
2. [环境准备](#环境准备)
3. [数据库配置](#数据库配置)
4. [应用配置](#应用配置)
5. [启动系统](#启动系统)
6. [验证与监控](#验证与监控)
7. [故障排查](#故障排查)
8. [性能调优](#性能调优)
9. [备份与恢复](#备份与恢复)

---

## 系统要求

### 硬件

| 资源 | 要求 | 说明 |
|------|------|------|
| **CPU** | 4 核及以上 | 4 workers × uvicorn，建议 8 核 |
| **内存** | 8GB 以上 | 应用 + MySQL + Redis，建议 16GB |
| **磁盘** | 50GB 以上 | 操作系统 + 数据库 + ChromaDB 向量库 |
| **网络** | 稳定的互联网连接 | LLM API 调用（Qwen/Gemini 等）|

### 软件

| 组件 | 版本 | 备注 |
|------|------|------|
| **Python** | 3.10+ | 官方推荐 3.11 或 3.12 |
| **MySQL** | 8.0+ | 字符集 utf8mb4 |
| **Redis** | 6.0+ | 用于缓存 DDL + 会话上下文 |
| **Linux** | Ubuntu 22.04 LTS / CentOS 8+ | 生产推荐 |

### 网络访问

| 目标 | 端口 | 用途 |
|------|------|------|
| **LLM API** | 443 | OpenAI 兼容接口（Qwen/Gemini/DeepSeek） |
| **MySQL** | 3306 | 会话存储 |
| **Redis** | 6379 | 缓存 |

---

## 环境准备

### Step 1: 安装 Python 依赖

#### 1.1 更新系统包

```bash
# Ubuntu/Debian
sudo apt update && sudo apt upgrade -y
sudo apt install -y python3.11 python3.11-venv python3.11-dev \
    build-essential git curl wget

# CentOS/RHEL
sudo yum install -y python3.11 python3.11-devel gcc git curl wget
```

#### 1.2 创建 Python 虚拟环境

```bash
# 使用 Python 3.11
python3.11 -m venv venv

# 激活虚拟环境
source venv/bin/activate

# 升级 pip
pip install --upgrade pip setuptools wheel
```

#### 1.3 安装项目依赖

```bash
cd /path/to/db_nl2sql

# 安装所有依赖（包括新增的 aiomysql, SQLAlchemy, redis, gunicorn）
pip install -r backend/requirements.txt

# 验证关键依赖
python -c "import aiomysql, sqlalchemy, redis, gunicorn; print('✓ 所有依赖安装成功')"
```

### Step 2: 安装系统级服务（可选，推荐）

#### 2.1 使用 systemd 管理应用（Linux）

创建 systemd 服务文件 `/etc/systemd/system/nl2sql.service`：

```ini
[Unit]
Description=NL2SQL Data Lineage System
After=network.target mysql.service redis.service
Wants=mysql.service redis.service

[Service]
Type=notify
User=nl2sql
WorkingDirectory=/opt/db_nl2sql
Environment="PATH=/opt/db_nl2sql/venv/bin"
ExecStart=/opt/db_nl2sql/venv/bin/gunicorn backend.main:app \
    --workers 4 \
    --worker-class uvicorn.workers.UvicornWorker \
    --bind 0.0.0.0:8000 \
    --log-level info \
    --access-logfile /var/log/nl2sql/access.log \
    --error-logfile /var/log/nl2sql/error.log
Restart=always
RestartSec=10
StandardOutput=append:/var/log/nl2sql/app.log
StandardError=append:/var/log/nl2sql/error.log

[Install]
WantedBy=multi-user.target
```

创建日志目录和用户：

```bash
# 创建 nl2sql 用户
sudo useradd -m -s /bin/bash nl2sql 2>/dev/null || true

# 创建日志目录
sudo mkdir -p /var/log/nl2sql
sudo chown nl2sql:nl2sql /var/log/nl2sql
sudo chmod 755 /var/log/nl2sql

# 复制代码到 /opt
sudo mkdir -p /opt/db_nl2sql
sudo cp -r /path/to/db_nl2sql/* /opt/db_nl2sql/
sudo chown -R nl2sql:nl2sql /opt/db_nl2sql

# 启用服务
sudo systemctl daemon-reload
sudo systemctl enable nl2sql
sudo systemctl start nl2sql

# 查看状态
sudo systemctl status nl2sql
```

---

## 数据库配置

### Step 1: MySQL 部署

#### 1.1 本地部署（Docker 推荐）

```bash
# 启动 MySQL 容器
docker run -d \
  --name nl2sql-mysql \
  -p 3306:3306 \
  -e MYSQL_ROOT_PASSWORD=your_secure_password \
  -e MYSQL_DATABASE=nl2sql \
  -e MYSQL_CHARSET=utf8mb4 \
  -v mysql-data:/var/lib/mysql \
  -v /path/to/mysql-init:/docker-entrypoint-initdb.d \
  mysql:8.0

# 验证连接
mysql -h 127.0.0.1 -u root -p -e "SELECT 1"
```

#### 1.2 云托管（推荐用于生产）

- **AWS RDS for MySQL**：区域选择就近，启用 Multi-AZ
- **阿里云 RDS**：选择高可用版本，配置自动备份
- **Google Cloud SQL**：选择 MySQL 8.0，启用自动备份

连接字符串示例：
```
mysql+aiomysql://root:password@your-rds-endpoint:3306/nl2sql
```

#### 1.3 初始化数据库

应用启动时会自动创建表（SQLAlchemy ORM）。如需手动创建：

```sql
-- 连接到 MySQL
mysql -h your-host -u root -p nl2sql

-- 应用会在首次启动时自动执行，无需手动创建
-- 如需验证表结构，可运行：
SHOW TABLES;
DESC sessions;
DESC messages;
DESC lineage_patches;
```

### Step 2: Redis 部署

#### 2.1 本地部署（Docker）

```bash
# 启动 Redis 容器
docker run -d \
  --name nl2sql-redis \
  -p 6379:6379 \
  -v redis-data:/data \
  redis:7 \
  redis-server \
    --appendonly yes \
    --requirepass your_redis_password

# 验证连接
redis-cli -a your_redis_password ping
# 期望输出：PONG
```

#### 2.2 云托管（推荐用于生产）

- **AWS ElastiCache for Redis**：选择多 AZ 部署，启用 RDB + AOF
- **阿里云 Redis**：选择集群版本，配置密码和防火墙
- **Google Cloud Memorystore**：选择高可用版本

连接字符串示例：
```
redis://:your_redis_password@your-redis-endpoint:6379/0
```

---

## 应用配置

### Step 1: 配置文件设置

#### 1.1 创建生产环境配置

复制配置模板并填写：

```bash
cp backend/.env.example backend/.env
# 编辑 backend/.env
```

#### 1.2 生产级 backend/.env 配置

```env
# ═══════════════════════════════════════════════════════════════
# LLM 配置（关键：需要有效的 API Key）
# ═══════════════════════════════════════════════════════════════
LLM_API_KEY=your_actual_api_key_here
LLM_MODEL=qwen-plus
LLM_BASE_URL=https://dashscope.aliyuncs.com/compatible-mode/v1
LLM_TEMPERATURE=0.1

# ═══════════════════════════════════════════════════════════════
# MySQL 配置（生产必须启用）
# ═══════════════════════════════════════════════════════════════
MYSQL_HOST=your-mysql-host.rds.aliyuncs.com  # 不要设为 sqlite
MYSQL_PORT=3306
MYSQL_USER=root
MYSQL_PASSWORD=your_secure_password
MYSQL_DATABASE=nl2sql
MYSQL_POOL_SIZE=20                           # 连接池大小

# ═══════════════════════════════════════════════════════════════
# Redis 配置（推荐启用，缓存 DDL + 会话上下文）
# ═══════════════════════════════════════════════════════════════
REDIS_HOST=your-redis-host.cache.aliyuncs.com
REDIS_PORT=6379
REDIS_PASSWORD=your_redis_password
REDIS_DB=0
REDIS_TTL_DDL=3600           # DDL 缓存 1 小时
REDIS_TTL_CONTEXT=1800       # 会话上下文缓存 30 分钟

# ═══════════════════════════════════════════════════════════════
# StarRocks 配置（离线模式推荐）
# ═══════════════════════════════════════════════════════════════
STARROCKS_HOST=localhost     # 离线模式不需要真实连接
STARROCKS_PORT=9030
STARROCKS_USER=root
STARROCKS_PASSWORD=
STARROCKS_DATABASE=dwm
STARROCKS_OFFLINE_MODE=true  # 关键：启用离线模式，不连接线上库

# ═══════════════════════════════════════════════════════════════
# 应用配置
# ═══════════════════════════════════════════════════════════════
DEBUG=false                  # 生产环境必须设为 false
APP_TITLE=数仓智能血缘分析系统
APP_VERSION=2.0.0
```

#### 1.3 配置文件权限

```bash
# 设置配置文件权限（包含敏感信息）
chmod 600 backend/.env

# 如果用 systemd，设置 nl2sql 用户可读
sudo chown nl2sql:nl2sql backend/.env
```

### Step 2: 提供离线 DDL 文件

如果使用离线模式，需要提供 DDL 文件：

#### 2.1 创建 DDL 文件

```bash
mkdir -p backend/data
```

#### 2.2 格式：backend/data/all_ddls.json

```json
{
  "dwm.dwm_user_active_1d": "CREATE TABLE `dwm_user_active_1d` (\n  `dt` date NOT NULL,\n  `dau` bitmap NOT NULL COMMENT '日活用户',\n  PRIMARY KEY (`dt`)\n) ENGINE=OLAP DUPLICATE KEY (`dt`) DISTRIBUTED BY HASH(`dt`) BUCKETS 10;",
  
  "dwd.dwd_user_event": "CREATE TABLE `dwd_user_event` (\n  `event_id` bigint NOT NULL,\n  `user_id` bigint NOT NULL,\n  `event_type` varchar(64),\n  `dt` date NOT NULL,\n  PRIMARY KEY (`event_id`, `dt`)\n) ENGINE=OLAP ...",
  
  "dim.dim_user": "CREATE TABLE `dim_user` (...) ..."
}
```

获取 DDL 的方法（在有 StarRocks 连接权限的环境运行）：

```bash
# 运行导出脚本（需要连接到 StarRocks）
python backend/scripts/export_all_ddls_tmp.py

# 生成 backend/data/all_ddls.json
# 将此文件拷贝到生产环境
scp backend/data/all_ddls.json user@prod-server:/opt/db_nl2sql/backend/data/
```

---

## 启动系统

### Step 1: 手动启动（调试用）

```bash
cd /opt/db_nl2sql
source venv/bin/activate

# 开发模式（支持热重载，单 worker）
./start.sh dev

# 生产模式（gunicorn + 4 workers）
./start.sh
```

### Step 2: 使用 systemd 启动（生产推荐）

```bash
# 启动应用
sudo systemctl start nl2sql

# 查看状态
sudo systemctl status nl2sql

# 查看日志
sudo journalctl -u nl2sql -f

# 停止应用
sudo systemctl stop nl2sql

# 重启应用
sudo systemctl restart nl2sql
```

### Step 3: 使用 Docker 启动（最简单）

#### 3.1 创建 Dockerfile

```dockerfile
FROM python:3.11-slim

WORKDIR /app

# 安装系统依赖
RUN apt-get update && apt-get install -y \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# 复制依赖文件
COPY backend/requirements.txt .

# 安装 Python 依赖
RUN pip install --no-cache-dir -r requirements.txt

# 复制应用代码
COPY . .

# 设置环境变量
ENV PYTHONUNBUFFERED=1

# 暴露端口
EXPOSE 8000

# 启动命令
CMD ["gunicorn", "backend.main:app", \
     "--workers", "4", \
     "--worker-class", "uvicorn.workers.UvicornWorker", \
     "--bind", "0.0.0.0:8000", \
     "--log-level", "info"]
```

#### 3.2 构建和运行 Docker 镜像

```bash
# 构建镜像
docker build -t nl2sql:latest .

# 运行容器
docker run -d \
  --name nl2sql-app \
  -p 8000:8000 \
  --env-file backend/.env \
  -v /opt/db_nl2sql/backend/data:/app/backend/data \
  nl2sql:latest

# 查看日志
docker logs -f nl2sql-app

# 停止容器
docker stop nl2sql-app
```

---

## 验证与监控

### Step 1: 启动后验证

#### 1.1 健康检查

```bash
# 应用基础健康检查
curl http://localhost:8000/health
# 期望返回：{"status": "ok", "version": "2.0.0"}

# 数据库连接检查
curl http://localhost:8000/health/db
# 离线模式期望：{"status": "offline", "message": "..."}
# 在线模式期望：{"status": "ok"}

# LLM 连接检查
curl http://localhost:8000/health/llm
# 期望：{"status": "ok", "response": "OK"}
```

#### 1.2 API 文档

访问 Swagger UI 查看所有 API：

```
http://your-domain:8000/docs
```

或 ReDoc：

```
http://your-domain:8000/redoc
```

### Step 2: 监控

#### 2.1 日志监控

```bash
# 查看应用日志（systemd）
sudo journalctl -u nl2sql -f --lines 100

# 查看访问日志（如配置了日志文件）
tail -f /var/log/nl2sql/access.log

# 查看错误日志
tail -f /var/log/nl2sql/error.log
```

#### 2.2 数据库监控

```bash
# MySQL 连接数
mysql -h your-host -u root -p -e "SHOW PROCESSLIST;"

# Redis 连接数和内存使用
redis-cli -a your_redis_password INFO stats
redis-cli -a your_redis_password INFO memory
```

#### 2.3 应用性能监控（推荐）

集成 Prometheus + Grafana：

```bash
# 安装 prometheus-fastapi-instrumentator
pip install prometheus-fastapi-instrumentator

# 在 backend/main.py 中添加
from prometheus_fastapi_instrumentator import Instrumentator

Instrumentator().instrument(app).expose()

# 访问 Prometheus 指标
http://localhost:8000/metrics
```

---

## 故障排查

### 问题 1: 应用启动失败

#### 症状
```
Error: ModuleNotFoundError: No module named 'aiomysql'
```

#### 解决方案
```bash
# 确保虚拟环境已激活
source venv/bin/activate

# 重新安装依赖
pip install -r backend/requirements.txt

# 验证安装
python -c "import aiomysql; print('✓ aiomysql OK')"
```

### 问题 2: MySQL 连接失败

#### 症状
```
sqlalchemy.exc.OperationalError: (aiomysql.errors.OperationalError)
(2003, "Can't connect to MySQL server")
```

#### 解决方案
```bash
# 1. 检查 MySQL 是否运行
mysql -h your-host -u root -p -e "SELECT 1;"

# 2. 检查配置是否正确
grep MYSQL_ backend/.env

# 3. 检查网络连通性
telnet your-mysql-host 3306
# 或
nc -zv your-mysql-host 3306

# 4. 检查防火墙规则
sudo ufw allow 3306/tcp
# 或
sudo firewall-cmd --add-service=mysql --permanent
```

### 问题 3: Redis 连接失败

#### 症状
```
redis.exceptions.ConnectionError: Error 111 connecting to localhost:6379
```

#### 解决方案
```bash
# 1. 检查 Redis 是否运行
redis-cli ping

# 2. 检查配置
grep REDIS_ backend/.env

# 3. 检查网络连通性
redis-cli -h your-redis-host -a your-redis-password ping

# 4. 如果 Redis 不可用，应用可继续运行（非关键依赖）
# 查看日志中是否有警告：
sudo journalctl -u nl2sql | grep -i redis
```

### 问题 4: LLM API 调用失败

#### 症状
```
Error 401: LLM 接口鉴权失败（401/403）— API Key 无效或已过期
```

#### 解决方案
```bash
# 1. 检查 API Key 是否正确
grep LLM_API_KEY backend/.env

# 2. 验证 API Key 是否过期或已禁用
# 登录 Qwen/Gemini/DeepSeek 控制台检查

# 3. 检查 LLM_BASE_URL 是否正确
grep LLM_BASE_URL backend/.env

# 示例：
# Qwen: https://dashscope.aliyuncs.com/compatible-mode/v1
# Gemini: https://generativelanguage.googleapis.com/v1beta/openai/
# DeepSeek: https://api.deepseek.com/v1

# 4. 测试 API 连接
curl -H "Authorization: Bearer $LLM_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"model":"qwen-plus","messages":[{"role":"user","content":"test"}]}' \
  https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions
```

### 问题 5: 内存占用过高

#### 症状
```
应用进程占用 > 2GB 内存
```

#### 解决方案
```bash
# 1. 检查 ChromaDB 向量库大小
du -sh backend/data/chroma

# 2. 检查 MySQL 连接池配置
grep MYSQL_POOL_SIZE backend/.env

# 3. 减少 context_window_turns（会话历史保留轮数）
# backend/config.py: context_window_turns = 5  # 从 10 降到 5

# 4. 清理老数据
# 可以定期清理 90 天前的会话
# 在 MySQL 运行：
DELETE FROM messages WHERE created_at < DATE_SUB(NOW(), INTERVAL 90 DAY);
DELETE FROM sessions WHERE updated_at < DATE_SUB(NOW(), INTERVAL 90 DAY);
```

---

## 性能调优

### 调优建议

| 项目 | 参数 | 说明 |
|------|------|------|
| **Uvicorn Workers** | `--workers 4` | 按 CPU 核心数调整（核心数-1 最优） |
| **MySQL 连接池** | `pool_size=20` | 根据并发用户数调整（用户数 × 2-3） |
| **Redis TTL** | `redis_ttl_ddl=3600` | DDL 缓存时间，可调整为 7200（2 小时） |
| **Context Window** | `context_window_turns=10` | 最多保留 N 轮对话，减小可省内存 |
| **Max Result Rows** | `MAX_RESULT_ROWS=500` | 查询结果最大行数，减小可减少网络传输 |

### 示例：高并发优化

```bash
# 针对 200+ 并发用户的配置

# start.sh 中增加 workers
--workers 8  # 8 核 CPU

# backend/.env
MYSQL_POOL_SIZE=50        # 增加连接池
REDIS_TTL_DDL=7200        # 延长缓存时间
# context_window_turns=5    # 减少历史保留
```

### 监控性能指标

```bash
# 查看系统资源使用
top -p $(pgrep -f gunicorn | head -1)

# 查看 MySQL 慢查询
mysql -h your-host -u root -p -e "
  SET GLOBAL slow_query_log = 'ON';
  SET GLOBAL slow_query_log_file = '/var/log/mysql/slow-query.log';
  SET GLOBAL long_query_time = 2;
"

# 监控 Redis 延迟
redis-cli --latency
redis-cli --latency-history

# 使用 ab 压测 API
ab -n 1000 -c 50 http://localhost:8000/health
# 期望：在 50 并发下，响应时间 < 200ms
```

---

## 备份与恢复

### Step 1: MySQL 备份

#### 1.1 自动备份（推荐）

```bash
# 创建备份脚本 /usr/local/bin/backup-mysql.sh
#!/bin/bash

BACKUP_DIR="/backups/mysql"
DATE=$(date +%Y%m%d_%H%M%S)
DB_NAME="nl2sql"

mkdir -p $BACKUP_DIR

# 备份
mysqldump -h your-host -u root -p$MYSQL_PASSWORD \
  --single-transaction \
  --quick \
  --lock-tables=false \
  $DB_NAME > $BACKUP_DIR/nl2sql_$DATE.sql

# 压缩
gzip $BACKUP_DIR/nl2sql_$DATE.sql

# 删除 7 天前的备份
find $BACKUP_DIR -name "nl2sql_*.sql.gz" -mtime +7 -delete

echo "Backup completed: $BACKUP_DIR/nl2sql_$DATE.sql.gz"
```

#### 1.2 定时备份（crontab）

```bash
# 编辑 crontab
crontab -e

# 每天凌晨 2 点备份
0 2 * * * /usr/local/bin/backup-mysql.sh >> /var/log/backup.log 2>&1

# 每周日 3 点上传到 S3（可选）
0 3 * * 0 aws s3 cp /backups/mysql/nl2sql_*.sql.gz s3://your-bucket/mysql-backups/
```

#### 1.3 恢复数据库

```bash
# 恢复备份
mysql -h your-host -u root -p nl2sql < /backups/mysql/nl2sql_20240115_020000.sql

# 验证恢复
mysql -h your-host -u root -p nl2sql -e "SELECT COUNT(*) FROM messages;"
```

### Step 2: Redis 备份

```bash
# RDB 快照备份（自动）
redis-cli -a your_redis_password --rdb /backups/redis/dump.rdb

# AOF 重写（可选）
redis-cli -a your_redis_password BGREWRITEAOF

# 查看备份文件
ls -lh /backups/redis/
```

### Step 3: 数据迁移（SQLite → MySQL）

如果从本地 SQLite 迁移到 MySQL：

```bash
# 1. 确保新数据库已创建
mysql -h new-host -u root -p -e "CREATE DATABASE nl2sql CHARACTER SET utf8mb4;"

# 2. 在 backend/.env 中配置新 MySQL
MYSQL_HOST=new-host
MYSQL_USER=root
MYSQL_PASSWORD=...

# 3. 启动应用，会自动创建表
./start.sh

# 4. 导出旧数据（SQLite）并导入新数据库（可选）
# SQLite 数据迁移脚本需自行编写
```

---

## 常见命令速查

### 应用管理

```bash
# 启动
sudo systemctl start nl2sql

# 停止
sudo systemctl stop nl2sql

# 重启
sudo systemctl restart nl2sql

# 查看状态
sudo systemctl status nl2sql

# 查看日志
sudo journalctl -u nl2sql -f -n 100

# 开机自启
sudo systemctl enable nl2sql

# 取消开机自启
sudo systemctl disable nl2sql
```

### 数据库管理

```bash
# 连接 MySQL
mysql -h your-host -u root -p

# 列出表
SHOW TABLES;

# 查看表结构
DESC sessions;

# 统计记录数
SELECT COUNT(*) FROM messages;

# 清理过期数据
DELETE FROM messages WHERE created_at < DATE_SUB(NOW(), INTERVAL 30 DAY);
OPTIMIZE TABLE messages;
```

### Redis 管理

```bash
# 连接 Redis
redis-cli -a your_redis_password

# 查看缓存键
KEYS "nl2sql:*"

# 查看 DDL 缓存
GET "nl2sql:ddl:all" | head -c 200

# 清空缓存
FLUSHDB

# 查看内存使用
INFO memory
```

---

## 常见问题 (FAQ)

### Q: 应用支持多少并发用户？

**A:** 根据配置不同：
- 4 workers + MySQL 连接池 (20) = **200-500 并发用户**
- 增加 workers 和 MySQL 连接池可支持更多

### Q: 离线模式和在线模式的区别？

**A:**
| 模式 | SQL 执行 | DDL 来源 | 适用场景 |
|------|---------|---------|---------|
| 离线 | 仅语法检查 | 本地文件 | 开发 / 安全生产 |
| 在线 | 真实执行 | StarRocks | 数据分析 |

### Q: 为什么需要 Redis？

**A:**
- 缓存 DDL，避免重复读文件
- 缓存会话上下文，减少数据库查询
- Redis 故障时应用可继续运行（日志会警告）

### Q: 如何更新 DDL 文件？

**A:**
```bash
# 1. 在有 StarRocks 连接权限的环境运行
python backend/scripts/export_all_ddls_tmp.py

# 2. 将新的 all_ddls.json 上传到服务器
scp backend/data/all_ddls.json user@prod:/opt/db_nl2sql/backend/data/

# 3. 调用 API 重新加载 DDL
curl -X POST "http://localhost:8000/api/lineage/training/load-file-ddl"

# Redis 缓存会自动更新
```

### Q: 如何监控应用性能？

**A:**
```bash
# 查看日志中的关键指标
tail -f /var/log/nl2sql/access.log | grep "200\|400\|500"

# 监控 MySQL 连接
mysql -h your-host -u root -p -e "SHOW PROCESSLIST\G" | grep nl2sql

# 监控 Redis
redis-cli -a your_redis_password INFO stats | grep "total_commands_processed"
```

### Q: 应用宕机如何恢复？

**A:**
```bash
# systemd 会自动重启（RestartSec=10）
# 查看重启日志
sudo journalctl -u nl2sql --since "5 minutes ago"

# 手动重启
sudo systemctl restart nl2sql

# 检查依赖服务是否正常
mysql -h your-host -u root -p -e "SELECT 1;"
redis-cli -a your_redis_password ping
```

---

## 支持和反馈

| 项目 | 地址 |
|------|------|
| **问题报告** | https://github.com/your-org/db_nl2sql/issues |
| **文档** | `/Users/mac/Desktop/code/db_nl2sql/CLAUDE_ADVANCED.md` |
| **快速参考** | `/Users/mac/Desktop/code/db_nl2sql/QUICK_REFERENCE.md` |

---

**部署完成！系统已准备好接收用户流量。** 🚀
