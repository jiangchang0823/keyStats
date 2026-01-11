import Foundation

/// HTTP 方法
enum HTTPMethod: String {
    case GET, POST, PUT, DELETE
}

/// 可编码的包装器（用于类型擦除）
struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init<T: Encodable>(_ wrapped: T) {
        _encode = wrapped.encode
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}

/// API 端点定义
struct APIEndpoint {
    let path: String
    let method: HTTPMethod
    let body: AnyEncodable?

    init(path: String, method: HTTPMethod = .GET, body: (some Encodable)? = nil as String?) {
        self.path = path
        self.method = method
        self.body = body.map { AnyEncodable($0) }
    }
}

// MARK: - 用户相关端点

extension APIEndpoint {
    /// 注册/更新用户
    static func registerUser(deviceId: String, nickname: String) -> APIEndpoint {
        APIEndpoint(
            path: "/users/register",
            method: .POST,
            body: UserRegistrationRequest(deviceId: deviceId, nickname: nickname)
        )
    }

    /// 获取用户信息
    static func getUser(deviceId: String) -> APIEndpoint {
        APIEndpoint(path: "/users/\(deviceId)")
    }
}

// MARK: - 统计数据端点

extension APIEndpoint {
    /// 上传统计数据
    static func uploadStats(_ request: StatsUploadRequest) -> APIEndpoint {
        APIEndpoint(
            path: "/stats/upload",
            method: .POST,
            body: request
        )
    }
}

// MARK: - 排行榜端点

extension APIEndpoint {
    /// 获取排行榜
    static func getLeaderboard(
        metric: String,
        period: String = "today",
        limit: Int = 50,
        offset: Int = 0
    ) -> APIEndpoint {
        let query = "?period=\(period)&limit=\(limit)&offset=\(offset)"
        return APIEndpoint(path: "/leaderboard/\(metric)\(query)")
    }

    /// 获取排行榜摘要
    static func getLeaderboardSummary(period: String = "today") -> APIEndpoint {
        APIEndpoint(path: "/leaderboard?period=\(period)")
    }
}
