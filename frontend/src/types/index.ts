// ─── Session ──────────────────────────────────────────────────────────────────
export type SessionMode = 'analytics' | 'ck2sr_modeling' | 'dw_requirement' | 'prod_support'

export const SESSION_MODE_LABELS: Record<SessionMode, string> = {
  analytics:       '数据分析',
  ck2sr_modeling:  'CK→SR 建模',
  dw_requirement:  '需求落地',
  prod_support:    '生产支持',
}

export interface Session {
  id: string
  title: string
  mode: SessionMode
  created_at: string
  updated_at: string
  message_count: number
  expert_id?: string | null
  expert_context?: Record<string, unknown> | null
}

export interface ExpertMeta {
  expertId: string
  domainTitle: string
  color: string
  questions: string[]
  context: Record<string, unknown>
}

export interface Message {
  id: string
  session_id: string
  role: 'user' | 'assistant'
  content: string
  sql?: string
  chart_type?: string
  created_at: string
}

// ─── SSE Events ───────────────────────────────────────────────────────────────
// 与后端 SSEEventType 枚举保持一致（sse_event.py）
export type SSEEventType =
  | 'thinking'       // ThinkingData
  | 'sql_generated'  // SqlGeneratedData
  | 'query_result'   // QueryResultData
  | 'lineage_config' // LineageConfigData  ← 后端实际发送的事件名
  | 'summary'        // SummaryData
  | 'expert_progress' // ExpertProgressData
  | 'error'          // ErrorData
  | 'done'           // DoneData

export interface ThinkingEvent   { text: string }
export interface SqlEvent        { sql: string; dialect: string; original_sql?: string }
export interface QueryResultEvent {
  columns: string[]
  rows: (string | number | null)[][]
  total: number      // ← 后端字段名为 total（QueryResultData.total）
  truncated: boolean
}
export interface LineageEvent     { nodes: LineageNode[]; edges: LineageEdge[]; target_table?: string }
export interface TextEvent        { text: string }
export interface ErrorEvent       { message: string; code?: string | null }
export interface DoneEvent        { intent?: string }  // ← 后端 DoneData.intent
export interface ExpertTodoEvent {
  id: string
  description: string
  status: 'pending' | 'running' | 'completed' | 'skipped' | 'failed'
  tool?: string | null
  reason?: string | null
}
export interface ExpertToolTraceEvent {
  step: number
  tool: string
  status: 'success' | 'failed' | 'rejected' | 'skipped'
  input_summary: Record<string, unknown>
  output_summary: string
  latency_ms: number
}
export interface ExpertProgressEvent {
  phase: string
  status: string
  message: string
  plan: ExpertTodoEvent[]
  tool?: ExpertToolTraceEvent | null
}
export interface ExpertProgressState {
  message: string
  plan: ExpertTodoEvent[]
  tools: ExpertToolTraceEvent[]
}

export interface SSEMessage {
  event: SSEEventType
  data: ThinkingEvent | SqlEvent | QueryResultEvent | LineageEvent | TextEvent | ErrorEvent | DoneEvent | ExpertProgressEvent
}

// ─── Chat bubble state ────────────────────────────────────────────────────────
export interface ChatBubble {
  id: string
  role: 'user' | 'assistant'
  content: string
  /** streaming / done / error */
  status: 'streaming' | 'done' | 'error'
  thinkingText?: string
  sql?: string
  originalSql?: string        // 有值时渲染 git diff 视图
  queryResult?: QueryResultEvent
  lineage?: LineageEvent
  intent?: string
  errorMsg?: string
  expertProgress?: ExpertProgressState
  timestamp: number
}

// ─── Lineage graph ────────────────────────────────────────────────────────────
export interface LineageNode {
  id: string
  label: string
  // 后端 G6Node 实际字段
  node_type?: 'table' | 'column'  // 后端字段名为 node_type
  layer?: string
  warehouse?: string
  schema_name?: string
  table_name?: string
  column_name?: string
}

export interface LineageEdge {
  source: string
  target: string
  label?: string
}
