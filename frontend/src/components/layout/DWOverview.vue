<script setup lang="ts">
import { ref, computed, markRaw, onMounted } from 'vue'
import { VueFlow, useVueFlow, type Node, type Edge } from '@vue-flow/core'
import '@vue-flow/core/dist/style.css'

import { overviewApi, type OverviewSummary, type ServerExpert } from '@/api'
import { useSessionsStore } from '@/stores/sessions'
import { useChatStore } from '@/stores/chat'
import type { ExpertMeta } from '@/types'
import SourceNode       from '@/components/overview/SourceNode.vue'
import ComputeNode      from '@/components/overview/ComputeNode.vue'
import StorageLayerNode from '@/components/overview/StorageLayerNode.vue'
import SchedulerNode    from '@/components/overview/SchedulerNode.vue'
import AnimatedEdge     from '@/components/overview/AnimatedEdge.vue'
import { OVERVIEW_THEMES } from '@/components/overview/overviewThemes'

const emit = defineEmits<{ (e: 'switch-tab', tab: string): void }>()

// eslint-disable-next-line @typescript-eslint/no-explicit-any
const nodeTypes: Record<string, any> = {
  sourceNode:  markRaw(SourceNode),
  computeNode: markRaw(ComputeNode),
  storageNode: markRaw(StorageLayerNode),
  schedNode:   markRaw(SchedulerNode),
}
// eslint-disable-next-line @typescript-eslint/no-explicit-any
const edgeTypes: Record<string, any> = {
  animEdge: markRaw(AnimatedEdge),
}

const { fitView, onNodeClick } = useVueFlow()
const sessionsStore = useSessionsStore()
const chatStore = useChatStore()

// ── 主题切换（配置见 overviewThemes.ts）──────────────────────
const themes = OVERVIEW_THEMES
const currentThemeIdx = ref(0)
const currentTheme = computed(() => themes[currentThemeIdx.value]!)
const showThemePicker = ref(false)
function selectTheme(idx: number) {
  currentThemeIdx.value = idx
  showThemePicker.value = false
}

// ── State ──────────────────────────────────────────────────────────────────────
const summary       = ref<OverviewSummary | null>(null)
const serverExperts = ref<Record<string, ServerExpert>>({})
const loading       = ref(true)
const selectedId    = ref<string | null>(null)

// ── Detail panel ───────────────────────────────────────────────────────────────
interface DetailPanel {
  title: string; color: string; icon: string
  rows: { label: string; value: string }[]
  list?: { title: string; items: string[] }
  expertLabel?: string
}
const detail = ref<DetailPanel | null>(null)

// ── Graph data ─────────────────────────────────────────────────────────────────
const nodes = ref<Node[]>([])
const edges = ref<Edge[]>([])

