interface DateRangePickerProps {
  startDate: string
  endDate: string
  onStartDateChange: (date: string) => void
  onEndDateChange: (date: string) => void
}

type QuickRange = '7d' | '30d' | '90d' | 'custom'

const QUICK_RANGES: { key: QuickRange; label: string }[] = [
  { key: '7d', label: '最近7天' },
  { key: '30d', label: '最近30天' },
  { key: '90d', label: '最近90天' },
  { key: 'custom', label: '自定义' },
]

function getQuickRangeDates(range: QuickRange): { start: string; end: string } | null {
  if (range === 'custom') return null

  const today = new Date()
  const end = today.toISOString().split('T')[0]

  const days = range === '7d' ? 7 : range === '30d' ? 30 : 90
  const startDate = new Date(today)
  startDate.setDate(today.getDate() - days + 1)
  const start = startDate.toISOString().split('T')[0]

  return { start, end }
}

export function DateRangePicker({
  startDate,
  endDate,
  onStartDateChange,
  onEndDateChange,
}: DateRangePickerProps) {
  // Determine current quick range
  const getCurrentRange = (): QuickRange => {
    const today = new Date().toISOString().split('T')[0]
    if (endDate !== today) return 'custom'

    const start = new Date(startDate)
    const end = new Date(endDate)
    const diffDays = Math.round((end.getTime() - start.getTime()) / (1000 * 60 * 60 * 24)) + 1

    if (diffDays === 7) return '7d'
    if (diffDays === 30) return '30d'
    if (diffDays === 90) return '90d'
    return 'custom'
  }

  const currentRange = getCurrentRange()

  const handleQuickRangeChange = (range: QuickRange) => {
    const dates = getQuickRangeDates(range)
    if (dates) {
      onStartDateChange(dates.start)
      onEndDateChange(dates.end)
    }
  }

  return (
    <div className="flex flex-col gap-3">
      {/* Quick Range Buttons */}
      <div className="flex items-center gap-2">
        <span className="text-sm text-gray-500">快捷选择:</span>
        <div className="flex gap-2">
          {QUICK_RANGES.map((range) => (
            <button
              key={range.key}
              onClick={() => handleQuickRangeChange(range.key)}
              className={`px-3 py-1 text-sm rounded-md transition-colors ${
                currentRange === range.key
                  ? 'bg-blue-500 text-white'
                  : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
              }`}
            >
              {range.label}
            </button>
          ))}
        </div>
      </div>

      {/* Custom Date Inputs */}
      {currentRange === 'custom' && (
        <div className="flex items-center gap-2">
          <span className="text-sm text-gray-500">时间范围:</span>
          <input
            type="date"
            value={startDate}
            onChange={(e) => onStartDateChange(e.target.value)}
            className="px-2 py-1 text-sm border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
          />
          <span className="text-gray-400">至</span>
          <input
            type="date"
            value={endDate}
            onChange={(e) => onEndDateChange(e.target.value)}
            className="px-2 py-1 text-sm border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
          />
        </div>
      )}
    </div>
  )
}
