<script setup lang="ts">
import { ref, computed, watch, nextTick, onMounted } from 'vue'
import { useSessionsStore } from '@/stores/sessions'
import { useChatStore } from '@/stores/chat'
import { sessionApi } from '@/api'
import MessageBubble from '@/components/chat/MessageBubble.vue'
import type { ChatBubble, ExpertMeta, Message, SessionMode } from '@/types'
import { SESSION_MODE_LABELS } from '@/types'

const sessionsStore = useSessionsStore()
const chatStore = useChatStore()

const PAGE_SIZE = 50

const input = ref('')
const listRef = ref<HTMLElement | null>(null)
const loadingHistory = ref(false)
const loadingMore = ref(false)
const loadedSessions = ref(new Set<string>())
const sessionTotal = ref<Record<string, number>>({})
const sessionOffset = ref<Record<string, number>>({})
const showModeMenu = ref(false)
const expertMeta = ref<ExpertMeta | null>(null)

const activeId = computed(() => sessionsStore.activeId)
const activeMode = computed(() => sessionsStore.activeMode)
const bubbles = computed(() =>
  activeId.value ? chatStore.getBubbles(activeId.value) : [],
)

const hasMore = computed(() => {
  const id = activeId.value
  if (!id) return false
  const loaded = sessionOffset.value[id] ?? 0
  const total = sessionTotal.value[id] ?? 0
  return loaded < total
})

const MODES: SessionMode[] = ['analytics', 'ck2sr_modeling', 'dw_requirement', 'prod_support']

const modePlaceholder: Record<SessionMode, string> = {
  analytics:      '查数据、问血缘、解释 SQL、做建模需求... 直接描述，AI 自动匹配',
  ck2sr_modeling: '粘贴 ClickHouse SQL，系统自动生成 StarRocks 建模方案...',
  dw_requirement: '描述改造需求，如：在 ads_sales_daily 里加 refund_amount 字段...',
  prod_support:   '描述生产故障现象、告警时间和影响范围，我会按应急排障流程分析...',
}

function mapMessage(m: Message): ChatBubble {
  return {
    id: m.id,
    role: m.role,
    content: m.content,
    status: 'done' as const,
    sql: m.sql,
    timestamp: new Date(m.created_at).getTime(),
  }
}

let loadRequestId = 0

watch(activeId, async (id) => {
  const activeSession = sessionsStore.list.find(session => session.id === id)
  const expertContext = activeSession?.expert_context
  expertMeta.value = activeSession?.expert_id && expertContext
    ? {
        expertId: activeSession.expert_id,
        domainTitle: String(expertContext.domain_title ?? activeSession.expert_id),
        color: String(expertContext.color ?? '#6366f1'),
        questions: Array.isArray(expertContext.questions) ? expertContext.questions.map(String) : [],
        context: expertContext,
      }
    : null
  if (!id) {
    input.value = ''
    showModeMenu.value = false
    return
  }
  input.value = chatStore.getDraft(id)
  if (loadedSessions.value.has(id)) return

  const thisRequest = ++loadRequestId
  loadingHistory.value = true
  try {
    const res = await sessionApi.messages(id, { limit: PAGE_SIZE, offset: 0 })
    if (thisRequest !== loadRequestId) return // stale — user already switched away
    const total = res.total
    sessionTotal.value[id] = total

    // If there are more messages than we fetched, get the latest PAGE_SIZE
    if (total > PAGE_SIZE) {
      const startOffset = total - PAGE_SIZE
      const latest = await sessionApi.messages(id, { limit: PAGE_SIZE, offset: startOffset })
      if (thisRequest !== loadRequestId) return
      sessionOffset.value[id] = startOffset
      chatStore.loadHistory(id, latest.messages.map(mapMessage))
    } else {
      sessionOffset.value[id] = 0
      chatStore.loadHistory(id, res.messages.map(mapMessage))
    }
    loadedSessions.value.add(id)
  } finally {
    if (thisRequest === loadRequestId) {
      loadingHistory.value = false
    }
  }
}, { immediate: true })

async function loadMoreMessages() {
  const id = activeId.value
  if (!id || loadingMore.value || !hasMore.value) return

  const currentOffset = sessionOffset.value[id] ?? 0
  if (currentOffset === 0) return

  const nextOffset = Math.max(0, currentOffset - PAGE_SIZE)
  const limit = currentOffset - nextOffset

  loadingMore.value = true
  const prevHeight = listRef.value?.scrollHeight ?? 0
  try {
    const res = await sessionApi.messages(id, { limit, offset: nextOffset })
    sessionOffset.value[id] = nextOffset
    chatStore.prependHistory(id, res.messages.map(mapMessage))
    await nextTick()
    if (listRef.value) {
      listRef.value.scrollTop = listRef.value.scrollHeight - prevHeight
    }
  } finally {
    loadingMore.value = false
  }
}

