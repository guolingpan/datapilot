<script setup lang="ts">
import { ref, computed, watch, markRaw, onMounted, onUnmounted } from 'vue'
import { VueFlow, useVueFlow, MarkerType, type Node, type Edge } from '@vue-flow/core'
import { MiniMap } from '@vue-flow/minimap'
import '@vue-flow/core/dist/style.css'
import '@vue-flow/minimap/dist/style.css'
import dagre from '@dagrejs/dagre'
import { lineageApi, trainingApi, type LineagePatch } from '@/api'
import TableCardNode from '@/components/lineage/TableCardNode.vue'
import SystemNode from '@/components/lineage/SystemNode.vue'
import ColumnGroupNode from '@/components/lineage/ColumnGroupNode.vue'

// ── Custom node types ─────────────────────────────────────────────────────────
// eslint-disable-next-line @typescript-eslint/no-explicit-any
const nodeTypes: Record<string, any> = {
  tableCard:   markRaw(TableCardNode),
  system:      markRaw(SystemNode),
  columnGroup: markRaw(ColumnGroupNode),
}

// ── Data interfaces ───────────────────────────────────────────────────────────
interface GraphNode {
  id: string
  node_type: string
  name: string
  layer?: string
  description?: string
  meta_json?: string
}

interface GraphEdge {
  source_id: string
  target_id: string
  edge_type?: string
  label?: string
}

interface Column {
  name: string
  type: string
  comment: string
}

interface ColChainStep {
  table_id: string
  table_name: string
  node_type: string
  layer?: string
  col: string
  transform_type?: string | null
  terminal: boolean
  reason?: string
}

// ── Visual config ─────────────────────────────────────────────────────────────
const NODE_TYPE_CONFIG: Record<string, { color: string; icon: string; label: string }> = {
  mysql_db:    { color: '#f97316', icon: 'M', label: 'MySQL' },
  kafka_topic: { color: '#eab308', icon: 'K', label: 'Kafka' },
  flink_job:   { color: '#06b6d4', icon: 'F', label: 'Flink' },
  sr_table:    { color: '#6366f1', icon: 'T', label: 'StarRocks' },
  sr_view:     { color: '#8b5cf6', icon: 'V', label: 'View' },
  spark_job:   { color: '#10b981', icon: 'S', label: 'Spark' },
  hive_table:  { color: '#ec4899', icon: 'H', label: 'Hive' },
}

const LAYER_COLORS: Record<string, string> = {
  ods: '#64748b', src: '#475569',
  dwd: '#3b82f6', dwm: '#8b5cf6',
  dws: '#10b981', ads: '#f59e0b',
  dim: '#ec4899', cms: '#14b8a6',
}

function nodeColor(n: GraphNode): string {
  if (n.node_type === 'sr_table' || n.node_type === 'sr_view' || n.node_type === 'hive_table') {
    const layer = n.layer ?? (n.name.split('.')[0] ?? '')
    return LAYER_COLORS[layer] ?? '#6366f1'
  }
  return NODE_TYPE_CONFIG[n.node_type]?.color ?? '#6366f1'
}

function minimapNodeColor(node: Node): string {
  const data = node.data as { layer?: string; node_type?: string; isStub?: boolean } | undefined
  if (data?.isStub) return '#1e293b'
  const layer = data?.layer ?? ''
  return LAYER_COLORS[layer] ?? NODE_TYPE_CONFIG[data?.node_type ?? '']?.color ?? '#6366f1'
}

function isTableNode(n: GraphNode): boolean {
  return n.node_type === 'sr_table' || n.node_type === 'sr_view' || n.node_type === 'hive_table'
}

function nodeTypeLabel(t: string): string {
  return NODE_TYPE_CONFIG[t]?.label ?? t
}

// ── Node dimensions ───────────────────────────────────────────────────────────
const CARD_W   = 220
const HEADER_H = 36
const COL_H    = 24
const MAX_COLS = 8
const SYS_W    = 160
const SYS_H    = 100

function calcNodeDims(n: GraphNode, cols: Column[]): { w: number; h: number } {
  if (!isTableNode(n)) return { w: SYS_W, h: SYS_H }
  if (cols.length === 0) return { w: CARD_W, h: HEADER_H + 16 }
  const visible = Math.min(cols.length, MAX_COLS)
  const extra = cols.length > MAX_COLS ? 22 : 6
  return { w: CARD_W, h: HEADER_H + visible * COL_H + extra }
}

// ── State ─────────────────────────────────────────────────────────────────────
const searchQuery   = ref('')
const searchResults = ref<GraphNode[]>([])
const searching     = ref(false)
const searchError   = ref('')

const selectedNode      = ref<GraphNode | null>(null)
const graphNodes        = ref<GraphNode[]>([])
const graphEdges        = ref<GraphEdge[]>([])
const downstreamStubs   = ref<GraphNode[]>([])
const graphLoading      = ref(false)
const graphError        = ref('')

const depthValue     = ref(2)
const downDepthValue = ref(1)
const graphDirection = ref<'upstream' | 'downstream' | 'both'>('upstream')
const activeRightTab = ref<'deps' | 'detail' | 'metrics' | 'patches'>('deps')
const copyFeedback  = ref('')
const viewMode      = ref<'table' | 'field'>('table')

const columnsCache      = ref(new Map<string, Column[]>())
const colDetailLoading  = ref(false)

// ── Column lineage ────────────────────────────────────────────────────────────
const expandedCols      = ref(new Set<string>())
const colChains         = ref(new Map<string, ColChainStep[]>())
const colChainLoading   = ref(new Set<string>())

// ── Trace mode ────────────────────────────────────────────────────────────────
type TableGroupEntry = {
  table_id: string; table_name: string
  layer?: string; node_type?: string
  col_nodes: { name: string; type: string; comment: string }[]
}
type ColEdgeEntry = {
  source_table: string; target_table: string
  source_col: string; target_col: string; transform_type: string
}

const tracingCol      = ref<string | null>(null)
const fullTableGroups = ref<TableGroupEntry[]>([])
const fullRawColEdges = ref<ColEdgeEntry[]>([])
const collapsedTables = ref<Set<string>>(new Set())

// ── History navigation ────────────────────────────────────────────────────────
const navStack   = ref<{ node: GraphNode; mode: 'table' | 'field' }[]>([])
const canGoBack  = computed(() => navStack.value.length > 0)

// ── P1: Training status ───────────────────────────────────────────────────────
interface TrainingCounts { total: number; ddl: number; sql: number; doc: number }
const trainingCounts = ref<TrainingCounts | null>(null)

async function loadTrainingStatus() {
  try {
    const res = await trainingApi.status()
    const td = res.training_data as Record<string, number> | undefined
    if (td) {
      trainingCounts.value = {
        total: (td.total as number) ?? 0,
        ddl:   (td.ddl   as number) ?? 0,
        sql:   (td.sql   as number) ?? 0,
        doc:   (td.doc   as number) ?? 0,
      }
    }
  } catch { /* silent */ }
}

// ── DDL sync training ─────────────────────────────────────────────────────────
const ddlLoading  = ref(false)
const ddlMsg      = ref('')
const ddlSuccess  = ref(true)
let   ddlPollTimer: ReturnType<typeof setInterval> | null = null

function stopDdlPoll() {
  if (ddlPollTimer != null) { clearInterval(ddlPollTimer); ddlPollTimer = null }
}
async function pollDdlStatus() {
  try {
    const res = await trainingApi.status()
    const ad = res.auto_ddl
    if (!ad || ad.running) return
    if (!ad.result && !ad.error) return
    stopDdlPoll()
    ddlLoading.value = false
    if (ad.error) { ddlMsg.value = ad.error; ddlSuccess.value = false }
    else { ddlMsg.value = ad.result?.message ?? '训练已结束'; ddlSuccess.value = true }
    loadTrainingStatus()
  } catch { /* silent */ }
}
async function triggerAutoDDL() {
  ddlLoading.value = true; ddlMsg.value = '训练中...'; ddlSuccess.value = true
  stopDdlPoll()
  try {
    const res = await trainingApi.autoDDL()
    if (res.status === 'started') {
      ddlPollTimer = setInterval(pollDdlStatus, 1500)
      await pollDdlStatus()
    } else {
      ddlMsg.value = (res as { message?: string }).message ?? '训练完成'
      ddlLoading.value = false
    }
  } catch (err: unknown) {
    stopDdlPoll(); ddlLoading.value = false
    const isTimeout = err && typeof err === 'object' && 'code' in err && (err as { code?: string }).code === 'ECONNABORTED'
    ddlMsg.value = isTimeout ? '请求超时' : '无法启动训练，请检查 StarRocks 连接'
    ddlSuccess.value = false
  }
}
onUnmounted(stopDdlPoll)

// ── P2: Metrics catalog ───────────────────────────────────────────────────────
interface MetricEntry { table: string; layer: string; source_tables: string[]; parse_error: boolean }
const metricsData      = ref<Record<string, MetricEntry[]> | null>(null)
const metricsTotal     = ref(0)
const metricsLoading   = ref(false)
const metricsSearch    = ref('')
const expandedMetric   = ref<string | null>(null)
const metricDetailData = ref<{ table: string; lineage: Record<string, unknown>; report_md?: string } | null>(null)
const metricDetailLoading = ref(false)

const filteredMetrics = computed<[string, MetricEntry[]][]>(() => {
  if (!metricsData.value) return []
  const q = metricsSearch.value.trim().toLowerCase()
  return Object.entries(metricsData.value)
    .map(([layer, entries]) => [
      layer,
      q ? entries.filter(e => e.table.toLowerCase().includes(q)) : entries,
    ] as [string, MetricEntry[]])
    .filter(([, entries]) => entries.length > 0)
})

async function loadMetrics() {
  if (metricsData.value) return
  metricsLoading.value = true
  try {
    const res = await lineageApi.metricCatalog()
    metricsData.value  = res.by_layer
    metricsTotal.value = res.total
  } catch { /* silent */ } finally {
    metricsLoading.value = false
  }
}

