<script setup lang="ts">
import { computed, ref, watch, onBeforeUnmount } from 'vue'
import type { ChatBubble } from '@/types'
import { highlightSQL } from '@/composables/useShiki'
import MarkdownRenderer from '@/components/chat/MarkdownRenderer.vue'
import SqlDiffViewer from '@/components/chat/SqlDiffViewer.vue'
import { useChatStore } from '@/stores/chat'

const props = defineProps<{ bubble: ChatBubble }>()
const chatStore = useChatStore()

const isUser = computed(() => props.bubble.role === 'user')
const isStreaming = computed(() => props.bubble.status === 'streaming')
const hasSQL = computed(() => !!props.bubble.sql)
const hasDiff = computed(() => !!props.bubble.sql && !!props.bubble.originalSql)
const hasResult = computed(() => !!props.bubble.queryResult)
const hasError = computed(() => props.bubble.status === 'error')
const expertProgress = computed(() => props.bubble.expertProgress)

const sqlHtml = ref<string>('')
const sqlCopied = ref(false)

// 高亮 SQL — 带 200ms 防抖，避免流式输出时每个 token 都触发
let highlightTimer: ReturnType<typeof setTimeout> | null = null
watch(
  () => props.bubble.sql,
  (sql) => {
    if (!sql) { sqlHtml.value = ''; return }
    if (highlightTimer) clearTimeout(highlightTimer)
    highlightTimer = setTimeout(async () => {
      highlightTimer = null
      sqlHtml.value = await highlightSQL(sql)
    }, 200)
  },
  { immediate: true },
)

let copyTimer: ReturnType<typeof setTimeout> | null = null
async function copySQL() {
  if (!props.bubble.sql) return
  await navigator.clipboard.writeText(props.bubble.sql)
  sqlCopied.value = true
  if (copyTimer) clearTimeout(copyTimer)
  copyTimer = setTimeout(() => { sqlCopied.value = false }, 2000)
}

onBeforeUnmount(() => {
  if (highlightTimer) clearTimeout(highlightTimer)
  if (copyTimer) clearTimeout(copyTimer)
})

function formatTime(ts: number) {
  return new Date(ts).toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' })
}
</script>

