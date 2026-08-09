<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useSessionsStore } from '@/stores/sessions'
import { useChatStore } from '@/stores/chat'
import { useAuthStore } from '@/stores/auth'
import LeftPanel from '@/components/layout/LeftPanel.vue'
import MiddlePanel from '@/components/layout/MiddlePanel.vue'
import RightPanel from '@/components/layout/RightPanel.vue'
import LineageExplorer from '@/components/layout/LineageExplorer.vue'
import SqlConverter from '@/components/layout/SqlConverter.vue'
import DWOverview from '@/components/layout/DWOverview.vue'
import UserManagement from '@/components/admin/UserManagement.vue'
import AnalysisWorkspace from '@/components/analysis/AnalysisWorkspace.vue'

type AppPage = 'overview' | 'chat' | 'lineage' | 'analysis' | 'learn'
const currentPage = ref<AppPage>('overview')
const showUserMgmt = ref(false)

const sessionsStore = useSessionsStore()
const chatStore = useChatStore()
const authStore = useAuthStore()
const router = useRouter()
const route = useRoute()

const PAGE_ROUTES: Record<AppPage, string> = {
  overview: '/overview',
  chat: '/chat',
  lineage: '/lineage',
  analysis: '/analysis',
  learn: '/sql-converter',
}

function pageFromPath(path: string): AppPage {
  if (path.startsWith('/chat')) return 'chat'
  if (path.startsWith('/lineage')) return 'lineage'
  if (path.startsWith('/analysis')) return 'analysis'
  if (path.startsWith('/sql-converter')) return 'learn'
  return 'overview'
}

function go(page: AppPage) {
  const path = page === 'chat' && sessionsStore.activeId
    ? `/chat/${sessionsStore.activeId}`
    : PAGE_ROUTES[page]
  void router.push(path)
}

async function handleLogout() {
  sessionsStore.reset()
  chatStore.clearAll()
  await authStore.logout()
  router.push('/login')
}

type FullPanel = 'left' | 'middle' | 'right' | null

type DragSide = 'left' | 'right' | null
const dragSide = ref<DragSide>(null)
const rootRef = ref<HTMLDivElement | null>(null)

const leftWidth = ref(240)
const rightWidth = ref(420)
const fullPanel = ref<FullPanel>(null)

const MIN_LEFT = 220
const MIN_MIDDLE = 420
const MIN_RIGHT = 300
const STORAGE_KEY = 'layout:workbench:v1'

onMounted(async () => {
  try {
    await sessionsStore.fetchList()
    const routedSessionId = typeof route.params.sessionId === 'string' ? route.params.sessionId : null
    if (routedSessionId && sessionsStore.list.some(session => session.id === routedSessionId)) {
      sessionsStore.setActive(routedSessionId)
    }
    if (!sessionsStore.list.length) {
      await sessionsStore.createSession()
    }
  } catch (err) {
    console.error('[MainView] 初始化失败:', err)
  }

  try {
    const raw = localStorage.getItem(STORAGE_KEY)
    if (raw) {
      const parsed = JSON.parse(raw) as {
        leftWidth?: number
        rightWidth?: number
        fullPanel?: FullPanel
      }
      if (typeof parsed.leftWidth === 'number') leftWidth.value = parsed.leftWidth
      if (typeof parsed.rightWidth === 'number') rightWidth.value = parsed.rightWidth
      if (parsed.fullPanel === 'left' || parsed.fullPanel === 'middle' || parsed.fullPanel === 'right' || parsed.fullPanel === null) {
        fullPanel.value = parsed.fullPanel
      }
    }
  } catch {
    // ignore invalid persisted layout
  }

  window.addEventListener('mousemove', onDrag)
  window.addEventListener('mouseup', stopDrag)
  window.addEventListener('keydown', onKeyDown)
})

onBeforeUnmount(() => {
  window.removeEventListener('mousemove', onDrag)
  window.removeEventListener('mouseup', stopDrag)
  window.removeEventListener('keydown', onKeyDown)
})

watch([leftWidth, rightWidth, fullPanel], () => {
  localStorage.setItem(
    STORAGE_KEY,
    JSON.stringify({
      leftWidth: leftWidth.value,
      rightWidth: rightWidth.value,
      fullPanel: fullPanel.value,
    }),
  )
})

watch(() => chatStore.fullLineageTarget, (target) => {
  if (target) go('lineage')
})

watch(() => route.path, path => {
  currentPage.value = pageFromPath(path)
  showUserMgmt.value = path === '/admin/users'
}, { immediate: true })

watch(() => sessionsStore.activeId, id => {
  if (id && route.path.startsWith('/chat') && route.params.sessionId !== id) {
    void router.replace(`/chat/${id}`)
  }
})

