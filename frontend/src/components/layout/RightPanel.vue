<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { useChatStore } from '@/stores/chat'
import { useTheme } from '@/composables/useTheme'
import LineageGraph from '@/components/viz/LineageGraph.vue'
import DataTable from '@/components/viz/DataTable.vue'

const chatStore = useChatStore()
const { theme, toggle: toggleTheme } = useTheme()

type Tab = 'table' | 'lineage' | 'sql'
// The panel may be mounted only after visualization data has already arrived,
// so initialize from existing state instead of waiting for a future watcher.
const activeTab = ref<Tab>(chatStore.latestLineage ? 'lineage' : chatStore.latestTable ? 'table' : 'table')

const viz = computed(() => chatStore.activeViz)

const hasTable = computed(() => !!viz.value.table)
const hasLineage = computed(() => !!viz.value.lineage)
const hasSQL = computed(() => !!viz.value.sql)

watch(() => viz.value.lineage, (v) => { if (v) activeTab.value = 'lineage' }, { immediate: true })
watch(() => viz.value.table,   (v) => { if (v) activeTab.value = 'table' })
watch(() => viz.value.lineage, () => { selectedTable.value = null })

const tabs: { key: Tab; label: string }[] = [
  { key: 'table',   label: '数据' },
  { key: 'lineage', label: '血缘' },
  { key: 'sql',     label: 'SQL' },
]

function tabHasData(tab: Tab): boolean {
  return { table: hasTable, lineage: hasLineage, sql: hasSQL }[tab].value
}

const selectedTable = ref<string | null>(null)
function onNodeClick(tableName: string) {
  selectedTable.value = tableName
  activeTab.value = 'table'
}

const sqlCopied = ref(false)
let copyTimer: ReturnType<typeof setTimeout> | null = null
async function copySQL() {
  if (!viz.value.sql) return
  await navigator.clipboard.writeText(viz.value.sql)
  sqlCopied.value = true
  if (copyTimer) clearTimeout(copyTimer)
  copyTimer = setTimeout(() => { sqlCopied.value = false; copyTimer = null }, 2000)
}
</script>

<template>
  <div class="flex flex-col h-full bg-panel border-l border-theme">

    <!-- 顶部：标题 + 主题切换 -->
    <div class="shrink-0 flex items-center justify-between px-4 py-3 border-b border-slate-700">
      <div class="flex items-center gap-2">
        <div class="w-1.5 h-5 rounded-full bg-gradient-to-b from-blue-400 to-cyan-500"></div>
        <h3 class="text-sm font-medium text-t1">可视化面板</h3>
      </div>
      <div class="flex items-center gap-2">
        <!-- 数据状态点 -->
        <div class="flex items-center gap-1">
          <span v-if="hasTable" class="w-1.5 h-1.5 rounded-full bg-teal-400" title="数据"></span>
          <span v-if="hasLineage" class="w-1.5 h-1.5 rounded-full bg-cyan-400" title="血缘"></span>
        </div>
        <!-- 主题切换按钮 -->
        <button
          class="w-8 h-8 rounded-lg flex items-center justify-center transition-all border border-slate-600 hover:border-blue-600 bg-slate-700 hover:bg-blue-950/30 text-slate-400 hover:text-blue-300"
          :title="theme === 'dark' ? '切换到浅色主题' : '切换到深色主题'"
          @click="toggleTheme"
        >
          <svg v-if="theme === 'dark'" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M20.354 15.354A9 9 0 018.646 3.646 9.003 9.003 0 0012 21a9.003 9.003 0 008.354-5.646z"/>
          </svg>
          <svg v-else class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M12 3v1m0 16v1m9-9h-1M4 12H3m15.364-6.364l-.707.707M6.343 17.657l-.707.707M17.657 17.657l-.707-.707M6.343 6.343l-.707-.707M12 8a4 4 0 100 8 4 4 0 000-8z"/>
          </svg>
        </button>
      </div>
    </div>

    <!-- Tab 栏 -->
    <div class="shrink-0 flex px-3 gap-0.5 py-2 border-b border-slate-700">
      <button
        v-for="tab in tabs"
        :key="tab.key"
        class="relative flex-1 py-1.5 px-1 rounded-lg text-xs font-medium transition-all"
        :class="activeTab === tab.key
          ? 'bg-blue-600/20 text-blue-300 border border-blue-700/50 shadow-sm shadow-blue-900/20'
          : 'text-slate-500 hover:text-slate-300 hover:bg-slate-700/30 border border-transparent'"
        @click="activeTab = tab.key"
      >
        {{ tab.label }}
        <span
          v-if="tabHasData(tab.key) && activeTab !== tab.key"
          class="absolute top-1 right-1 w-1.5 h-1.5 rounded-full bg-blue-400"
        />
      </button>
    </div>

    <!-- 内容区 -->
    <div class="flex-1 min-h-0 overflow-hidden">

      <!-- 数据表格 -->
      <div v-show="activeTab === 'table'" class="h-full">
        <DataTable v-if="hasTable" :result="viz.table!" />
        <RightEmptyState v-else tab="table" />
      </div>

      <!-- 血缘图 -->
      <div v-show="activeTab === 'lineage'" class="h-full">
        <LineageGraph v-if="hasLineage" :lineage="viz.lineage!" @node-click="onNodeClick" />
        <RightEmptyState v-else tab="lineage" />
      </div>

      <!-- SQL -->
      <div v-show="activeTab === 'sql'" class="h-full flex flex-col">
        <div v-if="hasSQL" class="flex-1 flex flex-col overflow-hidden">
          <div class="flex items-center justify-between px-3 py-2.5 bg-gradient-to-r from-slate-700 to-slate-600 border-b border-slate-600 shrink-0">
            <div class="flex items-center gap-2">
              <div class="flex gap-1">
                <span class="w-2.5 h-2.5 rounded-full bg-red-500/70"></span>
                <span class="w-2.5 h-2.5 rounded-full bg-yellow-500/70"></span>
                <span class="w-2.5 h-2.5 rounded-full bg-green-500/70"></span>
              </div>
              <span class="text-xs text-slate-400 font-mono">最新 SQL · StarRocks</span>
            </div>
            <button
              class="flex items-center gap-1.5 text-xs px-2.5 py-1 rounded-md transition-colors border"
              :class="sqlCopied
                ? 'bg-teal-900/40 text-teal-300 border-teal-700/50'
                : 'bg-slate-700 text-slate-400 hover:text-slate-200 hover:bg-slate-600 border-slate-600'"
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
          <pre class="flex-1 overflow-auto px-4 py-4 text-xs font-mono leading-relaxed bg-[#282c34] text-[#abb2bf] whitespace-pre-wrap" style="font-family:'JetBrains Mono','Fira Code',ui-monospace,monospace">{{ viz.sql }}</pre>
        </div>
        <RightEmptyState v-else tab="sql" />
      </div>
    </div>
  </div>