function buildGraph(s: OverviewSummary) {
  const layerMap = Object.fromEntries(s.layers.map(l => [l.name, l]))

  // ── Nodes ──────────────────────────────────────────────────────────────────
  nodes.value = [
    // Source systems
    { id: 'tracking', type: 'sourceNode', position: { x: 40, y: 40 },
      data: { label: '埋点', subtitle: 'App Events', icon: '📱', color: '#e879f9' } },
    { id: 'mysql', type: 'sourceNode', position: { x: 40, y: 200 },
      data: { label: 'MySQL', subtitle: 'Flareflow', icon: '🗄', color: '#f97316' } },
    { id: 'kafka', type: 'sourceNode', position: { x: 250, y: 110 },
      data: { label: 'Kafka', subtitle: `${s.kafka.topic_count} Topics`, icon: '📨', color: '#eab308' } },

    // Compute
    { id: 'flink', type: 'computeNode', position: { x: 470, y: 90 },
      data: { label: 'Flink', subtitle: `${s.flink.job_count} 个任务`, badge: 'StreamPark', icon: '⚡', color: '#22c55e' } },
    { id: 'spark', type: 'computeNode', position: { x: 250, y: 360 },
      data: { label: 'Spark SQL', subtitle: 'YARN · T+1', badge: 'DolphinScheduler', icon: '✨', color: '#a855f7' } },

    // StarRocks layers — SRC/ODS parallel column (x=700), main chain starts at DWD
    ...((['src','ods','dwd','dwm','dws','ads','dim'] as const).map((name) => {
      const l = layerMap[name]
      if (!l) return null
      const isLast = name === 'ads'
      const posMap: Record<string, {x: number, y: number}> = {
        src: { x: 690, y: -30  },   // ── top intake
        ods: { x: 690, y: 110  },   // ── bottom intake (parallel with SRC)
        dim: { x: 880, y: 220  },   // ── dimension hub: SRC+ODS fan in here
        dwd: { x: 1050, y: 40  },   // ── main chain starts here
        dwm: { x: 1210, y: 40  },
        dws: { x: 1370, y: 40  },
        ads: { x: 1530, y: 40  },
      }
      const pos = posMap[name] ?? { x: 700, y: 40 }
      return {
        id:   `sr-${name}`,
        type: 'storageNode',
        position: pos,
        data: { label: l.label, desc: l.desc, count: l.count, tables: l.tables, color: l.color, isLast },
      }
    }).filter(Boolean) as Node[]),

    // Hive
    { id: 'hive', type: 'sourceNode', position: { x: 460, y: 390 },
      data: { label: 'Hive', subtitle: `${s.hive.ods_tables} ODS 表`, icon: '🐝', color: '#f59e0b' } },

    // DolphinScheduler
    { id: 'dolphin-rt', type: 'schedNode', position: { x: 1110, y: 220 },
      data: { label: 'DolphinScheduler', subtitle: '实时调度', count: s.dolphin.realtime.count, schedule: s.dolphin.realtime.schedule, color: '#64748b' } },
    { id: 'dolphin-bat', type: 'schedNode', position: { x: 240, y: 530 },
      data: { label: 'DolphinScheduler', subtitle: '离线调度', count: s.dolphin.offline.count, schedule: s.dolphin.offline.schedule, color: '#475569' } },
  ]

  // ── Edges ──────────────────────────────────────────────────────────────────
  const rt  = { type: 'animEdge', data: { color: '#38bdf8', speed: 2.2, dots: 3 } }
  const off = { type: 'animEdge', data: { color: '#fb923c', speed: 3.0, dots: 2 } }
  const sch = { type: 'animEdge', data: { color: '#64748b', speed: 4.5, dots: 2, dashed: true, opacity: 0.3 } }
  const int = { type: 'animEdge', data: { color: '#818cf8', speed: 2.8, dots: 3, opacity: 0.5 } }

  edges.value = [
    // Real-time lane — two sources feed Kafka
    { id: 'e-tracking-kafka', source: 'tracking', target: 'kafka', ...{ type:'animEdge', data:{ color:'#e879f9', speed:2.5, dots:3 } } },
    { id: 'e-mysql-kafka',    source: 'mysql',    target: 'kafka', ...rt  },
    { id: 'e-kafka-flink',    source: 'kafka',    target: 'flink', ...rt  },
    { id: 'e-flink-src',     source: 'flink',  target: 'sr-src', ...rt  },
    { id: 'e-flink-ods',     source: 'flink',  target: 'sr-ods', ...rt  },

    // StarRocks internal flow
    // SRC & ODS → DIM (维度汇聚), ODS → DWD (事实流), DIM → DWD (维度关联)
    { id: 'e-src-dim',  source: 'sr-src', target: 'sr-dim', ...{ type:'animEdge', data:{ color:'#14b8a6', speed:3.2, dots:2, opacity:0.5 } } },
    { id: 'e-ods-dim',  source: 'sr-ods', target: 'sr-dim', ...{ type:'animEdge', data:{ color:'#14b8a6', speed:3.5, dots:2, opacity:0.45 } } },
    { id: 'e-ods-dwd',  source: 'sr-ods', target: 'sr-dwd', ...int },
    { id: 'e-dim-dwd',  source: 'sr-dim', target: 'sr-dwd', ...{ type:'animEdge', data:{ color:'#14b8a6', speed:3.0, dots:3, opacity:0.6 } } },
    { id: 'e-dwd-dwm',  source: 'sr-dwd', target: 'sr-dwm', ...int },
    { id: 'e-dwm-dws',  source: 'sr-dwm', target: 'sr-dws', ...int },
    { id: 'e-dws-ads',  source: 'sr-dws', target: 'sr-ads', ...int },

    // Offline lane
    { id: 'e-mysql-spark',  source: 'mysql', sourceHandle: 'bottom', target: 'spark', ...off },
    { id: 'e-kafka-spark',  source: 'kafka', target: 'spark', ...{ type:'animEdge', data:{ color:'#fb923c', speed:4.2, dots:2, opacity:0.45 } } },
    { id: 'e-spark-hive',   source: 'spark', target: 'hive', ...off },
    { id: 'e-ods-dim',      source: 'sr-ods', target: 'sr-dim', ...{ type:'animEdge', data:{ color:'#3b82f6', speed:3.5, dots:2, opacity:0.45 } } },

    // DolphinScheduler orchestration
    { id: 'e-dolph-rt-dwd', source: 'dolphin-rt', target: 'sr-dwd', ...sch },
    { id: 'e-dolph-rt-ads', source: 'dolphin-rt', target: 'sr-ads', ...sch },
    { id: 'e-dolph-bat',    source: 'dolphin-bat', target: 'hive',  ...sch },
  ]
}

