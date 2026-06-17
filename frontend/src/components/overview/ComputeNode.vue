<script setup lang="ts">
import { Handle, Position } from '@vue-flow/core'

interface ComputeData {
  label: string
  subtitle?: string
  badge?: string
  icon: string
  color: string
  selected?: boolean
}
defineProps<{ data: ComputeData }>()
</script>

<template>
  <div
    class="overview-node compute-node"
    :style="{
      '--c': data.color,
      boxShadow: data.selected ? `0 0 0 2px ${data.color}, 0 0 28px ${data.color}55` : `0 0 16px ${data.color}30`,
    }"
  >
    <Handle type="target" :position="Position.Left" class="ov-handle"/>
    <Handle type="source" :position="Position.Right" class="ov-handle"/>

    <div class="icon-wrap" :style="{ background: data.color + '20', color: data.color }">
      <span class="icon-txt">{{ data.icon }}</span>
    </div>
    <div class="text-wrap">
      <div class="node-label">{{ data.label }}</div>
      <div v-if="data.subtitle" class="node-sub">{{ data.subtitle }}</div>
      <div v-if="data.badge" class="badge" :style="{ background: data.color + '22', color: data.color }">
        {{ data.badge }}
      </div>
    </div>
  </div>
</template>

<style scoped>
.overview-node {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 9px 12px;
  background: linear-gradient(135deg, #0d1b2e 0%, #0a1420 100%);
  border: 1.5px solid var(--c, #22c55e);
  border-radius: 10px;
  width: 158px;
  cursor: pointer;
  transition: box-shadow 0.2s;
  position: relative;
}
.overview-node:hover {
  box-shadow: 0 0 0 1px var(--c), 0 0 22px var(--c)44 !important;
}
.icon-wrap  { width: 34px; height: 34px; border-radius: 9px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.icon-txt   { font-size: 18px; line-height: 1; }
.text-wrap  { min-width: 0; }
.node-label { font-size: 12px; font-weight: 700; color: #e2e8f0; }
.node-sub   { font-size: 10px; color: #64748b; margin-top: 1px; }
.badge      { font-size: 9px; font-weight: 600; padding: 1px 6px; border-radius: 4px; margin-top: 3px; display: inline-block; letter-spacing: 0.03em; }
.ov-handle  { background: #1e293b !important; border: 2px solid #334155 !important; width: 8px !important; height: 8px !important; }
</style>
