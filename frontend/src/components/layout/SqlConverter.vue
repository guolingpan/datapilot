<script setup lang="ts">
import { ref, computed, watch, onMounted } from 'vue'
import axios from 'axios'
import { highlightSQL } from '@/composables/useShiki'
import { SQL_FUNCTIONS, FN_CATEGORIES, type FnCategory, type SqlFn } from '@/data/sqlFunctions'

const API = import.meta.env.VITE_API_BASE ?? 'http://localhost:8000'

interface Dialect { key: string; label: string }

const dialects = ref<Dialect[]>([])
const fromDialect = ref('hive')
const toDialect = ref('starrocks')

const inputSQL = ref(`-- 示例：Hive → StarRocks
SELECT
  user_id,
  DATE_FORMAT(create_time, 'yyyy-MM-dd') AS dt,
  COUNT(DISTINCT order_id) AS order_cnt,
  SUM(amount) AS total_amt
FROM dwd.dwd_trade_order
WHERE dt = '\${date_var}'
  AND STATUS = 1
GROUP BY 1, 2`)

const outputSQL   = ref('')
const warnings    = ref<string[]>([])
const error       = ref('')
const converting  = ref(false)
const copied      = ref(false)

// Validation state
const validating  = ref(false)
const validResult = ref<{ valid: boolean; errors: string[] } | null>(null)

// Token copy toast
const copiedToken      = ref('')
const copiedTokenTimer = ref<ReturnType<typeof setTimeout> | null>(null)

// Highlighted HTML
const inputHtml  = ref('')
const outputHtml = ref('')

// Textarea / pre refs
const inputArea = ref<HTMLTextAreaElement | null>(null)
const inputPre  = ref<HTMLPreElement | null>(null)

// ── 函数库面板 ─────────────────────────────────────────────────────────
const showFnPanel  = ref(false)
const fnSearch     = ref('')
const fnCategory   = ref<FnCategory | '全部'>('全部')
const expandedFnId = ref<string | null>(null)

// 每个函数+方言的验证状态 key = `${fnId}:${dialect}`
const fnValidating  = ref<Record<string, boolean>>({})
const fnValidResult = ref<Record<string, { valid: boolean; errors: string[] } | null>>({})

const filteredFns = computed<SqlFn[]>(() => {
  const q = fnSearch.value.trim().toLowerCase()
  return SQL_FUNCTIONS.filter(fn => {
    const matchCat = fnCategory.value === '全部' || fn.category === fnCategory.value
    const matchQ   = !q || fn.name.toLowerCase().includes(q) || fn.description.includes(q)
    return matchCat && matchQ
  })
})

const CATEGORY_COLOR: Record<string, string> = {
  '聚合': 'bg-blue-900/60 text-blue-300 border-blue-700/50',
  '窗口': 'bg-violet-900/60 text-violet-300 border-violet-700/50',
  '字符串': 'bg-emerald-900/60 text-emerald-300 border-emerald-700/50',
  '日期': 'bg-amber-900/60 text-amber-300 border-amber-700/50',
  '条件': 'bg-rose-900/60 text-rose-300 border-rose-700/50',
  '类型转换': 'bg-cyan-900/60 text-cyan-300 border-cyan-700/50',
  '位图': 'bg-orange-900/60 text-orange-300 border-orange-700/50',
}

function toggleFn(id: string) {
  expandedFnId.value = expandedFnId.value === id ? null : id
}

async function validateFnExample(fnId: string, dialect: string, sql: string) {
  const key = `${fnId}:${dialect}`
  fnValidating.value[key] = true
  fnValidResult.value[key] = null
  try {
    const { data } = await axios.post(`${API}/api/learn/validate`, { sql, dialect })
    fnValidResult.value[key] = { valid: data.valid, errors: data.errors ?? [] }
  } catch (e: any) {
    fnValidResult.value[key] = { valid: false, errors: [e?.message ?? '验证失败'] }
  } finally {
    fnValidating.value[key] = false
  }
}

function insertExample(sql: string) {
  inputSQL.value = sql
  showFnPanel.value = false
}

// ── SQL 转换 / 校验 ───────────────────────────────────────────────────
async function rehighlight() {
  inputHtml.value  = inputSQL.value  ? await highlightSQL(inputSQL.value)  : ''
  outputHtml.value = outputSQL.value ? await highlightSQL(outputSQL.value) : ''
}

