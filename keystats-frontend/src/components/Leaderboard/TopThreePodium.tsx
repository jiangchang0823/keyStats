import type { LeaderboardEntry } from '../../api/types'

interface Props {
  entries: LeaderboardEntry[]
}

const PODIUM_CONFIG: Record<1 | 2 | 3, { color: string; height: string; medal: string }> = {
  1: { color: 'bg-yellow-400', height: 'h-32', medal: '🏆' },
  2: { color: 'bg-gray-300', height: 'h-24', medal: '🥈' },
  3: { color: 'bg-amber-600', height: 'h-20', medal: '🥉' },
}

export function TopThreePodium({ entries }: Props) {
  // Reorder: 2, 1, 3 for podium display
  const orderedEntries = [entries[1], entries[0], entries[2]].filter(Boolean)

  if (orderedEntries.length === 0) {
    return null
  }

  return (
    <div className="flex items-end justify-center gap-4 py-8">
      {orderedEntries.map((entry) => {
        if (!entry) return null
        const rank = entry.rank as 1 | 2 | 3
        const config = PODIUM_CONFIG[rank]

        return (
          <div key={entry.userId} className="flex flex-col items-center">
            {/* User info */}
            <div className="mb-2 text-center">
              <div className="w-16 h-16 rounded-full bg-gray-200 flex items-center justify-center text-2xl">
                {config.medal}
              </div>
              <p className="mt-2 font-semibold text-gray-900 truncate max-w-[100px]">
                {entry.nickname}
              </p>
              <p className="text-sm text-gray-500">{entry.formattedValue}</p>
            </div>

            {/* Podium */}
            <div
              className={`w-24 ${config.height} ${config.color} rounded-t-lg flex items-center justify-center`}
            >
              <span className="text-2xl font-bold text-white">{rank}</span>
            </div>
          </div>
        )
      })}
    </div>
  )
}
