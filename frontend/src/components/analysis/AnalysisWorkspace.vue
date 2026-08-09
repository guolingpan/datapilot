<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { useSessionsStore } from '@/stores/sessions'
import { useChatStore } from '@/stores/chat'

const router = useRouter()
const sessions = useSessionsStore()
const chat = useChatStore()

const questions = [
  { title: '收入下降诊断', text: '为什么昨天新增用户收入下降？', path: '总量 → 趋势 → 国家 → 平台 → 渠道' },
  { title: '增长贡献分析', text: '最近7天新增用户增长主要来自哪些国家和平台？', path: '趋势 → 国家贡献 → 平台贡献' },
  { title: '活跃异常分析', text: '最近7天日活是否存在异常，主要影响维度是什么？', path: '异常点 → 国家 → 平台 → 证据汇总' },
]

const readiness = computed(() => [
  { label: '指标语义', value: '已启用', ready: true },
  { label: '结构化分析计划', value: '已启用', ready: true },
  { label: '本地贡献度计算', value: '已启用', ready: true },
  { label: 'StarRocks 查询执行', value: '已启用 · 连接需可达', ready: true },
])

async function startAnalysis(question: string) {
  if (!sessions.activeId) {
    const created = await sessions.createSession('analytics')
    await sessions.renameSession(created.id, '数据分析')
  }
  const sessionId = sessions.activeId
  if (!sessionId) return
  chat.injectInput(sessionId, question)
  await router.push(`/chat/${sessionId}`)
}
</script>

<template>
  <main class="h-full overflow-auto bg-slate-950 p-6">
    <section class="mx-auto max-w-6xl space-y-6">
      <header>
        <p class="text-xs font-semibold uppercase tracking-[0.22em] text-cyan-400">Evidence-first analysis</p>
        <h1 class="mt-2 text-2xl font-semibold text-slate-100">数据分析工作台</h1>
        <p class="mt-2 max-w-3xl text-sm leading-6 text-slate-400">
          从已发布指标和真实元数据出发，按固定下钻路径查询 StarRocks 并完成本地计算。连接不可用时只展示分析计划和明确错误，不展示虚构结论。
        </p>
      </header>

      <div class="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <div v-for="item in readiness" :key="item.label" class="rounded-xl border border-slate-800 bg-slate-900/70 p-4">
          <div class="text-xs text-slate-500">{{ item.label }}</div>
          <div class="mt-2 text-sm font-medium" :class="item.ready ? 'text-emerald-300' : 'text-amber-300'">{{ item.value }}</div>
        </div>
      </div>

      <section>
        <h2 class="mb-3 text-sm font-medium text-slate-300">标准分析入口</h2>
        <div class="grid gap-4 lg:grid-cols-3">
          <button
            v-for="item in questions"
            :key="item.title"
            class="group rounded-xl border border-slate-800 bg-slate-900 p-5 text-left transition hover:border-cyan-700 hover:bg-slate-900/80"
            @click="startAnalysis(item.text)"
          >
            <div class="flex items-start justify-between gap-3">
              <h3 class="font-medium text-slate-100">{{ item.title }}</h3>
              <span class="text-cyan-500 transition group-hover:translate-x-1">→</span>
            </div>
            <p class="mt-3 text-sm leading-6 text-slate-400">{{ item.text }}</p>
            <p class="mt-4 border-t border-slate-800 pt-3 text-xs text-slate-500">{{ item.path }}</p>
          </button>
        </div>
      </section>

      <aside class="rounded-xl border border-amber-900/50 bg-amber-950/20 p-4 text-sm text-amber-200/80">
        查询明细和聚合结果只允许在 DataPilot 本地 SQL/Python 分析链路中处理，不发送给外部 LLM。
      </aside>
    </section>
  </main>
</template>
