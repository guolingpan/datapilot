<script setup lang="ts">
import { ref } from 'vue'
import { useSessionsStore } from '@/stores/sessions'
import { useChatStore } from '@/stores/chat'

const sessionsStore = useSessionsStore()
const chatStore = useChatStore()

const editingId = ref<string | null>(null)
const editTitle = ref('')

function startEdit(id: string, title: string) {
  editingId.value = id
  editTitle.value = title
}

async function confirmRename(id: string) {
  if (editTitle.value.trim()) {
    try {
      await sessionsStore.renameSession(id, editTitle.value.trim())
    } catch {
      alert('重命名失败，请重试')
    }
  }
  editingId.value = null
}

async function handleDelete(id: string) {
  chatStore.clearSession(id)
  try {
    await sessionsStore.removeSession(id)
  } catch {
    alert('删除失败，请重试')
  }
}

async function createSession() {
  try {
    await sessionsStore.createSession('analytics')
  } catch {
    alert('新建对话失败，请重试')
  }
}
</script>

<template>
  <div class="flex flex-col h-full bg-slate-800 border-r border-slate-700">

    <!-- Logo -->
    <div class="px-4 py-4 border-b border-slate-700/60">
      <div class="flex items-center gap-3">
        <div class="w-8 h-8 rounded-lg bg-gradient-to-br from-blue-500 to-cyan-600 flex items-center justify-center shadow-lg shadow-blue-900/40 shrink-0">
          <svg class="w-4 h-4 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M4 7v10c0 2.21 3.582 4 8 4s8-1.79 8-4V7M4 7c0 2.21 3.582 4 8 4s8-1.79 8-4M4 7c0-2.21 3.582 4 8 4s8 1.79 8 4" />
          </svg>
        </div>
        <div>
          <div class="text-sm font-semibold text-white tracking-wide">数仓智能助手</div>
        </div>
      </div>
    </div>

    <!-- 新建对话按钮 -->
    <div class="px-3 pt-3 pb-2">
      <button
        class="w-full flex items-center justify-center gap-2 px-3 py-2.5 rounded-xl border border-blue-700/50 bg-blue-900/20 hover:bg-blue-900/40 transition-all text-blue-300 hover:text-blue-200 text-sm font-medium"
        @click="createSession"
      >
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4" />
        </svg>
        新建对话
      </button>
    </div>

    <!-- 分割线 -->
    <div class="mx-3 h-px bg-slate-700/60" />

    <!-- 会话列表 -->
    <div class="flex-1 overflow-y-auto px-2 py-1 space-y-0.5">
      <div
        v-for="s in sessionsStore.list"
        :key="s.id"
        class="group relative flex items-center gap-2 px-3 py-2.5 rounded-lg cursor-pointer transition-colors text-sm"
        :class="sessionsStore.activeId === s.id
          ? 'bg-slate-700 text-white'
          : 'text-slate-400 hover:bg-slate-700/50 hover:text-slate-200'"
        @click="sessionsStore.setActive(s.id)"
      >
        <svg class="w-3.5 h-3.5 shrink-0 text-slate-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M8 10h.01M12 10h.01M16 10h.01M9 16H5a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v8a2 2 0 01-2 2h-5l-3 3v-3z" />
        </svg>

        <input
          v-if="editingId === s.id"
          v-model="editTitle"
          class="flex-1 bg-transparent border-b border-blue-400 outline-none text-white text-xs py-0.5"
          autofocus
          @keydown.enter="confirmRename(s.id)"
          @keydown.esc="editingId = null"
          @blur="confirmRename(s.id)"
          @click.stop
        />
        <span v-else class="flex-1 truncate text-xs">{{ s.title }}</span>

        <!-- 操作按钮（会话） -->
        <div v-if="editingId !== s.id" class="hidden group-hover:flex items-center gap-1" @click.stop>
          <button class="p-1 rounded hover:bg-slate-600 text-slate-400 hover:text-white" title="重命名" @click="startEdit(s.id, s.title)">
            <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                d="M11 5H6a2 2 0 00-2 2v11a2 2 0 002 2h11a2 2 0 002-2v-5m-1.414-9.414a2 2 0 112.828 2.828L11.828 15H9v-2.828l8.586-8.586z" />
            </svg>
          </button>
          <button class="p-1 rounded hover:bg-red-700/60 text-slate-400 hover:text-red-300" title="删除" @click="handleDelete(s.id)">
            <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
            </svg>
          </button>
        </div>
      </div>
    </div>
  </div>
</template>
