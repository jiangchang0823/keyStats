import { useQuery } from '@tanstack/react-query'
import { getLeaderboard, getLeaderboardSummary } from '../api/leaderboard'
import type { Metric, Period } from '../api/types'

export function useLeaderboard(metric: Metric, period: Period, limit = 50, offset = 0) {
  return useQuery({
    queryKey: ['leaderboard', metric, period, limit, offset],
    queryFn: () => getLeaderboard(metric, period, limit, offset),
    refetchInterval: 30000, // 30 seconds
    staleTime: 10000,
  })
}

export function useLeaderboardSummary(period: Period) {
  return useQuery({
    queryKey: ['leaderboard-summary', period],
    queryFn: () => getLeaderboardSummary(period),
    refetchInterval: 30000,
    staleTime: 10000,
  })
}
