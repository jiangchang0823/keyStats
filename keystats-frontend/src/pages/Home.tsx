import { useState } from 'react'
import { useLeaderboard } from '../hooks/useLeaderboard'
import { MetricSelector } from '../components/Leaderboard/MetricSelector'
import { PeriodSelector } from '../components/Leaderboard/PeriodSelector'
import { TopThreePodium } from '../components/Leaderboard/TopThreePodium'
import { StatsTable } from '../components/Leaderboard/StatsTable'
import { UserDetailModal } from '../components/UserDetail'
import type { Metric, Period } from '../api/types'
import { METRIC_LABELS } from '../api/types'

const PAGE_SIZE = 10

interface SelectedUser {
  userId: number
  nickname: string
}

export function Home() {
  const [metric, setMetric] = useState<Metric>('key_presses')
  const [period, setPeriod] = useState<Period>('today')
  const [page, setPage] = useState(0)
  const [selectedUser, setSelectedUser] = useState<SelectedUser | null>(null)

  // Get top 3 for podium
  const { data: topData } = useLeaderboard(metric, period, 3, 0)

  // Get paginated data for table
  const { data: tableData, isLoading, error } = useLeaderboard(
    metric,
    period,
    PAGE_SIZE,
    page * PAGE_SIZE
  )

  // Reset page when metric or period changes
  const handleMetricChange = (newMetric: Metric) => {
    setMetric(newMetric)
    setPage(0)
  }

  const handlePeriodChange = (newPeriod: Period) => {
    setPeriod(newPeriod)
    setPage(0)
  }

  const handleDetailClick = (userId: number, nickname: string) => {
    setSelectedUser({ userId, nickname })
  }

  const handleCloseModal = () => {
    setSelectedUser(null)
  }

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Header */}
      <header className="bg-white shadow-sm">
        <div className="max-w-5xl mx-auto px-4 py-6">
          <h1 className="text-3xl font-bold text-gray-900">KeyStats 排行榜</h1>
          <p className="mt-2 text-gray-600">看看谁是今天的键盘侠!</p>
        </div>
      </header>

      {/* Main Content */}
      <main className="max-w-5xl mx-auto px-4 py-8">
        {/* Selectors */}
        <div className="space-y-4 mb-8">
          <MetricSelector value={metric} onChange={handleMetricChange} />
          <PeriodSelector value={period} onChange={handlePeriodChange} />
        </div>

        {/* Error State */}
        {error && (
          <div className="bg-red-50 border border-red-200 rounded-lg p-4 mb-8">
            <p className="text-red-600">加载失败，请稍后重试</p>
          </div>
        )}

        {/* Top 3 Podium Card */}
        <div className="bg-white rounded-2xl shadow-lg overflow-hidden mb-8">
          <div className="px-6 py-4 border-b bg-gradient-to-r from-yellow-50 to-orange-50">
            <h2 className="text-xl font-semibold text-gray-900">
              {METRIC_LABELS[metric].icon} {METRIC_LABELS[metric].label} - 前三名
            </h2>
            <p className="text-sm text-gray-500">
              共 {topData?.totalCount || 0} 人参与
            </p>
          </div>

          {/* Top Three Podium */}
          {topData && topData.rankings.length > 0 ? (
            <TopThreePodium entries={topData.rankings} />
          ) : (
            <div className="py-12 text-center text-gray-500">
              暂无数据
            </div>
          )}
        </div>

        {/* Detailed Stats Table */}
        <div className="bg-white rounded-2xl shadow-lg overflow-hidden">
          <div className="px-6 py-4 border-b">
            <h2 className="text-xl font-semibold text-gray-900">
              详细排行榜
            </h2>
            <p className="text-sm text-gray-500">
              所有用户的 {METRIC_LABELS[metric].label} 统计
            </p>
          </div>

          <StatsTable
            entries={tableData?.rankings || []}
            metric={metric}
            isLoading={isLoading}
            page={page}
            pageSize={PAGE_SIZE}
            totalCount={tableData?.totalCount || 0}
            onPageChange={setPage}
            onDetailClick={handleDetailClick}
          />
        </div>

        {/* Auto-refresh indicator */}
        <div className="text-center text-gray-400 text-sm mt-4">
          数据每 30 秒自动刷新
        </div>
      </main>

      {/* Footer */}
      <footer className="bg-white border-t mt-16">
        <div className="max-w-5xl mx-auto px-4 py-6 text-center text-gray-500">
          <p>KeyStats - macOS 键鼠统计菜单栏应用</p>
          <p className="mt-2">
            <a
              href="https://github.com/debugtheworldbot/keyStats"
              className="text-blue-500 hover:underline"
              target="_blank"
              rel="noopener noreferrer"
            >
              GitHub
            </a>
          </p>
        </div>
      </footer>

      {/* User Detail Modal */}
      {selectedUser && (
        <UserDetailModal
          userId={selectedUser.userId}
          nickname={selectedUser.nickname}
          isOpen={true}
          onClose={handleCloseModal}
        />
      )}
    </div>
  )
}
