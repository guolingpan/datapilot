import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { sessionApi } from '@/api'
import type { Session, SessionMode } from '@/types'

export const useSessionsStore = defineStore('sessions', () => {
  const list = ref<Session[]>([])
  const activeId = ref<string | null>(null)
  const loading = ref(false)

  const activeSession = computed(() =>
    list.value.find(s => s.id === activeId.value) ?? null,
  )
  const VALID_MODES: SessionMode[] = ['analytics', 'ck2sr_modeling', 'dw_requirement']
  const activeMode = computed<SessionMode>(() => {
    const m = activeSession.value?.mode
    return (m && VALID_MODES.includes(m as SessionMode)) ? (m as SessionMode) : 'analytics'
  })

  async function fetchList() {
    loading.value = true
    try {
      const res = await sessionApi.list()
      list.value = res.sessions
      if (!activeId.value && res.sessions.length) {
        activeId.value = res.sessions[0]?.id ?? null
      }
    } finally {
      loading.value = false
    }
  }

  async function createSession(mode: SessionMode = 'analytics') {
    const s = await sessionApi.create(undefined, mode)
    list.value.unshift(s)
    activeId.value = s.id
    return s
  }

  async function removeSession(id: string) {
    await sessionApi.remove(id)
    list.value = list.value.filter(s => s.id !== id)
    if (activeId.value === id) {
      activeId.value = list.value[0]?.id ?? null
    }
  }

  async function renameSession(id: string, title: string) {
    const updated = await sessionApi.rename(id, title)
    const idx = list.value.findIndex(s => s.id === id)
    if (idx !== -1) list.value[idx] = updated
  }

  async function updateSessionMode(id: string, mode: SessionMode) {
    const updated = await sessionApi.updateMode(id, mode)
    const idx = list.value.findIndex(s => s.id === id)
    if (idx !== -1) list.value[idx] = updated
  }

  function setActive(id: string) {
    activeId.value = id
  }

  function incrementCount(id: string) {
    const s = list.value.find(s => s.id === id)
    if (s) s.message_count += 1
  }

  function reset() {
    list.value = []
    activeId.value = null
    loading.value = false
  }

  return {
    list,
    activeId,
    activeSession,
    activeMode,
    loading,
    fetchList,
    createSession,
    removeSession,
    renameSession,
    updateSessionMode,
    setActive,
    incrementCount,
    reset,
  }
})
