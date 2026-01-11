import Foundation

/// 统计数据上传服务 - 单例模式
class StatsUploader {
    static let shared = StatsUploader()

    /// 上传间隔（秒）
    private let uploadInterval: TimeInterval = 5.0

    private var uploadTimer: Timer?
    private var isUploading = false
    private let dateFormatter: DateFormatter
    private var lastUploadedStats: String = ""

    private init() {
        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
    }

    // MARK: - 公开方法

    /// 开始定时上传
    func startUploading() {
        guard uploadTimer == nil else { return }

        // 检查条件
        guard SettingsManager.shared.hasValidNickname else {
            print("⚠️ 未设置昵称，跳过上传")
            return
        }

        guard SettingsManager.shared.isRegistered else {
            print("⚠️ 用户未注册，跳过上传")
            return
        }

        guard SettingsManager.shared.isUploadEnabled else {
            print("⚠️ 上传未启用")
            return
        }

        uploadTimer = Timer.scheduledTimer(
            withTimeInterval: uploadInterval,
            repeats: true
        ) { [weak self] _ in
            self?.performUpload()
        }

        // 确保 timer 在所有 RunLoop 模式下都能运行
        if let timer = uploadTimer {
            RunLoop.current.add(timer, forMode: .common)
        }

        // 立即执行一次上传
        performUpload()

        print("📤 统计数据上传服务已启动，间隔: \(uploadInterval)秒")
    }

    /// 停止上传
    func stopUploading() {
        uploadTimer?.invalidate()
        uploadTimer = nil
        print("⏹️ 统计数据上传服务已停止")
    }

    /// 立即触发一次上传
    func uploadNow() {
        performUpload()
    }

    // MARK: - 私有方法

    /// 执行上传
    private func performUpload() {
        guard !isUploading else { return }
        guard SettingsManager.shared.isUploadEnabled else { return }
        guard SettingsManager.shared.isRegistered else { return }

        let stats = StatsManager.shared.currentStats
        let deviceId = SettingsManager.shared.deviceId

        // 创建统计快照用于比较
        let statsSnapshot = "\(stats.keyPresses)-\(stats.leftClicks)-\(stats.rightClicks)-\(Int(stats.mouseDistance))-\(Int(stats.scrollDistance))"

        // 如果数据没有变化，跳过上传
        if statsSnapshot == lastUploadedStats {
            return
        }

        isUploading = true

        let request = StatsUploadRequest(
            deviceId: deviceId,
            date: dateFormatter.string(from: stats.date),
            keyPresses: stats.keyPresses,
            leftClicks: stats.leftClicks,
            rightClicks: stats.rightClicks,
            mouseDistance: stats.mouseDistance,
            scrollDistance: stats.scrollDistance
        )

        Task {
            do {
                let response = try await APIClient.shared.request(
                    endpoint: .uploadStats(request),
                    responseType: StatsUploadResponse.self
                )

                await MainActor.run {
                    if response.success {
                        self.lastUploadedStats = statsSnapshot
                        // 记录成功日志
                        UploadLogger.shared.logSuccess(
                            keyPresses: stats.keyPresses,
                            leftClicks: stats.leftClicks,
                            rightClicks: stats.rightClicks,
                            mouseDistance: stats.mouseDistance,
                            scrollDistance: stats.scrollDistance
                        )
                    } else {
                        // 记录失败日志
                        UploadLogger.shared.logFailure(
                            error: response.message,
                            keyPresses: stats.keyPresses,
                            leftClicks: stats.leftClicks,
                            rightClicks: stats.rightClicks,
                            mouseDistance: stats.mouseDistance,
                            scrollDistance: stats.scrollDistance
                        )
                    }
                    self.isUploading = false
                }
            } catch {
                await MainActor.run {
                    // 记录错误日志
                    UploadLogger.shared.logFailure(
                        error: error.localizedDescription,
                        keyPresses: stats.keyPresses,
                        leftClicks: stats.leftClicks,
                        rightClicks: stats.rightClicks,
                        mouseDistance: stats.mouseDistance,
                        scrollDistance: stats.scrollDistance
                    )
                    self.isUploading = false
                }
            }
        }
    }
}