async function onScroll() {
  if (!listRef.value) return
  if (listRef.value.scrollTop < 80) {
    await loadMoreMessages()
  }
}

watch(input, (value) => {
  if (activeId.value) {
    chatStore.setDraft(activeId.value, value)
  }
})

watch(() => chatStore.pendingInjection, (pending) => {
  if (pending && pending.sessionId === activeId.value) {
    input.value = pending.text
    chatStore.pendingInjection = null
  }
}, { deep: true, immediate: true })

// Auto-scroll on new messages (watch length only — avoids deep comparison of entire array)
watch(() => bubbles.value.length, async () => {
  await nextTick()
  if (listRef.value) {
    listRef.value.scrollTop = listRef.value.scrollHeight
  }
})

// Auto-scroll during streaming via RAF (avoids per-token deep watcher overhead)
let scrollRafId: number | null = null
watch(() => chatStore.isStreaming, (streaming) => {
  if (streaming) {
    const tick = () => {
      if (listRef.value) {
        listRef.value.scrollTop = listRef.value.scrollHeight
      }
      scrollRafId = requestAnimationFrame(tick)
    }
    scrollRafId = requestAnimationFrame(tick)
  } else if (scrollRafId !== null) {
    cancelAnimationFrame(scrollRafId)
    scrollRafId = null
  }
})

onMounted(() => {
  const meta = chatStore.pendingExpertMeta
  if (meta) {
    expertMeta.value = meta
    chatStore.setExpertMeta(null)
    return
  }
  const session = sessionsStore.activeSession
  const context = session?.expert_context
  if (session?.expert_id && context) {
    expertMeta.value = {
      expertId: session.expert_id,
      domainTitle: String(context.domain_title ?? session.expert_id),
      color: String(context.color ?? '#6366f1'),
      questions: Array.isArray(context.questions) ? context.questions.map(String) : [],
      context,
    }
  }
})

async function sendMessage() {
  const text = input.value.trim()
  if (!text || chatStore.isStreaming) return

  // Ensure active session exists — expert mode switch can arrive before activeId is set
  if (!activeId.value) {
    try { await sessionsStore.createSession() } catch { return }
  }
  const sid = activeId.value
  if (!sid) return

  input.value = ''
  await chatStore.send(sid, text, activeMode.value, expertMeta.value)
  sessionsStore.incrementCount(sid)
}

function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Enter' && !e.shiftKey) {
    e.preventDefault()
    sendMessage()
  }
}

async function switchMode(mode: SessionMode) {
  showModeMenu.value = false
  if (!activeId.value || mode === activeMode.value) return
  await sessionsStore.updateSessionMode(activeId.value, mode)
}

function abortStream() {
  chatStore.abort()
}

async function selectQuestion(q: string) {
  input.value = q
  await nextTick()
  await sendMessage()
}
</script>