async function showMetricDetail(tableName: string) {
  if (expandedMetric.value === tableName) { expandedMetric.value = null; return }
  expandedMetric.value     = tableName
  metricDetailData.value   = null
  metricDetailLoading.value = true
  try {
    metricDetailData.value = await lineageApi.metricDetail(tableName)
  } catch { /* silent */ } finally {
    metricDetailLoading.value = false
  }
}

// ── P3: SQL analysis panel ────────────────────────────────────────────────────
const showSqlPanel  = ref(false)
const sqlInput      = ref('')
const sqlAnalyzing  = ref(false)
const sqlAnalyzeErr = ref('')

async function analyzeSqlInput() {
  if (!sqlInput.value.trim()) return
  sqlAnalyzing.value  = true
  sqlAnalyzeErr.value = ''
  try {
    const res = await lineageApi.analyzeSql(sqlInput.value)

    // /api/lineage/analyze 返回结构与 graphNode 不同，需要映射
    // 只保留 table 级节点（过滤 column 节点）
    type RawNode = { id: string; label: string; layer?: string; node_type: string; schema_name?: string; table_name?: string }
    type RawEdge = { source: string; target: string; edge_type?: string; label?: string }
    const rawNodes = (res as unknown as { nodes: RawNode[]; edges: RawEdge[]; target_table: string })
    const tableNodes: GraphNode[] = rawNodes.nodes
      .filter(n => n.node_type === 'table')
      .map(n => ({
        id:        n.id,
        name:      n.label ?? `${n.schema_name ?? ''}.${n.table_name ?? ''}`,
        node_type: 'sr_table',
        layer:     n.layer,
      }))
    const tableIds = new Set(tableNodes.map(n => n.id))
    const tableEdges: GraphEdge[] = rawNodes.edges
      .filter(e => tableIds.has(e.source) && tableIds.has(e.target))
      .map(e => ({ source_id: e.source, target_id: e.target, edge_type: e.edge_type }))

    if (!tableNodes.length) { sqlAnalyzeErr.value = '未解析出表级血缘关系'; return }

    // 以 target_table 对应的节点作为中心
    const centerId = tableNodes.find(n => n.name === rawNodes.target_table)?.id ?? tableNodes[0].id

    graphNodes.value      = tableNodes
    graphEdges.value      = tableEdges
    downstreamStubs.value = []
    flowNodes.value       = []
    flowEdges.value       = []
    selectedNode.value    = tableNodes.find(n => n.id === centerId) ?? tableNodes[0]
    showSqlPanel.value    = false
    viewMode.value        = 'table'
    await fetchColumnsForGraph()
    const { nodes, edges } = buildFlowGraph(tableNodes, tableEdges, centerId, [])
    flowNodes.value = nodes
    flowEdges.value = edges
    setTimeout(() => fitView({ padding: 0.12, duration: 400 }), 50)
  } catch (e: unknown) {
    sqlAnalyzeErr.value = (e as Error)?.message ?? '分析失败'
  } finally {
    sqlAnalyzing.value = false
  }
}

// ── P4: Patches management ────────────────────────────────────────────────────
const patches        = ref<LineagePatch[]>([])
const patchesLoading = ref(false)
const showPatchForm  = ref(false)
const patchSaving    = ref(false)
const newPatch       = ref({ source_table: '', target_table: '', description: '', tool: 'manual', created_by: 'admin' })

async function loadPatches() {
  patchesLoading.value = true
  try {
    const res = await lineageApi.listPatches()
    patches.value = res.patches
  } catch { /* silent */ } finally {
    patchesLoading.value = false
  }
}

async function togglePatchActive(id: string, active: boolean) {
  await lineageApi.togglePatch(id, active)
  const p = patches.value.find(p => p.id === id)
  if (p) p.active = active
}

async function removePatch(id: string) {
  await lineageApi.deletePatch(id)
  patches.value = patches.value.filter(p => p.id !== id)
}

async function submitPatch() {
  if (!newPatch.value.source_table || !newPatch.value.target_table) return
  patchSaving.value = true
  try {
    const res = await lineageApi.createPatch(newPatch.value)
    patches.value.unshift(res.patch)
    showPatchForm.value = false
    newPatch.value = { source_table: '', target_table: '', description: '', tool: 'manual', created_by: 'admin' }
  } catch { /* silent */ } finally {
    patchSaving.value = false
  }
}

function transformColor(type: string | null | undefined): string {
  if (type === 'AGGREGATION')    return '#f97316'
  if (type === 'TRANSFORMATION') return '#8b5cf6'
  return '#475569'
}

function transformLabel(type: string | null | undefined): string {
  if (type === 'AGGREGATION')    return 'AGGREGATION'
  if (type === 'TRANSFORMATION') return 'TRANSFORMATION'
  return 'IDENTITY'
}

async function traceColumn(col: string) {
  if (!selectedNode.value) return

  // Clicking the active traced col → exit trace mode
  if (tracingCol.value === col) {
    exitTraceMode()
    return
  }

  // Switching to a different col while in trace mode → exit first
  if (tracingCol.value !== null) {
    exitTraceMode()
  }

  // Show loading indicator in right panel
  expandedCols.value = new Set([col])

  // Load chain if not cached
  if (!colChains.value.has(col)) {
    colChainLoading.value = new Set([...colChainLoading.value, col])
    try {
      const res = await lineageApi.getColumnLineage(selectedNode.value.id, col, 'upstream')
      const m = new Map(colChains.value)
      m.set(col, res.chain)
      colChains.value = m
    } catch {
      const m = new Map(colChains.value)
      m.set(col, [])
      colChains.value = m
    } finally {
      const s = new Set(colChainLoading.value)
      s.delete(col)
      colChainLoading.value = s
    }
  }

  const chain = colChains.value.get(col) ?? []
  if (chain.length > 1) {
    enterTraceMode(col, chain)
  }
  // chain.length <= 1 means no upstream — right panel shows "未追踪到上游血缘"
}

function enterTraceMode(col: string, chain: ColChainStep[]) {
  tracingCol.value = col

  const miniTG: TableGroupEntry[] = chain.map(step => {
    const orig = fullTableGroups.value.find(t => t.table_id === step.table_id)
    return {
      table_id:  step.table_id,
      table_name: orig?.table_name ?? step.table_name,
      layer:     orig?.layer ?? step.layer,
      node_type: orig?.node_type ?? step.node_type ?? 'sr_table',
      col_nodes: (() => {
        const filtered = orig?.col_nodes.filter(c => c.name === step.col) ?? []
        return filtered.length > 0 ? filtered : [{ name: step.col, type: '', comment: '' }]
      })(),
    }
  })

  const miniEdges: ColEdgeEntry[] = chain.slice(1).map((step, i) => ({
    source_table:   step.table_id,
    target_table:   chain[i].table_id,
    source_col:     step.col,
    target_col:     chain[i].col,
    transform_type: chain[i].transform_type ?? 'IDENTITY',
  }))

  rawColEdges.value = miniEdges
  expandedCols.value = new Set([col])
  const { nodes } = buildColumnFlowGraph(miniTG, miniEdges, selectedNode.value!.id)
  flowNodes.value = nodes
  applyEdgeHighlight()
  setTimeout(() => fitView({ padding: 0.15, duration: 400 }), 50)
}

function exitTraceMode() {
  tracingCol.value = null
  expandedCols.value = new Set()
  rebuildFieldGraph()
}

// Reset state and fetch columns when selected node changes
watch(() => selectedNode.value?.id, () => {
  tracingCol.value      = null
  expandedCols.value    = new Set()
  colChains.value       = new Map()
  colChainLoading.value = new Set()
  if (selectedNode.value) ensureColumnsLoaded(selectedNode.value)
})

// ESC to exit trace mode
function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Escape' && tracingCol.value) exitTraceMode()
}
onMounted(() => {
  window.addEventListener('keydown', onKeydown)
  loadTrainingStatus()
  loadPatches()
})
onUnmounted(() => window.removeEventListener('keydown', onKeydown))

// ── Field highlight on canvas ─────────────────────────────────────────────────
function applyEdgeHighlight() {
  if (viewMode.value !== 'field' || rawColEdges.value.length === 0) return

  // Build set of (srcTable|srcCol|tgtTable|tgtCol) tuples from all expanded chains
  const lit = new Set<string>()
  for (const col of expandedCols.value) {
    const chain = colChains.value.get(col) ?? []
    for (let i = 1; i < chain.length; i++) {
      lit.add(`${chain[i].table_id}|${chain[i].col}|${chain[i-1].table_id}|${chain[i-1].col}`)
    }
  }

  const hasHighlight = lit.size > 0

  flowEdges.value = rawColEdges.value.map((e, i) => {
    const key = `${e.source_table}|${e.source_col}|${e.target_table}|${e.target_col}`
    const active = !hasHighlight || lit.has(key)
    const baseColor = TRANSFORM_COLORS[e.transform_type] ?? '#334155'
    const color = active ? baseColor : '#1e293b'
    return {
      id: `col-e-${i}`,
      source: e.source_table,
      target: e.target_table,
      sourceHandle: collapsedTables.value.has(e.source_table) ? 'src-_node_' : `src-${e.source_col}`,
      targetHandle: collapsedTables.value.has(e.target_table) ? 'tgt-_node_' : `tgt-${e.target_col}`,
      type: 'smoothstep',
      animated: active && e.transform_type === 'AGGREGATION',
      style: {
        stroke: color,
        strokeWidth: active && hasHighlight ? 2.5 : 1.5,
        opacity: active ? 1 : 0.12,
        transition: 'all 0.2s ease',
      },
      markerEnd: { type: MarkerType.ArrowClosed, color, width: 14, height: 14 },
      label: active && e.transform_type !== 'IDENTITY' ? e.transform_type : undefined,
      labelBgStyle: { fill: '#0f172a', fillOpacity: 0.9 },
      labelStyle: { fill: baseColor, fontSize: '9px', fontWeight: 600 },
    }
  })
}

watch([expandedCols, colChains], applyEdgeHighlight, { deep: true })

const flowNodes     = ref<Node[]>([])
const flowEdges     = ref<Edge[]>([])

