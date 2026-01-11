import Foundation
import Cocoa
import CoreGraphics

/// 输入事件监听器
class InputMonitor {
    static let shared = InputMonitor()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isMonitoring = false
    private let mouseSampleInterval: TimeInterval = 1.0 / 30.0
    private var lastMouseSampleTime: TimeInterval = 0

    // 权限和事件监控
    private var healthCheckTimer: Timer?
    private let healthCheckInterval: TimeInterval = 2.0  // 每2秒检查一次健康状态
    private var lastEventTime: Date = Date()
    private let eventTimeoutThreshold: TimeInterval = 60.0  // 60秒没有事件认为可能有问题
    private var noEventWarningShown = false
    private var consecutiveFailures = 0
    private let maxConsecutiveFailures = 3

    // 睡眠/唤醒通知
    private var workspaceNotificationObservers: [NSObjectProtocol] = []
    private var recreateWorkItem: DispatchWorkItem?

    /// 权限状态变化通知
    static let permissionStatusChangedNotification = Notification.Name("InputMonitorPermissionStatusChanged")

    /// 监控状态
    var monitoringStatus: String {
        if !isMonitoring {
            return "未启动"
        }
        if eventTap == nil {
            return "事件监听器丢失"
        }
        if let tap = eventTap, !CGEvent.tapIsEnabled(tap: tap) {
            return "事件监听器被禁用"
        }
        return "正常运行"
    }

    private init() {}

    // MARK: - 权限检查

