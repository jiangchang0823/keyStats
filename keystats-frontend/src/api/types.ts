export type Metric = 'key_presses' | 'clicks' | 'mouse_distance' | 'scroll_distance' | 'total'
export type Period = 'today' | 'week' | 'month' | 'all'
export type Granularity = 'day' | 'week' | 'month'

export interface LeaderboardEntry {
  rank: number
  userId: number
  nickname: string
  value: number
  formattedValue: string
}

export interface MyRank {
  rank: number
  value: number
  formattedValue: string
}

export interface LeaderboardResponse {
  metric: Metric
  period: Period
  totalCount: number
  rankings: LeaderboardEntry[]
  myRank?: MyRank
}

export interface MetricSummary {
  top3: LeaderboardEntry[]
  totalParticipants: number
}

export interface LeaderboardSummaryResponse {
  period: Period
  summaries: Record<Metric, MetricSummary>
}

// User stats types
export interface DataPoint {
  periodStart: string
  periodEnd: string
  keyPresses: number
  clicks: number
  mouseDistance: number
  scrollDistance: number
}

export interface StatsTotals {
  keyPresses: number
  clicks: number
  mouseDistance: number
  scrollDistance: number
}

export interface UserStatsResponse {
  userId: number
  nickname: string
  startDate: string
  endDate: string
  granularity: Granularity
  dataPoints: DataPoint[]
  totals: StatsTotals
}

export const METRIC_LABELS: Record<Metric, { label: string; icon: string }> = {
  key_presses: { label: '按键次数', icon: '⌨️' },
  clicks: { label: '鼠标点击', icon: '🖱️' },
  mouse_distance: { label: '鼠标移动', icon: '↔️' },
  scroll_distance: { label: '滚动距离', icon: '↕️' },
  total: { label: '总指标', icon: '📊' },
}

export const PERIOD_LABELS: Record<Period, string> = {
  today: '今日',
  week: '本周',
  month: '本月',
  all: '总榜',
}

export const GRANULARITY_LABELS: Record<Granularity, string> = {
  day: '按天',
  week: '按周',
  month: '按月',
}
