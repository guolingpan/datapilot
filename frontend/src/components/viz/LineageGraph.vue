<script setup lang="ts">
import { ref, onMounted, onUnmounted, watch } from 'vue'
import type { LineageEvent } from '@/types'
import { Graph } from '@antv/g6'
import { lineageApi } from '@/api'

const props = defineProps<{ lineage: LineageEvent }>()
const emit = defineEmits<{ nodeClick: [tableName: string] }>()

// 懒加载展开状态
const expandingNode = ref<string | null>(null)
const expandError = ref<string | null>(null)

const container = ref<HTMLDivElement | null>(null)
let graph: Graph | null = null

// 展示模式控制
const direction = ref<'upstream' | 'downstream' | 'both'>('upstream')
const hops = ref<1 | 2 | 3>(2)

// ── 渲染分档阈值 ─────────────────────────────────────────────────────────────
// ≤ 150 节点：全量渲染
// 150–500 节点：BFS 剪枝，只保留 target ±2 跳
// > 500 节点：放弃渲染，显示文字降级提示
const FULL_RENDER_THRESHOLD = 150
const SMART_PRUNE_THRESHOLD = 500

// 降级文字提示（> 500 节点时显示）
const fallbackMsg = ref<string | null>(null)
// 当前模式提示（150–500 节点时显示）
const pruneNotice = ref<string | null>(null)

const LAYER_COLORS: Record<string, string> = {
  ods: '#64748b',
  dwd: '#3b82f6',
  dwm: '#8b5cf6',
  dws: '#10b981',
  ads: '#f59e0b',
  dim: '#ec4899',
}

function getNodeColor(nodeId: string): string {
  const lower = nodeId.toLowerCase()
  for (const [layer, color] of Object.entries(LAYER_COLORS)) {
    if (lower.startsWith(layer + '.') || lower.includes('_' + layer + '_') || lower.startsWith(layer + '_')) {
      return color
    }
  }
  return '#6366f1'
}

function normalizeNodeId(rawId: string): string {
  return rawId.includes(':') ? rawId.split(':').slice(1).join(':') : rawId
}

// ── BFS 剪枝：从 targetId 出发，保留 maxHops 跳以内的所有节点与边 ──────────
function pruneToHops(
  allNodes: LineageEvent['nodes'],
  allEdges: LineageEvent['edges'],
  targetId: string | null,
  maxHops: number,
  mode: 'upstream' | 'downstream' | 'both',
): { nodes: LineageEvent['nodes']; edges: LineageEvent['edges'] } {
  if (!targetId) return { nodes: allNodes, edges: allEdges }

  const targetNode = allNodes.find((n) =>
    n.id === targetId ||
    n.id.toLowerCase().includes(targetId.toLowerCase()) ||
    n.label?.toLowerCase().includes(targetId.toLowerCase()),
  )
  if (!targetNode) return { nodes: allNodes, edges: allEdges }

  const startId = targetNode.id

  const upstreamMap: Record<string, Set<string>> = {}
  const downstreamMap: Record<string, Set<string>> = {}
  for (const e of allEdges) {
    ;(downstreamMap[e.source] ??= new Set()).add(e.target)
    ;(upstreamMap[e.target] ??= new Set()).add(e.source)
  }

  const visited = new Set<string>([startId])
  let frontier = new Set<string>([startId])
  for (let hop = 0; hop < maxHops; hop++) {
    const next = new Set<string>()
    for (const nid of frontier) {
      if (mode === 'upstream' || mode === 'both') {
        for (const nb of upstreamMap[nid] ?? []) {
          if (!visited.has(nb)) {
            visited.add(nb)
            next.add(nb)
          }
        }
      }
      if (mode === 'downstream' || mode === 'both') {
        for (const nb of downstreamMap[nid] ?? []) {
          if (!visited.has(nb)) {
            visited.add(nb)
            next.add(nb)
          }
        }
      }
    }
    frontier = next
    if (frontier.size === 0) break
  }

  const keptNodes = allNodes.filter((n) => visited.has(n.id))
  const keptEdges = allEdges.filter((e) => visited.has(e.source) && visited.has(e.target))
  return { nodes: keptNodes, edges: keptEdges }
}

