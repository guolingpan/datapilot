import { ref } from 'vue'
import type { SSEEventType, ChatBubble, QueryResultEvent, LineageEvent, SessionMode, ExpertProgressEvent } from '@/types'
import { useAuthStore } from '@/stores/auth'

const API_BASE = import.meta.env.VITE_API_BASE ?? ''

/** 流式请求总超时（秒），与后端 llm_stream_total_timeout 保持一致 */
const STREAM_TIMEOUT_SEC = 180

/** 断线重连配置 */
const MAX_RETRIES = 3
const RETRY_BASE_MS = 2000   // 首次等待 2 s，之后指数增长（2s / 4s / 8s）

export function useSSE() {
  const isStreaming = ref(false)
  /** 当前重连次数（每次新问题重置为 0） */
  const retryCount = ref(0)

  let controller: AbortController | null = null
  let streamTimeoutId: ReturnType<typeof setTimeout> | null = null
  let retryTimeoutId: ReturnType<typeof setTimeout> | null = null

  function clearStreamTimeout() {
    if (streamTimeoutId != null) {
      clearTimeout(streamTimeoutId)
      streamTimeoutId = null
    }
  }

  function clearRetryTimeout() {
    if (retryTimeoutId != null) {
      clearTimeout(retryTimeoutId)
      retryTimeoutId = null
    }
  }

  /** 指数退避延迟（ms）：2000 → 4000 → 8000，上限 8000 */
  function retryDelayMs(attempt: number): number {
    return Math.min(RETRY_BASE_MS * Math.pow(2, attempt), 8000)
  }

  async function sendMessage(
    sessionId: string,
    message: string,
    mode: SessionMode,
    bubble: ChatBubble,
    onUpdate: (b: ChatBubble) => void,
    expert: boolean = false,
    expertId?: string,
    expertContext?: Record<string, unknown>,
  ) {
    if (isStreaming.value) return

    isStreaming.value = true
    retryCount.value = 0
    controller = new AbortController()

    await _doStream(sessionId, message, mode, bubble, onUpdate, expert, expertId, expertContext)
  }

  /**
   * 核心 SSE fetch 函数，支持断线后指数退避重连。
   * 每次重连前将 bubble 重置为初始 streaming 状态。
   */
  async function _doStream(
    sessionId: string,
    message: string,
    mode: SessionMode,
    bubble: ChatBubble,
    onUpdate: (b: ChatBubble) => void,
    expert: boolean = false,
    expertId?: string,
    expertContext?: Record<string, unknown>,
  ) {
    const showError = (msg: string) => {
      bubble.status = 'error'
      bubble.errorMsg = msg
      onUpdate({ ...bubble })
    }

    const resetBubble = () => {
      // 重连时保留已接收的内容，只重置状态为 streaming
      bubble.status = 'streaming'
      bubble.errorMsg = undefined
      // 不清空 content/sql/queryResult/lineage/thinkingText
      // 这样重连后新内容会追加到已有内容后面
    }

    clearStreamTimeout()

    streamTimeoutId = setTimeout(() => {
      streamTimeoutId = null
      if (controller && bubble.status === 'streaming') {
        controller.abort()
        showError('请求超时，请检查网络或稍后重试')
      }
    }, STREAM_TIMEOUT_SEC * 1000)

    try {
      const response = await fetch(`${API_BASE}/api/chat/stream`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(useAuthStore().token ? { Authorization: `Bearer ${useAuthStore().token}` } : {}),
        },
        body: JSON.stringify({
          session_id: sessionId,
          message,
          mode,
          expert,
          expert_id: expertId,
          expert_context: expertContext,
        }),
        signal: controller!.signal,
      })

      if (!response.ok) {
        clearStreamTimeout()
        showError(`请求失败 HTTP ${response.status}`)
        isStreaming.value = false
        return
      }

      const reader = response.body!.getReader()
      const decoder = new TextDecoder()
      let buffer = ''
      let currentEvent: SSEEventType | null = null
      let pendingData = ''

      while (true) {
        const { done, value } = await reader.read()
        if (done) break

        buffer += decoder.decode(value, { stream: true })
        const lines = buffer.split('\n')
        buffer = lines.pop() ?? ''

        for (const line of lines) {
          if (line.startsWith(':')) continue
          if (line.startsWith('event:')) {
            currentEvent = line.slice(6).trim() as SSEEventType
            pendingData = ''
          } else if (line.startsWith('data:')) {
            const part = line.slice(5).trim()
            const raw = pendingData ? pendingData + part : part
            pendingData = ''
            try {
              const payload = JSON.parse(raw) as Record<string, unknown>
              if (currentEvent) {
                applyEvent(bubble, currentEvent, payload)
                onUpdate({ ...bubble })
                if (currentEvent === 'done' || currentEvent === 'error') {
                  clearStreamTimeout()
                }
                currentEvent = null
              }
            } catch {
              pendingData = raw
            }
          } else if (pendingData && currentEvent) {
            pendingData += line
            try {
              const payload = JSON.parse(pendingData) as Record<string, unknown>
              applyEvent(bubble, currentEvent, payload)
              onUpdate({ ...bubble })
              if (currentEvent === 'done' || currentEvent === 'error') {
                clearStreamTimeout()
              }
              currentEvent = null
              pendingData = ''
            } catch {
              // still incomplete, keep accumulating
            }
          }
        }
      }

      clearStreamTimeout()
      // Stream ended normally
      retryCount.value = 0
      isStreaming.value = false
      if (bubble.status === 'streaming') {
        bubble.status = 'done'
        onUpdate({ ...bubble })
      }

    } catch (err: unknown) {
      clearStreamTimeout()
      const isAbort = (err as Error)?.name === 'AbortError'

      if (isAbort) {
        // Intentional abort (user clicked stop or timeout fired)
        isStreaming.value = false
        if (bubble.status === 'streaming') {
          bubble.status = 'done'
          onUpdate({ ...bubble })
        }
        return
      }

      // ── Network / connection error — attempt reconnect ───────
      if (retryCount.value < MAX_RETRIES) {
        const attempt = retryCount.value
        retryCount.value += 1
        const delay = retryDelayMs(attempt)

        bubble.thinkingText = `网络中断，${delay / 1000}s 后自动重连（第 ${retryCount.value}/${MAX_RETRIES} 次）...`
        bubble.status = 'streaming'
        onUpdate({ ...bubble })

        await new Promise<void>((resolve) => {
          retryTimeoutId = setTimeout(() => {
            retryTimeoutId = null
            resolve()
          }, delay)
        })

        // If user aborted during retry wait, stop
        if (controller?.signal.aborted) {
          isStreaming.value = false
          bubble.status = 'done'
          onUpdate({ ...bubble })
          return
        }

        // Reset bubble and retry
        resetBubble()
        onUpdate({ ...bubble })
        controller = new AbortController()
        await _doStream(sessionId, message, mode, bubble, onUpdate, expert, expertId, expertContext)

      } else {
        // Max retries exhausted
        isStreaming.value = false
        showError(
          `网络异常，已重试 ${MAX_RETRIES} 次仍无法连接，请检查网络后重新发送：` +
          ((err as Error)?.message ?? '未知错误'),
        )
      }
    }
  }

  function abort() {
    clearRetryTimeout()
    clearStreamTimeout()
    controller?.abort()
    isStreaming.value = false
    retryCount.value = 0
  }

  return { isStreaming, retryCount, sendMessage, abort }
}

