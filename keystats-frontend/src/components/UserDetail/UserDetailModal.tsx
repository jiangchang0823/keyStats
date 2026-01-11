import { useState, useEffect } from 'react'
import { useUserStats } from '../../hooks/useUserStats'
import type { Granularity } from '../../api/types'
import { DateRangePicker } from './DateRangePicker'
import { GranularitySelector } from './GranularitySelector'
import { StatsChart } from './StatsChart'

interface UserDetailModalProps {
  userId: number
  nickname: string
  isOpen: boolean
  onClose: () => void
}

type ChartMetric = 'keyPresses' | 'clicks' | 'mouseDistance' | 'scrollDistance'

const CHART_METRICS: { key: ChartMetric; label: string; icon: string }[] = [
  { key: 'keyPresses', label: '按键', icon: '⌨️' },
  { key: 'clicks', label: '点击', icon: '🖱️' },
  { key: 'mouseDistance', label: '鼠标', icon: '↔️' },
  { key: 'scrollDistance', label: '滚动', icon: '↕️' },
]

function getDefaultDates() {
  const today = new Date()
  const thirtyDaysAgo = new Date(today)
  thirtyDaysAgo.setDate(today.getDate() - 30)

  return {
    start: thirtyDaysAgo.toISOString().split('T')[0],
    end: today.toISOString().split('T')[0],
  }
}

function formatDistance(pixels: number): string {
  const meters = pixels * 0.000264583
  if (meters >= 1000) {
    return `${(meters / 1000).toFixed(2)} km`
  }
  return `${meters.toFixed(1)} m`
}

export function UserDetailModal({
  userId,
  nickname,
  isOpen,
  onClose,
}: UserDetailModalProps) {
  const defaultDates = getDefaultDates()
  const [startDate, setStartDate] = useState(defaultDates.start)
  const [endDate, setEndDate] = useState(defaultDates.end)
  const [granularity, setGranularity] = useState<Granularity>('day')
  const [selectedMetrics, setSelectedMetrics] = useState<ChartMetric[]>(['keyPresses'])

  const { data, isLoading, error } = useUserStats(
    isOpen ? userId : null,
    startDate,
    endDate,
    granularity
  )

  // Reset dates when modal opens
  useEffect(() => {
    if (isOpen) {
      const dates = getDefaultDates()
      setStartDate(dates.start)
      setEndDate(dates.end)
      setGranularity('day')
      setSelectedMetrics(['keyPresses'])
    }
  }, [isOpen])

  const toggleMetric = (metric: ChartMetric) => {
    setSelectedMetrics((prev) => {
      if (prev.includes(metric)) {
        if (prev.length === 1) return prev // Keep at least one
        return prev.filter((m) => m !== metric)
      }
      return [...prev, metric]
    })
  }

  if (!isOpen) return null

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center">
      {/* Backdrop */}
      <div
        className="absolute inset-0 bg-black/50"
        onClick={onClose}
      />

      {/* Modal */}
      <div className="relative bg-white rounded-xl shadow-2xl w-full max-w-3xl max-h-[90vh] overflow-hidden mx-4">
        {/* Header */}
        <div className="flex items-center justify-between px-6 py-4 border-b border-gray-200">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-gradient-to-br from-blue-400 to-purple-500 flex items-center justify-center text-white font-medium">
              {nickname.charAt(0).toUpperCase()}
            </div>
            <div>
              <h2 className="text-lg font-semibold text-gray-900">{nickname}</h2>
              <p className="text-sm text-gray-500">用户详情</p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="p-2 text-gray-400 hover:text-gray-600 hover:bg-gray-100 rounded-lg transition-colors"
          >
            <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
            </svg>
          </button>
        </div>

        {/* Content */}
        <div className="p-6 overflow-y-auto max-h-[calc(90vh-80px)]">
          {/* Filters */}
          <div className="space-y-3 mb-6">
            <DateRangePicker
              startDate={startDate}
              endDate={endDate}
              onStartDateChange={setStartDate}
              onEndDateChange={setEndDate}
            />
            <GranularitySelector value={granularity} onChange={setGranularity} />
          </div>

          {/* Error */}
          {error && (
            <div className="mb-6 p-4 bg-red-50 text-red-600 rounded-lg">
              加载数据失败，请稍后重试
            </div>
          )}

          {/* Loading */}
          {isLoading && (
            <div className="flex items-center justify-center py-12">
              <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-500" />
            </div>
          )}

          {/* Stats Summary Cards */}
          {data && (
            <>
              <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
                <div className="bg-blue-50 rounded-lg p-4">
                  <div className="text-sm text-blue-600 mb-1">⌨️ 按键次数</div>
                  <div className="text-2xl font-bold text-blue-700">
                    {data.totals.keyPresses.toLocaleString()}
                  </div>
                </div>
                <div className="bg-green-50 rounded-lg p-4">
                  <div className="text-sm text-green-600 mb-1">🖱️ 点击次数</div>
                  <div className="text-2xl font-bold text-green-700">
                    {data.totals.clicks.toLocaleString()}
                  </div>
                </div>
                <div className="bg-amber-50 rounded-lg p-4">
                  <div className="text-sm text-amber-600 mb-1">↔️ 鼠标移动</div>
                  <div className="text-2xl font-bold text-amber-700">
                    {formatDistance(data.totals.mouseDistance)}
                  </div>
                </div>
                <div className="bg-purple-50 rounded-lg p-4">
                  <div className="text-sm text-purple-600 mb-1">↕️ 滚动距离</div>
                  <div className="text-2xl font-bold text-purple-700">
                    {formatDistance(data.totals.scrollDistance)}
                  </div>
                </div>
              </div>

              {/* Metric Selector for Chart */}
              <div className="flex items-center gap-2 mb-4">
                <span className="text-sm text-gray-500">显示指标:</span>
                <div className="flex gap-2">
                  {CHART_METRICS.map((metric) => (
                    <button
                      key={metric.key}
                      onClick={() => toggleMetric(metric.key)}
                      className={`px-3 py-1.5 text-sm rounded-full transition-colors ${
                        selectedMetrics.includes(metric.key)
                          ? 'bg-blue-500 text-white'
                          : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
                      }`}
                    >
                      {metric.icon} {metric.label}
                    </button>
                  ))}
                </div>
              </div>

              {/* Chart */}
              <div className="bg-gray-50 rounded-lg p-4">
                <h3 className="text-sm font-medium text-gray-700 mb-3">趋势图</h3>
                <StatsChart
                  dataPoints={data.dataPoints}
                  selectedMetrics={selectedMetrics}
                  granularity={granularity}
                />
              </div>
            </>
          )}
        </div>
      </div>
    </div>
  )
}
