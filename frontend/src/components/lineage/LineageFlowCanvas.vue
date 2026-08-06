<script setup lang="ts">
import { computed, markRaw, nextTick, watch } from 'vue'
import { VueFlow, MarkerType, type Node, type Edge, type VueFlowStore } from '@vue-flow/core'
import { MiniMap } from '@vue-flow/minimap'
import '@vue-flow/core/dist/style.css'
import '@vue-flow/minimap/dist/style.css'
import TableCardNode from './TableCardNode.vue'
import type { UnifiedLineageNode, UnifiedLineageEdge } from './lineageTypes'
import { layoutLineage, pruneLineage } from '@/composables/useLineageLayout'
import { nodeColor, minimapNodeColor } from './lineageConstants'

const props = withDefaults(defineProps<{
  nodes: UnifiedLineageNode[]
  edges: UnifiedLineageEdge[]
  targetId?: string
  direction?: 'upstream' | 'downstream' | 'both'
  depth?: number
  compact?: boolean
}>(), { direction: 'upstream', depth: 1, compact: false })

const emit = defineEmits<{
  nodeClick: [node: UnifiedLineageNode]
  nodeExpand: [node: UnifiedLineageNode]
}>()

// Vue Flow's NodeComponent type expects NodeProps to be declared directly;
// custom SFCs receive them through the generated `data` prop at runtime.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
const nodeTypes: Record<string, any> = { tableCard: markRaw(TableCardNode) }
let flow: VueFlowStore | null = null

const visible = computed(() => pruneLineage(props.nodes, props.edges, props.targetId, props.depth, props.direction))
const positioned = computed(() => layoutLineage(visible.value.nodes, visible.value.edges, props.compact))

const flowNodes = computed<Node[]>(() => positioned.value.map(node => {
  const color = nodeColor({ id: node.id, name: node.name, node_type: node.nodeType, layer: node.layer })
  return {
    id: node.id,
    type: 'tableCard',
    position: node.position,
    data: {
      id: node.id,
      name: node.name,
      node_type: node.nodeType,
      layer: node.layer,
      isCenter: node.id === props.targetId || node.isTarget,
      color,
      columns: [],
      nodeWidth: props.compact ? 190 : 220,
      nodeHeight: props.compact ? 54 : 64,
      onSelect: () => emit('nodeClick', node),
      onReload: () => emit('nodeExpand', node),
    },
    draggable: true,
    selectable: false,
  }
}))

const flowEdges = computed<Edge[]>(() => visible.value.edges.map((edge, index) => ({
  id: `lineage-edge-${index}-${edge.sourceId}-${edge.targetId}`,
  source: edge.sourceId,
  target: edge.targetId,
  label: edge.label,
  type: 'smoothstep',
  style: { stroke: '#475569', strokeWidth: 1.5 },
  markerEnd: { type: MarkerType.ArrowClosed, color: '#64748b', width: 16, height: 16 },
})))

function onPaneReady(instance: VueFlowStore) {
  flow = instance
  nextTick(() => flow?.fitView({ padding: 0.15, duration: 300 }))
}

watch([flowNodes, flowEdges], () => nextTick(() => flow?.fitView({ padding: 0.15, duration: 250 })))
</script>

<template>
  <VueFlow
    :nodes="flowNodes"
    :edges="flowEdges"
    :node-types="nodeTypes"
    :min-zoom="0.2"
    :max-zoom="2"
    :nodes-connectable="false"
    :edges-updatable="false"
    class="w-full h-full"
    style="background:#0b1220"
    @pane-ready="onPaneReady"
  >
    <MiniMap v-if="!compact" position="bottom-right" :node-color="minimapNodeColor" pannable zoomable />
  </VueFlow>
</template>
