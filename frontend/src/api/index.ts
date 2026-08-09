import type { Session, Message, SessionMode } from '@/types'
import { getOrCreateUserId } from '@/composables/useIdentity'
import { api } from '@/composables/useApi'

// ─── Sessions ─────────────────────────────────────────────────────────────────
export const sessionApi = {
  list: (): Promise<{ sessions: Session[] }> =>
    api.get('/api/sessions').then(r => r.data),

  create: (title?: string, mode: SessionMode = 'analytics', expertId?: string, expertContext?: Record<string, unknown>): Promise<Session> =>
    api.post('/api/sessions', {
      title: title ?? '新对话',
      mode,
      user_id: getOrCreateUserId(),
      expert_id: expertId,
      expert_context: expertContext,
    }).then(r => r.data),

  rename: (id: string, title: string): Promise<Session> =>
    api.patch(`/api/sessions/${id}`, { title }).then(r => r.data),

  updateMode: (id: string, mode: SessionMode): Promise<Session> =>
    api.patch(`/api/sessions/${id}`, { mode }).then(r => r.data),

  remove: (id: string): Promise<void> =>
    api.delete(`/api/sessions/${id}`).then(() => undefined),

  messages: (
    id: string,
    params?: { limit?: number; offset?: number }
  ): Promise<{ messages: Message[]; total: number }> =>
    api.get(`/api/sessions/${id}/messages`, { params }).then(r => r.data),
}

// ─── Training ─────────────────────────────────────────────────────────────────
// Schema 训练为异步：POST 立即返回，前端轮询 status 直至 auto_ddl.running 为 false

export interface AutoDdlState {
  running: boolean
  result: { message: string; tables_found?: string[]; training_data?: Record<string, unknown> } | null
  error: string | null
}

export interface TrainingStatusResponse {
  status: string
  training_data?: Record<string, unknown>
  auto_ddl?: AutoDdlState
}

export const trainingApi = {
  /** 启动异步 Schema 训练，立即返回；需配合轮询 status 获取最终结果 */
  autoDDL: (): Promise<{ status: string; message: string; auto_ddl?: AutoDdlState }> =>
    api.post('/api/lineage/training/auto-ddl').then(r => r.data),

  status: (): Promise<TrainingStatusResponse> =>
    api.get('/api/lineage/training/status').then(r => r.data),
}

// ─── Lineage ──────────────────────────────────────────────────────────────────
import type { LineageEvent as LineageGraphPayload } from '@/types'

export interface LineagePatch {
  id: string
  source_table: string
  target_table: string
  description: string
  tool: string
  created_by: string
  created_at: string
  active: boolean
}

export interface MetricField {
  name: string
  definition: string
  expression: string
  aggregation: string
  source_fields: string[]
}

export interface TableMetricFields {
  table: string
  summary: string
  dimensions: MetricField[]
  metrics: MetricField[]
  filters: { table?: string; condition: string; meaning: string }[]
  total: number
}

