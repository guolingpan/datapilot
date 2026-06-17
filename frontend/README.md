# Frontend（Vue 3 + Vite）

本目录是 NL2SQL + 血缘分析系统前端，负责：
- 会话列表与聊天交互
- SSE 流式展示 SQL 生成/执行过程
- 查询结果可视化（ECharts）
- 血缘图展示（G6）

## 环境要求

- Node.js 18+
- npm 9+

## 安装与启动

```bash
npm install
npm run dev
```

默认启动在 `http://localhost:3000`。

开发代理已在 `vite.config.ts` 中配置：
- `/api` -> `http://localhost:8000`
- `/health` -> `http://localhost:8000`

## 构建与预览

```bash
npm run build
npm run preview
```

## 后端联调前置

请先启动后端服务，并确保以下接口可访问：
- `/health`
- `/health/db`
- `/health/llm`

若接口异常，优先排查后端 `.env` 中数据库与 LLM 配置。
