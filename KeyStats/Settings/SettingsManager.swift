import Foundation
import IOKit

/// 设置管理器 - 单例模式
class SettingsManager {
    static let shared = SettingsManager()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let nickname = "keystats.user.nickname"
        static let uploadEnabled = "keystats.upload.enabled"
        static let deviceId = "keystats.device.id"
        static let isRegistered = "keystats.user.registered"
        static let apiBaseURL = "keystats.api.baseURL"
    }

    private init() {
        // 确保设备 ID 已生成
        if defaults.string(forKey: Keys.deviceId) == nil {
            defaults.set(generateDeviceId(), forKey: Keys.deviceId)
        }
    }

    // MARK: - 设备 ID

    /// 设备唯一标识
    var deviceId: String {
        defaults.string(forKey: Keys.deviceId) ?? generateDeviceId()
    }

    /// 生成设备 ID
    private func generateDeviceId() -> String {
        // 尝试获取硬件 UUID
        if let uuid = getHardwareUUID() {
            return uuid
        }
        // 回退到生成随机 UUID
        let uuid = UUID().uuidString
        defaults.set(uuid, forKey: Keys.deviceId)
        return uuid
    }

    /// 获取硬件 UUID
    private func getHardwareUUID() -> String? {
        let platformExpert = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("IOPlatformExpertDevice")
        )

        defer { IOObjectRelease(platformExpert) }

        guard platformExpert != 0 else { return nil }

        let uuidProperty = IORegistryEntryCreateCFProperty(
            platformExpert,
            kIOPlatformUUIDKey as CFString,
            kCFAllocatorDefault,
            0
        )

        return uuidProperty?.takeRetainedValue() as? String
    }

    // MARK: - 用户设置

    /// 用户昵称
    var nickname: String {
        get { defaults.string(forKey: Keys.nickname) ?? "" }
        set {
            defaults.set(newValue, forKey: Keys.nickname)
            // 昵称更新后，重新注册
            if !newValue.isEmpty {
                registerUserIfNeeded()
            }
        }
    }

    /// 是否已设置有效昵称
    var hasValidNickname: Bool {
        !nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 是否启用上传
    var isUploadEnabled: Bool {
        get { defaults.bool(forKey: Keys.uploadEnabled) }
        set {
            defaults.set(newValue, forKey: Keys.uploadEnabled)
            if newValue && hasValidNickname && isRegistered {
                StatsUploader.shared.startUploading()
            } else {
                StatsUploader.shared.stopUploading()
            }
        }
    }

    /// 是否已注册
    var isRegistered: Bool {
        get { defaults.bool(forKey: Keys.isRegistered) }
        set { defaults.set(newValue, forKey: Keys.isRegistered) }
    }

    // MARK: - API 配置

    /// API 基础 URL
    var apiBaseURL: String {
        get {
            defaults.string(forKey: Keys.apiBaseURL)
                ?? "https://api.keystats.example.com/api/v1"
        }
        set { defaults.set(newValue, forKey: Keys.apiBaseURL) }
    }

    // MARK: - 用户注册

    /// 注册用户（如果尚未注册或昵称已更改）
    func registerUserIfNeeded() {
        guard hasValidNickname else { return }

        Task {
            do {
                let response = try await APIClient.shared.request(
                    endpoint: .registerUser(deviceId: deviceId, nickname: nickname),
                    responseType: UserResponse.self
                )

                await MainActor.run {
                    self.isRegistered = true
                    print("✅ 用户注册成功: \(response.nickname)")

                    // 注册成功后，如果启用了上传则开始上传
                    if self.isUploadEnabled {
                        StatsUploader.shared.startUploading()
                    }
                }
            } catch {
                print("❌ 用户注册失败: \(error)")
            }
        }
    }

    /// 重置所有设置
    func resetAllSettings() {
        defaults.removeObject(forKey: Keys.nickname)
        defaults.removeObject(forKey: Keys.uploadEnabled)
        defaults.removeObject(forKey: Keys.isRegistered)
        // 不重置 deviceId，保持设备标识一致
        StatsUploader.shared.stopUploading()
    }
}
