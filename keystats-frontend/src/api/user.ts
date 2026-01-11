import { fetchApi } from './client'
import { Granularity, UserStatsResponse } from './types'

export async function getUserStats(
  userId: number,
  startDate: string,
  endDate: string,
  granularity: Granularity = 'day'
): Promise<UserStatsResponse> {
  const params = new URLSearchParams({
    start_date: startDate,
    end_date: endDate,
    granularity,
  })
  return fetchApi<UserStatsResponse>(`/users/${userId}/stats?${params}`)
}