// ── Detail panel content ───────────────────────────────────────────────────────
function buildDetail(nodeId: string, s: OverviewSummary): DetailPanel | null {
  const layerMap = Object.fromEntries(s.layers.map(l => [l.name, l]))
  switch (nodeId) {
    case 'tracking':
      return { title: '埋点 · App Events', color: '#e879f9', icon: '📱',
        rows: [{ label: '接入方式', value: 'SDK → Kafka' }, { label: '写入目标', value: 'StarRocks SRC 层' }],
        list: { title: 'Kafka Topics（埋点）', items: s.kafka.topics.filter(t => !t.includes('maxwell') && !t.includes('Flare')) },
      }
    case 'mysql':
      return { title: 'MySQL · Flareflow', color: '#f97316', icon: '🗄',
        rows: [{ label: '同步方式', value: s.mysql.sync }, { label: '来源系统', value: s.mysql.source }],
        list: { title: 'Kafka Topics（CDC）', items: s.kafka.topics.filter(t => t.includes('maxwell') || t.includes('Flare')) },
      }
    case 'kafka':
      return { title: 'Kafka 消息队列', color: '#eab308', icon: '📨',
        rows: [
          { label: '集群', value: s.kafka.cluster },
          { label: 'Topics 数量', value: String(s.kafka.topic_count) },
          { label: '消费方', value: 'Flink（实时）/ Spark（T+1 离线）' },
        ],
        list: { title: 'Topics', items: s.kafka.topics },
      }
    case 'flink':
      return { title: 'Flink · StreamPark', color: '#22c55e', icon: '⚡',
        rows: [{ label: '部署平台', value: s.flink.platform }, { label: '任务数量', value: `${s.flink.job_count} 个` }],
        list: { title: 'Flink 任务', items: s.flink.jobs.map(j => `${j.name} (${j.type})`) },
        expertLabel: '问 Flink 链路专家',
      }
    case 'spark':
      return { title: 'Spark SQL · YARN', color: '#a855f7', icon: '✨',
        rows: [{ label: '队列', value: s.spark.queue }, { label: '引擎', value: s.spark.engine }, { label: '调度', value: s.spark.schedule }],
        expertLabel: '问离线数仓专家',
      }
    case 'hive':
      return { title: 'Hive · 离线数仓', color: '#f59e0b', icon: '🐝',
        rows: [{ label: 'ODS 表数', value: `${s.hive.ods_tables} 张` }, { label: '引擎', value: s.hive.engine }, { label: '调度', value: s.hive.schedule }],
        expertLabel: '问离线数仓专家',
      }
    case 'dolphin-rt':
      return { title: 'DolphinScheduler · 实时', color: '#64748b', icon: '🐬',
        rows: [{ label: '工作流数量', value: `${s.dolphin.realtime.count} 个` }, { label: '调度频率', value: s.dolphin.realtime.schedule }, { label: '执行引擎', value: s.dolphin.realtime.engine }],
        expertLabel: '问调度专家',
      }
    case 'dolphin-bat':
      return { title: 'DolphinScheduler · 离线', color: '#475569', icon: '🐬',
        rows: [{ label: '工作流数量', value: `${s.dolphin.offline.count} 个（在线 ${s.dolphin.offline.online}）` }, { label: '调度频率', value: s.dolphin.offline.schedule }, { label: '执行引擎', value: s.dolphin.offline.engine }],
        expertLabel: '问调度专家',
      }
    default: {
      // StarRocks storage layer
      const name = nodeId.replace('sr-', '')
      const l = layerMap[name]
      if (!l) return null
      return { title: `StarRocks · ${l.label} 层`, color: l.color, icon: '🗃',
        rows: [{ label: '表数量', value: `${l.count} 张` }, { label: '说明', value: l.desc }],
        list: { title: '表预览', items: l.tables },
        expertLabel: `问 ${l.label} 层专家`,
      }
    }
  }
}

