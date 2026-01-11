import type { Metric } from '../../api/types'
import { METRIC_LABELS } from '../../api/types'

interface Props {
  value: Metric
  onChange: (metric: Metric) => void
}

const METRICS: Metric[] = ['key_presses', 'clicks', 'mouse_distance', 'scroll_distance', 'total']

export function MetricSelector({ value, onChange }: Props) {
  return (
    <div className="flex gap-2 flex-wrap">
      {METRICS.map((metric) => (
        <button
          key={metric}
          onClick={() => onChange(metric)}
          className={`px-4 py-2 rounded-full flex items-center gap-2 transition-colors ${
            value === metric
              ? 'bg-blue-500 text-white'
              : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
          }`}
        >
          <span>{METRIC_LABELS[metric].icon}</span>
          <span>{METRIC_LABELS[metric].label}</span>
        </button>
      ))}
    </div>
  )
}