async function convert() {
  if (!inputSQL.value.trim()) return
  converting.value = true
  error.value = ''
  warnings.value = []
  validResult.value = null
  try {
    const { data } = await axios.post(`${API}/api/learn/convert`, {
      sql: inputSQL.value,
      from_dialect: fromDialect.value,
      to_dialect: toDialect.value,
    })
    outputSQL.value = data.result ?? ''
    warnings.value  = data.warnings ?? []
    error.value     = data.error ?? ''
  } catch (e: any) {
    error.value = e?.message ?? '请求失败'
  } finally {
    converting.value = false
    await rehighlight()
  }
}

async function validateOutput() {
  if (!outputSQL.value.trim()) return
  validating.value = true
  validResult.value = null
  try {
    const { data } = await axios.post(`${API}/api/learn/validate`, {
      sql: outputSQL.value,
      dialect: toDialect.value,
    })
    validResult.value = { valid: data.valid, errors: data.errors ?? [] }
  } catch (e: any) {
    validResult.value = { valid: false, errors: [e?.message ?? '验证请求失败'] }
  } finally {
    validating.value = false
  }
}

async function formatInput() {
  if (!inputSQL.value.trim()) return
  try {
    const { data } = await axios.post(`${API}/api/learn/format`, {
      sql: inputSQL.value,
      from_dialect: fromDialect.value,
      to_dialect: fromDialect.value,
    })
    if (data.result) inputSQL.value = data.result
    await rehighlight()
  } catch { /* silent */ }
}

function swapDialects() {
  const tmp = fromDialect.value
  fromDialect.value = toDialect.value
  toDialect.value   = tmp
  if (outputSQL.value) {
    const tmpSQL = inputSQL.value
    inputSQL.value  = outputSQL.value
    outputSQL.value = tmpSQL
  }
  validResult.value = null
  rehighlight()
}

async function copyOutput() {
  if (!outputSQL.value) return
  await navigator.clipboard.writeText(outputSQL.value)
  copied.value = true
  setTimeout(() => copied.value = false, 1500)
}