// ── Event handlers ─────────────────────────────────────────────────────────────
onNodeClick(({ node }) => {
  selectedId.value = node.id === selectedId.value ? null : node.id
  if (selectedId.value && summary.value) {
    detail.value = buildDetail(selectedId.value, summary.value)
  } else {
    detail.value = null
  }
  // Mark selected in node data
  nodes.value = nodes.value.map(n => ({
    ...n, data: { ...n.data, selected: n.id === selectedId.value },
  }))
})

const expertLoading = ref(false)

interface ExpertPayload {
  meta: ExpertMeta
}

function buildExpertPayload(nodeId: string, s: OverviewSummary): ExpertPayload {
  const layer = (name: string) => s.layers.find(l => l.name === name)
  const tableSnippet = (tables: string[] = [], n = 8) => {
    const shown = tables.slice(0, n).map(t => t.includes('.') ? t.split('.')[1] : t).join('、')
    return shown + (tables.length > n ? `…等共 ${tables.length} 张` : '')
  }
  const make = (
    expertId: string,
    domainTitle: string,
    color: string,
    intro: string,
    questions: string[],
  ): ExpertPayload => {
    const registered = serverExperts.value[expertId]
    const effectiveDomain = registered?.domain ?? domainTitle
    const effectiveColor = registered?.color ?? color
    const effectiveQuestions = registered?.suggested_questions?.length
      ? registered.suggested_questions
      : questions
    return ({
      meta: {
        expertId,
        domainTitle: effectiveDomain,
        color: effectiveColor,
        questions: effectiveQuestions,
        context: {
          node_id: nodeId,
          domain_title: effectiveDomain,
          color: effectiveColor,
          intro,
          questions: effectiveQuestions,
        },
      },
    })
  }

  switch (nodeId) {
    case 'sr-src': {
      const l = layer('src')
      return make('starrocks_src', 'StarRocks SRC 原始层', '#06b6d4',
        `该层共 ${l?.count ?? 2} 张表，Flink 实时写入原始埋点事件。表：${tableSnippet(l?.tables)}`,
        [
          '原始埋点有哪些核心字段（事件类型 / 用户 / 设备 / 时间）？',
          'SRC → DIM 加工逻辑：哪些字段被提炼为维度？',
          'SRC 层常见数据质量问题（重复事件 / 字段缺失 / 乱序）有哪些？',
          '如何用 SQL 检查某一事件类型最近 1 小时的写入情况？',
        ],
      )
    }
    case 'sr-ods': {
      const l = layer('ods')
      return make('starrocks_ods', 'StarRocks ODS 贴源层', '#3b82f6',
        `该层共 ${l?.count ?? 84} 张表，Flink CDC 实时写入，覆盖 Flareflow 业务库全量。部分表：${tableSnippet(l?.tables)}`,
        [
          '这些表覆盖哪些主要业务域（用户 / 订单 / 内容 / 营销）？',
          '核心业务实体之间的关联关系和 JOIN 键是什么？',
          '哪些是高频写入核心表，哪些是相对静态的配置表？',
          'ODS → DWD 加工中，哪些清洗 / 标准化逻辑最值得关注？',
        ],
      )
    }
    case 'sr-dwd': {
      const l = layer('dwd')
      return make('starrocks_dwd', 'StarRocks DWD 明细层', '#6366f1',
        `该层共 ${l?.count ?? 25} 张明细表，承接 ODS/SRC 清洗标准化。部分表：${tableSnippet(l?.tables)}`,
        [
          '各明细表对应哪些核心业务事实（交易 / 行为 / 日志）？',
          '事实表粒度是什么？如何与 DIM 层关联？',
          '加工逻辑中有哪些关键业务规则或过滤条件？',
          '哪些指标可直接基于 DWD 计算？给出示例 SQL。',
        ],
      )
    }
    case 'sr-dwm': {
      const l = layer('dwm')
      return make('starrocks_dwm', 'StarRocks DWM 汇总层', '#8b5cf6',
        `该层共 ${l?.count ?? 9} 张表，轻度聚合，为 DWS 提供中间计算结果。部分表：${tableSnippet(l?.tables)}`,
        [
          '各表聚合了哪些维度和指标？粒度（日 / 小时 / 用户级）是什么？',
          '与 DWD 层的关系——主要做了哪些聚合操作？',
          '哪些中间结果可被多个 DWS 表复用，避免重复计算？',
          '给出一个 DWM 层典型查询的 SQL 示例。',
        ],
      )
    }
    case 'sr-dws': {
      const l = layer('dws')
      return make('starrocks_dws', 'StarRocks DWS 宽表层', '#a855f7',
        `该层共 ${l?.count ?? 3} 张汇总宽表，跨域聚合，直接服务 ADS 应用层。表：${tableSnippet(l?.tables)}`,
        [
          '各宽表的主题域是什么（用户域 / 交易域 / 内容域）？',
          '每张宽表覆盖哪些核心指标和维度？',
          '数据更新策略（全量 / 增量 / upsert）是什么？',
          'ADS 层如何基于 DWS 宽表构建报表？给出典型查询 SQL。',
        ],
      )
    }
    case 'sr-ads': {
      const l = layer('ads')
      return make('starrocks_ads', 'StarRocks ADS 应用层', '#ec4899',
        `该层共 ${l?.count ?? 102} 张应用表，面向 BI 报表和对外 API。部分表：${tableSnippet(l?.tables)}`,
        [
          '这些表主要服务哪些业务场景（报表 / API / 大屏 / 运营工具）？',
          '主要业务主题域有哪些（GMV / DAU / 转化率），各域核心表是哪几张？',
          '表命名规律和分类逻辑是什么？',
          '哪些是高频查询热点表？给出一个核心指标的查询 SQL。',
        ],
      )
    }
    case 'sr-dim': {
      const l = layer('dim')
      return make('starrocks_dim', 'StarRocks DIM 维度层', '#14b8a6',
        `该层共 ${l?.count ?? 6} 张维度表，全局基准数据，源自 ODS/SRC 实时派生。表：${tableSnippet(l?.tables)}`,
        [
          '这几张维度表各自代表哪些业务实体（用户 / 商品 / 渠道）？',
          '各维度表的更新策略（全量替换 / SCD Type2）是什么？',
          'DWD/DWS 层 JOIN 时，各维度的关联键和使用姿势是什么？',
          '如何用 SQL 检查维度表数据质量（去重 / 缺失值）？',
        ],
      )
    }
    case 'flink': {
      const jobs = s.flink.jobs.map(j => `${j.name}（${j.source} → ${j.sink}）`).join('；')
      return make('flink_realtime', 'Flink 实时计算链路', '#22c55e',
        `${s.flink.job_count} 个任务运行于 StreamPark，处理 Kafka → StarRocks 实时链路。任务：${jobs}`,
        [
          '这些任务分别承担哪些数据流转职责？任务间有无依赖关系？',
          'Kafka Topic → StarRocks 表的映射关系是怎样的？哪个 Topic 数据量最大？',
          '实时链路中哪个环节最容易出现延迟或堆积？如何提前预判？',
          '某个任务出现消费 lag 时，给出排查步骤和应急处理方案。',
        ],
      )
    }
    case 'spark':
    case 'hive': {
      return make('offline_dw', '离线数仓（Spark + Hive）', '#a855f7',
        `Spark SQL on YARN，DolphinScheduler T+1 调度，数据落 Hive（${s.hive.ods_tables} 张 ODS 表）`,
        [
          '离线 Hive ODS 与实时 StarRocks ODS 的关系是什么？数据是否重叠？',
          'T+1 调度关键依赖链中，哪些是核心路径（Critical Path）？',
          'Spark 大表 JOIN 如何优化（分区裁剪 / broadcast / 数据倾斜）？',
          '离线与实时指标对数时，如何保证口径一致性？给出对数 SQL。',
        ],
      )
    }
    case 'dolphin-rt':
    case 'dolphin-bat': {
      const isRt = nodeId === 'dolphin-rt'
      const d = isRt ? s.dolphin.realtime : s.dolphin.offline
      const type = isRt ? '实时' : '离线'
      return make('dolphin_scheduler', `DolphinScheduler ${type}调度`, '#64748b',
        `${d.count} 个工作流，调度频率：${d.schedule}，执行引擎：${d.engine}`,
        [
          `${type} ${d.count} 个工作流的关键执行链路是什么？核心路径有哪些？`,
          `${isRt ? '小时级混合调度' : '每日凌晨调度高峰'}期间，资源争抢风险有哪些，如何缓解？`,
          '某个工作流失败时，如何快速定位影响范围和下游依赖链？',
          '工作流的重试策略和告警配置，有哪些最佳实践建议？',
        ],
      )
    }
    default:
      return make('dw_architecture', '数仓智能顾问', '#6366f1', '请描述你遇到的问题，我会结合数仓架构为你分析。', [
        '当前数仓架构中最大的性能瓶颈在哪里？',
        '如何评估各层数据质量，给出监控方案？',
        '数据链路中有哪些高风险的单点依赖？',
        '针对当前规模，有哪些架构优化建议？',
      ])
  }
}