<template>
  <div class="flex flex-col h-full bg-base">
    <div class="flex items-center px-5 py-3.5 border-b border-slate-700 bg-gradient-to-r from-slate-800 to-slate-700 backdrop-blur-sm shrink-0">
      <div class="flex-1 min-w-0">
        <h2 class="text-sm font-medium text-slate-50 truncate">
          {{ sessionsStore.list.find(s => s.id === activeId)?.title ?? (activeId ? '加载中...' : '数仓智能助手') }}
        </h2>
        <p class="text-xs text-slate-500 mt-0.5">
          {{ sessionsStore.list.find(s => s.id === activeId)?.message_count ?? 0 }} 条消息
        </p>
      </div>

      <!-- Mode 选择器 -->
      <div class="relative mr-3" v-if="activeId">
        <button
          @click="showModeMenu = !showModeMenu"
          class="flex items-center gap-1.5 px-2.5 py-1.5 rounded-lg text-xs border transition-all"
          :class="activeMode === 'analytics'
            ? 'bg-blue-950/50 border-blue-800/60 text-blue-300 hover:border-blue-600'
            : activeMode === 'ck2sr_modeling'
              ? 'bg-orange-950/50 border-orange-800/60 text-orange-300 hover:border-orange-600'
              : 'bg-green-950/50 border-green-800/60 text-green-300 hover:border-green-600'"
        >
          <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2"/>
          </svg>
          {{ SESSION_MODE_LABELS[activeMode] }}
          <svg class="w-3 h-3 opacity-60" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7"/>
          </svg>
        </button>
        <!-- Dropdown -->
        <div v-if="showModeMenu"
          class="absolute right-0 top-full mt-1 w-44 bg-slate-800 border border-slate-600 rounded-xl shadow-xl z-50 py-1 overflow-hidden"
          @mouseleave="showModeMenu = false"
        >
          <button
            v-for="m in MODES" :key="m"
            @click="switchMode(m)"
            class="w-full text-left px-3 py-2 text-xs transition-colors flex items-center gap-2"
            :class="m === activeMode
              ? 'text-white bg-slate-700'
              : 'text-slate-400 hover:text-slate-100 hover:bg-slate-700/60'"
          >
            <span class="w-1.5 h-1.5 rounded-full shrink-0"
              :class="m === 'analytics' ? 'bg-blue-400' : m === 'ck2sr_modeling' ? 'bg-orange-400' : 'bg-green-400'">
            </span>
            {{ SESSION_MODE_LABELS[m] }}
            <svg v-if="m === activeMode" class="w-3 h-3 ml-auto text-blue-400" fill="currentColor" viewBox="0 0 20 20">
              <path fill-rule="evenodd" d="M16.707 5.293a1 1 0 010 1.414l-8 8a1 1 0 01-1.414 0l-4-4a1 1 0 011.414-1.414L8 12.586l7.293-7.293a1 1 0 011.414 0z" clip-rule="evenodd"/>
            </svg>
          </button>
        </div>
      </div>

      <!-- streaming 指示器 -->
      <div v-if="chatStore.isStreaming"
        class="flex items-center gap-2 text-xs text-blue-300 bg-blue-950/50 border border-blue-800/50 px-3 py-1.5 rounded-full">
        <span class="relative flex h-2 w-2">
          <span class="animate-ping absolute inline-flex h-full w-full rounded-full bg-blue-400 opacity-75"></span>
          <span class="relative inline-flex rounded-full h-2 w-2 bg-blue-500"></span>
        </span>
        分析中
      </div>
    </div>

    <div ref="listRef" class="flex-1 overflow-y-auto px-4 py-4 space-y-4" @scroll="onScroll">
      <!-- 加载更多指示器 -->
      <div v-if="loadingMore" class="flex justify-center py-2">
        <svg class="w-4 h-4 animate-spin text-gray-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
        </svg>
      </div>
      <div v-if="loadingHistory" class="flex justify-center py-10">
        <svg class="w-5 h-5 animate-spin text-gray-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
        </svg>
      </div>

      <!-- ── Welcome Screen ────────────────────────────────────────────── -->
      <div v-else-if="!bubbles.length" class="flex flex-col items-center justify-center h-full gap-6 select-none px-6 relative overflow-hidden">

        <!-- 背景光晕 -->
        <div class="absolute inset-0 pointer-events-none">
          <div
            class="absolute top-1/3 left-1/2 -translate-x-1/2 -translate-y-1/2 w-96 h-96 rounded-full blur-3xl opacity-10 transition-all duration-700"
            :style="{ background: expertMeta ? `radial-gradient(circle, ${expertMeta.color}, transparent)` : 'radial-gradient(circle, #6366f1, transparent)' }"
          />
        </div>

        <!-- ── 专家模式 ── -->
        <template v-if="expertMeta">
          <!-- 域标识 badge -->
          <div class="flex flex-col items-center gap-3 relative z-10">
            <div
              class="w-16 h-16 rounded-2xl flex items-center justify-center shadow-2xl expert-icon-pulse"
              :style="{ background: `linear-gradient(135deg, ${expertMeta.color}cc, ${expertMeta.color}66)`, boxShadow: `0 0 40px ${expertMeta.color}55, 0 0 80px ${expertMeta.color}22` }"
            >
              <svg class="w-8 h-8 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
                  d="M9.663 17h4.673M12 3v1m6.364 1.636l-.707.707M21 12h-1M4 12H3m3.343-5.657l-.707-.707m2.828 9.9a5 5 0 117.072 0l-.548.547A3.374 3.374 0 0014 18.469V19a2 2 0 11-4 0v-.531c0-.895-.356-1.754-.988-2.386l-.548-.547z" />
              </svg>
            </div>
            <div class="text-center">
              <div
                class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold mb-2 border"
                :style="{ background: expertMeta.color + '18', color: expertMeta.color, borderColor: expertMeta.color + '44' }"
              >
                <span class="w-1.5 h-1.5 rounded-full animate-pulse" :style="{ background: expertMeta.color }"/>
                专家模式
              </div>
              <h3 class="font-bold text-lg text-white leading-tight">数仓顾问</h3>
              <p class="text-sm font-medium mt-0.5" :style="{ color: expertMeta.color }">{{ expertMeta.domainTitle }}</p>
            </div>
          </div>

          <!-- 建议问题卡片 -->
          <div class="w-full max-w-md relative z-10">
            <p class="text-xs text-slate-500 text-center mb-3">点击问题快速开始分析，或直接在输入框中提问</p>
            <div class="flex flex-col gap-2">
              <button
                v-for="(q, i) in expertMeta.questions"
                :key="i"
                class="group w-full text-left px-4 py-3 rounded-xl border transition-all duration-200 text-sm expert-card"
                :style="{
                  background: expertMeta.color + '0a',
                  borderColor: expertMeta.color + '30',
                  '--ec': expertMeta.color,
                }"
                @click="selectQuestion(q)"
              >
                <div class="flex items-start gap-3">
                  <span
                    class="shrink-0 w-5 h-5 rounded-full text-xs flex items-center justify-center font-bold mt-0.5 transition-all"
                    :style="{ background: expertMeta.color + '22', color: expertMeta.color }"
                  >{{ i + 1 }}</span>
                  <span class="text-slate-300 group-hover:text-white transition-colors leading-relaxed">{{ q }}</span>
                </div>
              </button>
            </div>
          </div>
        </template>

        <!-- ── 普通模式 ── -->
        <template v-else>
          <div class="flex flex-col items-center gap-4 relative z-10">
            <!-- 动态图标 -->
            <div class="relative">
              <div class="w-16 h-16 rounded-2xl bg-gradient-to-br from-indigo-500 via-violet-500 to-purple-600 flex items-center justify-center shadow-2xl shadow-indigo-900/60 welcome-icon-float">
                <svg class="w-8 h-8 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
                    d="M4 7v10c0 2.21 3.582 4 8 4s8-1.79 8-4V7M4 7c0 2.21 3.582 4 8 4s8-1.79 8-4M4 7c0-2.21 3.582 4 8 4s8 1.79 8 4" />
                </svg>
              </div>
              <div class="absolute -inset-1 rounded-2xl bg-gradient-to-br from-indigo-500/30 to-purple-600/30 blur-md -z-10"/>
            </div>
            <div class="text-center">
              <h3 class="font-bold text-lg welcome-gradient-text">数仓智能助手</h3>
              <p class="text-slate-500 text-sm mt-1">查数据 · 建模 · 血缘 · SQL 解析，一句话驱动</p>
            </div>
          </div>

          <!-- 快捷示例卡片 -->
          <div class="grid grid-cols-2 gap-2.5 w-full max-w-md relative z-10">
            <button
              v-for="(ex, i) in [
                { text: 'ads.ads_bs_day_report_v3 表的字段设计思路是什么？', icon: 'M13 7h8m0 0v8m0-8l-8 8-4-4-6 6' },
                { text: 'ads.ads_bs_day_report_v3 的上游血缘是什么？', icon: 'M13.828 10.172a4 4 0 00-5.656 0l-4 4a4 4 0 105.656 5.656l1.102-1.101m-.758-4.899a4 4 0 005.656 0l4-4a4 4 0 00-5.656-5.656l-1.1 1.1' },
                { text: '帮我解释这个 SQL 的执行逻辑', icon: 'M10 20l4-16m4 4l4 4-4 4M6 16l-4-4 4-4' },
                { text: 'dwm 层有哪些表？各自的主题域是什么', icon: 'M3 10h18M3 14h18m-9-4v8m-7 0h14a2 2 0 002-2V8a2 2 0 00-2-2H5a2 2 0 00-2 2v8a2 2 0 002 2z' },
              ]"
              :key="ex.text"
              class="group text-left px-3.5 py-3 rounded-xl border border-slate-700/70 bg-slate-800/60 hover:bg-slate-700/80 hover:border-indigo-600/50 transition-all duration-200 welcome-card"
              @click="input = ex.text"
            >
              <svg class="w-4 h-4 mb-2 text-slate-500 group-hover:text-indigo-400 transition-colors" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" :d="ex.icon"/>
              </svg>
              <span class="text-xs text-slate-400 group-hover:text-slate-100 transition-colors leading-relaxed">{{ ex.text }}</span>
            </button>
          </div>
        </template>
      </div>

      <MessageBubble
        v-else
        v-for="b in bubbles"
        :key="b.id"
        :bubble="b"
      />
    </div>

    <div class="shrink-0 px-4 py-3 border-t border-theme bg-panel backdrop-blur-sm">
      <!-- 可视化面板切换按钮 -->
      <div v-if="false" class="mb-2.5">
        <button
          @click="chatStore.toggleRightPanel()"
          class="w-full px-3 py-2 rounded-lg bg-gradient-to-r from-blue-600/20 to-cyan-600/20 border border-blue-500/40 hover:border-blue-500/70 text-blue-300 text-xs font-medium transition-all hover:from-blue-600/30 hover:to-cyan-600/30 flex items-center justify-center gap-2"
        >
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M9 19v-6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2a2 2 0 002-2zm0 0V9a2 2 0 012-2h2a2 2 0 012 2v10m-6 0a2 2 0 002 2h2a2 2 0 002-2m0 0V5a2 2 0 012-2h2a2 2 0 012 2v14a2 2 0 01-2 2h-2a2 2 0 01-2-2z" />
          </svg>
          展示可视化面板
        </button>
      </div>

      <!-- 输入框容器 -->
      <div class="relative flex items-end gap-2 bg-slate-700/80 border rounded-2xl transition-colors"
        :class="chatStore.isStreaming
          ? 'border-slate-600/50'
          : 'border-slate-600 focus-within:border-blue-600/70 focus-within:ring-1 focus-within:ring-blue-600/30'">
        <textarea
          v-model="input"
          rows="1"
          :placeholder="modePlaceholder[activeMode]"
          class="flex-1 resize-none bg-transparent outline-none px-4 py-3 text-sm text-slate-50 placeholder-slate-500 leading-relaxed"
          style="max-height: 140px; min-height: 48px; field-sizing: content;"
          :disabled="chatStore.isStreaming"
          @keydown="onKeydown"
        />
        <div class="px-2 pb-2 flex items-center gap-1.5 shrink-0">
          <!-- 中止按钮（流式进行中才显示） -->
          <button
            v-if="chatStore.isStreaming"
            @click="abortStream"
            aria-label="中止生成"
            class="w-9 h-9 rounded-xl flex items-center justify-center bg-red-600/80 hover:bg-red-500 text-white transition-all"
            title="中止生成"
          >
            <svg class="w-4 h-4" fill="currentColor" viewBox="0 0 24 24">
              <rect x="6" y="6" width="12" height="12" rx="1"/>
            </svg>
          </button>
          <!-- 发送按钮 -->
          <button
            v-else
            aria-label="发送"
            class="w-9 h-9 rounded-xl flex items-center justify-center transition-all"
            :class="!input.trim()
              ? 'bg-slate-600/60 text-slate-600 cursor-not-allowed'
              : 'bg-gradient-to-r from-blue-600 to-blue-500 hover:from-blue-500 hover:to-blue-400 text-white shadow-md shadow-blue-900/40 hover:shadow-blue-900/60'"
            :disabled="!input.trim()"
            @click="sendMessage"
          >
            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                d="M12 19l9 2-9-18-9 18 9-2zm0 0v-8" />
            </svg>
          </button>
        </div>
      </div>

      <p class="text-[11px] text-slate-600 mt-2 text-center">
        AI 可能会出错，请核实重要数据 · 所有查询只读
      </p>
    </div>
  </div>
