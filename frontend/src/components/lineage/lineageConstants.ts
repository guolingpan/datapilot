/**
 * Visual config, layout constants and pure helpers for lineage rendering.
 * Extracted from LineageExplorer.vue (no reactive state — safe to share).
 */
import type { Node } from '@vue-flow/core'
import type { GraphNode, Column } from './lineageTypes'

// ── Visual config ─────────────────────────────────────────────────────────────

export const NODE_TYPE_CONFIG: Record<string, { color: string; icon: string; label: string }> = {
  mysql_db:    { color: '#f97316', icon: 'M', label: 'MySQL' },
  kafka_topic: { color: '#eab308', icon: 'K', label: 'Kafka' },
  flink_job:   { color: '#06b6d4', icon: 'F', label: 'Flink' },
  sr_table:    { color: '#6366f1', icon: 'T', label: 'StarRocks' },
  sr_view:     { color: '#8b5cf6', icon: 'V', label: 'View' },
  spark_job:   { color: '#10b981', icon: 'S', label: 'Spark' },
  hive_table:  { color: '#ec4899', icon: 'H', label: 'Hive' },
}

export const LAYER_COLORS: Record<string, string> = {
  ods: '#64748b', src: '#475569',
  dwd: '#3b82f6', dwm: '#8b5cf6',
  dws: '#10b981', ads: '#f59e0b',
  dim: '#ec4899', cms: '#14b8a6',
}

export function nodeColor(n: GraphNode): string {
  if (n.node_type === 'sr_table' || n.node_type === 'sr_view' || n.node_type === 'hive_table') {
    const layer = n.layer ?? (n.name.split('.')[0] ?? '')
    return LAYER_COLORS[layer] ?? '#6366f1'
  }
  return NODE_TYPE_CONFIG[n.node_type]?.color ?? '#6366f1'
}

export function minimapNodeColor(node: Node): string {
  const data = node.data as { layer?: string; node_type?: string; isStub?: boolean } | undefined
  if (data?.isStub) return '#1e293b'
  const layer = data?.layer ?? ''
  return LAYER_COLORS[layer] ?? NODE_TYPE_CONFIG[data?.node_type ?? '']?.color ?? '#6366f1'
}

export function isTableNode(n: GraphNode): boolean {
  return n.node_type === 'sr_table' || n.node_type === 'sr_view' || n.node_type === 'hive_table'
}

export function nodeTypeLabel(t: string): string {
  return NODE_TYPE_CONFIG[t]?.label ?? t
}

// ── Node dimensions ───────────────────────────────────────────────────────────

export const CARD_W   = 220
export const HEADER_H = 36
export const COL_H    = 24
export const MAX_COLS = 8
export const SYS_W    = 160
export const SYS_H    = 100

export function calcNodeDims(n: GraphNode, cols: Column[]): { w: number; h: number } {
  if (!isTableNode(n)) return { w: SYS_W, h: SYS_H }
  if (cols.length === 0) return { w: CARD_W, h: HEADER_H + 16 }
  const visible = Math.min(cols.length, MAX_COLS)
  const extra = cols.length > MAX_COLS ? 22 : 6
  return { w: CARD_W, h: HEADER_H + visible * COL_H + extra }
}

// ── Column transform badges ───────────────────────────────────────────────────

export function transformColor(type: string | null | undefined): string {
  if (type === 'AGGREGATION')    return '#f97316'
  if (type === 'TRANSFORMATION') return '#8b5cf6'
  return '#475569'
}

export function transformLabel(type: string | null | undefined): string {
  if (type === 'AGGREGATION')    return 'AGGREGATION'
  if (type === 'TRANSFORMATION') return 'TRANSFORMATION'
  return 'IDENTITY'
}