// Raw col_edges from API — used to rebuild edge styles when highlight changes
const rawColEdges   = ref<{
  source_table: string; target_table: string
  source_col: string;  target_col: string
  transform_type: string
}[]>([])

const { fitView } = useVueFlow()

// ── Search ────────────────────────────────────────────────────────────────────
const searchFocused = ref(false)

async function runSearch() {
  searching.value = true
  searchError.value = ''
  try {
    const q = searchQuery.value.trim()
    const res = await lineageApi.graphSearch(q, 500)
    searchResults.value = res.nodes ?? []
  } catch (e) {
    console.error('[lineage] runSearch failed:', e)
    searchError.value = '搜索失败，请检查后端连接'
    searchResults.value = []
  } finally {
    searching.value = false
  }
}

async function onSearchFocus() {
  searchFocused.value = true
  if (searchResults.value.length === 0) runSearch()
}

let searchTimer: ReturnType<typeof setTimeout> | null = null
watch(searchQuery, () => {
  if (searchTimer) clearTimeout(searchTimer)
  searchTimer = setTimeout(runSearch, 280)
})

// Re-load graph when depth changes (debounced — fires after user stops dragging)
let depthTimer: ReturnType<typeof setTimeout> | null = null
watch(depthValue, () => {
  if (!selectedNode.value || graphDirection.value === 'downstream') return
  if (depthTimer) clearTimeout(depthTimer)
  depthTimer = setTimeout(() => {
    if (viewMode.value === 'field') loadColumnGraph(selectedNode.value!)
    else loadLineage(selectedNode.value!)
  }, 400)
})

let downDepthTimer: ReturnType<typeof setTimeout> | null = null
watch(downDepthValue, () => {
  if (!selectedNode.value || viewMode.value !== 'table' || graphDirection.value === 'upstream') return
  if (downDepthTimer) clearTimeout(downDepthTimer)
  downDepthTimer = setTimeout(() => { loadLineage(selectedNode.value!) }, 400)
})

// ── Columns fetch ─────────────────────────────────────────────────────────────
async function ensureColumnsLoaded(node: GraphNode) {
  if (!isTableNode(node) || columnsCache.value.has(node.id)) return
  colDetailLoading.value = true
  try {
    const res = await lineageApi.getColumns([node.name])
    for (const [tableName, cols] of Object.entries(res)) {
      columnsCache.value.set(`sr:${tableName}`, cols as Column[])
    }
  } catch (e) {
    console.warn('[LineageExplorer] columns fetch failed:', e)
  } finally {
    colDetailLoading.value = false
  }
}

async function fetchColumnsForGraph() {
  const needed = graphNodes.value
    .filter(n => isTableNode(n) && !columnsCache.value.has(n.id))
    .map(n => n.name)
  if (!needed.length) return
  try {
    const res = await lineageApi.getColumns(needed)
    for (const [tableName, cols] of Object.entries(res)) {
      columnsCache.value.set(`sr:${tableName}`, cols as Column[])
    }
  } catch (e) {
    console.warn('[LineageExplorer] columns fetch failed:', e)
  }
}

// ── Dagre layout ──────────────────────────────────────────────────────────────
const STUB_W = 180
const STUB_H = 52

function buildFlowGraph(
  nodes: GraphNode[],
  edges: GraphEdge[],
  centerId: string,
  stubs: GraphNode[] = [],
): { nodes: Node[]; edges: Edge[] } {
  const g = new dagre.graphlib.Graph()
  g.setGraph({ rankdir: 'LR', nodesep: 50, ranksep: 180, marginx: 40, marginy: 40 })
  g.setDefaultEdgeLabel(() => ({}))

  for (const n of nodes) {
    const cols = columnsCache.value.get(n.id) ?? []
    const { w, h } = calcNodeDims(n, cols)
    g.setNode(n.id, { width: w, height: h })
  }
  for (const s of stubs) {
    g.setNode(s.id, { width: STUB_W, height: STUB_H })
  }
  for (const e of edges) {
    g.setEdge(e.source_id, e.target_id)
  }
  for (const s of stubs) {
    g.setEdge(centerId, s.id)
  }
  dagre.layout(g)

  const fnodes: Node[] = nodes.map(n => {
    const pos = g.node(n.id)
    const cols = columnsCache.value.get(n.id) ?? []
    const { w, h } = calcNodeDims(n, cols)
    const color = nodeColor(n)
    const isCenter = n.id === centerId
    const isTable = isTableNode(n)

    return {
      id: n.id,
      type: isTable ? 'tableCard' : 'system',
      position: { x: pos.x - w / 2, y: pos.y - h / 2 },
      data: {
        id: n.id,
        name: n.name,
        node_type: n.node_type,
        layer: n.layer,
        isCenter,
        color,
        columns: cols,
        icon: NODE_TYPE_CONFIG[n.node_type]?.icon ?? '?',
        label: NODE_TYPE_CONFIG[n.node_type]?.label ?? n.node_type,
        nodeWidth: w,
        nodeHeight: h,
        onSelect: () => {
          selectedNode.value = n
          activeRightTab.value = 'detail'
        },
        onReload: () => loadColumnGraph(n),
      },
      draggable: true,
      selectable: false,
    }
  })

  const stubNodes: Node[] = stubs.map(s => {
    const pos = g.node(s.id)
    const color = nodeColor(s)
    return {
      id: s.id,
      type: 'tableCard',
      position: { x: pos.x - STUB_W / 2, y: pos.y - STUB_H / 2 },
      data: {
        id: s.id,
        name: s.name,
        node_type: s.node_type,
        layer: s.layer,
        isCenter: false,
        isStub: true,
        color,
        columns: [],
        icon: NODE_TYPE_CONFIG[s.node_type]?.icon ?? '?',
        label: NODE_TYPE_CONFIG[s.node_type]?.label ?? s.node_type,
        nodeWidth: STUB_W,
        nodeHeight: STUB_H,
        onSelect: () => loadLineage(s),
        onReload: () => loadLineage(s),
      },
      draggable: true,
      selectable: false,
    }
  })

  const fedges: Edge[] = edges.map((e, i) => ({
    id: `e-${i}`,
    source: e.source_id,
    target: e.target_id,
    type: 'smoothstep',
    animated: false,
    style: { stroke: '#2563eb', strokeWidth: 1.5 },
    markerEnd: { type: MarkerType.ArrowClosed, color: '#3b82f6', width: 16, height: 16 },
  }))

  const stubEdges: Edge[] = stubs.map((s, i) => ({
    id: `stub-e-${i}`,
    source: centerId,
    target: s.id,
    type: 'smoothstep',
    animated: false,
    style: { stroke: '#334155', strokeWidth: 1, strokeDasharray: '4 3' },
    markerEnd: { type: MarkerType.ArrowClosed, color: '#4b5563', width: 14, height: 14 },
  }))

  return { nodes: [...fnodes, ...stubNodes], edges: [...fedges, ...stubEdges] }
}

// ── Column graph layout & load ────────────────────────────────────────────────
const COL_GROUP_W      = 280
const COL_GROUP_HDR_H  = 36
const COL_GROUP_ROW_H  = 28

const TRANSFORM_COLORS: Record<string, string> = {
  IDENTITY:       '#334155',
  AGGREGATION:    '#f97316',
  TRANSFORMATION: '#8b5cf6',
}

function buildColumnFlowGraph(
  tableGroups: { table_id: string; table_name: string; layer?: string; node_type?: string; col_nodes: { name: string; type: string; comment: string }[] }[],
  colEdges: { source_table: string; target_table: string; source_col: string; target_col: string; transform_type: string }[],
  centerId: string,
  collapsed: Set<string> = new Set(),
): { nodes: Node[]; edges: Edge[] } {
  // Compute which columns have lineage per table
  const linkedByTable = new Map<string, Set<string>>()
  for (const e of colEdges) {
    if (!linkedByTable.has(e.source_table)) linkedByTable.set(e.source_table, new Set())
    if (!linkedByTable.has(e.target_table)) linkedByTable.set(e.target_table, new Set())
    linkedByTable.get(e.source_table)!.add(e.source_col)
    linkedByTable.get(e.target_table)!.add(e.target_col)
  }

  const g = new dagre.graphlib.Graph()
  g.setGraph({ rankdir: 'LR', nodesep: 80, ranksep: 260, marginx: 60, marginy: 60 })
  g.setDefaultEdgeLabel(() => ({}))

  for (const tg of tableGroups) {
    const isCol = !collapsed.has(tg.table_id)
    const rowsH = isCol ? tg.col_nodes.reduce(
      (sum, c) => sum + (c.comment ? COL_GROUP_ROW_H + 12 : COL_GROUP_ROW_H), 0
    ) : 0
    const h = isCol ? COL_GROUP_HDR_H + rowsH + 8 : COL_GROUP_HDR_H
    g.setNode(tg.table_id, { width: COL_GROUP_W, height: h })
  }
  for (const e of colEdges) {
    if (g.hasNode(e.source_table) && g.hasNode(e.target_table)) {
      g.setEdge(e.source_table, e.target_table)
    }
  }
  // If center has no col_edges (e.g. direct edge has no col_map seeded yet),
  // connect all other tables to it in Dagre so it is placed rightmost in LR layout.
  const centerHasColEdge = colEdges.some(
    e => e.source_table === centerId || e.target_table === centerId,
  )
  if (!centerHasColEdge && g.hasNode(centerId)) {
    for (const tg of tableGroups) {
      if (tg.table_id !== centerId && g.hasNode(tg.table_id)) {
        g.setEdge(tg.table_id, centerId)
      }
    }
  }
  dagre.layout(g)

  const fnodes: Node[] = tableGroups.map(tg => {
    const pos = g.node(tg.table_id)
    const isCol = !collapsed.has(tg.table_id)
    const rowsH = isCol ? tg.col_nodes.reduce(
      (sum, c) => sum + (c.comment ? COL_GROUP_ROW_H + 12 : COL_GROUP_ROW_H), 0
    ) : 0
    const h = isCol ? COL_GROUP_HDR_H + rowsH + 8 : COL_GROUP_HDR_H
    const linked = linkedByTable.get(tg.table_id) ?? new Set()
    const color = LAYER_COLORS[tg.layer ?? ''] ?? '#6366f1'
    return {
      id: tg.table_id,
      type: 'columnGroup',
      position: { x: pos.x - COL_GROUP_W / 2, y: pos.y - h / 2 },
      data: {
        table_id:  tg.table_id,
        table_name: tg.table_name,
        layer:     tg.layer,
        node_type: tg.node_type,
        isCenter:  tg.table_id === centerId,
        collapsed: collapsed.has(tg.table_id),
        color,
        nodeWidth: COL_GROUP_W,
        col_nodes: (() => {
          const mapped = tg.col_nodes.map(c => ({ ...c, hasLineage: linked.has(c.name) }))
          // Center table: surface linked columns first so related fields are immediately visible
          if (tg.table_id === centerId) {
            return [...mapped.filter(c => c.hasLineage), ...mapped.filter(c => !c.hasLineage)]
          }
          return mapped
        })(),
        onReload: () => {
          const graphNode: GraphNode = { id: tg.table_id, name: tg.table_name, node_type: tg.node_type ?? 'sr_table', layer: tg.layer }
          loadColumnGraph(graphNode)
        },
        onColClick: tg.table_id === centerId
          ? (col: string) => traceColumn(col)
          : undefined,
        onToggleCollapse: () => toggleTableCollapse(tg.table_id),
      },
      draggable: true,
      selectable: false,
    }
  })

  // Deduplicate edges between same table pair to avoid dagre layout issues
  const seenEdgePairs = new Set<string>()
  const fedges: Edge[] = colEdges
    .filter(e => g.hasNode(e.source_table) && g.hasNode(e.target_table))
    .map((e, i) => {
      const color = TRANSFORM_COLORS[e.transform_type] ?? '#334155'
      seenEdgePairs.add(`${e.source_table}→${e.target_table}`)
      return {
        id: `col-e-${i}`,
        source: e.source_table,
        target: e.target_table,
        sourceHandle: collapsed.has(e.source_table) ? 'src-_node_' : `src-${e.source_col}`,
        targetHandle: collapsed.has(e.target_table) ? 'tgt-_node_' : `tgt-${e.target_col}`,
        type: 'smoothstep',
        animated: e.transform_type === 'AGGREGATION',
        style: { stroke: color, strokeWidth: 1.5, opacity: 0.85 },
        markerEnd: { type: MarkerType.ArrowClosed, color, width: 14, height: 14 },
        label: e.transform_type !== 'IDENTITY' ? e.transform_type : undefined,
        labelBgStyle: { fill: '#0f172a', fillOpacity: 0.85 },
        labelStyle: { fill: color, fontSize: '9px', fontWeight: 600 },
      }
    })

  return { nodes: fnodes, edges: fedges }
}

