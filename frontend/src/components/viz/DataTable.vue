<script setup lang="ts">
import { computed, ref } from 'vue'
import type { QueryResultEvent } from '@/types'

const props = defineProps<{ result: QueryResultEvent }>()

// ── 搜索 ──────────────────────────────────────────────────────
const search = ref('')

// ── 排序 ──────────────────────────────────────────────────────
const sortCol = ref<number | null>(null)
const sortDir = ref<'asc' | 'desc'>('asc')

function toggleSort(colIdx: number) {
  if (sortCol.value === colIdx) {
    sortDir.value = sortDir.value === 'asc' ? 'desc' : 'asc'
  } else {
    sortCol.value = colIdx
    sortDir.value = 'asc'
  }
  page.value = 1
}

// ── 分页 ──────────────────────────────────────────────────────
const PAGE_SIZE = 50
const page = ref(1)

const filteredRows = computed(() => {
  let rows = props.result.rows
  const q = search.value.trim().toLowerCase()
  if (q) {
    rows = rows.filter(row =>
      row.some(cell => String(cell ?? '').toLowerCase().includes(q))
    )
  }
  if (sortCol.value !== null) {
    const idx = sortCol.value
    const dir = sortDir.value === 'asc' ? 1 : -1
    rows = [...rows].sort((a, b) => {
      const av = a[idx] ?? ''
      const bv = b[idx] ?? ''
      // 数字优先数值比较
      const an = Number(av), bn = Number(bv)
      if (!isNaN(an) && !isNaN(bn)) return (an - bn) * dir
      return String(av).localeCompare(String(bv)) * dir
    })
  }
  return rows
})

const totalPages = computed(() => Math.max(1, Math.ceil(filteredRows.value.length / PAGE_SIZE)))

const pagedRows = computed(() => {
  const start = (page.value - 1) * PAGE_SIZE
  return filteredRows.value.slice(start, start + PAGE_SIZE)
})

// 页码列表（最多显示7个）
const pageNums = computed(() => {
  const total = totalPages.value
  const cur = page.value
  if (total <= 7) return Array.from({ length: total }, (_, i) => i + 1)
  const pages: (number | '...')[] = [1]
  if (cur > 3) pages.push('...')
  for (let i = Math.max(2, cur - 1); i <= Math.min(total - 1, cur + 1); i++) pages.push(i)
  if (cur < total - 2) pages.push('...')
  pages.push(total)
  return pages
})

