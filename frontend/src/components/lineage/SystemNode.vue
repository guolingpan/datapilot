<script setup lang="ts">
import { computed } from 'vue'
import { Handle, Position } from '@vue-flow/core'

interface SystemNodeData {
  id: string
  name: string
  node_type: string
  isCenter: boolean
  color: string
  icon: string
  label: string
  nodeWidth: number
  nodeHeight: number
  onSelect: () => void
  onReload: () => void
}

const props = defineProps<{ data: SystemNodeData }>()

const shortName = computed(() => {
  const n = props.data.name
  if (props.data.node_type === 'flink_job' || props.data.node_type === 'spark_job')
    return n.replace(/^us_idc_/, '').replace(/_/g, ' ')
  return n
})
</script>

<template>
  <div
    :style="{
      width: data.nodeWidth + 'px',
      height: data.nodeHeight + 'px',
      background: '#0f172a',
      border: data.isCenter ? `2px solid ${data.color}` : `1.5px solid ${data.color}55`,
      borderRadius: '7px',
      overflow: 'hidden',
      fontFamily: '\'JetBrains Mono\', ui-monospace, monospace',
      cursor: 'pointer',
      boxSizing: 'border-box',
      boxShadow: data.isCenter
        ? `0 0 0 3px ${data.color}33, 0 4px 24px rgba(0,0,0,0.5)`
        : '0 2px 10px rgba(0,0,0,0.35)',
      display: 'flex',
      flexDirection: 'column',
      alignItems: 'center',
      justifyContent: 'center',
      gap: '6px',
    }"
    @click.stop="data.onSelect()"
    @dblclick.stop="data.onReload()"
  >
    <Handle type="target" :position="Position.Left" style="background:#334155;width:8px;height:8px;border:2px solid #1e293b" />
    <Handle type="source" :position="Position.Right" style="background:#334155;width:8px;height:8px;border:2px solid #1e293b" />

    <!-- Icon -->
    <span
      :style="{
        background: data.color,
        borderRadius: '6px',
        width: '28px',
        height: '28px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        fontSize: '13px',
        fontWeight: '700',
        color: '#fff',
        flexShrink: 0,
      }"
    >{{ data.icon }}</span>

    <!-- Name -->
    <span
      :style="{
        fontSize: '10px',
        color: '#cbd5e1',
        textAlign: 'center',
        padding: '0 8px',
        lineHeight: '1.3',
        overflow: 'hidden',
        textOverflow: 'ellipsis',
        display: '-webkit-box',
        WebkitLineClamp: '2',
        WebkitBoxOrient: 'vertical',
        maxWidth: '100%',
      }"
    >{{ shortName }}</span>

    <!-- Type label -->
    <span
      :style="{
        fontSize: '8px',
        color: data.color,
        fontWeight: '600',
        letterSpacing: '0.05em',
        textTransform: 'uppercase',
      }"
    >{{ data.label }}</span>
  </div>
</template>