export const lineageApi = {
  /** 获取指定表的 N 跳邻居子图（懒加载） */
  neighbors: (
    tableName: string,
    depth = 1,
    direction: 'upstream' | 'downstream' | 'both' = 'both',
  ): Promise<LineageGraphPayload> =>
    api
      .get(`/api/lineage/neighbors/${encodeURIComponent(tableName)}`, {
        params: { depth, direction },
      })
      .then(r => r.data),

  /** 获取所有手动血缘补丁 */
  listPatches: (activeOnly = false): Promise<{ patches: LineagePatch[]; total: number }> =>
    api.get('/api/lineage/patches', { params: { active_only: activeOnly } }).then(r => r.data),

  /** 新增手动血缘补丁 */
  createPatch: (patch: Omit<LineagePatch, 'id' | 'created_at' | 'active'>): Promise<{ status: string; patch: LineagePatch }> =>
    api.post('/api/lineage/patches', patch).then(r => r.data),

  /** 删除手动血缘补丁 */
  deletePatch: (id: string): Promise<void> =>
    api.delete(`/api/lineage/patches/${id}`).then(() => undefined),

  /** 启用/禁用补丁 */
  togglePatch: (id: string, active: boolean): Promise<void> =>
    api.patch(`/api/lineage/patches/${id}`, null, { params: { active } }).then(() => undefined),

  /** 搜索血缘图节点 (MySQL-backed persistent graph) */
  graphSearch: (q: string, limit = 20): Promise<{ nodes: { id: string; node_type: string; name: string; layer?: string; description?: string; meta_json?: string }[]; total: number }> =>
    api.get('/api/lineage/graph/search', { params: { q, limit } }).then(r => r.data),

  /** 获取节点血缘图（upstream/downstream/both） */
  graphNode: (nodeId: string, depth = 6, direction: 'upstream' | 'downstream' | 'both' = 'upstream', downstreamDepth = 1): Promise<{ nodes: { id: string; node_type: string; name: string; layer?: string; description?: string; meta_json?: string }[]; edges: { source_id: string; target_id: string; edge_type?: string; label?: string }[]; center_node_id: string }> =>
    api.get(`/api/lineage/graph/${encodeURIComponent(nodeId)}`, { params: { depth, direction, downstream_depth: downstreamDepth } }).then(r => r.data),

  /** 获取节点的直接下游（1跳，懒加载） */
  graphDownstream: (nodeId: string): Promise<{ nodes: { id: string; node_type: string; name: string; layer?: string; description?: string; meta_json?: string }[]; total: number }> =>
    api.get(`/api/lineage/graph-downstream/${encodeURIComponent(nodeId)}`).then(r => r.data),

  /** 批量获取表的列信息 */
  getColumns: (tables: string[]): Promise<Record<string, { name: string; type: string; comment: string }[]>> =>
    api.get('/api/lineage/columns', { params: { tables: tables.join(',') } }).then(r => r.data),

  /** 追溯单个字段的上游/下游血缘链 */
  getColumnLineage: (
    nodeId: string,
    col: string,
    direction: 'upstream' | 'downstream' = 'upstream',
  ): Promise<{
    node_id: string
    col: string
    direction: string
    chain: { table_id: string; table_name: string; node_type: string; layer?: string; col: string; terminal: boolean; reason?: string }[]
  }> =>
    api.get(`/api/lineage/column/${encodeURIComponent(nodeId)}`, { params: { col, direction } }).then(r => r.data),

  /** 获取字段级血缘图谱 */
  getColumnGraph: (
    nodeId: string,
    depth = 3,
  ): Promise<{
    center_node_id: string
    table_groups: {
      table_id: string
      table_name: string
      layer?: string
      node_type?: string
      col_nodes: { name: string; type: string; comment: string }[]
    }[]
    col_edges: {
      source: string
      target: string
      source_table: string
      target_table: string
      source_col: string
      target_col: string
      transform_type: 'IDENTITY' | 'AGGREGATION' | 'TRANSFORMATION'
    }[]
  }> =>
    api.get(`/api/lineage/column-graph/${encodeURIComponent(nodeId)}`, { params: { depth } }).then(r => r.data),

  /** 解析任意 SQL 提取血缘图（返回 /analyze 原始结构，前端自行映射） */
  analyzeSql: (sql: string): Promise<Record<string, unknown>> =>
    api.post('/api/lineage/analyze', { sql }).then(r => r.data),

  /** 获取指标目录（按 layer 分组） */
  metricCatalog: (layer?: string): Promise<{
    total: number
    by_layer: Record<string, { table: string; layer: string; source_tables: string[]; parse_error: boolean }[]>
  }> =>
    api.get('/api/lineage/metrics/catalog', { params: layer ? { layer } : {} }).then(r => r.data),

  /** 获取单个指标表的血缘详情 */
  metricDetail: (tableName: string): Promise<{
    table: string
    lineage: Record<string, unknown>
    report_md?: string
  }> =>
    api.get(`/api/lineage/metrics/${encodeURIComponent(tableName)}`).then(r => r.data),

  /** 获取指定表承载的字段级指标、维度和计算口径 */
  metricFields: (tableName: string): Promise<TableMetricFields> =>
    api.get(`/api/lineage/metrics/${encodeURIComponent(tableName)}/fields`).then(r => r.data),
}

// ─── Governed Data Context ───────────────────────────────────────────────────
export const dataContextApi = {
  resolve: (question: string, purpose = 'warehouse_qa'): Promise<Record<string, unknown>> =>
    api.get('/api/context/resolve', { params: { question, purpose } }).then(r => r.data),
  impact: (subject: string): Promise<Record<string, unknown>> =>
    api.get(`/api/context/impact/${encodeURIComponent(subject)}`).then(r => r.data),
}

// ─── Overview ─────────────────────────────────────────────────────────────────
export interface OverviewLayer {
  name: string; label: string; color: string; desc: string; count: number; tables: string[]
}
export interface OverviewSummary {
  layers: OverviewLayer[]
  flink: { job_count: number; platform: string; jobs: { name: string; source: string; sink: string; type: string }[] }
  kafka: { topic_count: number; topics: string[]; cluster: string }
  dolphin: { offline: { count: number; online: number; schedule: string; engine: string }; realtime: { count: number; schedule: string; engine: string } }
  mysql: { source: string; sync: string }
  spark: { queue: string; engine: string; schedule: string }
  hive: { ods_tables: number; engine: string; schedule: string }
  starrocks: { fe: string; user: string }
  metadata_status: { source: string; status: 'ready' | 'partial'; version: string; synced_at: string | null; message: string }
}
export interface ServerExpert {
  id: string; name: string; domain: string; mission: string; scope: string[]
  color: string; suggested_questions: string[]
}
export const overviewApi = {
  summary: (): Promise<OverviewSummary> => api.get('/api/overview/summary').then(r => r.data),
  experts: (): Promise<{ experts: ServerExpert[] }> => api.get('/api/overview/experts').then(r => r.data),
}

// ─── Health ───────────────────────────────────────────────────────────────────
export const healthApi = {
  check: (): Promise<Record<string, unknown>> =>
    api.get('/health').then(r => r.data),
}

// ─── Admin ────────────────────────────────────────────────────────────────────
export interface AdminUser {
  id: string
  username: string
  email: string | null
  role: 'admin' | 'user'
  is_active: boolean
  created_at: string
}

export const adminApi = {
  listUsers: (): Promise<{ users: AdminUser[]; total: number }> =>
    api.get('/api/admin/users').then(r => r.data),

  createUser: (data: { username: string; password: string; email?: string; role?: string }): Promise<{ message: string; user: AdminUser }> =>
    api.post('/api/admin/users', data).then(r => r.data),

  updateUser: (id: string, data: { role?: string; is_active?: boolean }): Promise<AdminUser> =>
    api.patch(`/api/admin/users/${id}`, data).then(r => r.data),

  deleteUser: (id: string): Promise<void> =>
    api.delete(`/api/admin/users/${id}`).then(() => undefined),

  kickUser: (id: string): Promise<{ message: string }> =>
    api.post(`/api/admin/users/${id}/kick`).then(r => r.data),
}