async function handleExpert(_label: string) {
  const payload = selectedId.value && summary.value
    ? buildExpertPayload(selectedId.value, summary.value)
    : buildExpertPayload('default', summary.value ?? { layers: [], flink: { job_count: 0, platform: '', jobs: [] }, kafka: { topic_count: 0, topics: [], cluster: '' }, dolphin: { offline: { count: 0, online: 0, schedule: '', engine: '' }, realtime: { count: 0, schedule: '', engine: '' } }, mysql: { source: '', sync: '' }, spark: { queue: '', engine: '', schedule: '' }, hive: { ods_tables: 0, engine: '', schedule: '' }, starrocks: { fe: '', user: '' }, metadata_status: { source: 'local_snapshot', status: 'partial', version: 'missing', synced_at: null, message: '' } })
  expertLoading.value = true
  try {
    await sessionsStore.createSession('analytics', payload.meta.expertId, payload.meta.context)
  } catch (e) {
    console.warn('[expert] createSession failed, using current session', e)
  } finally {
    expertLoading.value = false
  }
  // If still no active session (cold start failure), abort gracefully
  if (!sessionsStore.activeId) {
    try { await sessionsStore.createSession() } catch { return }
  }
  chatStore.setExpertMeta(payload.meta)
  emit('switch-tab', 'chat')
}