const TOKEN_RE = /^[\w$.@#]+$/
function onOutputClick(e: MouseEvent) {
  const span = (e.target as HTMLElement).closest('span')
  if (!span) return
  const text = span.textContent?.trim() ?? ''
  if (!text || !TOKEN_RE.test(text)) return
  navigator.clipboard.writeText(text).then(() => {
    copiedToken.value = text
    if (copiedTokenTimer.value) clearTimeout(copiedTokenTimer.value)
    copiedTokenTimer.value = setTimeout(() => {
      copiedToken.value = ''
      copiedTokenTimer.value = null
    }, 1200)
  })
}

function onInputScroll() {
  if (inputPre.value && inputArea.value) {
    inputPre.value.scrollTop  = inputArea.value.scrollTop
    inputPre.value.scrollLeft = inputArea.value.scrollLeft
  }
}

watch(inputSQL, async () => {
  inputHtml.value = inputSQL.value ? await highlightSQL(inputSQL.value) : ''
})

onMounted(async () => {
  const { data } = await axios.get(`${API}/api/learn/dialects`)
  dialects.value = data.dialects ?? []
  await rehighlight()
  await convert()
})
</script>

<template>
  <div class="h-full flex flex-col bg-[#0f172a] text-slate-300 select-none">

    <!-- ── Toolbar ─────────────────────────────────────────────────────── -->
    <div class="shrink-0 flex items-center gap-3 px-4 py-2.5 border-b border-slate-700/60 bg-slate-900/60">

      <div class="flex items-center gap-2">
        <span class="text-xs text-slate-500">从</span>
        <select v-model="fromDialect"
          class="bg-slate-800 border border-slate-700 text-slate-200 text-xs rounded px-2 py-1.5 focus:outline-none focus:border-blue-500">
          <option v-for="d in dialects" :key="d.key" :value="d.key">{{ d.label }}</option>
        </select>
      </div>

      <button class="flex items-center justify-center w-7 h-7 rounded bg-slate-800 hover:bg-slate-700 border border-slate-700 text-slate-400 hover:text-slate-200 transition-colors"
        title="互换方言" @click="swapDialects">
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M7 16V4m0 0L3 8m4-4l4 4M17 8v12m0 0l4-4m-4 4l-4-4"/>
        </svg>
      </button>

      <div class="flex items-center gap-2">
        <span class="text-xs text-slate-500">转为</span>
        <select v-model="toDialect"
          class="bg-slate-800 border border-slate-700 text-slate-200 text-xs rounded px-2 py-1.5 focus:outline-none focus:border-cyan-500">
          <option v-for="d in dialects" :key="d.key" :value="d.key">{{ d.label }}</option>
        </select>
      </div>

      <div class="flex-1" />

      <!-- 函数库 toggle -->
      <button
        class="flex items-center gap-1.5 px-3 py-1.5 rounded text-xs font-medium border transition-colors"
        :class="showFnPanel
          ? 'bg-violet-700 border-violet-600 text-white'
          : 'bg-slate-800 hover:bg-slate-700 border-slate-700 text-slate-300'"
        @click="showFnPanel = !showFnPanel"
      >
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M12 6.253v13m0-13C10.832 5.477 9.246 5 7.5 5S4.168 5.477 3 6.253v13C4.168 18.477 5.754 18 7.5 18s3.332.477 4.5 1.253m0-13C13.168 5.477 14.754 5 16.5 5c1.746 0 3.332.477 4.5 1.253v13C19.832 18.477 18.246 18 16.5 18c-1.746 0-3.332.477-4.5 1.253"/>
        </svg>
        函数库
      </button>

      <button class="flex items-center gap-1.5 px-3 py-1.5 rounded text-xs font-medium bg-slate-800 hover:bg-slate-700 border border-slate-700 text-slate-300 transition-colors"
        @click="formatInput">
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 6h16M4 12h10M4 18h7"/>
        </svg>
        格式化
      </button>

      <button
        class="flex items-center gap-1.5 px-4 py-1.5 rounded text-xs font-semibold bg-blue-600 hover:bg-blue-500 text-white transition-colors disabled:opacity-50"
        :disabled="converting || !inputSQL.trim()"
        @click="convert">
        <svg v-if="converting" class="w-3.5 h-3.5 animate-spin" fill="none" viewBox="0 0 24 24">
          <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
          <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"/>
        </svg>
        <svg v-else class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 10V3L4 14h7v7l9-11h-7z"/>
        </svg>
        转换
      </button>
    </div>

    <!-- ── Body ───────────────────────────────────────────────────────── -->
    <div class="flex-1 min-h-0 flex overflow-hidden">

      <!-- Main panels (input + output) -->
      <div class="flex-1 min-w-0 grid grid-cols-2 divide-x divide-slate-700/60">

        <!-- Left: Input -->
        <div class="flex flex-col min-h-0">
          <div class="shrink-0 flex items-center px-4 py-1.5 bg-slate-900/40 border-b border-slate-700/40">
            <span class="text-[11px] font-medium text-slate-500 uppercase tracking-wider">输入</span>
            <span class="ml-2 text-[10px] text-slate-600">{{ dialects.find(d=>d.key===fromDialect)?.label }}</span>
          </div>
          <div class="flex-1 min-h-0 relative font-mono text-[13px] leading-relaxed">
            <pre ref="inputPre" aria-hidden="true"
              class="absolute inset-0 overflow-auto p-4 pointer-events-none m-0 whitespace-pre"
              style="background:transparent; font-size:13px; line-height:1.6; font-family:inherit"
              v-html="inputHtml || ''" />
            <textarea ref="inputArea" v-model="inputSQL" spellcheck="false" autocomplete="off"
              class="absolute inset-0 w-full h-full resize-none p-4 bg-transparent text-transparent caret-slate-300 focus:outline-none"
              style="font-size:13px; line-height:1.6; font-family:'JetBrains Mono', ui-monospace, monospace;"
              placeholder="在此输入 SQL..."
              @scroll="onInputScroll"
              @keydown.tab.prevent="inputSQL += '  '" />
          </div>
        </div>

        <!-- Right: Output -->
        <div class="flex flex-col min-h-0">
          <div class="shrink-0 flex items-center px-4 py-1.5 bg-slate-900/40 border-b border-slate-700/40">
            <span class="text-[11px] font-medium text-slate-500 uppercase tracking-wider">输出</span>
            <span class="ml-2 text-[10px] text-slate-600">{{ dialects.find(d=>d.key===toDialect)?.label }}</span>
            <div class="flex-1"/>
            <transition name="fade">
              <span v-if="copiedToken"
                class="mr-2 px-2 py-0.5 rounded text-[10px] bg-emerald-900/60 border border-emerald-700/50 text-emerald-300 font-mono">
                已复制 "{{ copiedToken }}"
              </span>
            </transition>
            <button v-if="outputSQL"
              class="flex items-center gap-1 px-2 py-0.5 rounded text-[10px] mr-1 transition-colors"
              :class="validating ? 'text-slate-500 cursor-not-allowed' : 'text-slate-400 hover:text-slate-200 hover:bg-slate-700'"
              :disabled="validating" @click="validateOutput">
              <svg v-if="validating" class="w-3 h-3 animate-spin" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"/>
              </svg>
              <svg v-else class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                  d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/>
              </svg>
              验证
            </button>
            <button v-if="outputSQL"
              class="flex items-center gap-1 px-2 py-0.5 rounded text-[10px] text-slate-400 hover:text-slate-200 hover:bg-slate-700 transition-colors"
              @click="copyOutput">
              <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                  d="M8 5H6a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2v-1M8 5a2 2 0 002 2h2a2 2 0 002-2M8 5a2 2 0 012-2h2a2 2 0 012 2m0 0h2a2 2 0 012 2v3"/>
              </svg>
              {{ copied ? '已复制' : '复制全部' }}
            </button>
          </div>
          <div class="flex-1 min-h-0 relative">
            <div v-if="!outputSQL && !converting && !error"
              class="absolute inset-0 flex items-center justify-center">
              <p class="text-slate-600 text-sm">点击「转换」按钮查看结果</p>
            </div>
            <div v-if="converting" class="absolute inset-0 flex items-center justify-center">
              <svg class="w-6 h-6 text-blue-400 animate-spin" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"/>
              </svg>
            </div>
            <pre v-if="outputSQL && !converting"
              class="h-full overflow-auto p-4 m-0 whitespace-pre font-mono cursor-pointer"
              style="font-size:13px; line-height:1.6; background:transparent"
              v-html="outputHtml"
              @click="onOutputClick" />
          </div>
        </div>
      </div>

      <!-- ── 函数库侧边栏 ─────────────────────────────────────────────── -->
      <transition name="slide">
        <div v-if="showFnPanel"
          class="w-[400px] shrink-0 border-l border-slate-700/60 flex flex-col bg-slate-900/80 overflow-hidden">

          <!-- 搜索 + 关闭 -->
          <div class="shrink-0 px-3 pt-3 pb-2 border-b border-slate-700/40 space-y-2">
            <div class="flex items-center gap-2">
              <span class="text-xs font-semibold text-slate-300">函数库</span>
              <div class="flex-1"/>
              <button class="text-slate-500 hover:text-slate-300 transition-colors" @click="showFnPanel = false">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
                </svg>
              </button>
            </div>
            <!-- 搜索框 -->
            <div class="relative">
              <svg class="absolute left-2.5 top-1/2 -translate-y-1/2 w-3.5 h-3.5 text-slate-500 pointer-events-none"
                fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                  d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"/>
              </svg>
              <input v-model="fnSearch" type="text" placeholder="搜索函数名或描述..."
                class="w-full bg-slate-800 border border-slate-700 rounded px-8 py-1.5 text-xs text-slate-200 placeholder-slate-500 focus:outline-none focus:border-violet-500"/>
            </div>
            <!-- 分类 chips -->
            <div class="flex flex-wrap gap-1">
              <button
                class="px-2 py-0.5 rounded-full text-[10px] border transition-colors"
                :class="fnCategory === '全部'
                  ? 'bg-slate-600 border-slate-500 text-slate-100'
                  : 'bg-slate-800 border-slate-700 text-slate-400 hover:text-slate-200'"
                @click="fnCategory = '全部'">全部</button>
              <button v-for="cat in FN_CATEGORIES" :key="cat"
                class="px-2 py-0.5 rounded-full text-[10px] border transition-colors"
                :class="fnCategory === cat
                  ? CATEGORY_COLOR[cat]
                  : 'bg-slate-800 border-slate-700 text-slate-400 hover:text-slate-200'"
                @click="fnCategory = cat">{{ cat }}</button>
            </div>
          </div>

          <!-- 函数列表 -->
          <div class="flex-1 overflow-y-auto px-2 py-2 space-y-1.5">
            <div v-if="!filteredFns.length" class="text-center text-slate-600 text-xs py-8">
              没有匹配的函数
            </div>

            <div v-for="fn in filteredFns" :key="fn.id"
              class="rounded-lg border border-slate-700/60 overflow-hidden">

              <!-- 卡片头部（可点击展开） -->
              <button
                class="w-full flex items-start gap-2 px-3 py-2.5 text-left hover:bg-slate-800/60 transition-colors"
                @click="toggleFn(fn.id)">
                <div class="flex-1 min-w-0">
                  <div class="flex items-center gap-2 flex-wrap">
                    <span class="text-xs font-mono font-semibold text-slate-100">{{ fn.name }}</span>
                    <span class="px-1.5 py-0.5 rounded text-[10px] border"
                      :class="CATEGORY_COLOR[fn.category]">{{ fn.category }}</span>
                  </div>
                  <p class="text-[11px] text-slate-500 mt-0.5 leading-relaxed">{{ fn.description }}</p>
                </div>
                <svg class="w-3.5 h-3.5 shrink-0 mt-0.5 text-slate-500 transition-transform"
                  :class="expandedFnId === fn.id ? 'rotate-90' : ''"
                  fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/>
                </svg>
              </button>

              <!-- 展开内容 -->
              <div v-if="expandedFnId === fn.id" class="border-t border-slate-700/40 divide-y divide-slate-700/30">
                <div v-for="ex in fn.examples" :key="ex.dialect" class="px-3 py-2.5 space-y-1.5">
                  <!-- 方言标签 + 语法 -->
                  <div class="flex items-center gap-2">
                    <span class="text-[10px] font-medium text-slate-400 bg-slate-800 px-1.5 py-0.5 rounded border border-slate-700">
                      {{ ex.label }}
                    </span>
                    <code class="text-[10px] text-slate-400 font-mono truncate">{{ ex.syntax }}</code>
                  </div>

                  <!-- 示例代码 -->
                  <pre class="bg-slate-950/60 border border-slate-700/40 rounded p-2 text-[11px] font-mono text-slate-300 whitespace-pre-wrap leading-relaxed overflow-x-auto">{{ ex.example }}</pre>

                  <!-- 操作按钮 -->
                  <div class="flex items-center gap-2">
                    <!-- 验证 -->
                    <button
                      class="flex items-center gap-1 text-[10px] px-2 py-0.5 rounded border transition-colors"
                      :class="fnValidating[`${fn.id}:${ex.dialect}`]
                        ? 'border-slate-700 text-slate-500 cursor-wait'
                        : 'border-slate-700 text-slate-400 hover:text-slate-200 hover:border-slate-500'"
                      :disabled="!!fnValidating[`${fn.id}:${ex.dialect}`]"
                      @click="validateFnExample(fn.id, ex.dialect, ex.example)">
                      <svg v-if="fnValidating[`${fn.id}:${ex.dialect}`]" class="w-3 h-3 animate-spin" fill="none" viewBox="0 0 24 24">
                        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"/>
                      </svg>
                      <svg v-else class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                          d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/>
                      </svg>
                      验证
                    </button>

                    <!-- 填入编辑器 -->
                    <button
                      class="flex items-center gap-1 text-[10px] px-2 py-0.5 rounded border border-slate-700 text-slate-400 hover:text-slate-200 hover:border-slate-500 transition-colors"
                      @click="insertExample(ex.example)">
                      <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                          d="M11 16l-4-4m0 0l4-4m-4 4h14m-5 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h7a3 3 0 013 3v1"/>
                      </svg>
                      填入编辑器
                    </button>

                    <!-- 复制 -->
                    <button
                      class="flex items-center gap-1 text-[10px] px-2 py-0.5 rounded border border-slate-700 text-slate-400 hover:text-slate-200 hover:border-slate-500 transition-colors ml-auto"
                      @click="navigator.clipboard.writeText(ex.example)">
                      <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                          d="M8 5H6a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2v-1M8 5a2 2 0 002 2h2a2 2 0 002-2M8 5a2 2 0 012-2h2a2 2 0 012 2m0 0h2a2 2 0 012 2v3"/>
                      </svg>
                      复制
                    </button>
                  </div>

                  <!-- 验证结果 -->
                  <div v-if="fnValidResult[`${fn.id}:${ex.dialect}`]"
                    class="flex items-start gap-1.5 text-[10px] rounded px-2 py-1.5"
                    :class="fnValidResult[`${fn.id}:${ex.dialect}`]!.valid
                      ? 'bg-emerald-950/40 border border-emerald-800/40 text-emerald-400'
                      : 'bg-red-950/40 border border-red-800/40 text-red-400'">
                    <svg v-if="fnValidResult[`${fn.id}:${ex.dialect}`]!.valid" class="w-3 h-3 shrink-0 mt-0.5" fill="currentColor" viewBox="0 0 20 20">
                      <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd"/>
                    </svg>
                    <svg v-else class="w-3 h-3 shrink-0 mt-0.5" fill="currentColor" viewBox="0 0 20 20">
                      <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7 4a1 1 0 11-2 0 1 1 0 012 0zm-1-9a1 1 0 00-1 1v4a1 1 0 102 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/>
                    </svg>
                    <div>
                      <span>{{ fnValidResult[`${fn.id}:${ex.dialect}`]!.valid ? '语法正确' : '语法错误' }}</span>
                      <div v-for="e in fnValidResult[`${fn.id}:${ex.dialect}`]!.errors" :key="e" class="mt-0.5 text-red-300">{{ e }}</div>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </transition>
    </div>

    <!-- ── 校验结果条 ──────────────────────────────────────────────────── -->
    <div v-if="validResult"
      class="shrink-0 border-t px-4 py-2 flex items-start gap-2 text-xs"
      :class="validResult.valid
        ? 'border-emerald-800/50 bg-emerald-950/30'
        : 'border-red-800/50 bg-red-950/20'">
      <svg v-if="validResult.valid" class="w-3.5 h-3.5 mt-0.5 shrink-0 text-emerald-400" fill="currentColor" viewBox="0 0 20 20">
        <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd"/>
      </svg>
      <svg v-else class="w-3.5 h-3.5 mt-0.5 shrink-0 text-red-400" fill="currentColor" viewBox="0 0 20 20">
        <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7 4a1 1 0 11-2 0 1 1 0 012 0zm-1-9a1 1 0 00-1 1v4a1 1 0 102 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/>
      </svg>
      <div>
        <span :class="validResult.valid ? 'text-emerald-400' : 'text-red-400'">
          {{ validResult.valid ? `语法正确（${toDialect} 方言）` : '语法错误' }}
        </span>
        <div v-for="e in validResult.errors" :key="e" class="text-red-300 mt-0.5">{{ e }}</div>
      </div>
    </div>

    <!-- ── 转换警告/错误条 ─────────────────────────────────────────────── -->
    <div v-if="error || warnings.length" class="shrink-0 border-t border-slate-700/60 px-4 py-2 space-y-1">
      <div v-if="error" class="flex items-start gap-2 text-xs text-red-400">
        <svg class="w-3.5 h-3.5 mt-0.5 shrink-0" fill="currentColor" viewBox="0 0 20 20">
          <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7 4a1 1 0 11-2 0 1 1 0 012 0zm-1-9a1 1 0 00-1 1v4a1 1 0 102 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/>
        </svg>
        {{ error }}
      </div>
      <div v-for="w in warnings" :key="w" class="flex items-start gap-2 text-xs text-amber-400">
        <svg class="w-3.5 h-3.5 mt-0.5 shrink-0" fill="currentColor" viewBox="0 0 20 20">
          <path fill-rule="evenodd" d="M8.257 3.099c.765-1.36 2.722-1.36 3.486 0l5.58 9.92c.75 1.334-.213 2.98-1.742 2.98H4.42c-1.53 0-2.493-1.646-1.743-2.98l5.58-9.92zM11 13a1 1 0 11-2 0 1 1 0 012 0zm-1-8a1 1 0 00-1 1v3a1 1 0 002 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/>
        </svg>
        {{ w }}
      </div>
    </div>

  </div>
</template>

<style scoped>
.fade-enter-active, .fade-leave-active { transition: opacity 0.2s; }
.fade-enter-from, .fade-leave-to { opacity: 0; }

.slide-enter-active, .slide-leave-active { transition: width 0.2s ease, opacity 0.2s ease; }
.slide-enter-from, .slide-leave-to { width: 0; opacity: 0; }
.slide-enter-to, .slide-leave-from { width: 400px; opacity: 1; }
</style>
