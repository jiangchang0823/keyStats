import type { Granularity } from '../../api/types'
import { GRANULARITY_LABELS } from '../../api/types'

interface GranularitySelectorProps {
  value: Granularity
  onChange: (granularity: Granularity) => void
}

const granularities: Granularity[] = ['day', 'week', 'month']

export function GranularitySelector({ value, onChange }: GranularitySelectorProps) {
  return (
    <div className="flex items-center gap-2">
      <span className="text-sm text-gray-500">粒度:</span>
      <div className="flex gap-1">
        {granularities.map((g) => (
          <button
            key={g}
            onClick={() => onChange(g)}
            className={`px-3 py-1 text-sm rounded-md transition-colors ${
              value === g
                ? 'bg-blue-500 text-white'
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            {GRANULARITY_LABELS[g]}
          </button>
        ))}
      </div>
    </div>
  )
}