function closeDetail() {
  selectedId.value = null
  detail.value = null
  nodes.value = nodes.value.map(n => ({ ...n, data: { ...n.data, selected: false } }))
}

// ── Init ───────────────────────────────────────────────────────────────────────
let initTimer: ReturnType<typeof setTimeout> | null = null

onMounted(async () => {
  try {
    const [summaryResult, expertResult] = await Promise.all([
      overviewApi.summary(), overviewApi.experts(),
    ])
    summary.value = summaryResult
    serverExperts.value = Object.fromEntries(expertResult.experts.map(expert => [expert.id, expert]))
    buildGraph(summary.value)
    initTimer = setTimeout(() => fitView({ padding: 0.1, duration: 600 }), 100)
  } catch (err) {
    console.error('[DWOverview] init failed:', err)
  } finally {
    loading.value = false
  }
})
</script>

<template>
  <div class="ov-wrap" :style="{ background: currentTheme.wrap }">
    <!-- Loading -->
    <div v-if="loading" class="ov-loading">
      <div class="ov-spinner"/>
      <span>正在加载架构数据…</span>
    </div>

    <!-- Vue Flow canvas -->
    <VueFlow
      v-else
      :nodes="nodes"
      :edges="edges"
      :node-types="nodeTypes"
      :edge-types="edgeTypes"
      :nodes-draggable="false"
      :nodes-connectable="false"
      :zoom-on-scroll="true"
      :pan-on-drag="true"
      :default-viewport="{ zoom: 0.85 }"
      class="ov-flow"
    >
      <!-- Grid background -->
      <template #background>
        <div class="ov-bg" :style="{
          backgroundImage: `linear-gradient(${currentTheme.grid} 1px, transparent 1px), linear-gradient(90deg, ${currentTheme.grid} 1px, transparent 1px)`,
          backgroundSize: currentTheme.gridSize
        }"/>
      </template>

      <!-- 主题切换 -->
      <div class="ov-controls">
        <div v-if="summary?.metadata_status" class="ov-btn" :title="summary.metadata_status.message">
          快照 {{ summary.metadata_status.status === 'ready' ? '已就绪' : '不完整' }}
          · {{ summary.metadata_status.synced_at?.slice(0, 10) ?? '未知时间' }}
        </div>
        <div class="theme-picker-wrap">
          <button class="ov-btn theme-btn" @click="showThemePicker = !showThemePicker">
            {{ currentTheme.icon }} {{ currentTheme.label }} ▾
          </button>
          <Transition name="fade">
            <div v-if="showThemePicker" class="theme-dropdown">
              <button
                v-for="(t, i) in themes"
                :key="t.id"
                class="theme-option"
                :class="{ active: i === currentThemeIdx }"
                @click="selectTheme(i)"
              >
                <span class="theme-preview" :style="{ background: t.wrap }"/>
                {{ t.icon }} {{ t.label }}
              </button>
            </div>
          </Transition>
        </div>
      </div>

      <!-- Legend -->
      <div class="ov-legend">
        <span class="leg-item" v-for="l in [
          { color:'#38bdf8', label:'实时链路' },
          { color:'#fb923c', label:'离线链路' },
          { color:'#818cf8', label:'StarRocks 内部流转' },
          { color:'#64748b', label:'调度驱动（虚线）' },
        ]" :key="l.label">
          <span class="leg-dot" :style="{ background: l.color }"/>
          {{ l.label }}
        </span>
      </div>
    </VueFlow>

    <!-- Detail panel -->
    <Transition name="detail-slide">
      <div v-if="detail" class="ov-detail" :style="{ '--dc': detail.color }">
        <div class="detail-head">
          <span class="detail-icon">{{ detail.icon }}</span>
          <span class="detail-title" :style="{ color: detail.color }">{{ detail.title }}</span>
          <button class="detail-close" @click="closeDetail">✕</button>
        </div>

        <div class="detail-rows">
          <div v-for="r in detail.rows" :key="r.label" class="detail-row">
            <span class="row-label">{{ r.label }}</span>
            <span class="row-val">{{ r.value }}</span>
          </div>
        </div>

        <div v-if="detail.list" class="detail-list">
          <div class="list-title">{{ detail.list.title }}</div>
          <div v-for="item in detail.list.items" :key="item" class="list-item" :title="item">
            {{ item }}
          </div>
        </div>

        <div v-if="detail.expertLabel" class="expert-cta" :style="{ '--dc': detail.color }">
          <div class="expert-hint">有疑问？直接向专家提问</div>
          <button class="expert-btn" :disabled="expertLoading" @click="handleExpert(detail.expertLabel!)">
            <span class="expert-ico">{{ expertLoading ? '⏳' : '💬' }}</span>
            <span class="expert-lbl">{{ expertLoading ? '准备中...' : detail.expertLabel }}</span>
            <svg v-if="!expertLoading" class="expert-arr" viewBox="0 0 16 16" fill="none"><path d="M3 8h10M9 4l4 4-4 4" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>
          </button>
        </div>
      </div>
    </Transition>
  </div>
