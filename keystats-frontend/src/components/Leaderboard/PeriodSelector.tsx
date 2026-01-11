import type { Period } from '../../api/types'
import { PERIOD_LABELS } from '../../api/types'

interface Props {
  value: Period
  onChange: (period: Period) => void
}

const PERIODS: Period[] = ['today', 'week', 'month', 'all']

export function PeriodSelector({ value, onChange }: Props) {
  return (
    <div className="flex gap-2">
      {PERIODS.map((period) => (
        <button
          key={period}
          onClick={() => onChange(period)}
          className={`px-3 py-1.5 rounded-md text-sm font-medium transition-colors ${
            value === period
              ? 'bg-blue-100 text-blue-700'
              : 'text-gray-600 hover:bg-gray-100'
          }`}
        >
          {PERIOD_LABELS[period]}
        </button>
      ))}
    </div>
  )
}
