<script setup lang="ts">
import { computed, ref } from 'vue'

const props = defineProps<{
  originalSql: string
  modifiedSql: string
}>()

// ── Diff 算法（LCS，无额外依赖） ───────────────────────────────────────────

type DiffLine =
  | { type: 'unchanged'; content: string }
  | { type: 'removed';   content: string }
  | { type: 'added';     content: string }

function diffLines(before: string[], after: string[]): DiffLine[] {
  const m = before.length
  const n = after.length

  // LCS DP table
  const dp: number[][] = Array.from({ length: m + 1 }, () => new Array(n + 1).fill(0))
  for (let i = m - 1; i >= 0; i--) {
    for (let j = n - 1; j >= 0; j--) {
      if (before[i] === after[j]) dp[i]![j] = dp[i + 1]![j + 1]! + 1
      else dp[i]![j] = Math.max(dp[i + 1]![j]!, dp[i]![j + 1]!)
    }
  }

  // Trace back
  const result: DiffLine[] = []
  let i = 0
  let j = 0
  while (i < m || j < n) {
    if (i < m && j < n && before[i] === after[j]) {
      result.push({ type: 'unchanged', content: before[i]! })
      i++; j++
    } else if (j < n && (i >= m || dp[i]![j + 1]! >= dp[i + 1]![j]!)) {
      result.push({ type: 'added', content: after[j]! })
      j++
    } else {
      result.push({ type: 'removed', content: before[i]! })
      i++
    }
  }
  return result
}

const diffResult = computed<DiffLine[]>(() => {
  const before = props.originalSql.split('\n')
  const after  = props.modifiedSql.split('\n')
  return diffLines(before, after)
})

const stats = computed(() => ({
  added:   diffResult.value.filter(l => l.type === 'added').length,
  removed: diffResult.value.filter(l => l.type === 'removed').length,
}))

// ── 行号（分别给 before/after 计算） ──────────────────────────────────────

function getLineNumbers(lines: DiffLine[]) {
  let before = 0
  let after  = 0
  return lines.map(l => {
    if (l.type === 'removed')   { before++; return { before, after: '' } }
    if (l.type === 'added')     { after++;  return { before: '', after } }
    before++; after++
    return { before, after }
  })
}

const lineNumbers = computed(() => getLineNumbers(diffResult.value))

// ── 复制改后 SQL ────────────────────────────────────────────────────────────
const copied = ref(false)
async function copy() {
  await navigator.clipboard.writeText(props.modifiedSql)
  copied.value = true
  setTimeout(() => { copied.value = false }, 2000)
}
</script>

<template>
  <div class="rounded-xl overflow-hidden border border-blue-800/50 shadow-lg bg-slate-800/50">

    <!-- 标题栏：git diff 风格 -->
    <div class="flex items-center justify-between bg-gradient-to-r from-slate-700 to-slate-600 px-4 py-2.5 border-b border-blue-800/40">
      <div class="flex items-center gap-3">
        <!-- macOS 圆点 -->
        <div class="flex gap-1.5">
          <span class="w-2.5 h-2.5 rounded-full bg-red-500/80"></span>
          <span class="w-2.5 h-2.5 rounded-full bg-yellow-500/80"></span>
          <span class="w-2.5 h-2.5 rounded-full bg-green-500/80"></span>
        </div>
        <span class="text-xs text-slate-400 font-mono">SQL 改造对比 · StarRocks</span>
        <!-- 增删统计 -->
        <div class="flex items-center gap-1.5 text-[11px] font-mono">
          <span class="text-green-400">+{{ stats.added }}</span>
          <span class="text-red-400">-{{ stats.removed }}</span>
        </div>
      </div>
      <button
        class="flex items-center gap-1.5 text-xs px-2.5 py-1 rounded-md transition-colors"
        :class="copied
          ? 'bg-emerald-900/60 text-emerald-300 border border-emerald-700/60'
          : 'bg-slate-700 text-slate-400 hover:text-slate-200 hover:bg-slate-600 border border-slate-600/60'"
        @click="copy"
      >
        <svg v-if="!copied" class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M8 16H6a2 2 0 01-2-2V6a2 2 0 012-2h8a2 2 0 012 2v2m-6 12h8a2 2 0 002-2v-8a2 2 0 00-2-2h-8a2 2 0 00-2 2v8a2 2 0 002 2z"/>
        </svg>
        <svg v-else class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7"/>
        </svg>
        {{ copied ? '已复制' : '复制改后' }}
      </button>
    </div>

    <!-- git diff 文件头 -->
    <div class="bg-slate-900/80 px-4 py-1.5 border-b border-slate-700/60 font-mono text-[11px] text-slate-500">
      <span class="text-red-400/80">--- a/etl.sql</span>
      <span class="mx-3 text-slate-600">·</span>
      <span class="text-green-400/80">+++ b/etl.sql</span>
    </div>

    <!-- diff 内容 -->
    <div class="overflow-x-auto max-h-[520px] overflow-y-auto">
      <table class="w-full border-collapse font-mono text-xs leading-5">
        <tbody>
          <tr
            v-for="(line, idx) in diffResult"
            :key="idx"
            :class="{
              'bg-red-950/40':   line.type === 'removed',
              'bg-green-950/40': line.type === 'added',
              'bg-transparent':  line.type === 'unchanged',
            }"
          >
            <!-- 行号 before -->
            <td
              class="select-none text-right pr-2 pl-3 py-0 w-9 border-r border-slate-700/40 text-slate-600"
              :class="{
                'text-red-800/80':   line.type === 'removed',
                'text-green-800/80': line.type === 'added',
              }"
            >{{ lineNumbers[idx]?.before }}</td>

            <!-- 行号 after -->
            <td
              class="select-none text-right pr-2 pl-1 py-0 w-9 border-r border-slate-700/40 text-slate-600"
              :class="{
                'text-red-800/80':   line.type === 'removed',
                'text-green-800/80': line.type === 'added',
              }"
            >{{ lineNumbers[idx]?.after }}</td>

            <!-- 符号 -->
            <td
              class="select-none px-1.5 py-0 w-5 text-center font-bold"
              :class="{
                'text-red-400':   line.type === 'removed',
                'text-green-400': line.type === 'added',
                'text-slate-700': line.type === 'unchanged',
              }"
            >
              <span v-if="line.type === 'removed'">−</span>
              <span v-else-if="line.type === 'added'">+</span>
              <span v-else>&nbsp;</span>
            </td>

            <!-- 代码内容 -->
            <td
              class="py-0 pr-4 pl-1 whitespace-pre"
              :class="{
                'text-red-300':    line.type === 'removed',
                'text-green-300':  line.type === 'added',
                'text-slate-300':  line.type === 'unchanged',
              }"
            >{{ line.content }}</td>
          </tr>
        </tbody>
      </table>
    </div>

  </div>
</template>
