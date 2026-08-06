/**
 * Shared data interfaces for the lineage graph components.
 * Extracted from LineageExplorer.vue to allow reuse across sub-components.
 */

export interface GraphNode {
  id: string
  node_type: string
  name: string
  layer?: string
  description?: string
  meta_json?: string
}

export interface GraphEdge {
  source_id: string
  target_id: string
  edge_type?: string
  label?: string
}

/** Renderer-neutral graph model shared by chat preview and full explorer. */
export interface UnifiedLineageNode {
  id: string
  name: string
  nodeType: string
  layer?: string
  description?: string
  isTarget?: boolean
}

export interface UnifiedLineageEdge {
  sourceId: string
  targetId: string
  label?: string
  edgeType?: string
}

export interface Column {
  name: string
  type: string
  comment: string
}

export interface ColChainStep {
  table_id: string
  table_name: string
  node_type: string
  layer?: string
  col: string
  transform_type?: string | null
  terminal: boolean
  reason?: string
}

// ── Trace mode entries ────────────────────────────────────────────────────────

export type TableGroupEntry = {
  table_id: string; table_name: string
  layer?: string; node_type?: string
  col_nodes: { name: string; type: string; comment: string }[]
}

export type ColEdgeEntry = {
  source_table: string; target_table: string
  source_col: string; target_col: string; transform_type: string
}

// ── Knowledge base / metrics ─────────────────────────────────────────────────

export interface TrainingCounts { total: number; ddl: number; sql: number; doc: number }

export interface MetricEntry { table: string; layer: string; source_tables: string[]; parse_error: boolean }
