<script setup lang="ts">
import { computed } from 'vue'
import { Handle, Position } from '@vue-flow/core'

interface Column {
  name: string
  type: string
  comment: string
}

interface TableCardData {
  id: string
  name: string
  node_type: string
  layer?: string
  isCenter: boolean
  isStub?: boolean
  color: string
  columns: Column[]
  nodeWidth: number
  nodeHeight: number
  onSelect: () => void
  onReload: () => void
}

const props = defineProps<{ data: TableCardData }>()

const MAX_COLS = 8

const shortName = computed(() => {
  const n = props.data.name
  return n.includes('.') ? n.split('.')[1] : n
})

const displayCols = computed(() => props.data.columns.slice(0, MAX_COLS))
const hiddenCount = computed(() => Math.max(0, props.data.columns.length - MAX_COLS))

const headerBg = computed(() => {
  if (props.data.isStub) return '#111827'
  return props.data.isCenter ? '#fff' : props.data.color
})
const headerFg = computed(() => {
  if (props.data.isStub) return '#6b7280'
  return props.data.isCenter ? props.data.color : '#fff'
})
const borderStyle = computed(() => {
  if (props.data.isStub) return '1px dashed #334155'
  return props.data.isCenter
    ? `2px solid ${props.data.color}`
    : `1.5px solid ${props.data.color}55`
})

const typeIcon = computed(() => {
  if (props.data.node_type === 'sr_view') return 'V'
  if (props.data.node_type === 'hive_table') return 'H'
  return 'T'
})
</script>

<template>
  <div
    :style="{
      width: data.nodeWidth + 'px',
      minHeight: data.nodeHeight + 'px',
      background: '#0f172a',
      border: borderStyle,
      borderRadius: '7px',
      overflow: 'hidden',
      fontFamily: '\'JetBrains Mono\', ui-monospace, monospace',
      cursor: 'pointer',
      boxSizing: 'border-box',
      boxShadow: data.isCenter ? `0 0 0 3px ${data.color}33, 0 4px 24px rgba(0,0,0,0.5)` : '0 2px 12px rgba(0,0,0,0.4)',
    }"
    @click.stop="data.onSelect()"
    @dblclick.stop="data.onReload()"
  >
    <Handle type="target" :position="Position.Left" style="background:#334155;width:8px;height:8px;border:2px solid #1e293b" />
    <Handle type="source" :position="Position.Right" style="background:#334155;width:8px;height:8px;border:2px solid #1e293b" />

    <!-- Header -->
    <div
      :style="{
        background: headerBg,
        height: '36px',
        display: 'flex',
        alignItems: 'center',
        gap: '6px',
        padding: '0 10px',
        overflow: 'hidden',
        flexShrink: 0,
      }"
    >
      <!-- Icon badge -->
      <span
        :style="{
          background: data.isCenter ? data.color + '22' : 'rgba(0,0,0,0.18)',
          color: headerFg,
          borderRadius: '4px',
          width: '18px',
          height: '18px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontSize: '9px',
          fontWeight: '700',
          flexShrink: 0,
        }"
      >{{ typeIcon }}</span>
      <!-- Table name -->
      <span
        :title="data.name"
        :style="{
          fontSize: '12px',
          fontWeight: '600',
          color: headerFg,
          overflow: 'hidden',
          textOverflow: 'ellipsis',
          whiteSpace: 'nowrap',
          flex: 1,
        }"
      >{{ shortName }}</span>
      <!-- Layer badge -->
      <span
        v-if="data.layer"
        :style="{
          fontSize: '9px',
          color: data.isCenter ? data.color + 'aa' : 'rgba(255,255,255,0.55)',
          flexShrink: 0,
          fontWeight: '500',
        }"
      >{{ data.layer }}</span>
    </div>

    <!-- Stub hint -->
    <div
      v-if="data.isStub"
      :title="data.name"
      :style="{ padding: '6px 10px 8px', textAlign: 'center', color: '#4b5563', fontSize: '11px' }"
    >点击查看上游 →</div>

    <!-- Columns -->
    <div v-else-if="data.columns.length > 0">
      <div
        v-for="col in displayCols"
        :key="col.name"
        :style="{
          display: 'flex',
          alignItems: 'center',
          padding: '0 10px',
          height: '24px',
          borderBottom: '1px solid #ffffff08',
          gap: '6px',
        }"
      >
        <span :style="{ color: '#94a3b8', fontSize: '10px', flex: 1, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }">
          {{ col.name }}
        </span>
        <span :style="{ color: '#475569', fontSize: '9px', flexShrink: 0, whiteSpace: 'nowrap' }">
          {{ col.type }}
        </span>
      </div>
      <div
        v-if="hiddenCount > 0"
        :style="{ padding: '3px 10px 6px', color: '#475569', fontSize: '9px' }"
      >… +{{ hiddenCount }} 列</div>
      <div v-else :style="{ height: '6px' }" />
    </div>
    <div v-else-if="!data.isStub" :style="{ height: '10px' }" />
  </div>
</template>