const gridStyle = computed(() => {
  const rightPx = chatStore.showRightPanel ? `${rightWidth.value}px` : '0px'
  const rightSeparator = chatStore.showRightPanel ? '6px' : '0px'
  return {
    gridTemplateColumns: `${leftWidth.value}px 6px minmax(${MIN_MIDDLE}px, 1fr) ${rightSeparator} ${rightPx}`,
  }
})

function beginDrag(side: DragSide) {
  if (fullPanel.value) return
  dragSide.value = side
}

function stopDrag() {
  dragSide.value = null
}

function onDrag(e: MouseEvent) {
  if (!dragSide.value || !rootRef.value) return

  const rect = rootRef.value.getBoundingClientRect()
  const totalW = rect.width
  if (totalW <= 0) return

  if (dragSide.value === 'left') {
    const candidate = e.clientX - rect.left
    const rightSpace = chatStore.showRightPanel ? (6 + rightWidth.value) : 0
    const maxLeft = totalW - 6 - MIN_MIDDLE - rightSpace
    leftWidth.value = Math.max(MIN_LEFT, Math.min(candidate, maxLeft))
  }

  if (dragSide.value === 'right') {
    const candidate = rect.right - e.clientX
    const maxRight = totalW - leftWidth.value - 6 - MIN_MIDDLE - 6
    rightWidth.value = Math.max(MIN_RIGHT, Math.min(candidate, maxRight))
  }
}

function toggleFullscreen(panel: Exclude<FullPanel, null>) {
  fullPanel.value = fullPanel.value === panel ? null : panel
}

function onKeyDown(e: KeyboardEvent) {
  if (e.key === 'Escape' && fullPanel.value) {
    fullPanel.value = null
  }
}
</script>