</template>

<style scoped>
.ov-wrap {
  position: relative; width: 100%; height: 100%;
  transition: background 0.6s ease;
}
.ov-bg {
  position: absolute; inset: 0;
  transition: background-image 0.6s ease, background-size 0.6s ease;
}
.ov-flow { width: 100%; height: 100%; background: transparent; }

/* Loading */
.ov-loading {
  position: absolute; inset: 0; display: flex; flex-direction: column;
  align-items: center; justify-content: center; gap: 12px; color: #475569; font-size: 13px;
}
.ov-spinner {
  width: 32px; height: 32px; border: 2px solid #1e293b; border-top-color: #38bdf8;
  border-radius: 50%; animation: spin 0.8s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg); } }

/* Controls & legend */
.ov-controls {
  position: absolute; top: 16px; right: 16px; z-index: 10;
}
.ov-btn {
  background: #0f1f35cc; border: 1px solid #1e3a5a; color: #94a3b8;
  font-size: 11px; padding: 5px 10px; border-radius: 6px; cursor: pointer;
  backdrop-filter: blur(8px); transition: all 0.15s;
}
.ov-btn:hover { border-color: #38bdf8; color: #38bdf8; }

.theme-picker-wrap { position: relative; }
.theme-btn { white-space: nowrap; min-width: 100px; }
.theme-dropdown {
  position: absolute; top: calc(100% + 6px); right: 0;
  background: #0a1628ee; border: 1px solid #1e3a5a;
  border-radius: 8px; overflow: hidden;
  backdrop-filter: blur(12px);
  box-shadow: 0 8px 32px rgba(0,0,0,0.5);
  min-width: 140px; z-index: 50;
}
.theme-option {
  display: flex; align-items: center; gap: 8px;
  width: 100%; padding: 8px 12px;
  background: transparent; border: none;
  color: #94a3b8; font-size: 11px; cursor: pointer;
  transition: background 0.15s;
  text-align: left;
}
.theme-option:hover { background: #1e3a5a55; color: #e2e8f0; }
.theme-option.active { color: #38bdf8; background: #1e3a5a33; }
.theme-preview {
  width: 20px; height: 20px; border-radius: 4px;
  border: 1px solid #1e3a5a; flex-shrink: 0;
}
.fade-enter-active, .fade-leave-active { transition: opacity 0.15s, transform 0.15s; }
.fade-enter-from, .fade-leave-to { opacity: 0; transform: translateY(-4px); }

.ov-legend {
  position: absolute; bottom: 16px; left: 16px; z-index: 10;
  display: flex; gap: 14px; flex-wrap: wrap;
  background: #050d18cc; backdrop-filter: blur(8px);
  border: 1px solid #1e293b; border-radius: 8px; padding: 6px 12px;
}
.leg-item { display: flex; align-items: center; gap: 5px; font-size: 10px; color: #64748b; }
.leg-dot  { width: 8px; height: 8px; border-radius: 50%; flex-shrink: 0; }

/* Detail panel */
.ov-detail {
  position: absolute; top: 0; right: 0; bottom: 0; width: 280px;
  background: linear-gradient(160deg, #0b1830 0%, #070f1d 100%);
  border-left: 1px solid #1e2d42;
  display: flex; flex-direction: column; gap: 0;
  z-index: 20; overflow-y: auto;
  box-shadow: -8px 0 32px rgba(0,0,0,0.5);
}
.detail-head {
  display: flex; align-items: center; gap: 8px;
  padding: 16px 14px 12px;
  border-bottom: 1px solid #1e2d42;
  position: sticky; top: 0; background: #0b1830; z-index: 1;
}
.detail-icon  { font-size: 20px; }
.detail-title { flex: 1; font-size: 12px; font-weight: 700; }
.detail-close {
  background: none; border: none; color: #475569; cursor: pointer;
  font-size: 13px; padding: 2px 4px; border-radius: 4px;
}
.detail-close:hover { color: #94a3b8; background: #1e293b; }

.detail-rows  { padding: 12px 14px; display: flex; flex-direction: column; gap: 8px; }
.detail-row   { display: flex; justify-content: space-between; gap: 8px; }
.row-label    { font-size: 10px; color: #475569; flex-shrink: 0; }
.row-val      { font-size: 10px; color: #94a3b8; text-align: right; word-break: break-all; }

.detail-list  { padding: 0 14px 12px; }
.list-title   { font-size: 10px; color: #475569; margin-bottom: 6px; text-transform: uppercase; letter-spacing: 0.05em; }
.list-item    {
  font-size: 10px; color: #64748b; padding: 3px 0;
  border-bottom: 1px solid #0f1f35;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
}
.list-item:hover { color: #94a3b8; }

.expert-cta {
  margin-top: auto;
  position: sticky; bottom: 0;
  padding: 8px 14px 18px;
  background: linear-gradient(to bottom, transparent 0%, #070f1d 28%);
}
.expert-hint {
  font-size: 9px; color: #475569; text-align: center; margin-bottom: 8px;
  letter-spacing: 0.04em; text-transform: uppercase;
}
.expert-btn {
  width: 100%; display: flex; align-items: center; justify-content: center; gap: 8px;
  background: linear-gradient(135deg, color-mix(in srgb, var(--dc) 22%, transparent), color-mix(in srgb, var(--dc) 10%, transparent));
  border: 1.5px solid color-mix(in srgb, var(--dc) 65%, transparent);
  color: var(--dc);
  font-size: 13px; font-weight: 700; letter-spacing: 0.03em;
  padding: 12px 16px; border-radius: 10px; cursor: pointer;
  transition: all 0.2s ease;
  animation: expert-pulse 2.8s ease-in-out infinite;
}
.expert-btn:hover:not(:disabled) {
  background: linear-gradient(135deg, color-mix(in srgb, var(--dc) 36%, transparent), color-mix(in srgb, var(--dc) 20%, transparent));
  transform: translateY(-1px);
  box-shadow: 0 6px 24px color-mix(in srgb, var(--dc) 40%, transparent);
}
.expert-btn:disabled { opacity: 0.6; cursor: not-allowed; animation: none; }
.expert-ico { font-size: 16px; }
.expert-lbl { flex: 1; text-align: center; }
.expert-arr { width: 16px; height: 16px; opacity: 0.75; }
@keyframes expert-pulse {
  0%, 100% {
    box-shadow: 0 0 8px color-mix(in srgb, var(--dc) 20%, transparent);
    border-color: color-mix(in srgb, var(--dc) 55%, transparent);
  }
  50% {
    box-shadow: 0 0 22px color-mix(in srgb, var(--dc) 50%, transparent), 0 0 48px color-mix(in srgb, var(--dc) 18%, transparent);
    border-color: color-mix(in srgb, var(--dc) 90%, transparent);
  }
}

/* Transitions */
.detail-slide-enter-active, .detail-slide-leave-active { transition: transform 0.28s cubic-bezier(.4,0,.2,1), opacity 0.25s; }
.detail-slide-enter-from, .detail-slide-leave-to       { transform: translateX(100%); opacity: 0; }
</style>
