import type { LeaderboardEntry, MyRank } from '../../api/types'
import { RankingItem } from './RankingItem'

interface Props {
  entries: LeaderboardEntry[]
  myRank?: MyRank
  isLoading?: boolean
}

export function LeaderboardTable({ entries, myRank, isLoading }: Props) {
  if (isLoading) {
    return (
      <div className="space-y-2">
        {Array.from({ length: 10 }).map((_, i) => (
          <div key={i} className="h-14 bg-gray-100 animate-pulse rounded-lg" />
        ))}
      </div>
    )
  }

  if (entries.length === 0) {
    return (
      <div className="text-center py-8 text-gray-500">
        暂无数据
      </div>
    )
  }

  return (
    <div className="space-y-2">
      {/* My rank (if not in top list) */}
      {myRank && myRank.rank > 10 && (
        <>
          <RankingItem
            rank={myRank.rank}
            nickname="我"
            value={myRank.formattedValue}
            isHighlighted
          />
          <div className="text-center text-gray-400 py-2">...</div>
        </>
      )}

      {/* Leaderboard list */}
      {entries.map((entry) => (
        <RankingItem
          key={entry.userId}
          rank={entry.rank}
          nickname={entry.nickname}
          value={entry.formattedValue}
          isHighlighted={myRank?.rank === entry.rank}
        />
      ))}
    </div>
  )
}