</template>

<style scoped>
/* ── 普通模式动画 ─────────────────────────────────── */
@keyframes float {
  0%, 100% { transform: translateY(0px); }
  50%       { transform: translateY(-6px); }
}
.welcome-icon-float {
  animation: float 3s ease-in-out infinite;
}

.welcome-gradient-text {
  background: linear-gradient(135deg, #a5b4fc, #c084fc, #818cf8);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
}

.welcome-card {
  transition: box-shadow 0.2s, transform 0.15s;
}
.welcome-card:hover {
  transform: translateY(-1px);
  box-shadow: 0 4px 20px rgba(99, 102, 241, 0.15);
}

/* ── 专家模式动画 ─────────────────────────────────── */
@keyframes expert-icon-pulse-anim {
  0%, 100% { opacity: 0.85; }
  50%       { opacity: 1; }
}
.expert-icon-pulse {
  animation: expert-icon-pulse-anim 2s ease-in-out infinite;
}

.expert-card {
  transition: background 0.2s, border-color 0.2s, transform 0.15s;
}
.expert-card:hover {
  background: color-mix(in srgb, var(--ec) 14%, transparent) !important;
  border-color: color-mix(in srgb, var(--ec) 60%, transparent) !important;
  transform: translateX(3px);
}
</style>
