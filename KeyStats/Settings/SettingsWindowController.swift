import Cocoa

/// 设置窗口控制器
class SettingsWindowController: NSWindowController {

    static let shared = SettingsWindowController()

    private var settingsViewController: SettingsViewController?

    private init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 280),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = NSLocalizedString("settings.title", comment: "排行榜设置")
        window.isReleasedWhenClosed = false

        super.init(window: window)

        let viewController = SettingsViewController()
        self.settingsViewController = viewController
        window.contentViewController = viewController
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showWindow() {
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsViewController?.refreshUI()
    }
}

/// 设置视图控制器
class SettingsViewController: NSViewController {

    private var nicknameLabel: NSTextField!
    private var nicknameField: NSTextField!
    private var uploadLabel: NSTextField!
    private var uploadSwitch: NSSwitch!
    private var statusLabel: NSTextField!
    private var saveButton: NSButton!
    private var viewLogsButton: NSButton!
    private var deviceIdLabel: NSTextField!

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 280))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadSettings()
    }

    private func setupUI() {
        // 标题
        let titleLabel = NSTextField(labelWithString: NSLocalizedString("settings.leaderboard.title", comment: "排行榜设置"))
        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)

        // 昵称标签
        nicknameLabel = NSTextField(labelWithString: NSLocalizedString("settings.nickname", comment: "昵称"))
        nicknameLabel.font = .systemFont(ofSize: 13, weight: .medium)
        nicknameLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(nicknameLabel)

        // 昵称输入框
        nicknameField = NSTextField()
        nicknameField.placeholderString = NSLocalizedString("settings.nickname.placeholder", comment: "输入您的昵称")
        nicknameField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(nicknameField)

        // 上传开关标签
        uploadLabel = NSTextField(labelWithString: NSLocalizedString("settings.upload.enable", comment: "参与排行榜"))
        uploadLabel.font = .systemFont(ofSize: 13, weight: .medium)
        uploadLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(uploadLabel)

        // 上传开关
        uploadSwitch = NSSwitch()
        uploadSwitch.target = self
        uploadSwitch.action = #selector(uploadSwitchChanged)
        uploadSwitch.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(uploadSwitch)

        // 上传说明
        let uploadDescLabel = NSTextField(wrappingLabelWithString: NSLocalizedString("settings.upload.description", comment: "开启后，您的统计数据将上传到云端并参与排行榜"))
        uploadDescLabel.font = .systemFont(ofSize: 11)
        uploadDescLabel.textColor = .secondaryLabelColor
        uploadDescLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(uploadDescLabel)

        // 按钮容器
        let buttonStack = NSStackView()
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 12
        buttonStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(buttonStack)

        // 保存按钮
        saveButton = NSButton(title: NSLocalizedString("settings.save", comment: "保存"), target: self, action: #selector(saveSettings))
        saveButton.bezelStyle = .rounded
        saveButton.keyEquivalent = "\r"  // Enter 键触发
        buttonStack.addArrangedSubview(saveButton)

        // 查看日志按钮
        viewLogsButton = NSButton(title: "查看日志", target: self, action: #selector(openLogViewer))
        viewLogsButton.bezelStyle = .rounded
        buttonStack.addArrangedSubview(viewLogsButton)

        // 状态标签
        statusLabel = NSTextField(labelWithString: "")
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        // 设备 ID 标签
        deviceIdLabel = NSTextField(labelWithString: "")
        deviceIdLabel.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
        deviceIdLabel.textColor = .tertiaryLabelColor
        deviceIdLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(deviceIdLabel)

        // 布局约束
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            nicknameLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 24),
            nicknameLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),

            nicknameField.topAnchor.constraint(equalTo: nicknameLabel.bottomAnchor, constant: 8),
            nicknameField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            nicknameField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            nicknameField.heightAnchor.constraint(equalToConstant: 24),

            uploadLabel.topAnchor.constraint(equalTo: nicknameField.bottomAnchor, constant: 20),
            uploadLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),

            uploadSwitch.centerYAnchor.constraint(equalTo: uploadLabel.centerYAnchor),
            uploadSwitch.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            uploadDescLabel.topAnchor.constraint(equalTo: uploadLabel.bottomAnchor, constant: 6),
            uploadDescLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            uploadDescLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            buttonStack.topAnchor.constraint(equalTo: uploadDescLabel.bottomAnchor, constant: 24),
            buttonStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            statusLabel.topAnchor.constraint(equalTo: buttonStack.bottomAnchor, constant: 12),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            deviceIdLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12),
            deviceIdLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        ])
    }

    private func loadSettings() {
        nicknameField.stringValue = SettingsManager.shared.nickname
        uploadSwitch.state = SettingsManager.shared.isUploadEnabled ? .on : .off
        updateDeviceIdLabel()
        updateStatusLabel()
    }

    func refreshUI() {
        loadSettings()
    }

    private func updateDeviceIdLabel() {
        let deviceId = SettingsManager.shared.deviceId
        let shortId = String(deviceId.prefix(8)) + "..."
        deviceIdLabel.stringValue = "Device: \(shortId)"
    }

    private func updateStatusLabel() {
        if SettingsManager.shared.isRegistered && SettingsManager.shared.isUploadEnabled {
            statusLabel.stringValue = NSLocalizedString("settings.status.syncing", comment: "正在同步数据到排行榜")
            statusLabel.textColor = .systemGreen
        } else if !SettingsManager.shared.hasValidNickname {
            statusLabel.stringValue = NSLocalizedString("settings.status.need_nickname", comment: "请设置昵称")
            statusLabel.textColor = .secondaryLabelColor
        } else if !SettingsManager.shared.isUploadEnabled {
            statusLabel.stringValue = NSLocalizedString("settings.status.not_participating", comment: "未参与排行榜")
            statusLabel.textColor = .secondaryLabelColor
        } else {
            statusLabel.stringValue = ""
        }
    }

    @objc private func uploadSwitchChanged() {
        // 切换开关状态时立即保存
        let nickname = nicknameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        if uploadSwitch.state == .on && nickname.isEmpty {
            // 如果开启上传但没有昵称，提示用户
            statusLabel.stringValue = NSLocalizedString("settings.error.nickname_required", comment: "请先设置昵称")
            statusLabel.textColor = .systemOrange
            uploadSwitch.state = .off
            return
        }

        SettingsManager.shared.isUploadEnabled = uploadSwitch.state == .on
        updateStatusLabel()
    }

    @objc private func saveSettings() {
        let nickname = nicknameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        // 验证昵称
        guard !nickname.isEmpty else {
            statusLabel.stringValue = NSLocalizedString("settings.error.empty_nickname", comment: "请输入昵称")
            statusLabel.textColor = .systemRed
            return
        }

        guard nickname.count <= 20 else {
            statusLabel.stringValue = NSLocalizedString("settings.error.nickname_too_long", comment: "昵称不能超过20个字符")
            statusLabel.textColor = .systemRed
            return
        }

        // 保存昵称
        SettingsManager.shared.nickname = nickname

        // 如果开启了上传，保存开关状态
        SettingsManager.shared.isUploadEnabled = uploadSwitch.state == .on

        statusLabel.stringValue = NSLocalizedString("settings.saved", comment: "设置已保存")
        statusLabel.textColor = .systemGreen

        // 3 秒后更新状态
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.updateStatusLabel()
        }
    }

    @objc private func openLogViewer() {
        LogViewerWindowController.shared.showWindow()
    }
}
