<script setup lang="ts">
import { Handle, Position } from '@vue-flow/core'

interface SchedulerData {
  label: string
  subtitle: string
  count: number
  schedule: string
  color: string
  selected?: boolean
}
defineProps<{ data: SchedulerData }>()
</script>

<template>
  <div
    class="sched-node"
    :style="{
      '--c': data.color,
      boxShadow: data.selected ? `0 0 0 2px ${data.color}, 0 0 24px ${data.color}55` : `0 0 12px ${data.color}25`,
    }"
  >
    <Handle type="target" :position="Position.Left"   class="ov-handle"/>
    <Handle type="source" :position="Position.Right"  class="ov-handle"/>
    <Handle type="source" :position="Position.Top"    class="ov-handle"/>
    <Handle type="source" :position="Position.Bottom" class="ov-handle"/>

    <div class="sched-top">
      <span class="sched-icon">🐬</span>
      <div>
        <div class="sched-title" :style="{ color: data.color }">{{ data.label }}</div>
        <div class="sched-sub">{{ data.subtitle }}</div>
      </div>
    </div>
    <div class="sched-stats">
      <div class="stat-pill" :style="{ background: data.color + '18', color: data.color }">
        {{ data.count }} 工作流
      </div>
      <div class="stat-pill gray">{{ data.schedule }}</div>
    </div>
  </div>
</template>

<style scoped>
.sched-node {
  background: linear-gradient(135deg, #0d1828 0%, #080f1a 100%);
  border: 1.5px solid var(--c, #64748b);
  border-radius: 10px;
  width: 168px;
  padding: 8px 12px;
  cursor: pointer;
  transition: box-shadow 0.2s;
  position: relative;
}
.sched-node:hover { box-shadow: 0 0 0 1px var(--c), 0 0 20px var(--c)44 !important; }
.sched-top   { display: flex; align-items: center; gap: 8px; }
.sched-icon  { font-size: 20px; }
.sched-title { font-size: 11px; font-weight: 700; letter-spacing: 0.04em; }
.sched-sub   { font-size: 9px; color: #64748b; margin-top: 1px; }
.sched-stats { display: flex; gap: 4px; margin-top: 6px; flex-wrap: wrap; }
.stat-pill   { font-size: 9px; font-weight: 600; padding: 2px 6px; border-radius: 4px; }
.gray        { background: #1e293b; color: #64748b; }
.ov-handle   { background: #1e293b !important; border: 2px solid #334155 !important; width: 8px !important; height: 8px !important; }
</style>
