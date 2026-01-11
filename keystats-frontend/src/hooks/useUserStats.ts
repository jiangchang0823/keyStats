import { useQuery } from '@tanstack/react-query'
import { getUserStats } from '../api/user'
import type { Granularity } from '../api/types'

export function useUserStats(
  userId: number | null,
  startDate: string,
  endDate: string,
  granularity: Granularity = 'day'
) {
  return useQuery({
    queryKey: ['user-stats', userId, startDate, endDate, granularity],
    queryFn: () => getUserStats(userId!, startDate, endDate, granularity),
    enabled: userId !== null && !!startDate && !!endDate,
    staleTime: 30000,
  })
}
