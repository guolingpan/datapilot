<script setup lang="ts">
import { ref } from 'vue'
import { Handle, Position } from '@vue-flow/core'

interface StorageData {
  label: string
  desc?: string
  count: number
  tables?: string[]
  color: string
  isLast?: boolean
  selected?: boolean
}

const props = defineProps<{ data: StorageData }>()
const expanded = ref(false)

function shortName(t: string) { return t.includes('.') ? t.split('.')[1] : t }
</script>

<template>
  <div
    class="sl-node"
    :style="{
      '--c': data.color,
      boxShadow: data.selected
        ? `0 0 0 2px ${data.color}, 0 0 28px ${data.color}66`
        : `0 0 12px ${data.color}33`,
      borderColor: data.selected ? data.color : data.color + '88',
    }"
    @click.stop="expanded = !expanded"
  >
    <Handle type="target" :position="Position.Left" class="ov-handle"/>
    <Handle v-if="!data.isLast" type="source" :position="Position.Right" class="ov-handle"/>

    <!-- Header -->
    <div class="sl-header">
      <span class="sl-label" :style="{ color: data.color }">{{ data.label }}</span>
      <span class="sl-count" :style="{ background: data.color + '22', color: data.color }">
        {{ data.count }}
      </span>
    </div>

    <!-- Desc -->
    <div class="sl-desc">{{ data.desc }}</div>

    <!-- Expand indicator -->
    <div class="sl-expand-hint" :style="{ color: data.color + 'aa' }">
      {{ expanded ? '▲' : '▼' }}
    </div>

    <!-- Expanded table list -->
    <Transition name="sl-expand">
      <div v-if="expanded && data.tables?.length" class="sl-tables">
        <div
          v-for="t in data.tables.slice(0, 8)"
          :key="t"
          class="sl-table-row"
          :title="t"
        >{{ shortName(t) }}</div>
        <div v-if="(data.tables?.length ?? 0) > 8" class="sl-more">
          +{{ (data.tables?.length ?? 0) - 8 }} 张
        </div>
      </div>
    </Transition>
  </div>
</template>

<style scoped>
.sl-node {
  background: linear-gradient(160deg, #0d1b2e 0%, #080f1c 100%);
  border: 1.5px solid;
  border-radius: 10px;
  width: 112px;
  padding: 8px 10px 6px;
  cursor: pointer;
  transition: box-shadow 0.2s, border-color 0.2s;
  position: relative;
  user-select: none;
}
.sl-node:hover { filter: brightness(1.08); }
.sl-header { display: flex; align-items: center; justify-content: space-between; }
.sl-label  { font-size: 13px; font-weight: 800; letter-spacing: 0.06em; }
.sl-count  { font-size: 10px; font-weight: 700; padding: 1px 5px; border-radius: 5px; }
.sl-desc   { font-size: 9px; color: #475569; margin-top: 4px; line-height: 1.3; }
.sl-expand-hint { font-size: 8px; text-align: center; margin-top: 4px; opacity: 0.6; }

.sl-tables { margin-top: 6px; border-top: 1px solid #1e2d40; padding-top: 6px; }
.sl-table-row {
  font-size: 9px; color: #94a3b8;
  padding: 2px 0;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
  line-height: 1.4;
}
.sl-table-row:hover { color: #cbd5e1; }
.sl-more { font-size: 9px; color: #475569; margin-top: 2px; text-align: right; }

.sl-expand-enter-active, .sl-expand-leave-active { transition: all 0.25s ease; overflow: hidden; }
.sl-expand-enter-from, .sl-expand-leave-to       { opacity: 0; max-height: 0; transform: translateY(-4px); }
.sl-expand-enter-to,   .sl-expand-leave-from     { opacity: 1; max-height: 300px; transform: translateY(0); }

.ov-handle { background: #1e293b !important; border: 2px solid #334155 !important; width: 8px !important; height: 8px !important; }
</style>
