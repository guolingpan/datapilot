# 测试执行手册（TESTING）

本文档用于指导你在本地手动执行项目测试与联调验证。

## 1. 前置准备

在项目根目录执行：

```bash
cd /Users/mac/Desktop/code/db_nl2sql
```

安装后端依赖（首次或依赖更新后）：

```bash
python -m pip install -r backend/requirements.txt
```

准备环境变量：

```bash
cp backend/.env.example backend/.env
# 编辑 backend/.env，填写真实 DASHSCOPE_API_KEY 和 StarRocks 连接信息
```

---

## 2. 后端测试命令

### 2.1 全量后端测试

优先使用项目可用 Python 路径（推荐）：

```bash
/Library/Frameworks/Python.framework/Versions/3.13/bin/python3.13 -m pytest backend/tests -q
```

如果本机默认 python 环境已正确安装依赖，也可使用：

```bash
python -m pytest backend/tests -q
```

### 2.2 关键回归测试（sessions + SSE）

```bash
/Library/Frameworks/Python.framework/Versions/3.13/bin/python3.13 -m pytest backend/tests/test_sessions_api.py backend/tests/test_chat_stream_api.py -q
```

---

## 3. 启动联调与健康检查

启动后端：

```bash
python -m uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000
```

健康检查接口：

- `GET /health`
- `GET /health/db`
- `GET /health/llm`

示例：

```bash
curl http://localhost:8000/health
curl http://localhost:8000/health/db
curl http://localhost:8000/health/llm
```

---

## 4. 常见执行顺序（建议）

1. 先跑关键回归（sessions + SSE）
2. 再跑全量 `backend/tests`
3. 启动后端后检查 `/health`、`/health/db`、`/health/llm`
4. 前端联调验证 SSE 与图表/血缘展示

---

## 5. 当前覆盖重点（已补齐）

- `backend/tests/test_sessions_api.py`
  - 覆盖：创建/查询/更新/删除会话 + 404 路径 + 消息列表查询
- `backend/tests/test_chat_stream_api.py`
  - 覆盖：session 不存在返回 404、正常 SSE 返回 `text/event-stream`