function buildGraphData(nodes: LineageEvent['nodes'], edges: LineageEvent['edges']) {
  return {
    nodes: nodes.map((n) => ({
      id: n.id,
      data: {
        label: n.label ?? n.id,
        color: getNodeColor(n.id),
      },
    })),
    edges: edges.map((e, i) => ({
      id: `e-${i}`,
      source: e.source,
      target: e.target,
      data: { label: (e as { label?: string }).label ?? '' },
    })),
  }
}

async function initGraph() {
  fallbackMsg.value = null
  pruneNotice.value = null
  graph?.destroy()
  graph = null

  const totalNodes = props.lineage.nodes.length

  if (totalNodes > SMART_PRUNE_THRESHOLD) {
    fallbackMsg.value =
      `血缘图谱共 ${totalNodes} 个节点，超过渲染上限（${SMART_PRUNE_THRESHOLD}）。` +
      `建议使用上游/下游过滤和跳数控制，或改用邻居查询。`
    return
  }

  if (!container.value) return

  let renderNodes = props.lineage.nodes
  let renderEdges = props.lineage.edges

  const pruned = pruneToHops(
    props.lineage.nodes,
    props.lineage.edges,
    props.lineage.target_table ?? null,
    hops.value,
    direction.value,
  )
  renderNodes = pruned.nodes
  renderEdges = pruned.edges

  if (totalNodes > FULL_RENDER_THRESHOLD || direction.value !== 'both' || hops.value !== 2) {
    pruneNotice.value =
      `当前视图：${direction.value === 'upstream' ? '仅上游' : direction.value === 'downstream' ? '仅下游' : '上下游'} ` +
      `${hops.value} 跳（${totalNodes} → ${renderNodes.length} 节点）。`
  }

  const { nodes, edges } = buildGraphData(renderNodes, renderEdges)

  graph = new Graph({
    container: container.value,
    data: { nodes, edges },
    autoFit: 'view',
    width: container.value.offsetWidth,
    height: container.value.offsetHeight,
    layout: { type: 'dagre', rankdir: 'LR', nodesep: 30, ranksep: 60 },
    node: {
      type: 'rect',
      style: {
        radius: 6,
        fill: (d) => String((d as { data?: Record<string, unknown> }).data?.color ?? '#6366f1'),
        stroke: 'transparent',
        labelText: (d) => String((d as { data?: Record<string, unknown> }).data?.label ?? ''),
        labelFill: '#f8fafc',
        labelFontSize: 11,
        labelPadding: [4, 10],
        width: 130,
        height: 36,
      },
    },
    edge: {
      type: 'cubic-horizontal',
      style: {
        stroke: '#475569',
        endArrow: true,
        endArrowSize: 6,
        labelText: (d) => String((d as { data?: Record<string, unknown> }).data?.label ?? ''),
        labelFill: '#94a3b8',
        labelFontSize: 10,
      },
    },
    behaviors: ['drag-canvas', 'zoom-canvas', 'drag-element', 'click-select'],
    background: 'transparent',
  })

  await graph.render()

  graph.on('node:click', (evt: unknown) => {
    const eventObj = evt as { itemId?: string; target?: { id?: string } }
    const rawId = eventObj.itemId ?? eventObj.target?.id
    if (!rawId) return
    emit('nodeClick', normalizeNodeId(rawId))
  })

  graph.on('node:dblclick', async (evt: unknown) => {
    const eventObj = evt as { itemId?: string; target?: { id?: string } }
    const rawId = eventObj.itemId ?? eventObj.target?.id
    if (!rawId || !graph) return
    const tableName = normalizeNodeId(rawId)
    if (expandingNode.value) return

    expandingNode.value = tableName
    expandError.value = null
    try {
      const result = await lineageApi.neighbors(tableName, 1, direction.value)
      if (!result.nodes?.length) return

      const existingNodeIds = new Set<string>((graph.getData().nodes ?? []).map((n: { id: string }) => n.id))
      const existingEdgeKeys = new Set<string>((graph.getData().edges ?? []).map((e: { source: string; target: string }) => `${e.source}->${e.target}`))

      const { nodes: newNodes, edges: newEdges } = buildGraphData(
        result.nodes.filter((n) => !existingNodeIds.has(n.id)),
        result.edges.filter((e) => !existingEdgeKeys.has(`${e.source}->${e.target}`)),
      )

      if (newNodes.length || newEdges.length) {
        graph.addData({ nodes: newNodes, edges: newEdges })
        await graph.layout()
      }
    } catch (err) {
      expandError.value = `展开 ${tableName} 失败`
      console.warn('[LineageGraph] expand neighbors failed:', err)
    } finally {
      expandingNode.value = null
    }
  })
}

