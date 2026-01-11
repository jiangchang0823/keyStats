import { fetchApi } from './client'
import type { LeaderboardResponse, LeaderboardSummaryResponse, Metric, Period } from './types'

export async function getLeaderboard(
  metric: Metric,
  period: Period = 'today',
  limit: number = 50,
  offset: number = 0
): Promise<LeaderboardResponse> {
  const params = new URLSearchParams({
    period,
    limit: limit.toString(),
    offset: offset.toString(),
  })

  return fetchApi<LeaderboardResponse>(`/leaderboard/${metric}?${params}`)
}

export async function getLeaderboardSummary(period: Period = 'today'): Promise<LeaderboardSummaryResponse> {
  return fetchApi<LeaderboardSummaryResponse>(`/leaderboard?period=${period}`)
}
