import type { LeaderboardEntry, Metric } from '../../api/types'
import { METRIC_LABELS } from '../../api/types'

interface Props {
  entries: LeaderboardEntry[]
  metric: Metric
  isLoading?: boolean
  page: number
  pageSize: number
  totalCount: number
  onPageChange: (page: number) => void
  onDetailClick?: (userId: number, nickname: string) => void
}

export function StatsTable({
  entries,
  metric,
  isLoading,
  page,
  pageSize,
  totalCount,
  onPageChange,
  onDetailClick,
}: Props) {
  const totalPages = Math.ceil(totalCount / pageSize)
  const metricLabel = METRIC_LABELS[metric]

  if (isLoading) {
    return (
      <div className="overflow-x-auto">
        <table className="min-w-full">
          <thead className="bg-gray-50 border-b">
            <tr>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">排名</th>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">用户</th>
              <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase">{metricLabel.label}</th>
              <th className="px-4 py-3 text-center text-xs font-medium text-gray-500 uppercase">操作</th>
            </tr>
          </thead>
          <tbody>
            {Array.from({ length: pageSize }).map((_, i) => (
              <tr key={i} className="border-b">
                <td className="px-4 py-3"><div className="h-4 bg-gray-200 animate-pulse rounded w-8" /></td>
                <td className="px-4 py-3"><div className="h-4 bg-gray-200 animate-pulse rounded w-24" /></td>
                <td className="px-4 py-3"><div className="h-4 bg-gray-200 animate-pulse rounded w-16 ml-auto" /></td>
                <td className="px-4 py-3"><div className="h-4 bg-gray-200 animate-pulse rounded w-12 mx-auto" /></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    )
  }

  if (entries.length === 0) {
    return (
      <div className="text-center py-12 text-gray-500">
        暂无数据
      </div>
    )
  }

  const getRankStyle = (rank: number) => {
    if (rank === 1) return 'bg-yellow-100 text-yellow-800 font-bold'
    if (rank === 2) return 'bg-gray-100 text-gray-700 font-semibold'
    if (rank === 3) return 'bg-orange-100 text-orange-800 font-semibold'
    return 'text-gray-600'
  }

  const getRankBadge = (rank: number) => {
    if (rank === 1) return '🥇'
    if (rank === 2) return '🥈'
    if (rank === 3) return '🥉'
    return `#${rank}`
  }

  return (
    <div>
      <div className="overflow-x-auto">
        <table className="min-w-full">
          <thead className="bg-gray-50 border-b">
            <tr>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                排名
              </th>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                用户
              </th>
              <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                {metricLabel.icon} {metricLabel.label}
              </th>
              <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                原始数值
              </th>
              <th className="px-4 py-3 text-center text-xs font-medium text-gray-500 uppercase tracking-wider">
                操作
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200">
            {entries.map((entry) => (
              <tr
                key={entry.userId}
                className="hover:bg-gray-50 transition-colors"
              >
                <td className="px-4 py-3 whitespace-nowrap">
                  <span className={`inline-flex items-center justify-center w-10 h-6 rounded text-sm ${getRankStyle(entry.rank)}`}>
                    {getRankBadge(entry.rank)}
                  </span>
                </td>
                <td className="px-4 py-3 whitespace-nowrap">
                  <div className="flex items-center">
                    <div className="w-8 h-8 rounded-full bg-gradient-to-br from-blue-400 to-purple-500 flex items-center justify-center text-white text-sm font-medium">
                      {entry.nickname.charAt(0).toUpperCase()}
                    </div>
                    <span className="ml-3 font-medium text-gray-900">{entry.nickname}</span>
                  </div>
                </td>
                <td className="px-4 py-3 whitespace-nowrap text-right">
                  <span className="text-lg font-semibold text-blue-600">{entry.formattedValue}</span>
                </td>
                <td className="px-4 py-3 whitespace-nowrap text-right text-gray-500 text-sm">
                  {entry.value.toLocaleString()}
                </td>
                <td className="px-4 py-3 whitespace-nowrap text-center">
                  <button
                    onClick={() => onDetailClick?.(entry.userId, entry.nickname)}
                    className="px-3 py-1 text-sm text-blue-600 hover:text-blue-800 hover:bg-blue-50 rounded transition-colors"
                  >
                    详情
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* Pagination */}
      {totalPages > 1 && (
        <div className="flex items-center justify-between px-4 py-3 border-t bg-gray-50">
          <div className="text-sm text-gray-500">
            共 {totalCount} 人，第 {page + 1} / {totalPages} 页
          </div>
          <div className="flex gap-2">
            <button
              onClick={() => onPageChange(page - 1)}
              disabled={page === 0}
              className="px-3 py-1 rounded border bg-white text-gray-600 hover:bg-gray-100 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              上一页
            </button>
            {/* Page numbers */}
            <div className="flex gap-1">
              {Array.from({ length: Math.min(5, totalPages) }).map((_, i) => {
                let pageNum: number
                if (totalPages <= 5) {
                  pageNum = i
                } else if (page < 3) {
                  pageNum = i
                } else if (page > totalPages - 4) {
                  pageNum = totalPages - 5 + i
                } else {
                  pageNum = page - 2 + i
                }
                return (
                  <button
                    key={pageNum}
                    onClick={() => onPageChange(pageNum)}
                    className={`w-8 h-8 rounded text-sm ${
                      page === pageNum
                        ? 'bg-blue-500 text-white'
                        : 'bg-white border text-gray-600 hover:bg-gray-100'
                    }`}
                  >
                    {pageNum + 1}
                  </button>
                )
              })}
            </div>
            <button
              onClick={() => onPageChange(page + 1)}
              disabled={page >= totalPages - 1}
              className="px-3 py-1 rounded border bg-white text-gray-600 hover:bg-gray-100 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              下一页
            </button>
          </div>
        </div>
      )}
    </div>
  )
}