async function loadColumnGraph(node: GraphNode, pushHistory = true) {
  if (pushHistory && selectedNode.value &&
      (selectedNode.value.id !== node.id || viewMode.value !== 'field')) {
    navStack.value = [...navStack.value, { node: { ...selectedNode.value }, mode: viewMode.value }]
  }
  viewMode.value = 'field'
  selectedNode.value = node
  graphLoading.value = true
  graphError.value = ''
  flowNodes.value = []
  flowEdges.value = []
  rawColEdges.value = []
  expandedCols.value = new Set()
  colChains.value = new Map()
  colChainLoading.value = new Set()
  tracingCol.value = null
  fullTableGroups.value = []
  fullRawColEdges.value = []
  collapsedTables.value = new Set()
  try {
    const res = await lineageApi.getColumnGraph(node.id, depthValue.value)
    fullTableGroups.value = res.table_groups
    fullRawColEdges.value = res.col_edges
    rawColEdges.value = res.col_edges
    // Default: center table expanded, all upstream tables collapsed
    collapsedTables.value = new Set(
      res.table_groups.map((tg: { table_id: string }) => tg.table_id).filter((id: string) => id !== node.id)
    )
    const { nodes } = buildColumnFlowGraph(res.table_groups, res.col_edges, node.id, collapsedTables.value)
    flowNodes.value = nodes
    applyEdgeHighlight()
    setTimeout(() => fitView({ padding: 0.12, duration: 400 }), 50)
  } catch {
    graphError.value = `加载 ${node.name} 字段图谱失败`
  } finally {
    graphLoading.value = false
  }
}

function rebuildFieldGraph() {
  if (!selectedNode.value || !fullTableGroups.value.length) return
  const { nodes } = buildColumnFlowGraph(
    fullTableGroups.value, fullRawColEdges.value, selectedNode.value.id, collapsedTables.value,
  )
  flowNodes.value = nodes
  rawColEdges.value = fullRawColEdges.value
  applyEdgeHighlight()
  setTimeout(() => fitView({ padding: 0.12, duration: 300 }), 50)
}

async function toggleTableCollapse(tableId: string) {
  const next = new Set(collapsedTables.value)
  if (next.has(tableId)) {
    // Expanding — fetch columns if the table has none yet
    const tg = fullTableGroups.value.find(t => t.table_id === tableId)
    if (tg && tg.col_nodes.length === 0) {
      try {
        const res = await lineageApi.getColumns([tg.table_name])
        const cols = (res[tg.table_name] ?? []) as { name: string; type: string; comment: string }[]
        fullTableGroups.value = fullTableGroups.value.map(t =>
          t.table_id === tableId ? { ...t, col_nodes: cols } : t,
        )
      } catch { /* show empty columns gracefully */ }
    }
    next.delete(tableId)
  } else {
    next.add(tableId)
  }
  collapsedTables.value = next
  rebuildFieldGraph()
}

async function goBack() {
  if (!navStack.value.length) return
  const entry = navStack.value[navStack.value.length - 1]
  navStack.value = navStack.value.slice(0, -1)
  if (entry.mode === 'table') await loadLineage(entry.node, false)
  else await loadColumnGraph(entry.node, false)
}

async function switchViewMode(mode: 'table' | 'field') {
  if (viewMode.value === mode) return
  viewMode.value = mode
  if (!selectedNode.value) return
  if (mode === 'field') {
    await loadColumnGraph(selectedNode.value)
  } else {
    await loadLineage(selectedNode.value)
  }
}

// ── Load lineage ──────────────────────────────────────────────────────────────
async function loadLineage(node: GraphNode, pushHistory = true) {
  if (pushHistory && selectedNode.value &&
      (selectedNode.value.id !== node.id || viewMode.value !== 'table')) {
    navStack.value = [...navStack.value, { node: { ...selectedNode.value }, mode: viewMode.value }]
  }
  viewMode.value = 'table'
  collapsedTables.value = new Set()
  selectedNode.value = node
  graphLoading.value = true
  graphError.value = ''
  graphNodes.value = []
  graphEdges.value = []
  downstreamStubs.value = []
  flowNodes.value = []
  flowEdges.value = []

  try {
    if (graphDirection.value === 'downstream') {
      const res = await lineageApi.graphNode(node.id, 1, 'downstream', downDepthValue.value)
      graphNodes.value = res.nodes ?? []
      graphEdges.value = res.edges ?? []
      downstreamStubs.value = []
    } else if (graphDirection.value === 'both') {
      const useDownDepth = downDepthValue.value
      const [res, downRes] = await Promise.all([
        lineageApi.graphNode(node.id, depthValue.value, 'both', useDownDepth),
        useDownDepth <= 1 ? lineageApi.graphDownstream(node.id) : Promise.resolve({ nodes: [] }),
      ])
      graphNodes.value = res.nodes ?? []
      graphEdges.value = res.edges ?? []
      downstreamStubs.value = useDownDepth <= 1 ? (downRes.nodes ?? []) : []
    } else {
      // upstream: show upstream nodes + 1-hop stubs
      const [res, downRes] = await Promise.all([
        lineageApi.graphNode(node.id, depthValue.value, 'upstream', 1),
        lineageApi.graphDownstream(node.id),
      ])
      graphNodes.value = res.nodes ?? []
      graphEdges.value = res.edges ?? []
      downstreamStubs.value = downRes.nodes ?? []
    }
    await fetchColumnsForGraph()
    const { nodes, edges } = buildFlowGraph(
      graphNodes.value, graphEdges.value, node.id, downstreamStubs.value
    )
    flowNodes.value = nodes
    flowEdges.value = edges
    setTimeout(() => fitView({ padding: 0.12, duration: 400 }), 50)
  } catch {
    graphError.value = `加载 ${node.name} 血缘失败`
  } finally {
    graphLoading.value = false
  }
}

// ── Dependent tables ──────────────────────────────────────────────────────────
const DEP_LAYER_ORDER = ['mysql_db', 'kafka_topic', 'flink_job', 'ods', 'src', 'dwd', 'dim', 'dwm', 'dws', 'ads', 'cms']

const depGroups = computed(() => {
  if (!graphNodes.value.length) return {}
  const centerId = selectedNode.value?.id
  const groups: Record<string, GraphNode[]> = {}
  for (const node of graphNodes.value) {
    if (node.id === centerId) continue
    const key = node.layer ?? node.node_type
    if (!groups[key]) groups[key] = []
    groups[key].push(node)
  }
  return groups
})

const sortedDepGroups = computed(() =>
  Object.entries(depGroups.value).sort(([a], [b]) => {
    const ai = DEP_LAYER_ORDER.indexOf(a)
    const bi = DEP_LAYER_ORDER.indexOf(b)
    return (ai === -1 ? 99 : ai) - (bi === -1 ? 99 : bi)
  })
)

const allDepNames = computed(() =>
  Object.values(depGroups.value).flat().map(n => n.name).join('\n')
)

async function copyText(text: string) {
  try {
    await navigator.clipboard.writeText(text)
    copyFeedback.value = '已复制'
    setTimeout(() => { copyFeedback.value = '' }, 1500)
  } catch {
    copyFeedback.value = '复制失败'
  }
}

function parsedMeta(node: GraphNode): Record<string, unknown> {
  if (!node.meta_json) return {}
  try { return JSON.parse(node.meta_json) } catch { return {} }
}
</script>