</template>

<script lang="ts">
// ── 空状态占位组件 ────────────────────────────────────────────
import { defineComponent, h } from 'vue'

const EMPTY_CONFIG = {
  table: {
    title: '暂无数据',
    desc: 'SQL 执行成功后，完整查询结果将显示在此处',
    tips: ['支持列排序（点击表头）', '支持全文搜索过滤', '支持导出 CSV 文件'],
    iconPath: 'M3 10h18M3 14h18M3 18h18M3 6h18',
    color: 'from-teal-500 to-cyan-600',
  },
  lineage: {
    title: '暂无血缘图',
    desc: '生成 SQL 后系统自动解析表间依赖，展示数据血缘拓扑图',
    tips: ['点击图中节点可筛选相关表', '支持缩放与拖拽', '显示 ODS → DWD → DWM → ADS 链路'],
    iconPath: 'M13.828 10.172a4 4 0 00-5.656 0l-4 4a4 4 0 105.656 5.656l1.102-1.101m-.758-4.899a4 4 0 005.656 0l4-4a4 4 0 00-5.656-5.656l-1.1 1.1',
    color: 'from-cyan-500 to-blue-600',
  },
  sql: {
    title: '暂无 SQL',
    desc: '系统生成的 StarRocks SQL 将展示在此处，可一键复制',
    tips: ['自动转换为 StarRocks 方言', '支持一键复制', 'EXPLAIN 预验证后再执行'],
    iconPath: 'M10 20l4-16m4 4l4 4-4 4M6 16l-4-4 4-4',
    color: 'from-blue-500 to-indigo-600',
  },
} as const

type TabKey = keyof typeof EMPTY_CONFIG

const RightEmptyState = defineComponent({
  props: { tab: { type: String as () => TabKey, required: true } },
  setup(props) {
    return () => {
      const cfg = EMPTY_CONFIG[props.tab]
      return h('div', { class: 'flex flex-col items-center justify-center h-full gap-5 px-6 select-none' }, [
        h('div', {
          class: `w-12 h-12 rounded-2xl bg-gradient-to-br ${cfg.color} flex items-center justify-center shadow-lg`,
        }, [
          h('svg', { class: 'w-6 h-6 text-white', fill: 'none', stroke: 'currentColor', viewBox: '0 0 24 24' }, [
            h('path', { 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'stroke-width': '1.5', d: cfg.iconPath }),
          ]),
        ]),
        h('div', { class: 'text-center space-y-1.5' }, [
          h('div', { class: 'text-sm font-medium text-t1' }, cfg.title),
          h('p', { class: 'text-xs text-t3 max-w-[180px] leading-relaxed' }, cfg.desc),
        ]),
        h('div', { class: 'w-full max-w-[200px] space-y-1.5' },
          cfg.tips.map(tip =>
            h('div', { class: 'flex items-center gap-2 text-xs text-slate-500' }, [
              h('span', { class: 'w-1 h-1 rounded-full bg-blue-500 shrink-0' }),
              h('span', {}, tip),
            ])
          )
        ),
      ])
    }
  },
})
export { RightEmptyState }
</script>
