import Foundation

// MARK: - 请求模型

/// 用户注册请求
struct UserRegistrationRequest: Encodable {
    let deviceId: String
    let nickname: String
}

/// 统计数据上传请求
struct StatsUploadRequest: Encodable {
    let deviceId: String
    let date: String  // yyyy-MM-dd 格式
    let keyPresses: Int
    let leftClicks: Int
    let rightClicks: Int
    let mouseDistance: Double
    let scrollDistance: Double
}

// MARK: - 响应模型

/// 用户响应
struct UserResponse: Decodable {
    let id: Int
    let deviceId: String
    let nickname: String
    let createdAt: String
}

/// 统计上传响应
struct StatsUploadResponse: Decodable {
    let success: Bool
    let message: String
    let currentRanks: CurrentRanks?
}

/// 当前排名
struct CurrentRanks: Decodable {
    let keyPresses: Int?
    let clicks: Int?
    let mouseDistance: Int?
    let scrollDistance: Int?
}

/// 排行榜条目
struct LeaderboardEntry: Decodable {
    let rank: Int
    let userId: Int
    let nickname: String
    let value: Double
    let formattedValue: String
}

/// 我的排名
struct MyRank: Decodable {
    let rank: Int
    let value: Double
    let formattedValue: String
}

/// 排行榜响应
struct LeaderboardResponse: Decodable {
    let metric: String
    let period: String
    let totalCount: Int
    let rankings: [LeaderboardEntry]
    let myRank: MyRank?
}

/// 指标摘要
struct MetricSummary: Decodable {
    let top3: [LeaderboardEntry]
    let totalParticipants: Int
}

/// 排行榜摘要响应
struct LeaderboardSummaryResponse: Decodable {
    let period: String
    let summaries: [String: MetricSummary]
}