<template>
  <!-- ── 用户消息：右对齐气泡 ── -->
  <div v-if="isUser" class="flex justify-end gap-3 px-2">
    <div class="max-w-[72%]">
      <div class="bg-gradient-to-r from-blue-600 to-blue-500 text-white rounded-2xl rounded-tr-sm px-4 py-2.5 text-sm leading-relaxed shadow-lg shadow-blue-900/30 hover:shadow-blue-900/50 transition-shadow">
        {{ bubble.content }}
      </div>
      <p class="text-xs text-slate-500 mt-1 text-right pr-1">{{ formatTime(bubble.timestamp) }}</p>
    </div>
    <!-- User avatar -->
    <div class="shrink-0 w-8 h-8 rounded-full bg-gradient-to-br from-blue-400 to-cyan-500 flex items-center justify-center text-xs font-bold text-white shadow-md shadow-blue-900/40">
      我
    </div>
  </div>

  <!-- ── AI 消息：全宽卡片 ── -->
  <div v-else class="flex gap-3 px-2">
    <!-- AI avatar -->
    <div class="shrink-0 w-8 h-8 rounded-xl bg-gradient-to-br from-cyan-500 to-blue-600 flex items-center justify-center shadow-md shadow-blue-900/30 mt-0.5">
      <svg class="w-4 h-4 text-white" fill="none" viewBox="0 0 24 24" stroke="currentColor">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
          d="M9.75 17L9 20l-1 1h8l-1-1-.75-3M3 13h18M5 17h14a2 2 0 002-2V5a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z" />
      </svg>
    </div>

    <div class="flex-1 min-w-0 space-y-2.5">

      <!-- Thinking / 进度提示（无 content 时显示，有 content 后自动隐藏） -->
      <div v-if="isStreaming && !bubble.content"
        class="flex items-center gap-2.5 bg-slate-700/40 border border-slate-600/50 rounded-xl px-3.5 py-2.5 backdrop-blur-sm">
        <div class="flex gap-1 shrink-0">
          <span class="thinking-dot w-1.5 h-1.5 bg-cyan-400 rounded-full"></span>
          <span class="thinking-dot w-1.5 h-1.5 bg-cyan-400 rounded-full"></span>
          <span class="thinking-dot w-1.5 h-1.5 bg-cyan-400 rounded-full"></span>
        </div>
        <span class="text-xs text-slate-300 leading-relaxed">{{ bubble.thinkingText || '正在思考...' }}</span>
      </div>

      <!-- Expert Mode：只展示可公开计划和工具摘要，不展示模型隐藏思维过程 -->
      <div v-if="expertProgress"
        class="rounded-xl border border-violet-700/50 bg-violet-950/20 overflow-hidden">
        <div class="flex items-center gap-2 px-3.5 py-2.5 border-b border-violet-800/40 bg-violet-900/20">
          <span class="w-2 h-2 rounded-full bg-violet-400" :class="{ 'animate-pulse': isStreaming }"></span>
          <span class="text-xs font-semibold text-violet-200">Expert Investigation</span>
          <span class="ml-auto text-[11px] text-violet-400">{{ expertProgress.message }}</span>
        </div>
        <div class="grid gap-3 p-3 md:grid-cols-2">
          <div>
            <p class="text-[11px] uppercase tracking-wider text-slate-500 mb-2">Analysis Plan</p>
            <div class="space-y-1.5">
              <div v-for="todo in expertProgress.plan" :key="todo.id" class="flex items-start gap-2 text-xs">
                <span class="mt-0.5"
                  :class="todo.status === 'completed' ? 'text-emerald-400' : todo.status === 'failed' ? 'text-red-400' : 'text-slate-500'">
                  {{ todo.status === 'completed' ? '✓' : todo.status === 'failed' ? '!' : '○' }}
                </span>
                <span :class="todo.status === 'completed' ? 'text-slate-300' : 'text-slate-500'">{{ todo.description }}</span>
              </div>
            </div>
          </div>
          <div>
            <p class="text-[11px] uppercase tracking-wider text-slate-500 mb-2">Tool Trace</p>
            <div v-if="expertProgress.tools.length" class="space-y-1.5 max-h-40 overflow-y-auto">
              <div v-for="tool in expertProgress.tools" :key="tool.step"
                class="rounded-md bg-slate-900/60 px-2.5 py-1.5 text-[11px]">
                <div class="flex items-center gap-2">
                  <code class="text-cyan-300">{{ tool.tool }}</code>
                  <span :class="tool.status === 'success' ? 'text-emerald-400' : 'text-red-400'">{{ tool.status }}</span>
                  <span class="ml-auto text-slate-600">{{ tool.latency_ms.toFixed(1) }}ms</span>
                </div>
                <p class="mt-0.5 text-slate-500 truncate">{{ tool.output_summary }}</p>
              </div>
            </div>
            <p v-else class="text-xs text-slate-600">等待工具执行…</p>
          </div>
        </div>
      </div>

      <!-- 文字内容（Markdown 渲染） -->
      <MarkdownRenderer v-if="bubble.content" :content="bubble.content" />

      <!-- SQL 块：有 originalSql 时显示 diff 视图，否则显示普通高亮代码 -->
      <SqlDiffViewer
        v-if="hasDiff"
        :original-sql="bubble.originalSql!"
        :modified-sql="bubble.sql!"
      />
      <div v-else-if="hasSQL" class="rounded-xl overflow-hidden border border-blue-800/50 shadow-lg bg-slate-800/50">
        <!-- 标题栏 -->
        <div class="flex items-center justify-between bg-gradient-to-r from-slate-700 to-slate-600 px-4 py-2.5 border-b border-blue-800/40">
          <div class="flex items-center gap-2">
            <!-- macOS 风格圆点 -->
            <div class="flex gap-1.5">
              <span class="w-2.5 h-2.5 rounded-full bg-red-500/80"></span>
              <span class="w-2.5 h-2.5 rounded-full bg-yellow-500/80"></span>
              <span class="w-2.5 h-2.5 rounded-full bg-green-500/80"></span>
            </div>
            <span class="text-xs text-slate-400 font-mono ml-1">SQL · StarRocks</span>
          </div>
          <button
            class="flex items-center gap-1.5 text-xs px-2.5 py-1 rounded-md transition-colors"
            :class="sqlCopied
              ? 'bg-emerald-900/60 text-emerald-300 border border-emerald-700/60'
              : 'bg-slate-700 text-slate-400 hover:text-slate-200 hover:bg-slate-600 border border-slate-600/60'"
            @click="copySQL"
          >
            <svg v-if="!sqlCopied" class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                d="M8 16H6a2 2 0 01-2-2V6a2 2 0 012-2h8a2 2 0 012 2v2m-6 12h8a2 2 0 002-2v-8a2 2 0 00-2-2h-8a2 2 0 00-2 2v8a2 2 0 002 2z"/>
            </svg>
            <svg v-else class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7"/>
            </svg>
            {{ sqlCopied ? '已复制' : '复制' }}
          </button>
        </div>
        <!-- shiki 高亮代码 -->
        <div v-if="sqlHtml" class="sql-highlight-wrap overflow-x-auto" v-html="sqlHtml" />
        <!-- fallback: shiki 未就绪时 -->
        <pre v-else class="bg-[#282c34] text-[#abb2bf] text-xs font-mono px-4 py-3.5 overflow-x-auto leading-relaxed">{{ bubble.sql }}</pre>
      </div>

      <!-- 查询结果摘要 -->
      <div v-if="hasResult"
        class="flex items-center gap-2 text-xs bg-teal-950/30 border border-teal-800/50 rounded-lg px-3 py-2.5">
        <svg class="w-3.5 h-3.5 text-teal-400 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/>
        </svg>
        <span class="text-teal-300">
          返回 <span class="font-semibold text-teal-200">{{ bubble.queryResult!.total }}</span> 行数据
        </span>
        <span v-if="bubble.queryResult!.truncated" class="text-amber-300 ml-1">（已截断至前 200 行）</span>
        <span class="text-slate-500 ml-auto">数据已更新至右侧</span>
      </div>

      <!-- 错误提示 -->
      <div v-if="hasError"
        class="flex items-start gap-2.5 bg-red-950/40 border border-red-800/60 rounded-xl px-3.5 py-3">
        <svg class="w-4 h-4 text-red-400 mt-0.5 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M12 8v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
        </svg>
        <span class="text-red-300 text-xs leading-relaxed">{{ bubble.errorMsg }}</span>
      </div>

      <!-- 血缘提示 -->
      <button v-if="bubble.lineage"
        type="button"
        class="w-full flex items-center gap-2 text-xs text-blue-300 bg-blue-950/30 border border-blue-800/40 rounded-lg px-3 py-2.5 hover:bg-blue-900/40 hover:border-blue-600/60 transition-colors text-left"
        @click="chatStore.openRightPanel()">
        <svg class="w-3.5 h-3.5 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M13.828 10.172a4 4 0 00-5.656 0l-4 4a4 4 0 105.656 5.656l1.102-1.101m-.758-4.899a4 4 0 005.656 0l4-4a4 4 0 00-5.656-5.656l-1.1 1.1"/>
        </svg>
        <span>查看右侧血缘图谱</span>
        <span class="ml-auto text-blue-400">打开 →</span>
      </button>

      <!-- 时间戳 -->
      <p class="text-[11px] text-slate-600 pl-0.5">{{ formatTime(bubble.timestamp) }}</p>
    </div>
  </div>
</template>

<style scoped>
/* 覆盖 shiki 生成的 HTML 样式 */
.sql-highlight-wrap :deep(pre.shiki) {
  margin: 0;
  padding: 1rem 1.25rem;
  font-size: 0.75rem;
  line-height: 1.65;
  overflow-x: auto;
  white-space: pre-wrap;
  word-break: break-all;
  border-radius: 0;
  background: #282c34 !important;
}
.sql-highlight-wrap :deep(code) {
  font-family: 'JetBrains Mono', 'Fira Code', 'Cascadia Code', ui-monospace, monospace;
}
</style>
