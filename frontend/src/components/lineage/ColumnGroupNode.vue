<script setup lang="ts">
import { computed } from 'vue'
import { Handle, Position } from '@vue-flow/core'

interface ColNodeData {
  name: string
  type: string
  comment?: string
  hasLineage: boolean
}

interface ColumnGroupNodeData {
  table_id: string
  table_name: string
  layer?: string
  node_type?: string
  isCenter: boolean
  collapsed: boolean
  color: string
  col_nodes: ColNodeData[]
  nodeWidth: number
  onReload: () => void
  onColClick?: (col: string) => void
  onToggleCollapse: () => void
}

const HEADER_H = 36
const ROW_H = 28
const ROW_H_COMMENT = 40

function rowH(col?: ColNodeData) {
  return col?.comment ? ROW_H_COMMENT : ROW_H
}

function handleTopForRow(cols: ColNodeData[], rowIndex: number): string {
  let top = HEADER_H
  for (let i = 0; i < rowIndex; i++) top += rowH(cols[i])
  top += rowH(cols[rowIndex]) / 2
  return `${top}px`
}

const props = defineProps<{ data: ColumnGroupNodeData }>()

const shortName = computed(() => {
  const n = props.data.table_name
  return n.includes('.') ? n.split('.')[1] : n
})

const headerBg = computed(() =>
  props.data.isCenter ? '#fff' : props.data.color
)
const headerFg = computed(() =>
  props.data.isCenter ? props.data.color : '#fff'
)
const borderStyle = computed(() =>
  props.data.isCenter
    ? `2px solid ${props.data.color}`
    : `1.5px solid ${props.data.color}55`
)

function handleStyle(rowIndex: number, side: 'left' | 'right', hasLineage: boolean) {
  return {
    top: handleTopForRow(props.data.col_nodes, rowIndex),
    [side]: '-5px',
    width: '10px',
    height: '10px',
    background: hasLineage ? '#334155' : 'transparent',
    border: hasLineage ? '2px solid #475569' : '1.5px solid #1e293b',
    borderRadius: '50%',
    cursor: 'default',
    transform: 'translateY(-50%)',
  }
}

function centerHandleStyle(side: 'left' | 'right') {
  return {
    top: `${HEADER_H / 2}px`,
    [side]: '-5px',
    width: '10px',
    height: '10px',
    background: '#334155',
    border: '2px solid #475569',
    borderRadius: '50%',
    cursor: 'default',
    transform: 'translateY(-50%)',
  }
}
</script>

<template>
  <div
    :style="{
      width: data.nodeWidth + 'px',
      background: '#0f172a',
      border: borderStyle,
      borderRadius: '7px',
      overflow: 'hidden',
      fontFamily: '\'JetBrains Mono\', ui-monospace, monospace',
      boxSizing: 'border-box',
      boxShadow: data.isCenter
        ? `0 0 0 3px ${data.color}33, 0 4px 24px rgba(0,0,0,0.5)`
        : '0 2px 12px rgba(0,0,0,0.4)',
      position: 'relative',
      cursor: 'default',
    }"
    @dblclick.stop="data.onReload()"
  >
    <!-- Collapsed: single center handles -->
    <template v-if="data.collapsed">
      <Handle
        type="target"
        id="tgt-_node_"
        :position="Position.Left"
        :style="centerHandleStyle('left')"
      />
      <Handle
        type="source"
        id="src-_node_"
        :position="Position.Right"
        :style="centerHandleStyle('right')"
      />
    </template>

    <!-- Expanded: per-column handles -->
    <template v-else>
      <template v-for="(col, i) in data.col_nodes" :key="col.name">
        <Handle
          type="target"
          :id="`tgt-${col.name}`"
          :position="Position.Left"
          :style="handleStyle(i, 'left', col.hasLineage)"
        />
        <Handle
          type="source"
          :id="`src-${col.name}`"
          :position="Position.Right"
          :style="handleStyle(i, 'right', col.hasLineage)"
        />
      </template>
    </template>

    <!-- Header -->
    <div
      :style="{
        background: headerBg,
        height: HEADER_H + 'px',
        display: 'flex',
        alignItems: 'center',
        gap: '6px',
        padding: '0 8px 0 10px',
        overflow: 'hidden',
        flexShrink: 0,
      }"
    >
      <span
        :style="{
          background: data.isCenter ? data.color + '22' : 'rgba(0,0,0,0.18)',
          color: headerFg,
          borderRadius: '4px',
          padding: '1px 4px',
          fontSize: '9px',
          fontWeight: '700',
          flexShrink: 0,
        }"
      >{{ data.layer ?? 'T' }}</span>
      <span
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
      <!-- Collapse toggle (non-center tables only) -->
      <button
        v-if="!data.isCenter"
        :style="{
          background: 'transparent',
          border: 'none',
          color: headerFg,
          cursor: 'pointer',
          padding: '0 2px',
          fontSize: '11px',
          opacity: 0.75,
          flexShrink: 0,
          lineHeight: 1,
        }"
        :title="data.collapsed ? '展开字段' : '折叠字段'"
        @click.stop="data.onToggleCollapse()"
      >{{ data.collapsed ? '▸' : '▾' }}</button>
    </div>

    <!-- Column rows (only when expanded) -->
    <template v-if="!data.collapsed">
      <div
        v-for="col in data.col_nodes"
        :key="col.name"
        :title="col.comment ? `${col.name}：${col.comment}` : col.name"
        :style="{
          display: 'flex',
          alignItems: 'center',
          padding: '0 12px',
          height: rowH(col) + 'px',
          borderBottom: '1px solid #ffffff08',
          gap: '6px',
          opacity: col.hasLineage ? 1 : 0.35,
          cursor: data.onColClick && col.hasLineage ? 'pointer' : 'default',
        }"
        @click.stop="data.onColClick && col.hasLineage && data.onColClick(col.name)"
      >
        <span
          :style="{
            width: '6px',
            height: '6px',
            borderRadius: '50%',
            background: col.hasLineage ? data.color : '#334155',
            flexShrink: 0,
          }"
        />
        <span :style="{ flex: 1, overflow: 'hidden', minWidth: 0 }">
          <span
            :style="{
              display: 'block',
              color: col.hasLineage ? '#cbd5e1' : '#475569',
              fontSize: '11px',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              whiteSpace: 'nowrap',
            }"
          >{{ col.name }}</span>
          <span
            v-if="col.comment"
            :title="col.comment"
            :style="{
              display: 'block',
              color: '#94a3b8',
              fontSize: '9px',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              whiteSpace: 'nowrap',
              marginTop: '1px',
            }"
          >{{ col.comment }}</span>
        </span>
        <span :style="{ color: '#334155', fontSize: '9px', flexShrink: 0, whiteSpace: 'nowrap' }">
          {{ col.type }}
        </span>
      </div>
      <div :style="{ height: '6px' }" />
    </template>
  </div>
</template>