<template>
  <div class="flex h-full bg-slate-900 text-slate-200 overflow-hidden">

    <!-- ── Left: Search panel ─────────────────────────────────────────────────── -->
    <div class="w-60 shrink-0 border-r border-slate-700 flex flex-col bg-slate-800/60">
      <div class="px-4 py-3 border-b border-slate-700">
        <h2 class="text-sm font-semibold text-white">血缘探索器</h2>
        <p class="text-[10px] text-slate-500 mt-0.5">搜索表 / Topic / Job</p>
      </div>

      <!-- Search input -->
      <div class="px-3 py-2.5 border-b border-slate-700">
        <div class="relative">
          <input
            v-model="searchQuery"
            placeholder="搜索表 / 关键词..."
            class="w-full bg-slate-900 border border-slate-600 focus:border-blue-500 rounded-lg px-3 py-2 text-sm text-white placeholder-slate-500 outline-none transition-colors"
            @focus="onSearchFocus"
            @blur="searchFocused = false"
          />
          <svg v-if="searching" class="absolute right-3 top-2.5 w-4 h-4 animate-spin text-slate-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
          </svg>
          <svg v-else class="absolute right-3 top-2.5 w-4 h-4 text-slate-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
          </svg>
        </div>
        <p v-if="searchError" class="text-xs text-red-400 mt-1.5">{{ searchError }}</p>
      </div>

      <!-- Legend -->
      <div class="px-3 py-2 border-b border-slate-700/50">
        <div class="grid grid-cols-2 gap-x-2 gap-y-1">
          <div v-for="(cfg, type) in NODE_TYPE_CONFIG" :key="type" class="flex items-center gap-1.5">
            <span class="w-2 h-2 rounded-sm shrink-0" :style="{ background: cfg.color }" />
            <span class="text-[10px] text-slate-500">{{ cfg.label }}</span>
          </div>
        </div>
      </div>

      <!-- Results -->
      <div class="flex-1 overflow-y-auto py-1">
        <div v-if="searchResults.length === 0 && !searching && !searchFocused" class="px-4 py-8 text-center">
          <p class="text-[11px] text-slate-600 leading-relaxed">点击搜索框<br>浏览所有节点</p>
        </div>
        <div v-else-if="searchResults.length === 0 && !searching" class="px-4 py-4 text-center">
          <p class="text-xs text-slate-600">未找到匹配节点</p>
        </div>
        <div v-else-if="!searchQuery && searchResults.length > 0" class="px-3 py-1.5 flex items-center justify-between">
          <span class="text-[10px] text-slate-600">全部节点 · {{ searchResults.length }} 个</span>
        </div>
        <button
          v-for="node in searchResults"
          :key="node.id"
          class="w-full flex items-start gap-2.5 px-3 py-2 text-left hover:bg-slate-700/50 transition-colors border-b border-slate-700/20 last:border-0"
          :class="selectedNode?.id === node.id ? 'bg-blue-900/20 border-l-2 border-l-blue-500' : ''"
          @click="loadLineage(node)"
        >
          <span
            class="shrink-0 w-5 h-5 rounded flex items-center justify-center text-[9px] font-bold text-white mt-0.5"
            :style="{ background: NODE_TYPE_CONFIG[node.node_type]?.color ?? '#6366f1' }"
          >{{ NODE_TYPE_CONFIG[node.node_type]?.icon ?? '?' }}</span>
          <div class="min-w-0">
            <div class="text-xs font-medium text-white truncate">{{ node.name }}</div>
            <div class="text-[10px] text-slate-500">
              {{ nodeTypeLabel(node.node_type) }}
              <span v-if="node.layer" class="ml-1 text-slate-600">· {{ node.layer }}</span>
            </div>
          </div>
        </button>
      </div>

      <!-- Direction toggle + depth sliders -->
      <div class="px-3 py-2.5 border-t border-slate-700 space-y-2.5">
        <!-- Direction toggle -->
        <div class="flex gap-1">
          <button
            v-for="d in ([{ v: 'upstream', label: '上游' }, { v: 'downstream', label: '下游' }, { v: 'both', label: '双向' }] as const)"
            :key="d.v"
            @click="graphDirection = d.v; if (selectedNode) loadLineage(selectedNode!)"
            :class="graphDirection === d.v
              ? 'bg-blue-600 text-white'
              : 'bg-slate-800 text-slate-400 hover:bg-slate-700'"
            class="flex-1 text-[10px] py-1 rounded transition-colors"
          >{{ d.label }}</button>
        </div>
        <!-- Upstream slider -->
        <div v-if="graphDirection !== 'downstream'">
          <label class="text-[10px] text-slate-500 block mb-1">上游追溯深度：{{ depthValue }} 跳</label>
          <input v-model.number="depthValue" type="range" min="1" max="5" step="1" class="w-full accent-blue-500 cursor-pointer" />
        </div>
        <!-- Downstream slider -->
        <div v-if="graphDirection !== 'upstream'">
          <label class="text-[10px] text-slate-500 block mb-1">下游追溯深度：{{ downDepthValue }} 跳</label>
          <input v-model.number="downDepthValue" type="range" min="1" max="5" step="1" class="w-full accent-orange-500 cursor-pointer" />
        </div>
      </div>

      <!-- 知识库统计 -->
      <div class="px-3 py-2 border-t border-slate-700 bg-slate-900/40 shrink-0">
        <div class="flex items-center justify-between mb-1.5">
          <div>
            <span class="text-[10px] font-semibold text-slate-500 uppercase tracking-wider">知识库</span>
            <p class="text-[9px] text-slate-700 mt-0.5 leading-tight">ChromaDB 向量训练数据</p>
          </div>
          <button
            @click="triggerAutoDDL"
            :disabled="ddlLoading"
            class="flex items-center gap-1 px-2 py-1 rounded text-[9px] bg-slate-700/60 hover:bg-slate-700 text-slate-400 hover:text-slate-200 disabled:opacity-50 transition-colors border border-slate-700"
            title="从 StarRocks 同步 DDL 到知识库"
          >
            <svg v-if="!ddlLoading" class="w-2.5 h-2.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
            </svg>
            <svg v-else class="w-2.5 h-2.5 animate-spin" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
            </svg>
            {{ ddlLoading ? '同步中' : '同步' }}
          </button>
        </div>
        <p v-if="ddlMsg" class="text-[9px] mb-1.5" :class="ddlSuccess ? 'text-teal-400' : 'text-red-400'">{{ ddlMsg }}</p>
        <div v-if="trainingCounts" class="grid grid-cols-3 gap-1 text-center">
          <div class="bg-slate-800/60 rounded px-1 py-1" title="建表语句（表结构）">
            <div class="text-[11px] font-mono font-semibold text-blue-300">{{ trainingCounts.ddl }}</div>
            <div class="text-[9px] text-slate-600">DDL</div>
          </div>
          <div class="bg-slate-800/60 rounded px-1 py-1" title="历史示例 SQL">
            <div class="text-[11px] font-mono font-semibold text-violet-300">{{ trainingCounts.sql }}</div>
            <div class="text-[9px] text-slate-600">SQL</div>
          </div>
          <div class="bg-slate-800/60 rounded px-1 py-1" title="字段注释 / 业务说明文档">
            <div class="text-[11px] font-mono font-semibold text-emerald-300">{{ trainingCounts.doc }}</div>
            <div class="text-[9px] text-slate-600">DOC</div>
          </div>
        </div>
        <div v-else class="text-[10px] text-slate-600 text-center py-1">加载中…</div>
      </div>
    </div>

    <!-- ── Center: Graph canvas ──────────────────────────────────────────────── -->
    <div class="flex-1 relative overflow-hidden bg-[#080e1a] flex flex-col">

      <!-- Top bar -->
      <div class="shrink-0 flex items-center gap-3 px-4 py-2 border-b border-slate-800 bg-[#0d1117]/90 backdrop-blur-sm">
        <!-- Back button -->
        <button
          v-if="canGoBack"
          class="flex items-center gap-1.5 px-2 py-1 rounded-md text-[11px] text-slate-400 hover:text-white hover:bg-slate-700/60 transition-colors shrink-0"
          title="返回上一步"
          @click="goBack()"
        >
          <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M10 19l-7-7m0 0l7-7m-7 7h18" />
          </svg>
          返回
        </button>
        <span v-if="canGoBack" class="text-slate-700 text-xs shrink-0">|</span>

        <!-- P3: SQL analysis toggle -->
        <button
          class="flex items-center gap-1.5 px-2.5 py-1 rounded-md text-[11px] border transition-colors shrink-0"
          :class="showSqlPanel
            ? 'bg-cyan-900/60 border-cyan-700/60 text-cyan-300'
            : 'border-slate-700/60 text-slate-400 hover:text-slate-200 hover:bg-slate-700/40'"
          @click="showSqlPanel = !showSqlPanel"
        >
          <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M10 20l4-16m4 4l4 4-4 4M6 16l-4-4 4-4"/>
          </svg>
          SQL 分析
        </button>
        <span class="text-slate-700 text-xs shrink-0">|</span>

        <!-- View mode toggle -->
        <div class="flex items-center gap-1 bg-slate-800 rounded-lg p-0.5">
          <button
            class="px-3 py-1 rounded-md text-[11px] font-medium transition-colors"
            :class="viewMode === 'table' ? 'bg-blue-600 text-white shadow' : 'text-slate-400 hover:text-slate-200'"
            @click="switchViewMode('table')"
          >表级别</button>
          <button
            class="px-3 py-1 rounded-md text-[11px] font-medium transition-colors"
            :class="viewMode === 'field' ? 'bg-indigo-600 text-white shadow' : 'text-slate-400 hover:text-slate-200'"
            @click="switchViewMode('field')"
          >字段级别</button>
        </div>

        <div v-if="selectedNode" class="flex items-center gap-2 min-w-0">
          <span
            class="px-2 py-0.5 rounded text-[10px] font-semibold text-white shrink-0"
            :style="{ background: NODE_TYPE_CONFIG[selectedNode.node_type]?.color ?? '#6366f1' }"
          >{{ nodeTypeLabel(selectedNode.node_type) }}</span>
          <span class="text-sm text-white font-mono truncate">{{ selectedNode.name }}</span>
        </div>

        <div v-if="selectedNode" class="ml-auto flex items-center gap-3 text-[10px] text-slate-600 shrink-0">
          <span>{{ graphNodes.length }} 上游 · {{ downstreamStubs.length }} 下游</span>
          <span>双击节点重新定位</span>
        </div>
      </div>

      <!-- P3: SQL analysis input panel -->
      <transition name="slide-down">
        <div v-if="showSqlPanel" class="shrink-0 border-b border-cyan-800/40 bg-[#070f1e] px-4 py-3 space-y-2">
          <div class="flex items-center gap-2 mb-1">
            <svg class="w-3.5 h-3.5 text-cyan-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M10 20l4-16m4 4l4 4-4 4M6 16l-4-4 4-4"/>
            </svg>
            <span class="text-xs font-medium text-cyan-400">粘贴 SQL，自动解析血缘关系</span>
            <button class="ml-auto text-slate-600 hover:text-slate-400 transition-colors" @click="showSqlPanel = false">
              <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
              </svg>
            </button>
          </div>
          <textarea
            v-model="sqlInput"
            rows="5"
            placeholder="粘贴 INSERT INTO ... SELECT ... FROM ... 语句，支持多条"
            class="w-full bg-slate-900/80 border border-slate-700 focus:border-cyan-600/60 rounded-lg px-3 py-2 text-xs font-mono text-slate-300 placeholder-slate-600 resize-none outline-none transition-colors"
          />
          <div class="flex items-center gap-3">
            <button
              class="flex items-center gap-1.5 px-4 py-1.5 rounded-lg text-xs font-semibold bg-cyan-700 hover:bg-cyan-600 text-white transition-colors disabled:opacity-50"
              :disabled="sqlAnalyzing || !sqlInput.trim()"
              @click="analyzeSqlInput"
            >
              <svg v-if="sqlAnalyzing" class="w-3 h-3 animate-spin" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"/>
              </svg>
              {{ sqlAnalyzing ? '解析中…' : '解析血缘' }}
            </button>
            <button class="text-xs text-slate-500 hover:text-slate-300 transition-colors" @click="sqlInput = ''">清空</button>
            <p v-if="sqlAnalyzeErr" class="text-xs text-red-400 ml-2">{{ sqlAnalyzeErr }}</p>
          </div>
        </div>
      </transition>

      <!-- Vue Flow canvas -->
      <div class="flex-1 relative">
        <!-- Empty state -->
        <div
          v-if="!selectedNode && !graphLoading"
          class="absolute inset-0 flex flex-col items-center justify-center gap-4 select-none pointer-events-none"
        >
          <div class="w-16 h-16 rounded-2xl bg-gradient-to-br from-cyan-500/10 to-blue-600/10 border border-cyan-800/30 flex items-center justify-center">
            <svg class="w-8 h-8 text-cyan-800" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M13.828 10.172a4 4 0 00-5.656 0l-4 4a4 4 0 105.656 5.656l1.102-1.101m-.758-4.899a4 4 0 005.656 0l4-4a4 4 0 00-5.656-5.656l-1.1 1.1" />
            </svg>
          </div>
          <div class="text-center">
            <p class="text-sm font-medium text-slate-500">在左侧搜索并选择一个节点</p>
            <p class="text-xs text-slate-700 mt-1">支持 MySQL → Kafka → Flink → StarRocks 全链路追溯</p>
          </div>
        </div>

        <!-- Loading overlay -->
        <div v-if="graphLoading" class="absolute inset-0 flex items-center justify-center bg-[#080e1a]/90 z-20">
          <div class="flex items-center gap-3 text-blue-300">
            <svg class="w-5 h-5 animate-spin" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
            </svg>
            <span class="text-sm">加载血缘图谱...</span>
          </div>
        </div>

        <!-- Trace mode badge -->
        <div
          v-if="tracingCol"
          class="absolute top-3 left-3 z-10 flex items-center gap-2 bg-indigo-950/90 border border-indigo-500/50 rounded-lg px-3 py-1.5 text-xs shadow-lg"
        >
          <span class="w-1.5 h-1.5 rounded-full bg-indigo-400 shrink-0 animate-pulse" />
          <span class="text-slate-400">字段追溯：</span>
          <span class="text-indigo-300 font-mono font-semibold">{{ tracingCol }}</span>
          <button
            class="ml-1.5 text-slate-500 hover:text-white transition-colors leading-none"
            title="退出追溯 (ESC)"
            @click="exitTraceMode()"
          >✕</button>
        </div>

        <!-- Error -->
        <div v-if="graphError" class="absolute inset-x-0 top-4 flex justify-center z-10">
          <div class="bg-red-900/60 border border-red-700/50 px-4 py-2 rounded-lg text-xs text-red-300">{{ graphError }}</div>
        </div>

        <VueFlow
          v-if="flowNodes.length > 0"
          :nodes="flowNodes"
          :edges="flowEdges"
          :node-types="nodeTypes"
          :default-viewport="{ zoom: 1 }"
          :min-zoom="0.2"
          :max-zoom="2"
          :connect-on-click="false"
          :nodes-connectable="false"
          :edges-updatable="false"
          class="absolute inset-0"
          style="background: transparent"
        >
          <!-- Dot grid background -->
          <template #background>
            <svg width="100%" height="100%" xmlns="http://www.w3.org/2000/svg" style="position:absolute;inset:0;pointer-events:none">
              <defs>
                <pattern id="dots" x="0" y="0" width="24" height="24" patternUnits="userSpaceOnUse">
                  <circle cx="1" cy="1" r="0.8" fill="#1e293b" />
                </pattern>
              </defs>
              <rect width="100%" height="100%" fill="url(#dots)" />
            </svg>
          </template>

          <!-- Minimap: bottom-right overview -->
          <MiniMap
            position="bottom-right"
            :node-color="minimapNodeColor"
            :node-stroke-color="() => 'transparent'"
            :node-border-radius="3"
            pannable
            zoomable
            class="lineage-minimap"
          />
        </VueFlow>
      </div>
    </div>

    <!-- ── Right: Deps + Detail tabs ─────────────────────────────────────────── -->
    <div class="w-72 shrink-0 border-l border-slate-700 flex flex-col bg-slate-800/60">
      <!-- Tab bar -->
      <div class="flex border-b border-slate-700 shrink-0">
        <button
          class="flex-1 py-2 text-[11px] font-medium transition-colors"
          :class="activeRightTab === 'deps' ? 'text-blue-300 border-b-2 border-blue-500' : 'text-slate-500 hover:text-slate-300'"
          @click="activeRightTab = 'deps'"
        >
          上游依赖
          <span v-if="graphNodes.length > 1" class="ml-1 px-1 py-0.5 bg-slate-700 rounded text-[9px] text-slate-400">{{ graphNodes.length - 1 }}</span>
        </button>
        <button
          class="flex-1 py-2 text-[11px] font-medium transition-colors"
          :class="activeRightTab === 'detail' ? 'text-blue-300 border-b-2 border-blue-500' : 'text-slate-500 hover:text-slate-300'"
          @click="activeRightTab = 'detail'"
        >详情</button>
        <button
          class="flex-1 py-2 text-[11px] font-medium transition-colors"
          :class="activeRightTab === 'metrics' ? 'text-amber-300 border-b-2 border-amber-500' : 'text-slate-500 hover:text-slate-300'"
          @click="activeRightTab = 'metrics'; loadMetrics()"
        >指标</button>
        <button
          class="flex-1 py-2 text-[11px] font-medium transition-colors"
          :class="activeRightTab === 'patches' ? 'text-violet-300 border-b-2 border-violet-500' : 'text-slate-500 hover:text-slate-300'"
          @click="activeRightTab = 'patches'"
        >
          补丁
          <span v-if="patches.length" class="ml-1 px-1 py-0.5 bg-slate-700 rounded text-[9px] text-slate-400">{{ patches.length }}</span>
        </button>
      </div>

      <!-- Deps tab -->
      <div v-if="activeRightTab === 'deps'" class="flex-1 flex flex-col overflow-hidden">
        <div v-if="!selectedNode" class="flex-1 flex items-center justify-center p-6">
          <p class="text-xs text-slate-600 text-center leading-relaxed">选择一个节点<br>查看其依赖关系</p>
        </div>
        <template v-else>
          <!-- 上游区 -->
          <div class="px-3 py-2 border-b border-slate-700/50 flex items-center justify-between shrink-0">
            <span class="text-[11px] text-slate-400">上游来源 <span class="text-slate-600">{{ graphNodes.length - 1 }} 个</span></span>
            <button
              class="text-[11px] px-2.5 py-1 rounded bg-slate-700 hover:bg-slate-600 text-slate-300 transition-colors"
              @click="copyText(allDepNames)"
            >{{ copyFeedback || '复制全部' }}</button>
          </div>
          <div class="flex-1 overflow-y-auto py-1">
            <div v-if="sortedDepGroups.length === 0" class="px-4 py-4 text-xs text-slate-600 text-center">无上游依赖</div>
            <div v-for="([layer, nodes]) in sortedDepGroups" :key="layer" class="mb-1">
              <div class="flex items-center justify-between px-3 py-1.5 sticky top-0 bg-slate-800/90 backdrop-blur-sm">
                <div class="flex items-center gap-2">
                  <span class="w-1.5 h-1.5 rounded-full" :style="{ background: LAYER_COLORS[layer] ?? NODE_TYPE_CONFIG[layer]?.color ?? '#64748b' }" />
                  <span class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">{{ layer }}</span>
                  <span class="text-[10px] text-slate-600">{{ nodes.length }}</span>
                </div>
                <button
                  class="text-[10px] text-slate-600 hover:text-slate-400 px-1.5 py-0.5 rounded hover:bg-slate-700 transition-colors"
                  @click="copyText(nodes.map(n => n.name).join('\n'))"
                >复制</button>
              </div>
              <div
                v-for="node in nodes"
                :key="node.id"
                class="flex items-center gap-2 px-4 py-1.5 hover:bg-slate-700/30 cursor-pointer transition-colors group"
                @click="selectedNode = node; activeRightTab = 'detail'"
              >
                <span class="w-1.5 h-1.5 rounded-full shrink-0 opacity-60" :style="{ background: nodeColor(node) }" />
                <span class="text-[11px] text-slate-300 font-mono truncate flex-1">{{ node.name.includes('.') ? node.name.split('.')[1] : node.name }}</span>
                <span class="text-[9px] text-slate-600 opacity-0 group-hover:opacity-100">详情</span>
              </div>
            </div>

            <!-- 下游区 -->
            <div v-if="downstreamStubs.length > 0" class="mt-2 border-t border-slate-700/40">
              <div class="flex items-center gap-2 px-3 py-1.5 sticky top-0 bg-slate-800/90 backdrop-blur-sm">
                <span class="w-1.5 h-1.5 rounded-full bg-slate-500" />
                <span class="text-[10px] font-semibold text-slate-500 uppercase tracking-wide">下游产出</span>
                <span class="text-[10px] text-slate-600">{{ downstreamStubs.length }}</span>
              </div>
              <div
                v-for="node in downstreamStubs"
                :key="node.id"
                class="flex items-center gap-2 px-4 py-1.5 hover:bg-slate-700/30 cursor-pointer transition-colors group"
                @click="loadLineage(node)"
              >
                <span class="w-1.5 h-1.5 rounded-full shrink-0 opacity-40" :style="{ background: nodeColor(node) }" />
                <span class="text-[11px] text-slate-500 font-mono truncate flex-1">{{ node.name.includes('.') ? node.name.split('.')[1] : node.name }}</span>
                <span class="text-[9px] text-slate-600 opacity-0 group-hover:opacity-100">展开 →</span>
              </div>
            </div>
          </div>
        </template>
      </div>

      <!-- Detail tab -->
      <div v-if="activeRightTab === 'detail'" class="flex-1 overflow-y-auto">
        <div v-if="!selectedNode" class="p-6 h-full flex items-center justify-center">
          <p class="text-xs text-slate-600 text-center leading-relaxed">点击图中节点<br>查看详细信息</p>
        </div>
        <div v-else>
          <!-- Header -->
          <div class="px-4 py-3 border-b border-slate-700/60">
            <div class="flex items-center gap-2 mb-2">
              <span
                class="px-2.5 py-1 rounded-full text-[10px] font-bold text-white"
                :style="{ background: NODE_TYPE_CONFIG[selectedNode.node_type]?.color ?? '#6366f1' }"
              >{{ nodeTypeLabel(selectedNode.node_type) }}</span>
              <span v-if="selectedNode.layer" class="text-[10px] text-slate-500 px-2 py-0.5 rounded border border-slate-600">{{ selectedNode.layer }}</span>
            </div>
            <div class="text-sm font-mono font-medium text-white break-all">{{ selectedNode.name }}</div>
            <p v-if="selectedNode.description" class="text-[11px] text-slate-400 mt-1.5 leading-relaxed">{{ selectedNode.description }}</p>
          </div>

          <!-- Columns with trace -->
          <div v-if="isTableNode(selectedNode)" class="border-b border-slate-700/60">
            <div class="px-4 py-2 flex items-center justify-between shrink-0">
              <p class="text-[10px] text-slate-500 font-semibold uppercase tracking-wider">
                字段
                <span v-if="columnsCache.get(selectedNode.id)?.length" class="text-slate-600 ml-1">
                  ({{ columnsCache.get(selectedNode.id)!.length }})
                </span>
              </p>
              <div class="flex items-center gap-2">
                <svg v-if="colDetailLoading" class="w-3 h-3 animate-spin text-slate-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9" />
                </svg>
                <button
                  v-if="columnsCache.get(selectedNode.id)?.length"
                  class="text-[10px] text-slate-600 hover:text-slate-400"
                  @click="copyText(columnsCache.get(selectedNode.id)!.map(c => c.name).join('\n'))"
                >复制字段名</button>
              </div>
            </div>

            <!-- Column list -->
            <div class="overflow-y-auto" style="max-height:56vh">
              <div v-if="!colDetailLoading && !columnsCache.get(selectedNode.id)?.length" class="px-4 py-3 text-[10px] text-slate-600">
                暂无字段信息
              </div>
              <template v-for="col in columnsCache.get(selectedNode.id)" :key="col.name">
                <!-- Column row -->
                <div
                  class="flex items-center gap-2 px-3 py-1.5 border-b border-slate-700/20 last:border-0 group cursor-pointer transition-colors select-none"
                  :class="expandedCols.has(col.name) ? 'bg-indigo-950/40' : 'hover:bg-slate-700/20'"
                  @click="traceColumn(col.name)"
                >
                  <span
                    class="w-1.5 h-1.5 rounded-full shrink-0 transition-colors"
                    :class="expandedCols.has(col.name) ? 'bg-indigo-400' : 'bg-slate-600'"
                  />
                  <span class="flex-1 min-w-0">
                    <span class="block text-[11px] text-slate-300 font-mono truncate">{{ col.name }}</span>
                    <span v-if="col.comment" :title="col.comment" class="block text-[9px] text-slate-400 truncate">{{ col.comment }}</span>
                  </span>
                  <span class="text-[10px] text-slate-500 shrink-0 mr-1">{{ col.type }}</span>
                  <span
                    class="text-[9px] shrink-0 transition-all"
                    :class="expandedCols.has(col.name) ? 'text-indigo-400' : 'text-slate-700 opacity-0 group-hover:opacity-100'"
                  >{{ expandedCols.has(col.name) ? '▲' : '追溯' }}</span>
                </div>

                <!-- Inline chain panel -->
                <div
                  v-if="expandedCols.has(col.name)"
                  class="bg-[#070f1e] border-b border-slate-700/40 px-3 py-2.5"
                >
                  <!-- Loading -->
                  <div v-if="colChainLoading.has(col.name)" class="flex items-center gap-2 py-1">
                    <svg class="w-3 h-3 animate-spin text-slate-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9" />
                    </svg>
                    <span class="text-[10px] text-slate-600">追溯中...</span>
                  </div>

                  <!-- Chain steps -->
                  <div v-else-if="(colChains.get(col.name) ?? []).length > 0">
                    <div
                      v-for="(step, i) in colChains.get(col.name)"
                      :key="step.table_id + step.col + i"
                    >
                      <!-- Transform type badge (shown BEFORE the step that caused it) -->
                      <div
                        v-if="i > 0 && step.transform_type"
                        class="flex items-center gap-1 ml-[18px] py-0.5"
                      >
                        <span class="w-px h-3 bg-slate-700" />
                        <span
                          class="text-[8px] font-bold px-1.5 py-0.5 rounded"
                          :style="{
                            color: transformColor(step.transform_type),
                            background: transformColor(step.transform_type) + '18',
                            border: '1px solid ' + transformColor(step.transform_type) + '40',
                          }"
                        >{{ transformLabel(step.transform_type) }}</span>
                        <span class="w-px h-3 bg-slate-700" />
                      </div>

                      <!-- Step node -->
                      <div class="flex items-start gap-2">
                        <!-- Dot + vertical line -->
                        <div class="flex flex-col items-center shrink-0" style="width:14px; margin-top:5px">
                          <span
                            class="w-2 h-2 rounded-full shrink-0"
                            :style="{
                              background: step.terminal
                                ? '#f59e0b'
                                : (LAYER_COLORS[step.layer ?? ''] ?? NODE_TYPE_CONFIG[step.node_type]?.color ?? '#6366f1')
                            }"
                          />
                          <span
                            v-if="i < (colChains.get(col.name) ?? []).length - 1"
                            class="w-px bg-slate-700 mt-0.5"
                            style="min-height:14px; flex:1"
                          />
                        </div>

                        <!-- Text content -->
                        <div class="flex-1 min-w-0 pb-1.5">
                          <div class="flex items-baseline gap-1 flex-wrap">
                            <span
                              class="text-[10px] font-mono"
                              :class="i === 0 ? 'text-slate-300 font-semibold' : 'text-slate-400'"
                            >{{ step.table_name.includes('.') ? step.table_name.split('.')[1] : step.table_name }}</span>
                            <span class="text-[9px] text-slate-700">·</span>
                            <span class="text-[10px] font-mono font-semibold text-cyan-400">{{ step.col }}</span>
                          </div>
                          <div class="flex items-center gap-2 mt-0.5">
                            <span v-if="step.layer" class="text-[8px] text-slate-600 uppercase tracking-wide">{{ step.layer }}</span>
                            <span v-if="step.terminal && step.reason" class="text-[8px] text-amber-500/80">⚑ {{ step.reason }}</span>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>

                  <!-- No chain data -->
                  <div v-else class="text-[10px] text-slate-600 py-1">未追踪到上游血缘</div>
                </div>
              </template>
            </div>
          </div>

          <!-- Meta -->
          <template v-if="Object.keys(parsedMeta(selectedNode)).length">
            <div class="px-4 py-2.5 border-b border-slate-700/60">
              <p class="text-[10px] text-slate-500 font-semibold uppercase tracking-wider mb-2">运行信息</p>
              <div class="space-y-1.5">
                <div v-for="(v, k) in parsedMeta(selectedNode)" :key="k" class="flex items-start gap-2">
                  <span class="text-[10px] text-slate-500 shrink-0 w-20 truncate">{{ String(k) }}</span>
                  <span class="text-[11px] text-slate-200 font-mono break-all">{{ String(v) }}</span>
                </div>
              </div>
            </div>
          </template>

          <!-- Connections -->
          <div class="px-4 py-2.5">
            <p class="text-[10px] text-slate-500 font-semibold uppercase tracking-wider mb-2">连接情况</p>
            <div class="space-y-1">
              <div class="flex items-center gap-2">
                <span class="text-[10px] text-slate-500 w-16">上游来源</span>
                <span class="text-[11px] text-slate-200">{{ graphEdges.filter(e => e.target_id === selectedNode?.id).length }} 个</span>
              </div>
              <div class="flex items-center gap-2">
                <span class="text-[10px] text-slate-500 w-16">下游流向</span>
                <span class="text-[11px] text-slate-200">{{ graphEdges.filter(e => e.source_id === selectedNode?.id).length }} 个</span>
              </div>
            </div>
          </div>

          <!-- Reload action -->
          <div class="px-4 py-3 border-t border-slate-700/60">
            <button
              class="w-full px-3 py-2 rounded-lg bg-blue-900/30 hover:bg-blue-900/50 border border-blue-700/40 text-xs text-blue-300 transition-colors"
              @click="loadLineage(selectedNode)"
            >重新以此节点为中心加载</button>
          </div>
        </div>
      </div>
      <!-- P2: Metrics tab -->
      <div v-if="activeRightTab === 'metrics'" class="flex-1 flex flex-col overflow-hidden">
        <div class="shrink-0 px-3 pt-2.5 pb-2 border-b border-slate-700/50">
          <div class="relative">
            <svg class="absolute left-2.5 top-1/2 -translate-y-1/2 w-3 h-3 text-slate-500 pointer-events-none" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"/>
            </svg>
            <input v-model="metricsSearch" type="text" placeholder="搜索指标表…"
              class="w-full bg-slate-900 border border-slate-700 rounded px-7 py-1.5 text-xs text-slate-200 placeholder-slate-600 outline-none focus:border-amber-600/60"/>
          </div>
          <p v-if="metricsTotal" class="text-[10px] text-slate-600 mt-1">共 {{ metricsTotal }} 张指标表</p>
        </div>

        <div v-if="metricsLoading" class="flex-1 flex items-center justify-center">
          <svg class="w-5 h-5 animate-spin text-slate-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9"/>
          </svg>
        </div>

        <div v-else class="flex-1 overflow-y-auto py-1">
          <template v-for="([layer, entries]) in filteredMetrics" :key="layer">
            <div class="flex items-center gap-2 px-3 py-1.5 sticky top-0 bg-slate-800/90 backdrop-blur-sm">
              <span class="w-1.5 h-1.5 rounded-full" :style="{ background: LAYER_COLORS[layer] ?? '#64748b' }"/>
              <span class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">{{ layer }}</span>
              <span class="text-[10px] text-slate-600">{{ entries.length }}</span>
            </div>
            <div v-for="entry in entries" :key="entry.table">
              <button
                class="w-full flex items-center gap-2 px-4 py-1.5 text-left hover:bg-slate-700/30 transition-colors group"
                :class="expandedMetric === entry.table ? 'bg-amber-950/20' : ''"
                @click="showMetricDetail(entry.table)"
              >
                <span class="w-1 h-1 rounded-full shrink-0" :style="{ background: LAYER_COLORS[layer] ?? '#64748b' }"/>
                <span class="flex-1 text-[11px] font-mono text-slate-300 truncate">{{ entry.table.includes('.') ? entry.table.split('.')[1] : entry.table }}</span>
                <span v-if="entry.parse_error" class="text-[9px] text-red-500 shrink-0">ERR</span>
                <svg class="w-3 h-3 text-slate-600 shrink-0 transition-transform" :class="expandedMetric === entry.table ? 'rotate-90' : ''" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/>
                </svg>
              </button>

              <!-- Expanded metric detail -->
              <div v-if="expandedMetric === entry.table" class="bg-[#070f1e] border-y border-slate-700/30 px-4 py-2.5 space-y-2">
                <div v-if="metricDetailLoading" class="flex items-center gap-2 text-[10px] text-slate-600">
                  <svg class="w-3 h-3 animate-spin" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9"/>
                  </svg>
                  加载中…
                </div>
                <template v-else-if="metricDetailData">
                  <!-- Source tables -->
                  <div v-if="entry.source_tables.length" class="space-y-1">
                    <p class="text-[9px] text-slate-500 uppercase tracking-wider font-semibold">上游来源 ({{ entry.source_tables.length }})</p>
                    <div v-for="src in entry.source_tables" :key="src"
                      class="flex items-center gap-1.5 group cursor-pointer"
                      @click="() => { const n = searchResults.find(r => r.name === src); if (n) loadLineage(n) }"
                    >
                      <span class="w-1 h-1 rounded-full bg-blue-500/60 shrink-0"/>
                      <span class="text-[10px] font-mono text-slate-400 group-hover:text-blue-300 transition-colors truncate">{{ src }}</span>
                    </div>
                  </div>
                  <!-- Markdown report preview -->
                  <div v-if="metricDetailData.report_md" class="text-[10px] text-slate-500 leading-relaxed border-t border-slate-700/40 pt-2 whitespace-pre-wrap line-clamp-6">{{ metricDetailData.report_md }}</div>
                </template>
              </div>
            </div>
          </template>
          <div v-if="!filteredMetrics.length && !metricsLoading" class="px-4 py-8 text-center text-xs text-slate-600">无匹配指标</div>
        </div>
      </div>

      <!-- P4: Patches tab -->
      <div v-if="activeRightTab === 'patches'" class="flex-1 flex flex-col overflow-hidden">
        <div class="shrink-0 px-3 py-2 border-b border-slate-700/50 flex items-center justify-between">
          <span class="text-[10px] text-slate-500">手动血缘补丁 · {{ patches.length }} 条</span>
          <button
            class="flex items-center gap-1 text-[10px] px-2 py-0.5 rounded border border-violet-700/60 text-violet-400 hover:bg-violet-900/30 transition-colors"
            @click="showPatchForm = !showPatchForm"
          >
            <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
            </svg>
            新增
          </button>
        </div>

        <!-- New patch form -->
        <div v-if="showPatchForm" class="shrink-0 px-3 py-2.5 border-b border-violet-800/30 bg-violet-950/20 space-y-2">
          <input v-model="newPatch.source_table" placeholder="来源表（如 dwd.orders）"
            class="w-full bg-slate-900 border border-slate-700 focus:border-violet-600/60 rounded px-2.5 py-1.5 text-xs text-slate-200 placeholder-slate-600 outline-none"/>
          <input v-model="newPatch.target_table" placeholder="目标表（如 ads.metrics）"
            class="w-full bg-slate-900 border border-slate-700 focus:border-violet-600/60 rounded px-2.5 py-1.5 text-xs text-slate-200 placeholder-slate-600 outline-none"/>
          <input v-model="newPatch.description" placeholder="备注说明（可选）"
            class="w-full bg-slate-900 border border-slate-700 focus:border-violet-600/60 rounded px-2.5 py-1.5 text-xs text-slate-200 placeholder-slate-600 outline-none"/>
          <div class="flex gap-2">
            <button
              class="flex-1 py-1.5 rounded text-xs font-medium bg-violet-700 hover:bg-violet-600 text-white transition-colors disabled:opacity-50"
              :disabled="patchSaving || !newPatch.source_table || !newPatch.target_table"
              @click="submitPatch"
            >{{ patchSaving ? '保存中…' : '保存' }}</button>
            <button class="px-3 py-1.5 rounded text-xs text-slate-400 hover:text-slate-200 border border-slate-700 transition-colors" @click="showPatchForm = false">取消</button>
          </div>
        </div>

        <div v-if="patchesLoading" class="flex-1 flex items-center justify-center">
          <svg class="w-5 h-5 animate-spin text-slate-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9"/>
          </svg>
        </div>

        <div v-else class="flex-1 overflow-y-auto py-1">
          <div v-if="!patches.length" class="px-4 py-8 text-center text-xs text-slate-600">暂无补丁，点击「新增」手动补充血缘</div>
          <div v-for="p in patches" :key="p.id" class="px-3 py-2.5 border-b border-slate-700/30 last:border-0 group">
            <div class="flex items-start gap-2">
              <!-- Toggle -->
              <button
                class="mt-0.5 w-7 h-4 rounded-full shrink-0 transition-colors relative"
                :class="p.active ? 'bg-violet-600' : 'bg-slate-700'"
                @click="togglePatchActive(p.id, !p.active)"
              >
                <span class="absolute top-0.5 w-3 h-3 rounded-full bg-white transition-all" :class="p.active ? 'left-3.5' : 'left-0.5'"/>
              </button>
              <div class="flex-1 min-w-0">
                <div class="flex items-center gap-1 flex-wrap">
                  <span class="text-[10px] font-mono text-blue-300 truncate">{{ p.source_table }}</span>
                  <svg class="w-3 h-3 text-slate-600 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 7l5 5m0 0l-5 5m5-5H6"/>
                  </svg>
                  <span class="text-[10px] font-mono text-amber-300 truncate">{{ p.target_table }}</span>
                </div>
                <p v-if="p.description" class="text-[9px] text-slate-500 mt-0.5 truncate">{{ p.description }}</p>
                <p class="text-[9px] text-slate-700 mt-0.5">{{ p.tool }} · {{ new Date(p.created_at).toLocaleDateString() }}</p>
              </div>
              <button
                class="shrink-0 text-slate-700 hover:text-red-400 transition-colors opacity-0 group-hover:opacity-100"
                @click="removePatch(p.id)"
              >
                <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"/>
                </svg>
              </button>
            </div>
          </div>
        </div>
      </div>

    </div>

  </div>
</template>

<style>
/* Override VueFlow defaults to match dark theme */
.vue-flow__renderer { background: transparent !important; }
.vue-flow__edge-path { stroke-opacity: 0.9; }
.vue-flow__handle { opacity: 0 !important; }
.vue-flow__controls { display: none; }

/* Minimap dark theme */
.lineage-minimap.vue-flow__minimap {
  background: #0a1120;
  border: 1px solid #1e293b;
  border-radius: 8px;
  box-shadow: 0 4px 16px rgba(0,0,0,0.5);
  overflow: hidden;
  bottom: 16px;
  right: 16px;
}
.lineage-minimap .vue-flow__minimap-mask { fill: rgba(15,23,42,0.55); }
.lineage-minimap svg { border-radius: 8px; }

.slide-down-enter-active, .slide-down-leave-active { transition: max-height 0.2s ease, opacity 0.15s ease; overflow: hidden; }
.slide-down-enter-from, .slide-down-leave-to { max-height: 0; opacity: 0; }
.slide-down-enter-to, .slide-down-leave-from { max-height: 320px; opacity: 1; }
</style>
