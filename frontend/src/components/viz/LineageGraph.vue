<script setup lang="ts">
import { computed, ref } from 'vue'
import type { LineageEvent } from '@/types'
import type { UnifiedLineageNode } from '@/components/lineage/lineageTypes'
import { fromSSELineage } from '@/components/lineage/lineageAdapters'
import LineageFlowCanvas from '@/components/lineage/LineageFlowCanvas.vue'
import { useChatStore } from '@/stores/chat'

const props = defineProps<{ lineage: LineageEvent }>()
const emit = defineEmits<{ nodeClick: [tableName: string] }>()
const chatStore = useChatStore()

const direction = ref<'upstream' | 'downstream' | 'both'>('upstream')
const depth = ref<1 | 2 | 3>(1)
const graph = computed(() => fromSSELineage(props.lineage))

function normalizedName(node: UnifiedLineageNode): string {
  return node.name || (node.id.includes(':') ? node.id.split(':').slice(1).join(':') : node.id)
}

function openFullGraph() {
  const target = props.lineage.target_table ?? graph.value.nodes.find(node => node.isTarget)?.name
  if (target) chatStore.openFullLineage(target)
}
</script>

<template>
  <div class="w-full h-full flex flex-col bg-slate-950">
    <div class="shrink-0 px-3 py-2 border-b border-slate-700 flex items-center gap-2 text-xs">
      <button
        v-for="item in ([['upstream', '上游'], ['downstream', '下游'], ['both', '双向']] as const)"
        :key="item[0]"
        class="px-2 py-1 rounded border transition-colors"
        :class="direction === item[0] ? 'bg-indigo-600 border-indigo-500 text-white' : 'border-slate-700 text-slate-400 hover:bg-slate-800'"
        @click="direction = item[0]"
      >{{ item[1] }}</button>

      <select v-model="depth" class="bg-slate-900 border border-slate-700 rounded px-2 py-1 text-slate-200">
        <option :value="1">1 跳</option>
        <option :value="2">2 跳</option>
        <option :value="3">3 跳</option>
      </select>

      <button
        class="ml-auto px-2 py-1 rounded border border-cyan-700/60 text-cyan-300 hover:bg-cyan-950/50"
        @click="openFullGraph"
      >完整血缘 ↗</button>
    </div>

    <div class="flex-1 min-h-0">
      <LineageFlowCanvas
        :nodes="graph.nodes"
        :edges="graph.edges"
        :target-id="graph.targetId"
        :direction="direction"
        :depth="depth"
        compact
        @node-click="emit('nodeClick', normalizedName($event))"
        @node-expand="emit('nodeClick', normalizedName($event))"
      />
    </div>
  </div>
</template>
