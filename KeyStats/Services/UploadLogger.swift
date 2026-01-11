import Foundation

/// 上传日志条目
struct UploadLogEntry: Codable {
    let timestamp: Date
    let success: Bool
    let message: String
    let keyPresses: Int
    let leftClicks: Int
    let rightClicks: Int
    let mouseDistance: Double
    let scrollDistance: Double

    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: timestamp)
    }

    var formattedMouseDistance: String {
        if mouseDistance >= 1000000 {
            return String(format: "%.1fkm", mouseDistance / 1000000)
        } else if mouseDistance >= 1000 {
            return String(format: "%.1fm", mouseDistance / 1000)
        }
        return String(format: "%.0fpx", mouseDistance)
    }

    var formattedScrollDistance: String {
        if scrollDistance >= 1000 {
            return String(format: "%.1fK", scrollDistance / 1000)
        }
        return String(format: "%.0f", scrollDistance)
    }
}

/// 上传日志管理器 - 单例模式
class UploadLogger {
    static let shared = UploadLogger()

    private let maxLogEntries = 100
    private var logs: [UploadLogEntry] = []
    private let logsKey = "keystats.upload.logs"

    /// 日志更新通知
    static let logsUpdatedNotification = Notification.Name("UploadLogsUpdated")

    private init() {
        loadLogs()
    }

    // MARK: - 公开方法

    /// 获取所有日志
    var allLogs: [UploadLogEntry] {
        return logs
    }

    /// 添加成功日志
    func logSuccess(keyPresses: Int, leftClicks: Int, rightClicks: Int, mouseDistance: Double, scrollDistance: Double) {
        let entry = UploadLogEntry(
            timestamp: Date(),
            success: true,
            message: "上传成功",
            keyPresses: keyPresses,
            leftClicks: leftClicks,
            rightClicks: rightClicks,
            mouseDistance: mouseDistance,
            scrollDistance: scrollDistance
        )
        addLog(entry)
    }

    /// 添加失败日志
    func logFailure(error: String, keyPresses: Int, leftClicks: Int, rightClicks: Int, mouseDistance: Double, scrollDistance: Double) {
        let entry = UploadLogEntry(
            timestamp: Date(),
            success: false,
            message: error,
            keyPresses: keyPresses,
            leftClicks: leftClicks,
            rightClicks: rightClicks,
            mouseDistance: mouseDistance,
            scrollDistance: scrollDistance
        )
        addLog(entry)
    }

    /// 清空日志
    func clearLogs() {
        logs.removeAll()
        saveLogs()
        NotificationCenter.default.post(name: Self.logsUpdatedNotification, object: nil)
    }

    // MARK: - 私有方法

    private func addLog(_ entry: UploadLogEntry) {
        logs.insert(entry, at: 0)

        // 保持最大日志数量
        if logs.count > maxLogEntries {
            logs = Array(logs.prefix(maxLogEntries))
        }

        saveLogs()
        NotificationCenter.default.post(name: Self.logsUpdatedNotification, object: nil)
    }

    private func saveLogs() {
        if let data = try? JSONEncoder().encode(logs) {
            UserDefaults.standard.set(data, forKey: logsKey)
        }
    }

    private func loadLogs() {
        if let data = UserDefaults.standard.data(forKey: logsKey),
           let decoded = try? JSONDecoder().decode([UploadLogEntry].self, from: data) {
            logs = decoded
        }
    }
}
