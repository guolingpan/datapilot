/**
 * DWOverview 大屏主题配置（纯静态数据，从 DWOverview.vue 抽出）。
 */
export interface OverviewTheme {
  id: string
  label: string
  icon: string
  wrap: string
  grid: string
  gridSize: string
}

export const OVERVIEW_THEMES: OverviewTheme[] = [
  {
    id: 'deep-space',
    label: '深空蓝',
    icon: '🌌',
    wrap: 'radial-gradient(ellipse at 40% 40%, #0a1628 0%, #050d18 100%)',
    grid: 'rgba(56,189,248,0.035)',
    gridSize: '44px 44px',
  },
  {
    id: 'aurora',
    label: '极光绿',
    icon: '🌿',
    wrap: 'radial-gradient(ellipse at 30% 60%, #001a0f 0%, #000d08 60%, #000508 100%)',
    grid: 'rgba(52,211,153,0.04)',
    gridSize: '40px 40px',
  },
  {
    id: 'cyber',
    label: '赛博紫',
    icon: '⚡',
    wrap: 'radial-gradient(ellipse at 60% 30%, #12052e 0%, #070010 60%, #020008 100%)',
    grid: 'rgba(168,85,247,0.045)',
    gridSize: '36px 36px',
  },
  {
    id: 'black-gold',
    label: '黑金',
    icon: '✨',
    wrap: 'radial-gradient(ellipse at 50% 50%, #1a1200 0%, #0a0800 60%, #050400 100%)',
    grid: 'rgba(251,191,36,0.04)',
    gridSize: '48px 48px',
  },
]
