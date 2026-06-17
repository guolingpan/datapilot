<script setup lang="ts">
import { Handle, Position } from '@vue-flow/core'

interface SourceData {
  label: string
  subtitle?: string
  icon: string
  color: string
  selected?: boolean
}
defineProps<{ data: SourceData }>()
</script>

<template>
  <div
    class="overview-node source-node"
    :style="{
      '--c': data.color,
      boxShadow: data.selected ? `0 0 0 2px ${data.color}, 0 0 24px ${data.color}55` : `0 0 14px ${data.color}30`,
    }"
  >
    <Handle type="target" :position="Position.Left" class="ov-handle"/>
    <Handle type="source" :position="Position.Right" class="ov-handle"/>
    <Handle id="bottom" type="source" :position="Position.Bottom" class="ov-handle"/>

    <div class="icon-wrap" :style="{ background: data.color + '22', color: data.color }">
      <span class="icon-txt">{{ data.icon }}</span>
    </div>
    <div class="text-wrap">
      <div class="node-label">{{ data.label }}</div>
      <div v-if="data.subtitle" class="node-sub">{{ data.subtitle }}</div>
    </div>
  </div>
</template>

<style scoped>
.overview-node {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px 12px;
  background: linear-gradient(135deg, #0d1b2e 0%, #0a1420 100%);
  border: 1px solid var(--c, #38bdf8);
  border-opacity: 0.6;
  border-radius: 10px;
  width: 148px;
  cursor: pointer;
  transition: box-shadow 0.2s, border-color 0.2s;
  position: relative;
}
.overview-node:hover {
  box-shadow: 0 0 0 1px var(--c), 0 0 20px var(--c, #38bdf8)44 !important;
}
.icon-wrap {
  width: 32px; height: 32px; border-radius: 8px;
  display: flex; align-items: center; justify-content: center;
  flex-shrink: 0;
}
.icon-txt { font-size: 16px; line-height: 1; }
.text-wrap { min-width: 0; }
.node-label { font-size: 12px; font-weight: 700; color: #e2e8f0; letter-spacing: 0.02em; }
.node-sub   { font-size: 10px; color: #64748b; margin-top: 2px; }
.ov-handle  { background: #1e293b !important; border: 2px solid #334155 !important; width: 8px !important; height: 8px !important; }
</style>
