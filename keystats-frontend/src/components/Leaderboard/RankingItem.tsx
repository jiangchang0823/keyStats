interface Props {
  rank: number
  nickname: string
  value: string
  isHighlighted?: boolean
}

function getRankBadge(rank: number): string | number {
  if (rank === 1) return '🥇'
  if (rank === 2) return '🥈'
  if (rank === 3) return '🥉'
  return rank
}

export function RankingItem({ rank, nickname, value, isHighlighted }: Props) {
  return (
    <div
      className={`flex items-center px-4 py-3 rounded-lg ${
        isHighlighted
          ? 'bg-blue-50 border-2 border-blue-500'
          : 'bg-gray-50 hover:bg-gray-100'
      } transition-colors`}
    >
      {/* Rank */}
      <div className="w-12 text-center">
        <span className={`text-lg ${rank <= 3 ? 'text-2xl' : 'font-semibold text-gray-600'}`}>
          {getRankBadge(rank)}
        </span>
      </div>

      {/* Nickname */}
      <div className="flex-1 ml-4">
        <span className={`font-medium ${isHighlighted ? 'text-blue-700' : 'text-gray-900'}`}>
          {nickname}
        </span>
      </div>

      {/* Value */}
      <div className="text-right">
        <span className={`font-semibold ${isHighlighted ? 'text-blue-600' : 'text-gray-700'}`}>
          {value}
        </span>
      </div>
    </div>
  )
}
