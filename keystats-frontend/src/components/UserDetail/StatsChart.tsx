import {
  LineChart,
  Line,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
  Legend,
} from 'recharts'
import type { DataPoint, Granularity } from '../../api/types'

type ChartMetric = 'keyPresses' | 'clicks' | 'mouseDistance' | 'scrollDistance'

interface StatsChartProps {
  dataPoints: DataPoint[]
  selectedMetrics: ChartMetric[]
  granularity?: Granularity
}

const METRIC_CONFIG: Record<ChartMetric, { color: string; label: string; unit: string }> = {
  keyPresses: { color: '#3B82F6', label: '按键次数', unit: '次' },
  clicks: { color: '#10B981', label: '点击次数', unit: '次' },
  mouseDistance: { color: '#F59E0B', label: '鼠标距离', unit: 'px' },
  scrollDistance: { color: '#8B5CF6', label: '滚动距离', unit: 'px' },
}

function formatDate(dateStr: string, granularity: Granularity = 'day'): string {
  const date = new Date(dateStr)
  const month = date.getMonth() + 1
  const day = date.getDate()

  if (granularity === 'month') {
    return `${date.getFullYear()}/${month}`
  } else if (granularity === 'week') {
    return `${month}/${day}`
  }
  return `${month}/${day}`
}

function formatValue(value: number): string {
  if (value >= 1000000) {
    return `${(value / 1000000).toFixed(1)}M`
  }
  if (value >= 1000) {
    return `${(value / 1000).toFixed(1)}K`
  }
  return value.toFixed(0)
}

function formatDistance(pixels: number): string {
  const meters = pixels * 0.000264583
  if (meters >= 1000) {
    return `${(meters / 1000).toFixed(2)} km`
  }
  return `${meters.toFixed(1)} m`
}

function formatTooltipValue(value: number, metric: ChartMetric): string {
  if (metric === 'mouseDistance' || metric === 'scrollDistance') {
    return formatDistance(value)
  }
  return value.toLocaleString()
}

export function StatsChart({ dataPoints, selectedMetrics, granularity = 'day' }: StatsChartProps) {
  const chartData = dataPoints.map((dp) => ({
    date: formatDate(dp.periodStart, granularity),
    fullDate: dp.periodStart,
    periodEnd: dp.periodEnd,
    keyPresses: dp.keyPresses,
    clicks: dp.clicks,
    mouseDistance: dp.mouseDistance,
    scrollDistance: dp.scrollDistance,
  }))

  if (chartData.length === 0) {
    return (
      <div className="h-64 flex items-center justify-center text-gray-400">
        暂无数据
      </div>
    )
  }

  return (
    <div className="h-64">
      <ResponsiveContainer width="100%" height="100%">
        <LineChart data={chartData} margin={{ top: 5, right: 20, left: 10, bottom: 5 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#E5E7EB" />
          <XAxis
            dataKey="date"
            tick={{ fontSize: 12, fill: '#6B7280' }}
            tickLine={false}
            angle={chartData.length > 15 ? -45 : 0}
            textAnchor={chartData.length > 15 ? 'end' : 'middle'}
            height={chartData.length > 15 ? 60 : 30}
          />
          <YAxis
            tick={{ fontSize: 12, fill: '#6B7280' }}
            tickLine={false}
            tickFormatter={formatValue}
          />
          <Tooltip
            contentStyle={{
              backgroundColor: '#FFF',
              border: '1px solid #E5E7EB',
              borderRadius: '8px',
              fontSize: '12px',
              padding: '8px 12px',
            }}
            formatter={(value: number, name: string) => {
              const metric = name as ChartMetric
              return [
                formatTooltipValue(value, metric),
                METRIC_CONFIG[metric]?.label || name,
              ]
            }}
            labelFormatter={(label: string, payload: any) => {
              if (payload && payload.length > 0) {
                const data = payload[0].payload
                if (granularity === 'day') {
                  return data.fullDate
                } else if (granularity === 'week') {
                  return `${data.fullDate} ~ ${data.periodEnd}`
                } else {
                  return `${data.fullDate} ~ ${data.periodEnd}`
                }
              }
              return label
            }}
          />
          <Legend
            formatter={(value: string) =>
              METRIC_CONFIG[value as ChartMetric]?.label || value
            }
            wrapperStyle={{ paddingTop: '10px' }}
          />
          {selectedMetrics.map((metric) => (
            <Line
              key={metric}
              type="monotone"
              dataKey={metric}
              stroke={METRIC_CONFIG[metric].color}
              strokeWidth={2}
              dot={{ r: 4, strokeWidth: 2 }}
              activeDot={{ r: 6 }}
              name={metric}
            />
          ))}
        </LineChart>
      </ResponsiveContainer>
    </div>
  )
}
