import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { useSSE } from '@/composables/useSSE'
import { useSessionsStore } from '@/stores/sessions'
import type { ChatBubble, QueryResultEvent, LineageEvent, SessionMode, ExpertMeta } from '@/types'
import { nanoid } from '@/utils/nanoid'

export const useChatStore = defineStore('chat', () => {
  const bubblesMap = ref<Record<string, ChatBubble[]>>({})
  const { isStreaming, sendMessage, abort } = useSSE()
  const sessionsStore = useSessionsStore()

  // ── 外部注入输入框内容（如：指标目录"提需求"按钮） ────────────────────────
  const pendingInjection = ref<{ sessionId: string; text: string } | null>(null)
  function injectInput(sessionId: string, text: string) {
    pendingInjection.value = { sessionId, text }
  }

  // ── 专家模式预填文本 + 元数据：onMounted 读取，时序稳定 ───────────────────────
  const pendingExpertText = ref<string | null>(null)
  function setExpertContext(text: string) { pendingExpertText.value = text }

  const pendingExpertMeta = ref<ExpertMeta | null>(null)
  function setExpertMeta(meta: ExpertMeta | null) {
    pendingExpertMeta.value = meta
  }

  // 当前会话是否为专家模式（首条消息来自专家入口则为 true，之后保持）
  const expertSessionIds = ref<Set<string>>(new Set())

  // latest visualization state (for right panel)
  const latestTable = ref<QueryResultEvent | null>(null)
  const latestLineage = ref<LineageEvent | null>(null)
  const latestSql = ref<string | null>(null)
  const draftsMap = ref<Record<string, string>>({})
  const showRightPanel = ref(false)
  const fullLineageTarget = ref<string | null>(null)

  function getBubbles(sessionId: string): ChatBubble[] {
    return bubblesMap.value[sessionId] ?? []
  }

  function getDraft(sessionId: string): string {
    return draftsMap.value[sessionId] ?? ''
  }

  function setDraft(sessionId: string, value: string) {
    draftsMap.value[sessionId] = value
  }


  function _setBubbles(sessionId: string, bubbles: ChatBubble[]) {
    bubblesMap.value[sessionId] = bubbles
  }

  async function send(sessionId: string, text: string, mode: SessionMode, expertMeta: ExpertMeta | null = null) {
    if (isStreaming.value) return

    if (expertMeta) expertSessionIds.value.add(sessionId)
    const isExpert = expertSessionIds.value.has(sessionId)

    // user bubble
    const userBubble: ChatBubble = {
      id: nanoid(),
      role: 'user',
      content: text,
      status: 'done',
      timestamp: Date.now(),
    }
    const current = getBubbles(sessionId)

    // Auto-title session on first message
    if (current.length === 0) {
      const title = text.length > 20 ? text.slice(0, 20) + '...' : text
      sessionsStore.renameSession(sessionId, title).catch(() => {})
    }

    _setBubbles(sessionId, [...current, userBubble])

    // assistant bubble (streaming)
    const assistantBubble: ChatBubble = {
      id: nanoid(),
      role: 'assistant',
      content: '',
      status: 'streaming',
      timestamp: Date.now(),
    }
    _setBubbles(sessionId, [...getBubbles(sessionId), assistantBubble])

    let lineageSynced = false
    await sendMessage(sessionId, text, mode, assistantBubble, (updated) => {
      const bubbles = getBubbles(sessionId)
      const idx = bubbles.findIndex(b => b.id === updated.id)
      if (idx !== -1) {
        bubbles[idx] = updated
        _setBubbles(sessionId, [...bubbles])
      }
      // sync right panel
      if (updated.queryResult)  latestTable.value = updated.queryResult
      if (updated.lineage && !lineageSynced) {
        lineageSynced = true
        latestLineage.value = updated.lineage
        // A lineage event is actionable visual output: reveal the panel instead
        // of silently storing data behind the collapsed right column.
        showRightPanel.value = true
      }
      if (updated.sql) {
        latestSql.value = updated.sql
      }
    }, isExpert, expertMeta?.expertId, expertMeta?.context)
  }

  function loadHistory(sessionId: string, bubbles: ChatBubble[]) {
    _setBubbles(sessionId, bubbles)
  }

  function prependHistory(sessionId: string, older: ChatBubble[]) {
    _setBubbles(sessionId, [...older, ...getBubbles(sessionId)])
  }

  function clearSession(sessionId: string) {
    delete bubblesMap.value[sessionId]
    delete draftsMap.value[sessionId]
  }

  function toggleRightPanel() {
    showRightPanel.value = !showRightPanel.value
  }

  function openRightPanel() {
    showRightPanel.value = true
  }

  function openFullLineage(targetTable: string) {
    fullLineageTarget.value = targetTable
  }

  function consumeFullLineageTarget(): string | null {
    const target = fullLineageTarget.value
    fullLineageTarget.value = null
    return target
  }

  function clearAll() {
    bubblesMap.value = {}
    draftsMap.value = {}
    latestTable.value = null
    latestLineage.value = null
    latestSql.value = null
    showRightPanel.value = false
    fullLineageTarget.value = null
    pendingInjection.value = null
    pendingExpertText.value = null
    pendingExpertMeta.value = null
    expertSessionIds.value = new Set()
  }

  const activeViz = computed(() => ({
    table: latestTable.value,
    lineage: latestLineage.value,
    sql: latestSql.value,
    mode: sessionsStore.activeMode,
  }))

  return {
    bubblesMap,
    isStreaming,
    getBubbles,
    getDraft,
    setDraft,
    injectInput,
    pendingInjection,
    pendingExpertText,
    setExpertContext,
    pendingExpertMeta,
    setExpertMeta,
    expertSessionIds,
    send,
    loadHistory,
    prependHistory,
    clearSession,
    abort,
    activeViz,
    latestTable,
    latestLineage,
    latestSql,
    showRightPanel,
    toggleRightPanel,
    openRightPanel,
    fullLineageTarget,
    openFullLineage,
    consumeFullLineageTarget,
    clearAll,
  }
})