// 监听容器尺寸变化，自动调整画布
let resizeObserver: ResizeObserver | null = null

onMounted(() => {
  void initGraph()

  if (container.value) {
    resizeObserver = new ResizeObserver(() => {
      if (graph && container.value) {
        graph.setSize(container.value.offsetWidth, container.value.offsetHeight)
        graph.fitView()
      }
    })
    resizeObserver.observe(container.value)
  }
})

watch(() => props.lineage, () => { void initGraph() }, { deep: true })
watch([direction, hops], () => { void initGraph() })

onUnmounted(() => {
  resizeObserver?.disconnect()
  resizeObserver = null
  graph?.destroy()
  graph = null
})
</script>

<template>
  <div class="w-full h-full flex flex-col">
    <div class="shrink-0 px-3 py-2 border-b border-gray-800 bg-gray-950/80 flex items-center gap-2 text-xs">
      <span class="text-gray-400">视图：</span>
      <button
        class="px-2 py-1 rounded border"
        :class="direction === 'upstream' ? 'bg-indigo-600 border-indigo-500 text-white' : 'border-gray-700 text-gray-300 hover:bg-gray-800'"
        @click="direction = 'upstream'"
      >上游</button>
      <button
        class="px-2 py-1 rounded border"
        :class="direction === 'downstream' ? 'bg-indigo-600 border-indigo-500 text-white' : 'border-gray-700 text-gray-300 hover:bg-gray-800'"
        @click="direction = 'downstream'"
      >下游</button>
      <button
        class="px-2 py-1 rounded border"
        :class="direction === 'both' ? 'bg-indigo-600 border-indigo-500 text-white' : 'border-gray-700 text-gray-300 hover:bg-gray-800'"
        @click="direction = 'both'"
      >双向</button>

      <span class="ml-3 text-gray-400">跳数：</span>
      <select v-model="hops" class="bg-gray-900 border border-gray-700 rounded px-2 py-1 text-gray-200">
        <option :value="1">1</option>
        <option :value="2">2</option>
        <option :value="3">3</option>
      </select>
    </div>

    <div
      v-if="expandingNode"
      class="shrink-0 px-3 py-1.5 text-xs text-indigo-300 bg-indigo-950/60 border-b border-indigo-800/40 flex items-center gap-1.5"
    >
      <span class="animate-spin inline-block">↻</span>
      正在加载 <code class="font-mono">{{ expandingNode }}</code> 的邻居节点…
    </div>

    <div
      v-else-if="expandError"
      class="shrink-0 px-3 py-1.5 text-xs text-red-400 bg-red-950/40 border-b border-red-900/30"
    >
      {{ expandError }}
    </div>

    <div
      v-if="pruneNotice"
      class="shrink-0 px-3 py-1.5 text-xs text-amber-400 bg-amber-950/40 border-b border-amber-900/30"
    >
      {{ pruneNotice }}
      <span class="ml-2 opacity-60">（双击节点可按当前视图方向继续展开）</span>
    </div>

    <div
      v-if="fallbackMsg"
      class="flex-1 flex flex-col items-center justify-center gap-3 p-6 text-center"
    >
      <span class="text-4xl opacity-30">🔗</span>
      <p class="text-xs text-gray-500 max-w-[260px] leading-relaxed">{{ fallbackMsg }}</p>
    </div>

    <div v-else ref="container" class="flex-1 min-h-0" />
  </div>
</template>
