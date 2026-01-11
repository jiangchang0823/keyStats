import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {

    private var menuBarController: MenuBarController?
    private var permissionCheckTimer: Timer?
    private var permissionCheckCount = 0
    private let maxPermissionChecks = 150 // 5分钟后停止（2秒间隔 × 150次）
    private let launchAtLoginPromptedKey = "launchAtLoginPrompted"

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // 初始化菜单栏控制器
        menuBarController = MenuBarController()
        applyAppIcon()

        // 监听权限状态变化
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePermissionStatusChanged(_:)),
            name: InputMonitor.permissionStatusChangedNotification,
            object: nil
        )

        // 检查并请求辅助功能权限
        checkAndRequestPermission()

        // 初始化排行榜功能：注册用户并启动上传服务
        SettingsManager.shared.registerUserIfNeeded()
        if SettingsManager.shared.isUploadEnabled && SettingsManager.shared.hasValidNickname {
            StatsUploader.shared.startUploading()
        }
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // 移除通知监听
        NotificationCenter.default.removeObserver(self)
        // 停止上传服务
        StatsUploader.shared.stopUploading()
        // 停止输入监听
        InputMonitor.shared.stopMonitoring()
        permissionCheckTimer?.invalidate()
        StatsManager.shared.flushPendingSave()
    }

    @objc private func handlePermissionStatusChanged(_ notification: Notification) {
        guard let hasPermission = notification.userInfo?["hasPermission"] as? Bool else { return }

        DispatchQueue.main.async { [weak self] in
            if hasPermission {
                print("✅ 权限已恢复")
                self?.promptLaunchAtLoginIfNeeded()
            } else {
                print("⚠️ 权限已丢失，显示权限提示...")
                self?.showPermissionLostAlert()
            }
        }
    }

    private func showPermissionLostAlert() {
        let alert = NSAlert()
        alert.messageText = "辅助功能权限已丢失"
        alert.informativeText = "KeyStats 需要辅助功能权限才能监听键盘和鼠标事件。\n\n请在系统设置中重新授权。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "稍后")

        if alert.runModal() == .alertFirstButtonReturn {
            openAccessibilitySettings()
        }
    }
    
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    // MARK: - 权限检查
    
    private func checkAndRequestPermission() {
        if InputMonitor.shared.hasAccessibilityPermission() {
            // 已有权限，直接开始监听
            InputMonitor.shared.startMonitoring()
            promptLaunchAtLoginIfNeeded()
        } else {
            // 请求权限并显示提示
            showPermissionAlert()
            
            // 定期检查权限状态（最多5分钟）
            permissionCheckCount = 0
            permissionCheckTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
                guard let self = self else {
                    timer.invalidate()
                    return
                }

                self.permissionCheckCount += 1

                // 检查是否获得权限
                if InputMonitor.shared.hasAccessibilityPermission() {
                    timer.invalidate()
                    self.permissionCheckTimer = nil
                    InputMonitor.shared.startMonitoring()
                    self.promptLaunchAtLoginIfNeeded()
                    print("权限已授予，开始监听")
                    return
                }

                // 检查是否超时（5分钟）
                if self.permissionCheckCount >= self.maxPermissionChecks {
                    timer.invalidate()
                    self.permissionCheckTimer = nil
                    print("权限检查超时（5分钟），请手动在系统设置中授予辅助功能权限后重启应用")
                }
            }
        }
    }
    
    private func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("permission.title", comment: "")
        // 使用 Assets 中的 AppIcon
        if let appIcon = NSImage(named: "AppIcon") {
            alert.icon = makeRoundedAlertIcon(from: appIcon)
        }
        alert.informativeText = NSLocalizedString("permission.message", comment: "")
        alert.alertStyle = .informational
        alert.addButton(withTitle: NSLocalizedString("permission.openSettings", comment: ""))
        alert.addButton(withTitle: NSLocalizedString("permission.later", comment: ""))

        if alert.runModal() == .alertFirstButtonReturn {
            openAccessibilitySettings()
            _ = InputMonitor.shared.checkAccessibilityPermission()
        }
    }

    private func promptLaunchAtLoginIfNeeded() {
        guard InputMonitor.shared.hasAccessibilityPermission() else { return }
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: launchAtLoginPromptedKey) else { return }
        defaults.set(true, forKey: launchAtLoginPromptedKey)

        if LaunchAtLoginManager.shared.isEnabled {
            return
        }

        let alert = NSAlert()
        alert.messageText = NSLocalizedString("launchAtLogin.prompt.title", comment: "")
        alert.informativeText = NSLocalizedString("launchAtLogin.prompt.message", comment: "")
        alert.alertStyle = .informational
        alert.addButton(withTitle: NSLocalizedString("launchAtLogin.prompt.enable", comment: ""))
        alert.addButton(withTitle: NSLocalizedString("launchAtLogin.prompt.later", comment: ""))

        if alert.runModal() == .alertFirstButtonReturn {
            do {
                try LaunchAtLoginManager.shared.setEnabled(true)
            } catch {
                showLaunchAtLoginError()
            }
        }
    }

    private func showLaunchAtLoginError() {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("launchAtLogin.error.title", comment: "")
        alert.informativeText = NSLocalizedString("launchAtLogin.error.message", comment: "")
        alert.alertStyle = .warning
        alert.addButton(withTitle: NSLocalizedString("button.ok", comment: ""))
        alert.runModal()
    }
    
    private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    private func makeRoundedAlertIcon(from image: NSImage) -> NSImage {
        let targetSize: CGFloat = 64
        let rect = NSRect(x: 0, y: 0, width: targetSize, height: targetSize)
        let icon = NSImage(size: rect.size)
        icon.lockFocus()
        let radius = targetSize * 0.22
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        path.addClip()
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
        icon.unlockFocus()
        return icon
    }

    private func applyAppIcon() {
        guard let appIcon = NSImage(named: "AppIcon") else {
            return
        }
        NSApp.applicationIconImage = appIcon
    }
}
