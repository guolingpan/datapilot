<script setup lang="ts">
/**
 * 知识库统计卡片：ChromaDB 训练数据统计 + 一键 DDL 同步训练。
 * 从 LineageExplorer.vue 抽取，状态完全自包含（轮询定时器自带生命周期清理）。
 */
import { ref, onMounted, onUnmounted } from 'vue'
import { trainingApi } from '@/api'
import type { TrainingCounts } from './lineageTypes'

const trainingCounts = ref<TrainingCounts | null>(null)

async function loadTrainingStatus() {
  try {
    const res = await trainingApi.status()
    const td = res.training_data as Record<string, number> | undefined
    if (td) {
      trainingCounts.value = {
        total: (td.total as number) ?? 0,
        ddl:   (td.ddl   as number) ?? 0,
        sql:   (td.sql   as number) ?? 0,
        doc:   (td.doc   as number) ?? 0,
      }
    }
  } catch (e) {
    console.error('[KnowledgeBaseCard] loadTrainingStatus failed:', e)
  }
}

// ── DDL sync training ─────────────────────────────────────────────────────────
const ddlLoading  = ref(false)
const ddlMsg      = ref('')
const ddlSuccess  = ref(true)
let   ddlPollTimer: ReturnType<typeof setInterval> | null = null

function stopDdlPoll() {
  if (ddlPollTimer != null) { clearInterval(ddlPollTimer); ddlPollTimer = null }
}
async function pollDdlStatus() {
  try {
    const res = await trainingApi.status()
    const ad = res.auto_ddl
    if (!ad || ad.running) return
    if (!ad.result && !ad.error) return
    stopDdlPoll()
    ddlLoading.value = false
    if (ad.error) { ddlMsg.value = ad.error; ddlSuccess.value = false }
    else { ddlMsg.value = ad.result?.message ?? '训练已结束'; ddlSuccess.value = true }
    loadTrainingStatus()
  } catch (e) {
    console.warn('[KnowledgeBaseCard] training status poll failed:', e)
  }
}
async function triggerAutoDDL() {
  ddlLoading.value = true; ddlMsg.value = '训练中...'; ddlSuccess.value = true
  stopDdlPoll()
  try {
    const res = await trainingApi.autoDDL()
    if (res.status === 'started') {
      ddlPollTimer = setInterval(pollDdlStatus, 1500)
      await pollDdlStatus()
    } else {
      ddlMsg.value = (res as { message?: string }).message ?? '训练完成'
      ddlLoading.value = false
    }
  } catch (err: unknown) {
    stopDdlPoll(); ddlLoading.value = false
    const isTimeout = err && typeof err === 'object' && 'code' in err && (err as { code?: string }).code === 'ECONNABORTED'
    ddlMsg.value = isTimeout ? '请求超时' : '无法启动训练，请检查 StarRocks 连接'
    ddlSuccess.value = false
  }
}

onMounted(() => { loadTrainingStatus() })
onUnmounted(() => { stopDdlPoll() })
</script>

<template>
  <div class="px-3 py-2 border-t border-slate-700 bg-slate-900/40 shrink-0">
    <div class="flex items-center justify-between mb-1.5">
      <div>
        <span class="text-[10px] font-semibold text-slate-500 uppercase tracking-wider">知识库</span>
        <p class="text-[9px] text-slate-700 mt-0.5 leading-tight">ChromaDB 向量训练数据</p>
      </div>
      <button
        @click="triggerAutoDDL"
        :disabled="ddlLoading"
        class="flex items-center gap-1 px-2 py-1 rounded text-[9px] bg-slate-700/60 hover:bg-slate-700 text-slate-400 hover:text-slate-200 disabled:opacity-50 transition-colors border border-slate-700"
        title="从 StarRocks 重新同步 DDL、字段注释和知识库"
      >
        <svg v-if="!ddlLoading" class="w-2.5 h-2.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
        </svg>
        <svg v-else class="w-2.5 h-2.5 animate-spin" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
        </svg>
        {{ ddlLoading ? '同步中' : '同步' }}
      </button>
    </div>
    <p v-if="ddlMsg" class="text-[9px] mb-1.5" :class="ddlSuccess ? 'text-teal-400' : 'text-red-400'">{{ ddlMsg }}</p>
    <div v-if="trainingCounts" class="grid grid-cols-3 gap-1 text-center">
      <div class="bg-slate-800/60 rounded px-1 py-1" title="建表语句（表结构）">
        <div class="text-[11px] font-mono font-semibold text-blue-300">{{ trainingCounts.ddl }}</div>
        <div class="text-[9px] text-slate-600">DDL</div>
      </div>
      <div class="bg-slate-800/60 rounded px-1 py-1" title="历史示例 SQL">
        <div class="text-[11px] font-mono font-semibold text-violet-300">{{ trainingCounts.sql }}</div>
        <div class="text-[9px] text-slate-600">SQL</div>
      </div>
      <div class="bg-slate-800/60 rounded px-1 py-1" title="字段注释 / 业务说明文档">
        <div class="text-[11px] font-mono font-semibold text-emerald-300">{{ trainingCounts.doc }}</div>
        <div class="text-[9px] text-slate-600">DOC</div>
      </div>
    </div>
    <div v-else class="text-[10px] text-slate-600 text-center py-1">加载中…</div>
  </div>
</template>