<template>
  <div ref="rootRef" class="h-screen bg-base text-t1 overflow-hidden flex flex-col">

    <!-- Top navigation bar -->
    <div class="shrink-0 flex items-center gap-0.5 px-3 py-1.5 bg-slate-900 border-b border-slate-800 z-50">
      <div class="flex items-center gap-2 mr-5">
        <div class="w-5 h-5 rounded bg-gradient-to-br from-blue-500 to-cyan-600 flex items-center justify-center">
          <svg class="w-3 h-3 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M4 7v10c0 2.21 3.582 4 8 4s8-1.79 8-4V7M4 7c0 2.21 3.582 4 8 4s8-1.79 8-4M4 7c0-2.21 3.582 4 8 4s8 1.79 8 4" />
          </svg>
        </div>
        <span class="text-xs font-semibold text-slate-300">数仓助手</span>
      </div>
      <!-- 数仓全景 -->
      <button
        class="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-all"
        :class="currentPage === 'overview'
          ? 'bg-sky-600/20 text-sky-300 border border-sky-700/50'
          : 'text-slate-400 hover:text-slate-200 hover:bg-slate-800'"
        @click="go('overview')"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M9 20l-5.447-2.724A1 1 0 013 16.382V5.618a1 1 0 011.447-.894L9 7m0 13l6-3m-6 3V7m6 10l4.553 2.276A1 1 0 0021 18.382V7.618a1 1 0 00-.553-.894L15 4m0 13V4m0 0L9 7" />
        </svg>
        数仓全景
      </button>
      <!-- 智能问答 -->
      <button
        class="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-all"
        :class="currentPage === 'chat'
          ? 'bg-blue-600/20 text-blue-300 border border-blue-700/50'
          : 'text-slate-400 hover:text-slate-200 hover:bg-slate-800'"
        @click="go('chat')"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M13 10V3L4 14h7v7l9-11h-7z" />
        </svg>
        智能问答
      </button>
      <!-- 血缘图谱 -->
      <button
        class="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-all"
        :class="currentPage === 'lineage'
          ? 'bg-cyan-600/20 text-cyan-300 border border-cyan-700/50'
          : 'text-slate-400 hover:text-slate-200 hover:bg-slate-800'"
        @click="go('lineage')"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M13.828 10.172a4 4 0 00-5.656 0l-4 4a4 4 0 105.656 5.656l1.102-1.101m-.758-4.899a4 4 0 005.656 0l4-4a4 4 0 00-5.656-5.656l-1.1 1.1" />
        </svg>
        血缘图谱
      </button>
      <!-- SQL 转换 -->
      <button
        class="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-all"
        :class="currentPage === 'analysis'
          ? 'bg-emerald-600/20 text-emerald-300 border border-emerald-700/50'
          : 'text-slate-400 hover:text-slate-200 hover:bg-slate-800'"
        @click="go('analysis')"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 19V9m5 10V5m5 14v-7m5 7V3" />
        </svg>
        数据分析
      </button>
      <!-- SQL 转换 -->
      <button
        class="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-all"
        :class="currentPage === 'learn'
          ? 'bg-violet-600/20 text-violet-300 border border-violet-700/50'
          : 'text-slate-400 hover:text-slate-200 hover:bg-slate-800'"
        @click="go('learn')"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M8 7h12m0 0l-4-4m4 4l-4 4m0 6H4m0 0l4 4m-4-4l4-4" />
        </svg>
        SQL 转换
      </button>

      <!-- Spacer -->
      <div class="flex-1" />

      <!-- User info + logout -->
      <div class="flex items-center gap-2">
        <span class="text-xs text-slate-500">{{ authStore.user?.username ?? '' }}</span>

        <!-- Admin: user management button -->
        <button
          v-if="authStore.isAdmin"
          class="flex items-center gap-1 px-2.5 py-1.5 rounded-md text-xs text-slate-400 hover:text-violet-300 hover:bg-violet-900/20 transition-colors"
          title="用户管理"
          @click="router.push('/admin/users')"
        >
          <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M12 4.354a4 4 0 110 5.292M15 21H3v-1a6 6 0 0112 0v1zm0 0h6v-1a6 6 0 00-9-5.197M13 7a4 4 0 11-8 0 4 4 0 018 0z" />
          </svg>
          用户管理
        </button>

        <button
          class="flex items-center gap-1 px-2.5 py-1.5 rounded-md text-xs text-slate-400 hover:text-slate-200 hover:bg-slate-800 transition-colors"
          title="退出登录"
          @click="handleLogout"
        >
          <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1" />
          </svg>
          退出
        </button>
      </div>
    </div>

    <!-- Page content -->
    <div class="flex-1 min-h-0 overflow-hidden">

      <!-- DW Overview page -->
      <DWOverview v-if="currentPage === 'overview'" class="h-full w-full" @switch-tab="go($event as AppPage)" />

      <!-- SQL Converter (Learn) page -->
      <SqlConverter v-else-if="currentPage === 'learn'" class="h-full w-full" />

      <!-- Lineage Explorer page -->
      <LineageExplorer v-else-if="currentPage === 'lineage'" class="h-full w-full" />

      <AnalysisWorkspace v-else-if="currentPage === 'analysis'" class="h-full w-full" />

      <!-- Chat workbench page -->
      <template v-else>
        <div v-if="fullPanel === 'left'" class="h-full relative">
          <button class="absolute z-20 top-2 right-2 text-xs px-2 py-1 rounded bg-slate-700/90 hover:bg-slate-600" @click="toggleFullscreen('left')">退出全屏</button>
          <LeftPanel class="h-full w-full" />
        </div>

        <div v-else-if="fullPanel === 'middle'" class="h-full relative">
          <button class="absolute z-20 top-2 right-2 text-xs px-2 py-1 rounded bg-slate-700/90 hover:bg-slate-600" @click="toggleFullscreen('middle')">退出全屏</button>
          <MiddlePanel class="h-full w-full" />
        </div>

        <div v-else-if="fullPanel === 'right'" class="h-full relative">
          <button class="absolute z-20 top-2 right-2 text-xs px-2 py-1 rounded bg-slate-700/90 hover:bg-slate-600" @click="toggleFullscreen('right')">退出全屏</button>
          <RightPanel class="h-full w-full" />
        </div>

        <div v-else class="h-full grid" :style="gridStyle">
          <div class="relative border-r border-slate-700 min-w-0 overflow-hidden">
            <button class="absolute z-20 top-2 right-2 text-xs px-2 py-1 rounded bg-slate-700/90 hover:bg-slate-600 text-slate-400 hover:text-slate-300" @click="toggleFullscreen('left')">全屏</button>
            <LeftPanel class="h-full w-full" />
          </div>

          <div
            class="h-full cursor-col-resize bg-slate-700 hover:bg-blue-500/30 transition-colors"
            @mousedown="beginDrag('left')"
          />

          <div class="relative min-w-0 overflow-hidden">
            <button class="absolute z-20 top-2 right-2 text-xs px-2 py-1 rounded bg-slate-700/90 hover:bg-slate-600 text-slate-400 hover:text-slate-300" @click="toggleFullscreen('middle')">全屏</button>
            <MiddlePanel class="h-full w-full" />
          </div>

          <div
            v-if="chatStore.showRightPanel"
            class="h-full cursor-col-resize bg-slate-700 hover:bg-blue-500/30 transition-colors"
            @mousedown="beginDrag('right')"
          />

          <div v-if="chatStore.showRightPanel" class="relative border-l border-slate-700 min-w-0 overflow-hidden">
            <button class="absolute z-20 top-2 right-2 text-xs px-2 py-1 rounded bg-slate-700/90 hover:bg-slate-600 text-slate-400 hover:text-slate-300" @click="toggleFullscreen('right')">全屏</button>
            <RightPanel class="h-full w-full" />
          </div>
        </div>
      </template>
    </div>

    <!-- User management modal (admin only) -->
    <UserManagement v-if="showUserMgmt" @close="router.push('/overview')" />
  </div>
</template>
