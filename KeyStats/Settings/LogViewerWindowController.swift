import Cocoa

/// 日志查看器窗口控制器
class LogViewerWindowController: NSWindowController {

    static let shared = LogViewerWindowController()

    private var logViewController: LogViewerViewController?

    private init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 500),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "上传日志"
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 500, height: 300)

        super.init(window: window)

        let viewController = LogViewerViewController()
        self.logViewController = viewController
        window.contentViewController = viewController
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showWindow() {
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        logViewController?.refreshLogs()
    }
}

/// 日志查看器视图控制器
class LogViewerViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {

    private var scrollView: NSScrollView!
    private var tableView: NSTableView!
    private var clearButton: NSButton!
    private var statusLabel: NSTextField!

    private var logs: [UploadLogEntry] = []

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 500))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        refreshLogs()

        // 监听日志更新
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(logsUpdated),
            name: UploadLogger.logsUpdatedNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func setupUI() {
        // 顶部工具栏
        let toolbar = NSView()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbar)

        // 状态标签
        statusLabel = NSTextField(labelWithString: "")
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(statusLabel)

        // 清空按钮
        clearButton = NSButton(title: "清空日志", target: self, action: #selector(clearLogs))
        clearButton.bezelStyle = .rounded
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(clearButton)

        // 表格视图
        scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .bezelBorder
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        tableView = NSTableView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.usesAlternatingRowBackgroundColors = true
        tableView.gridStyleMask = [.solidVerticalGridLineMask]
        tableView.rowHeight = 24

        // 添加列
        let columns: [(id: String, title: String, width: CGFloat)] = [
            ("time", "时间", 140),
            ("status", "状态", 60),
            ("keyPresses", "按键", 70),
            ("clicks", "点击", 70),
            ("mouseDistance", "鼠标移动", 80),
            ("scrollDistance", "滚动", 70),
            ("message", "消息", 150),
        ]

        for col in columns {
            let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(col.id))
            column.title = col.title
            column.width = col.width
            column.minWidth = 50
            tableView.addTableColumn(column)
        }

        scrollView.documentView = tableView

        // 布局
        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            toolbar.heightAnchor.constraint(equalToConstant: 30),

            statusLabel.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            statusLabel.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor),

            clearButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            clearButton.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor),

            scrollView.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12),
        ])
    }

    func refreshLogs() {
        logs = UploadLogger.shared.allLogs
        tableView.reloadData()
        updateStatusLabel()
    }

    private func updateStatusLabel() {
        let successCount = logs.filter { $0.success }.count
        let failCount = logs.count - successCount
        statusLabel.stringValue = "共 \(logs.count) 条记录 (成功: \(successCount), 失败: \(failCount))"
    }

    @objc private func logsUpdated() {
        DispatchQueue.main.async { [weak self] in
            self?.refreshLogs()
        }
    }

    @objc private func clearLogs() {
        let alert = NSAlert()
        alert.messageText = "确认清空"
        alert.informativeText = "确定要清空所有上传日志吗？"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "清空")
        alert.addButton(withTitle: "取消")

        if alert.runModal() == .alertFirstButtonReturn {
            UploadLogger.shared.clearLogs()
        }
    }

    // MARK: - NSTableViewDataSource

    func numberOfRows(in tableView: NSTableView) -> Int {
        return logs.count
    }

    // MARK: - NSTableViewDelegate

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row < logs.count else { return nil }

        let log = logs[row]
        let identifier = tableColumn?.identifier.rawValue ?? ""

        let cellIdentifier = NSUserInterfaceItemIdentifier("Cell_\(identifier)")
        var cell = tableView.makeView(withIdentifier: cellIdentifier, owner: nil) as? NSTextField

        if cell == nil {
            cell = NSTextField()
            cell?.identifier = cellIdentifier
            cell?.isBordered = false
            cell?.isEditable = false
            cell?.backgroundColor = .clear
            cell?.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
            cell?.lineBreakMode = .byTruncatingTail
        }

        switch identifier {
        case "time":
            cell?.stringValue = log.formattedTimestamp
        case "status":
            cell?.stringValue = log.success ? "✅" : "❌"
            cell?.alignment = .center
        case "keyPresses":
            cell?.stringValue = formatNumber(log.keyPresses)
            cell?.alignment = .right
        case "clicks":
            cell?.stringValue = formatNumber(log.leftClicks + log.rightClicks)
            cell?.alignment = .right
        case "mouseDistance":
            cell?.stringValue = log.formattedMouseDistance
            cell?.alignment = .right
        case "scrollDistance":
            cell?.stringValue = log.formattedScrollDistance
            cell?.alignment = .right
        case "message":
            cell?.stringValue = log.message
            cell?.textColor = log.success ? .secondaryLabelColor : .systemRed
        default:
            cell?.stringValue = ""
        }

        return cell
    }

    private func formatNumber(_ n: Int) -> String {
        if n >= 1000000 {
            return String(format: "%.1fM", Double(n) / 1000000)
        } else if n >= 1000 {
            return String(format: "%.1fK", Double(n) / 1000)
        }
        return "\(n)"
    }
}