function applyEvent(bubble: ChatBubble, event: SSEEventType, payload: Record<string, unknown>) {
  switch (event) {
    case 'thinking': {
      // Status message only — does NOT set content
      bubble.thinkingText = String(payload.text ?? '')
      bubble.status = 'streaming'
      break
    }
    case 'summary': {
      // Streamed or single-shot answer text — append to content
      const chunk = String((payload as { text?: string }).text ?? '')
      bubble.content += chunk
      bubble.thinkingText = undefined   // hide thinking indicator once content starts
      bubble.status = 'streaming'
      break
    }
    case 'sql_generated': {
      const sqlEvt = payload as unknown as import('@/types').SqlEvent
      bubble.sql = String(sqlEvt.sql ?? '')
      if (sqlEvt.original_sql) bubble.originalSql = sqlEvt.original_sql
      break
    }
    case 'query_result':
      bubble.queryResult = payload as unknown as QueryResultEvent
      break
    case 'lineage_config':
      bubble.lineage = payload as unknown as LineageEvent
      break
    case 'expert_progress': {
      const progress = payload as unknown as ExpertProgressEvent
      const current = bubble.expertProgress ?? { message: '', plan: [], tools: [] }
      if (progress.plan?.length) current.plan = progress.plan
      if (progress.tool && !current.tools.some(item => item.step === progress.tool!.step)) {
        current.tools.push(progress.tool)
      }
      current.message = progress.message
      bubble.expertProgress = { ...current, plan: [...current.plan], tools: [...current.tools] }
      bubble.thinkingText = progress.message
      bubble.status = 'streaming'
      break
    }
    case 'error':
      bubble.status = 'error'
      bubble.errorMsg = String(payload.message ?? '未知错误')
      bubble.thinkingText = undefined
      break
    case 'done':
      if (bubble.status !== 'error') bubble.status = 'done'
      bubble.thinkingText = undefined
      bubble.intent = typeof payload.intent === 'string' ? payload.intent : undefined
      break
  }
}
