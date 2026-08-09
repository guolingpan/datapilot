# DataPilot 部署指南

## 环境信息

| 项目 | 值 |
|------|-----|
| 服务器 | 腾讯云 TencentOS Server 4.4 |
| 主机名 | bigdata-datapilot |
| 部署目录 | `/opt/datapilot` |
| 代码仓库 | `https://gitlab.colff.team/dataware/datapilot.git` |

---

## 架构说明

所有服务通过 Docker Compose 管理，无需单独安装 MySQL / Redis / Neo4j。

```
用户请求
  ↓
前端容器 (Vue + Nginx :80)
  ↓ 代理 /api/
后端容器 (FastAPI :8000)
  ↓
MySQL / Redis / Neo4j / Qdrant(内嵌) / StarRocks(外部)
```

---

## 一次性初始化步骤（已完成）

- [x] 安装 git、Docker
- [x] 配置 Docker 国内镜像源（腾讯云）
- [x] 克隆代码到 `/opt/datapilot`
- [x] 配置 `.env` 文件
- [x] 执行 `docker compose up -d --build`（首次构建，耗时较长）

---

## 当前状态：等待首次构建完成

查看构建/启动进度：

```bash
docker compose ps
docker compose logs -f
```

构建完成后所有容器状态应为 `running`：

```
NAME                  STATUS
datapilot-db-1        running
datapilot-redis-1     running
datapilot-neo4j-1     running
datapilot-backend-1   running
datapilot-frontend-1  running
```

---

## 下一步：验证服务正常

```bash
# 健康检查
curl http://localhost/health

# 查看各服务日志
docker compose logs backend
docker compose logs frontend
docker compose logs db
```

---

## 下一步：配置 GitLab CI/CD 自动部署

每次 push 代码后自动构建部署，无需手动上服务器。

### 1. 在服务器安装 GitLab Runner

```bash
curl -L "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.rpm.sh" | bash
dnf install -y gitlab-runner
usermod -aG docker gitlab-runner
```

### 2. 注册 Runner

GitLab 项目 → Settings → CI/CD → Runners → 复制 Registration token

```bash
gitlab-runner register
# URL: https://gitlab.colff.team
# Token: 粘贴复制的 token
# Tags: datapilot
# Executor: shell
```

```bash
systemctl enable --now gitlab-runner
```

### 3. 在 GitLab 配置 CI/CD 变量

GitLab 项目 → Settings → CI/CD → Variables，添加：

| 变量名 | 说明 |
|--------|------|
| `TCR_REGISTRY` | 镜像仓库地址（如用腾讯云 TCR） |
| `TCR_USERNAME` | 仓库登录用户名 |
| `TCR_PASSWORD` | 仓库登录密码（勾选 Masked） |

> 当前为服务器本地构建模式，暂不需要镜像仓库，CI/CD 配置后续完善。

---

## 日常运维操作

```bash
cd /opt/datapilot

# 查看服务状态
docker compose ps

# 查看日志
docker compose logs -f backend
docker compose logs -f frontend

# 重启某个服务
docker compose restart backend

# 更新代码并重启
git pull && docker compose up -d --build

# 停止所有服务
docker compose down

# 健康检查
curl http://localhost/health
```

---

## 数据备份

```bash
# 备份 MySQL
docker exec datapilot-db-1 mysqldump \
  -uroot -p$MYSQL_ROOT_PASSWORD $DB_NAME > backup_$(date +%Y%m%d).sql
```

---

## 常见问题

**容器启动失败**
```bash
docker compose logs <服务名>   # 查看具体报错
```

**拉不到镜像**
```bash
# 检查 Docker 镜像源配置
cat /etc/docker/daemon.json
systemctl restart docker
```

**端口 80 被占用**
```bash
lsof -i :80   # 查看占用进程
```