    /// 检查是否有辅助功能权限（弹出提示）
    func checkAccessibilityPermission() -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        return AXIsProcessTrustedWithOptions(options)
    }

    /// 仅检查权限状态（不弹出提示）
    func hasAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }

    // MARK: - 开始/停止监听

    func startMonitoring() {
        // 如果已经在监控，先停止
        if isMonitoring {
            stopMonitoring()
        }

        // 注册睡眠/唤醒通知
        registerWorkspaceNotifications()

        // 检查权限
        guard hasAccessibilityPermission() else {
            print("⚠️ [InputMonitor] 需要辅助功能权限")
            // 即使没有权限也启动健康检查，等待用户授权
            startHealthCheck()
            return
        }

        // 尝试创建事件监听器
        if createAndEnableEventTap() {
            isMonitoring = true
            lastEventTime = Date()
            noEventWarningShown = false
            consecutiveFailures = 0
            print("✅ [InputMonitor] 输入监听已启动")
            startHealthCheck()
        } else {
            print("❌ [InputMonitor] 无法创建事件监听器")
            // 创建失败也启动健康检查
            startHealthCheck()
        }
    }

    private func createAndEnableEventTap() -> Bool {
        // 清理旧的事件监听器
        cleanupEventTap()

        // 创建事件掩码
        let eventMask: CGEventMask = (
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.mouseMoved.rawValue) |
            (1 << CGEventType.leftMouseDragged.rawValue) |
            (1 << CGEventType.rightMouseDragged.rawValue) |
            (1 << CGEventType.scrollWheel.rawValue)
        )

        // 创建事件回调
        let callback: CGEventTapCallBack = { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
            // 处理事件监听器被禁用的情况
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                DispatchQueue.main.async {
                    InputMonitor.shared.handleTapDisabled(reason: type)
                }
                return Unmanaged.passUnretained(event)
            }

            // 更新最后事件时间
            InputMonitor.shared.lastEventTime = Date()
            InputMonitor.shared.handleEvent(type: type, event: event)
            return Unmanaged.passUnretained(event)
        }

        // 创建事件监听器
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: callback,
            userInfo: nil
        ) else {
            print("❌ [InputMonitor] CGEvent.tapCreate 失败")
            return false
        }

        eventTap = tap

        // 创建 RunLoop 源
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)

        // 添加到主 RunLoop
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)

        // 启用事件监听器
        CGEvent.tapEnable(tap: tap, enable: true)

        return true
    }

    private func cleanupEventTap() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }

        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }

        eventTap = nil
        runLoopSource = nil
    }

    func stopMonitoring() {
        recreateWorkItem?.cancel()
        recreateWorkItem = nil
        cleanupEventTap()
        stopHealthCheck()
        unregisterWorkspaceNotifications()
        isMonitoring = false
        print("🛑 [InputMonitor] 输入监听已停止")
    }

    // MARK: - 睡眠/唤醒通知

    private func registerWorkspaceNotifications() {
        unregisterWorkspaceNotifications()

        let center = NSWorkspace.shared.notificationCenter

        // 系统即将睡眠
        let sleepObserver = center.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            print("💤 [InputMonitor] 系统即将睡眠，清理 tap...")
            self?.recreateWorkItem?.cancel()
            self?.cleanupEventTap()
        }

        // 系统唤醒
        let wakeObserver = center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            print("☀️ [InputMonitor] 系统唤醒，延迟重建 tap...")
            // 延迟 1 秒重建，等待系统稳定
            self?.scheduleRecreate(delay: 1.0)
        }

        // 屏幕休眠
        let screenSleepObserver = center.addObserver(
            forName: NSWorkspace.screensDidSleepNotification,
            object: nil,
            queue: .main
        ) { _ in
            print("🖥️ [InputMonitor] 屏幕休眠")
        }

        // 屏幕唤醒
        let screenWakeObserver = center.addObserver(
            forName: NSWorkspace.screensDidWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            print("🖥️ [InputMonitor] 屏幕唤醒，检查 tap 状态...")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self?.ensureTapIsActive()
            }
        }

        workspaceNotificationObservers = [sleepObserver, wakeObserver, screenSleepObserver, screenWakeObserver]
        print("📡 [InputMonitor] 已注册睡眠/唤醒通知")
    }

    private func unregisterWorkspaceNotifications() {
        guard !workspaceNotificationObservers.isEmpty else { return }
        let center = NSWorkspace.shared.notificationCenter
        for observer in workspaceNotificationObservers {
            center.removeObserver(observer)
        }
        workspaceNotificationObservers.removeAll()
        print("📡 [InputMonitor] 已注销睡眠/唤醒通知")
    }

    // MARK: - 健康检查

    private func startHealthCheck() {
        stopHealthCheck()

        healthCheckTimer = Timer.scheduledTimer(withTimeInterval: healthCheckInterval, repeats: true) { [weak self] _ in
            self?.performHealthCheck()
        }

        // 确保 timer 在所有 RunLoop 模式下运行
        if let timer = healthCheckTimer {
            RunLoop.main.add(timer, forMode: .common)
        }

        print("🔍 [InputMonitor] 健康检查已启动")
    }

    private func stopHealthCheck() {
        healthCheckTimer?.invalidate()
        healthCheckTimer = nil
    }

    private func performHealthCheck() {
        let hasPermission = hasAccessibilityPermission()
        let tapExists = eventTap != nil
        let tapEnabled = eventTap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false

        print("🔍 [InputMonitor] 健康检查: permission=\(hasPermission), tap=\(tapExists), enabled=\(tapEnabled), monitoring=\(isMonitoring)")

        // 1. 权限丢失
        if !hasPermission {
            if isMonitoring {
                print("⚠️ [InputMonitor] 检测到权限丢失")
                handlePermissionLost()
            }
            return
        }

        // 2. 有权限但没有在监控 -> 尝试启动
        if !isMonitoring {
            print("🔄 [InputMonitor] 有权限但未监控，尝试启动...")
            if createAndEnableEventTap() {
                isMonitoring = true
                lastEventTime = Date()
                consecutiveFailures = 0
                print("✅ [InputMonitor] 监听已恢复")

                NotificationCenter.default.post(
                    name: Self.permissionStatusChangedNotification,
                    object: nil,
                    userInfo: ["hasPermission": true]
                )
            } else {
                consecutiveFailures += 1
                print("❌ [InputMonitor] 启动失败 (连续失败: \(consecutiveFailures))")
            }
            return
        }

        // 3. 有权限但 tap 不正常 -> 使用 ensureTapIsActive 修复
        if !tapExists || !tapEnabled {
            print("⚠️ [InputMonitor] tap 异常，尝试修复...")
            ensureTapIsActive()
            return
        }

        // 4. 长时间无事件（仅作为警告，主动验证 tap）
        let timeSinceLastEvent = Date().timeIntervalSince(lastEventTime)
        if timeSinceLastEvent > eventTimeoutThreshold {
            if !noEventWarningShown {
                print("⚠️ [InputMonitor] \(Int(timeSinceLastEvent))秒未收到事件，验证 tap 状态...")
                noEventWarningShown = true
                ensureTapIsActive()
            }
        } else if timeSinceLastEvent <= 10 {
            noEventWarningShown = false
        }
    }

    private func handleTapDisabled(reason: CGEventType) {
        let reasonStr = reason == .tapDisabledByTimeout ? "超时" : "用户输入"
        print("⚠️ [InputMonitor] 事件监听器被禁用（原因：\(reasonStr)）")

        // 延迟重新启用，避免立即再次被禁用
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self, let tap = self.eventTap else { return }

            CGEvent.tapEnable(tap: tap, enable: true)

            if CGEvent.tapIsEnabled(tap: tap) {
                print("✅ [InputMonitor] 事件监听器已重新启用")
            } else {
                print("❌ [InputMonitor] 重新启用失败，尝试重建...")
                self.scheduleRecreate(delay: 0.5)
            }
        }
    }

    /// 带延迟的重建 tap
    private func scheduleRecreate(delay: TimeInterval = 0.5) {
        recreateWorkItem?.cancel()
        recreateWorkItem = DispatchWorkItem { [weak self] in
            self?.recreateEventTap()
        }
        if let workItem = recreateWorkItem {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
        }
    }

    /// 确保 tap 处于活动状态
    private func ensureTapIsActive() {
        guard hasAccessibilityPermission() else {
            print("⚠️ [InputMonitor] ensureTapIsActive: 无权限")
            return
        }

        // 检查 tap 是否存在且启用
        if let tap = eventTap {
            if !CGEvent.tapIsEnabled(tap: tap) {
                print("🔧 [InputMonitor] tap 存在但被禁用，重新启用...")
                CGEvent.tapEnable(tap: tap, enable: true)

                if !CGEvent.tapIsEnabled(tap: tap) {
                    print("🔄 [InputMonitor] 启用失败，重建 tap...")
                    recreateEventTap()
                } else {
                    print("✅ [InputMonitor] tap 已重新启用")
                }
            }
        } else if isMonitoring {
            print("🔄 [InputMonitor] tap 丢失，重建...")
            recreateEventTap()
        }
    }

    private func recreateEventTap() {
        guard hasAccessibilityPermission() else {
            handlePermissionLost()
            return
        }

        isMonitoring = false

        if createAndEnableEventTap() {
            isMonitoring = true
            lastEventTime = Date()
            noEventWarningShown = false
            print("✅ [InputMonitor] 事件监听器已重新创建")
        } else {
            consecutiveFailures += 1
            print("❌ [InputMonitor] 重新创建失败 (连续失败: \(consecutiveFailures))")

            if consecutiveFailures >= maxConsecutiveFailures {
                print("⚠️ [InputMonitor] 连续失败次数过多，可能权限已失效")
                handlePermissionLost()
            }
        }
    }

    private func handlePermissionLost() {
        let wasMonitoring = isMonitoring

        isMonitoring = false
        cleanupEventTap()
        consecutiveFailures = 0

        if wasMonitoring {
            print("🔴 [InputMonitor] 权限丢失，发送通知")
            NotificationCenter.default.post(
                name: Self.permissionStatusChangedNotification,
                object: nil,
                userInfo: ["hasPermission": false]
            )
        }
    }

    // MARK: - 事件处理

    private func handleEvent(type: CGEventType, event: CGEvent) {
        let statsManager = StatsManager.shared

        switch type {
        case .keyDown:
            let keyName = keyName(for: event)
            statsManager.incrementKeyPresses(keyName: keyName)

        case .leftMouseDown:
            statsManager.incrementLeftClicks()

        case .rightMouseDown:
            statsManager.incrementRightClicks()

        case .mouseMoved, .leftMouseDragged, .rightMouseDragged:
            handleMouseMove(event: event)

        case .scrollWheel:
            handleScroll(event: event)

        default:
            break
        }
    }

    private func keyName(for event: CGEvent) -> String {
        let keyCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
        let baseName = baseKeyName(for: keyCode, event: event)
        let modifiers = modifierNames(for: event.flags, keyCode: keyCode)
        if modifiers.isEmpty {
            return baseName
        }
        return modifiers.joined(separator: "+") + "+" + baseName
    }

    private func modifierNames(for flags: CGEventFlags, keyCode: Int) -> [String] {
        var names: [String] = []
        if flags.contains(.maskCommand) { names.append("Cmd") }
        if flags.contains(.maskShift) { names.append("Shift") }
        if flags.contains(.maskAlternate) { names.append("Option") }
        if flags.contains(.maskControl) { names.append("Ctrl") }
        let isNavigationKey = (123...126).contains(keyCode) || [115, 116, 119, 121, 117].contains(keyCode)
        if flags.contains(.maskSecondaryFn) && !isNavigationKey {
            names.append("Fn")
        }
        return names
    }

    private func baseKeyName(for keyCode: Int, event: CGEvent) -> String {
        if let mapped = Self.keyCodeMap[keyCode] {
            return mapped
        }
        if let nsEvent = NSEvent(cgEvent: event),
           let chars = nsEvent.charactersIgnoringModifiers,
           !chars.isEmpty {
            if chars == " " { return "Space" }
            if chars == "\t" { return "Tab" }
            if chars == "\r" { return "Return" }
            let cleaned = chars.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty {
                if cleaned.count == 1 {
                    return cleaned.uppercased()
                }
                return cleaned
            }
        }
        return "Key\(keyCode)"
    }

    private static let keyCodeMap: [Int: String] = [
        36: "Return",
        48: "Tab",
        49: "Space",
        51: "Delete",
        53: "Esc",
        71: "Clear",
        76: "Enter",
        96: "F5",
        97: "F6",
        98: "F7",
        99: "F3",
        100: "F8",
        101: "F9",
        103: "F11",
        105: "F13",
        106: "F16",
        107: "F14",
        109: "F10",
        111: "F12",
        113: "F15",
        114: "Help",
        115: "Home",
        116: "PageUp",
        117: "ForwardDelete",
        118: "F4",
        119: "End",
        120: "F2",
        121: "PageDown",
        122: "F1",
        123: "Left",
        124: "Right",
        125: "Down",
        126: "Up"
    ]

    private func handleMouseMove(event: CGEvent) {
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastMouseSampleTime >= mouseSampleInterval else { return }
        let currentPosition = event.location
        let statsManager = StatsManager.shared

        if let lastPosition = statsManager.lastMousePosition {
            let dx = currentPosition.x - lastPosition.x
            let dy = currentPosition.y - lastPosition.y
            let distance = sqrt(dx * dx + dy * dy)

            if distance < 500 {
                statsManager.addMouseDistance(distance)
            }
        }

        statsManager.lastMousePosition = currentPosition
        lastMouseSampleTime = now
    }

    private func handleScroll(event: CGEvent) {
        let deltaY = event.getDoubleValueField(.scrollWheelEventDeltaAxis1)
        let deltaX = event.getDoubleValueField(.scrollWheelEventDeltaAxis2)
        let totalDelta = sqrt(deltaX * deltaX + deltaY * deltaY)
        StatsManager.shared.addScrollDistance(totalDelta * 10)
    }
}