// ── CSV 导出 ──────────────────────────────────────────────────
function exportCSV() {
  const headers = props.result.columns.join(',')
  const body = filteredRows.value
    .map(row => row.map(cell => {
      const s = String(cell ?? '')
      return s.includes(',') || s.includes('"') || s.includes('\n')
        ? `"${s.replace(/"/g, '""')}"` : s
    }).join(','))
    .join('\n')
  const blob = new Blob([`\uFEFF${headers}\n${body}`], { type: 'text/csv;charset=utf-8;' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = `query_${new Date().toISOString().slice(0, 10)}.csv`
  a.click()
  URL.revokeObjectURL(url)
}

// ── 数值检测（用于右对齐） ────────────────────────────────────
function isNumericCol(colIdx: number): boolean {
  const sample = props.result.rows.slice(0, 10)
  return sample.every(row => row[colIdx] === null || !isNaN(Number(row[colIdx])))
}
</script>

<template>
  <div class="h-full flex flex-col bg-panel text-t1">

    <!-- 工具栏 -->
    <div class="shrink-0 flex items-center gap-2 px-3 py-2 border-b border-theme bg-panel">
      <!-- 统计信息 -->
      <div class="text-xs text-t2 shrink-0">
        <span class="font-medium text-t1">{{ filteredRows.length }}</span>
        <span v-if="filteredRows.length !== result.total"> / {{ result.total }}</span>
        行 · {{ result.columns.length }} 列
        <span v-if="result.truncated" class="ml-1 text-amber-400">（已截断）</span>
      </div>

      <!-- 搜索框 -->
      <div class="flex-1 relative">
        <svg class="absolute left-2.5 top-1/2 -translate-y-1/2 w-3.5 h-3.5 text-t3 pointer-events-none"
          fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"/>
        </svg>
        <input
          v-model="search"
          placeholder="搜索数据..."
          class="w-full pl-8 pr-3 py-1 text-xs rounded-lg border border-theme focus:border-indigo-500 outline-none bg-card text-t1 placeholder:text-t3 transition-colors"
          @input="page = 1"
        />
        <button v-if="search" class="absolute right-2.5 top-1/2 -translate-y-1/2 text-t3 hover:text-t2"
          @click="search = ''; page = 1">
          <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
          </svg>
        </button>
      </div>

      <!-- CSV 导出 -->
      <button
        class="shrink-0 flex items-center gap-1.5 px-2.5 py-1 text-xs rounded-lg border border-theme hover:border-indigo-600 bg-card hover:bg-indigo-950/40 text-t2 hover:text-indigo-300 transition-all"
        title="导出 CSV"
        @click="exportCSV"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M12 10v6m0 0l-3-3m3 3l3-3m2 8H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z"/>
        </svg>
        CSV
      </button>
    </div>

    <!-- 表格 -->
    <div class="flex-1 overflow-auto">
      <table class="w-full text-xs border-collapse">
        <thead class="sticky top-0 z-10">
          <tr>
            <th
              v-for="(col, ci) in result.columns"
              :key="col"
              class="px-3 py-2.5 bg-card border-b border-theme font-medium text-t2 whitespace-nowrap cursor-pointer select-none group transition-colors hover:text-t1"
              :class="isNumericCol(ci) ? 'text-right' : 'text-left'"
              @click="toggleSort(ci)"
            >
              <div class="flex items-center gap-1" :class="isNumericCol(ci) ? 'justify-end' : ''">
                <span>{{ col }}</span>
                <span class="opacity-0 group-hover:opacity-50 transition-opacity">
                  <svg v-if="sortCol !== ci" class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 16V4m0 0L3 8m4-4l4 4m6 12v-12m0 12l4-4m-4 4l-4-4"/>
                  </svg>
                  <svg v-else-if="sortDir === 'asc'" class="w-3 h-3 opacity-100 text-indigo-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 15l7-7 7 7"/>
                  </svg>
                  <svg v-else class="w-3 h-3 opacity-100 text-indigo-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7"/>
                  </svg>
                </span>
                <!-- 当前排序列高亮 -->
                <svg v-if="sortCol === ci && sortDir === 'asc'" class="w-3 h-3 text-indigo-400 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 15l7-7 7 7"/>
                </svg>
                <svg v-else-if="sortCol === ci && sortDir === 'desc'" class="w-3 h-3 text-indigo-400 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7"/>
                </svg>
              </div>
            </th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="!pagedRows.length">
            <td :colspan="result.columns.length" class="px-3 py-8 text-center text-t3">
              无匹配结果
            </td>
          </tr>
          <tr
            v-else
            v-for="(row, ri) in pagedRows"
            :key="ri"
            class="border-b border-theme/50 hover:bg-card transition-colors"
            :class="ri % 2 === 0 ? '' : 'bg-card/30'"
          >
            <td
              v-for="(cell, ci) in row"
              :key="ci"
              class="px-3 py-2 whitespace-nowrap max-w-[220px] truncate text-t2"
              :class="isNumericCol(ci) ? 'text-right font-mono text-emerald-400' : ''"
              :title="String(cell ?? '')"
            >
              <span v-if="cell === null" class="text-t3 italic">NULL</span>
              <span v-else>{{ cell }}</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- 分页 -->
    <div v-if="totalPages > 1" class="shrink-0 flex items-center justify-between px-3 py-2 border-t border-theme bg-panel">
      <span class="text-xs text-t3">
        第 {{ (page - 1) * PAGE_SIZE + 1 }}–{{ Math.min(page * PAGE_SIZE, filteredRows.length) }} 行
      </span>
      <div class="flex items-center gap-1">
        <button
          class="px-2 py-1 rounded text-xs text-t2 hover:bg-card disabled:opacity-30 disabled:cursor-not-allowed transition-colors"
          :disabled="page === 1"
          @click="page--"
        >‹</button>
        <template v-for="p in pageNums" :key="String(p)">
          <span v-if="p === '...'" class="px-1 text-xs text-t3">…</span>
          <button
            v-else
            class="w-7 h-7 rounded text-xs transition-colors"
            :class="page === p
              ? 'bg-indigo-600 text-white font-medium'
              : 'text-t2 hover:bg-card'"
            @click="page = p as number"
          >{{ p }}</button>
        </template>
        <button
          class="px-2 py-1 rounded text-xs text-t2 hover:bg-card disabled:opacity-30 disabled:cursor-not-allowed transition-colors"
          :disabled="page === totalPages"
          @click="page++"
        >›</button>
      </div>
      <span class="text-xs text-t3">共 {{ totalPages }} 页</span>
    </div>
  </div>
</template>
