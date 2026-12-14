import Cocoa
import SpriteKit

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pages = [NSView]()
    private var tabButtons = [PillButton]()
    private weak var panelRoot: NSStackView?
    private var activePage = 0

    func selectPage(_ index: Int) {
        guard let root = panelRoot, pages.indices.contains(index), activePage != index else { return }
        let old = pages[activePage]
        root.removeArrangedSubview(old)
        old.removeFromSuperview()
        root.insertArrangedSubview(pages[index], at: 3)
        activePage = index
        for (i,button) in tabButtons.enumerated() { button.isSelectedState = i == index }
        if let panel = settingsPanel, let visible = panel.screen?.visibleFrame {
            let top = panel.frame.maxY
            fitSettings(panel, to: visible)
            panel.setFrameOrigin(NSPoint(x: panel.frame.minX, y: top-panel.frame.height))
        }
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.45
            fade.toValue = 1
            fade.duration = 0.16
            pages[index].layer?.add(fade, forKey: "reveal")
        }
    }

    var window: OverlayWindow!
    private var hourlyButton: PillButton?
    private var lastShowHour: Date?
    private var hourlyEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "hourlySanta") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "hourlySanta") }
    }
    var scene: SnowScene!
    var statusItem: NSStatusItem!
    var recorder: DesktopRecording?
    weak var recordButton: PillButton?
    var finishBeforeQuit = false
    var statusIconView: RotatingSnowflakeView?
    var settingsPanel: SettingsPanel?
    var globalClickMonitor: Any?
    var localEventMonitor: Any?
    var statsTimer: Timer?
    var fullscreenTimer: Timer?
    var idleTimer: Timer?
    let auroraSaver = AuroraScreensaverController()
    var hiddenForFullscreen = false
    var stopRequested = false
    var pauseGeneration = 0
    private var lastStatusClickT: TimeInterval = 0
    private var speedPreviewTimer: Timer?
    nonisolated static let loginLabel = "com.snowtale.desktop"

    // Dashboard controls
    private var statusBadgeLabel: NSTextField?
    private var statusDot: NSView?
    private var pausePill: PillButton?
    private var flakesStatChip: NSTextField?
    private var snowmenStatChip: NSTextField?
    private var tripsStatChip: NSTextField?

    private var winToggle: StripTogglePill?
    private var dockToggle: StripTogglePill?
    private var plowToggle: StripTogglePill?
    private var ballsToggle: StripTogglePill?

    private var trackTitleLabel: NSTextField?
    private var trackSubLabel: NSTextField?
    private var trackList: TrackListView?
    private var lastShownTrack: Int?
    enum Mood: Int, CaseIterable { case quiet, party, away }
    private(set) var mood: Mood?
    private var moodButtons: [PillButton] = []
    private var giftAudioButton: PillButton?
    private var awayDelay = 60
    private var plowStatus: NSTextField?
    private var plowTime: NSTextField?
    private var plowProgress: NSProgressIndicator?
    private var manualPlow: PillButton?
    private var quickPlow: ActionStripButton?
    private var trackRowViews: [PillButton] = []
    private var playPausePill: PillButton?
    private var shufflePill: PillButton?
    private var volumeSlider: FestiveSliderView?

    private var snowfallSlider: FestiveSliderView?
    private var snowfallBadge: NSTextField?
    private var flakeSizeSlider: FestiveSliderView?
    private var flakeSizeBadge: NSTextField?
    private var windSlider: FestiveSliderView?
    private var windBadge: NSTextField?
    private var driftSlider: FestiveSliderView?
    private var driftBadge: NSTextField?

    private var garlandSwitch: ToggleSwitchView?
    private var presetPills: [PresetPill] = []
    private var twinkleSlider: FestiveSliderView?
    private var twinkleBadge: NSTextField?

    private var jinglePill: PillButton?
    private var santaPill: PillButton?
    private var deerIntervalPills: [PillButton] = []
    private let reindeerOptions: [Int] = [1, 5, 10, 30]
    private var treeSwitch: ToggleSwitchView?
    private var treePlacementPills: [PillButton] = []
    private var buddySwitch: ToggleSwitchView?
    private var buddyHeaderLabel: NSTextField?
    private var buddyChips: [BuddyStepperChip] = []
    private var dockDropSwitch: ToggleSwitchView?

    private var plowStylePills: [PresetPill] = []
    private var plowPreviewPill: PillButton?
    private var plowSpeedSlider: FestiveSliderView?
    private var plowSpeedBadge: NSTextField?
    private var sweepIntervalPills: [PillButton] = []
    private let sweepOptions: [Int] = [1, 3, 5, 10]
    private var fullscreenSwitch: ToggleSwitchView?

    private var axPill: PillButton?
    private var tipLabel: NSTextField?
    private var batteryPill: PillButton?
    private var loginPill: PillButton?
    private var saverIdlePill: PillButton?

    nonisolated var loginPlistURL: URL {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
        return dir.appendingPathComponent("\(AppDelegate.loginLabel).plist")
    }

    nonisolated func loginEnabled() -> Bool {
        FileManager.default.fileExists(atPath: loginPlistURL.path)
    }

    nonisolated func setLogin(_ on: Bool) {
        let fm = FileManager.default
        let plist = loginPlistURL
        if on {
            try? fm.createDirectory(at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
            var exe = Bundle.main.executablePath ?? ""
            if exe.hasPrefix("/Volumes/") {
                let sysAppExe = "/Applications/Snowlit 3.app/Contents/MacOS/Snowlit"
                let userAppExe = fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Snowlit 3.app/Contents/MacOS/Snowlit").path
                if fm.isExecutableFile(atPath: sysAppExe) { exe = sysAppExe }
                else if fm.isExecutableFile(atPath: userAppExe) { exe = userAppExe }
            }
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0">
            <dict>
            	<key>Label</key>
            	<string>\(AppDelegate.loginLabel)</string>
            	<key>ProgramArguments</key>
            	<array>
            		<string>\(xmlEscaped(exe))</string>
            	</array>
            	<key>RunAtLoad</key>
            	<true/>
            	<key>KeepAlive</key>
            	<false/>
            	<key>LimitLoadToSessionType</key>
            	<string>Aqua</string>
            </dict>
            </plist>
            """
            try? xml.write(to: plist, atomically: true, encoding: .utf8)
            launchctl(["enable", "gui/\(getuid())/\(AppDelegate.loginLabel)"])
            launchctl(["bootstrap", "gui/\(getuid())", plist.path])
        } else {
            launchctl(["disable", "gui/\(getuid())/\(AppDelegate.loginLabel)"])
            try? fm.removeItem(at: plist)
        }
    }

    nonisolated func xmlEscaped(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    nonisolated func launchctl(_ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run(); p.waitUntilExit() } catch {}
    }

    private func targetFrameRate() -> Int {
        if Cfg.saveBattery { return 30 }
        let screenFPS = DisplayTarget.selected?.maximumFramesPerSecond ?? 60
        return max(60, screenFPS)
    }

    static func makeSnowOverlay(frame: NSRect) -> OverlayWindow {
        let window = OverlayWindow(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                               backing: .buffered, defer: false)
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        // Allow display capture of the transparent overlay independently of mouse hit testing.
        window.sharingType = .readOnly
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        return window
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let screen = DisplayTarget.selected else { return }
        window = Self.makeSnowOverlay(frame: screen.frame)

        let view = OverlaySKView(frame: NSRect(origin: .zero, size: screen.frame.size))
        view.allowsTransparency = true
        view.preferredFramesPerSecond = targetFrameRate()
        view.ignoresSiblingOrder = true
        scene = SnowScene(size: screen.frame.size)
        scene.scaleMode = .resizeFill
        scene.onFullscreenChange = { [weak self] isFS in
            self?.handleFullscreenState(isFS)
        }
        scene.onDockStatusChange = { [weak self] in
            if self?.settingsShown == true { self?.refreshSettingsView() }
        }
        view.presentScene(scene)
        window.contentView = view
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()

        HolidayPlayer.shared.onStateChange = { [weak self] in
            guard let self else { return }
            self.syncPlaybackMode()
            if self.settingsShown { self.refreshMusicUI() }
        }

        setupStatusItem()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)

        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            ws.addObserver(self, selector: #selector(suspendRendering), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            ws.addObserver(self, selector: #selector(resumeRendering), name: name, object: nil)
        }
        ws.addObserver(self, selector: #selector(spaceChanged),
                       name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        Timer.scheduledTimer(timeInterval: 1, target: self, selector: #selector(hourTimerTick), userInfo: nil, repeats: true)
        idleTimer = Timer.scheduledTimer(timeInterval: 5.0, target: self, selector: #selector(checkIdleScreensaver), userInfo: nil, repeats: true)
    }

    func selectMood(_ next: Mood) {
        mood = next
        Cfg.screensaverIdleSeconds = next == .away ? awayDelay : 0
        Cfg.muteEffects = next != .party
        let music = HolidayPlayer.shared
        if next == .party {
            if stopRequested || scene.isPaused { togglePause() }
            if music.volume == 0 { music.volume = 0.5 }
            if !music.isPlaying { music.playCurrent() }
            if !music.isPlaying, let first = music.tracks.firstIndex(where: { $0.isBuiltIn && $0.url != nil }) {
                music.playTrack(at: first)
            }
            if !music.isPlaying { mood = nil }
            if !hiddenForFullscreen, !auroraSaver.isActive, scene.giantSanta == nil {
                summonGiant()
                if scene.giantSanta != nil { scene.snowBurst() }
            }
        } else {
            music.pause()
            Jingle.shared.stop()
            GiftSounds.shared.stop()
            scene.cancelGiftShow()
        }
        refreshSettingsView()
    }

    func syncPlaybackMode() {
        let playing = HolidayPlayer.shared.isPlaying
        if playing && Cfg.muteEffects {
            leaveSilentMode()
        } else if !playing && mood == .party {
            mood = nil
        }
        refreshMoodButtons()
    }

    private func leaveSilentMode() {
        guard Cfg.muteEffects else { return }
        Cfg.muteEffects = false
        Cfg.screensaverIdleSeconds = 0
        mood = nil
        refreshMoodButtons()
    }

    private func refreshMoodButtons() {
        for (index, button) in moodButtons.enumerated() {
            button.isSelectedState = mood?.rawValue == index
        }
        let delay = Cfg.screensaverIdleSeconds
        if moodButtons.count == 3 {
            let duration = delay < 60 ? "\(delay) 秒" : "\(delay / 60) 分钟"
            moodButtons[2].setTitle(delay > 0 ? "🏡  屏保 · 空闲 \(duration)" : "🏡  屏保模式")
        }
        saverIdlePill?.setTitle(idleLabel(delay))
        saverIdlePill?.isSelectedState = delay > 0
        giftAudioButton?.isSelectedState = !Cfg.muteEffects && GiftSounds.enabled
        jinglePill?.isSelectedState = !Cfg.muteEffects && Cfg.jingle
    }

    func shouldStartSaver(idle: Double) -> Bool {
        let seconds = Cfg.screensaverIdleSeconds
        return seconds > 0 && !auroraSaver.isActive && idle >= Double(seconds)
    }

    @objc func checkIdleScreensaver() {
        guard Cfg.screensaverIdleSeconds > 0, !auroraSaver.isActive,
              let anyInput = CGEventType(rawValue: UInt32.max) else { return }
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        if shouldStartSaver(idle: idle) {
            closeSettings()
            auroraSaver.start()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        auroraSaver.stop()
        Stats.shared.flush()
    }

    @objc func spaceChanged() {
        scene.noteSpaceChange()
        scene.dockAcc = 1.0
        guard !scene.isPaused, !stopRequested, !hiddenForFullscreen else { return }
        window.orderFrontRegardless()
        (window.contentView as? SKView)?.isPaused = false
        refreshStatusTitle()
    }

    @objc func suspendRendering() {
        (window.contentView as? SKView)?.isPaused = true
    }

    @objc func resumeRendering() {
        guard !scene.isPaused, !stopRequested, !hiddenForFullscreen else { return }
        (window.contentView as? SKView)?.isPaused = false
        refreshStatusTitle()
    }

    func handleFullscreenState(_ isFullscreen: Bool) {
        if !Cfg.showOverFullscreen && isFullscreen && !stopRequested {
            guard !hiddenForFullscreen else { return }
            hiddenForFullscreen = true
            (window.contentView as? SKView)?.isPaused = true
            window.orderOut(nil)
            startFullscreenMonitor()
            refreshStatusTitle()
            if settingsShown { refreshSettingsView() }
        } else if (!isFullscreen || Cfg.showOverFullscreen) && hiddenForFullscreen {
            hiddenForFullscreen = false
            stopFullscreenMonitor()
            if !stopRequested {
                scene.isPaused = false
                (window.contentView as? SKView)?.isPaused = false
                window.orderFrontRegardless()
            }
            refreshStatusTitle()
            if settingsShown { refreshSettingsView() }
        }
    }

    func startFullscreenMonitor() {
        fullscreenTimer?.invalidate()
        fullscreenTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                let fs = self.detectFullscreenWindow()
                if !fs || Cfg.showOverFullscreen {
                    self.handleFullscreenState(fs)
                }
            }
        }
    }

    func stopFullscreenMonitor() {
        fullscreenTimer?.invalidate()
        fullscreenTimer = nil
    }

    func detectFullscreenWindow() -> Bool {
        let myDisplay = DisplayTarget.bounds
        let myPID = getpid()
        let autoHideDock = DockTracker.isAutoHideEnabled()
        guard let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        var menuBarVisible = false
        var dockWindowOnScreen = false
        for w in info {
            guard let layerN = w[kCGWindowLayer as String] as? NSNumber,
                  let bd = w[kCGWindowBounds as String] as? NSDictionary,
                  let b = CGRect(dictionaryRepresentation: bd as CFDictionary) else { continue }
            let onscreen = (w[kCGWindowIsOnscreen as String] as? Bool) ?? true
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            let owner = (w[kCGWindowOwnerName as String] as? String) ?? ""
            let layer = layerN.intValue
            if onscreen && layer == 24 && alpha >= 0.5 && owner == "Window Server" && b.intersects(myDisplay) && b.minY <= myDisplay.minY + 2 {
                menuBarVisible = true
            } else if onscreen && layer == 20 && (owner == "Dock" || owner == "程序坞") && b.intersects(myDisplay) {
                dockWindowOnScreen = true
            }
        }
        let notchSafeTop = max(56.0, myDisplay.height * 0.055)
        for w in info {
            guard let layerN = w[kCGWindowLayer as String] as? NSNumber, layerN.intValue == 0,
                  let pidN = w[kCGWindowOwnerPID as String] as? NSNumber, pidN.int32Value != myPID,
                  let bd = w[kCGWindowBounds as String] as? NSDictionary,
                  let b = CGRect(dictionaryRepresentation: bd as CFDictionary) else { continue }
            if let onscreen = w[kCGWindowIsOnscreen as String] as? Bool, !onscreen { continue }
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            if alpha < 0.05 { continue }
            let reachesBottom = b.maxY >= myDisplay.maxY - 2.0
            let reachesTop = (b.minY - myDisplay.minY) <= notchSafeTop
            let isNativeFS = b.intersects(myDisplay) && b.width >= myDisplay.width * 0.99 && reachesBottom && reachesTop
                && (b.height >= myDisplay.height * 0.99 || !autoHideDock || !dockWindowOnScreen || !menuBarVisible)
            if isNativeFS {
                let app = NSRunningApplication(processIdentifier: pidN.int32Value)
                let bid = app?.bundleIdentifier ?? ""
                let owner = (w[kCGWindowOwnerName as String] as? String) ?? ""
                let isDesktopShell = ((bid == "com.apple.finder" || owner == "Finder" || owner == "访达") && menuBarVisible && dockWindowOnScreen)
                    || bid == "com.apple.dock" || bid.contains("wallpaper") || bid == "com.apple.WindowManager"
                    || bid == "com.apple.screencaptureui" || bid.lowercased().contains("quicklook")
                    || owner == "Dock" || owner == "程序坞" || owner == "Wallpaper"
                if !isDesktopShell && (app?.activationPolicy == .regular || app == nil) { return true }
            }
        }
        return false
    }

    // MARK: - 菜单栏图标与设置面板

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: 26)
        if let btn = statusItem.button {
            btn.title = ""
            btn.target = self
            btn.action = #selector(statusClicked)
            btn.sendAction(on: [.leftMouseDown, .rightMouseDown])
            let icon = RotatingSnowflakeView(frame: btn.bounds)
            icon.autoresizingMask = [.width, .height]
            btn.addSubview(icon)
            statusIconView = icon
        }
        refreshStatusTitle()

        let content = buildSettingsView()
        content.layoutSubtreeIfNeeded()
        let size = content.fittingSize

        let p = SettingsPanel(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
        p.hidesOnDeactivate = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.isReleasedWhenClosed = false
        p.animationBehavior = .none
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        let scroll = NSScrollView(frame: NSRect(origin: .zero, size: size))
        scroll.drawsBackground = false
        scroll.scrollerStyle = .overlay
        scroll.autohidesScrollers = true
        content.setFrameSize(size)
        scroll.documentView = content
        p.contentView = scroll
        settingsPanel = p
        installDismissMonitors()
    }

    var settingsShown: Bool { settingsPanel?.isVisible == true }

    func isPointOverSettings(_ pt: NSPoint) -> Bool {
        guard let p = settingsPanel, p.isVisible else { return false }
        return p.frame.contains(pt)
    }

    @objc func statusClicked() {
        let now = CACurrentMediaTime()
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseDown
        let isDoubleClick = (event?.clickCount ?? 1) >= 2 || (now - lastStatusClickT) < max(0.48, NSEvent.doubleClickInterval)
        if isRightClick || (recorder == nil && isDoubleClick) {
            lastStatusClickT = 0
            closeSettings()
            showStatusQuickMenu()
            return
        }
        lastStatusClickT = now
        if settingsShown { closeSettings() } else { openSettings() }
    }

    func showStatusQuickMenu() {
        let menu = NSMenu()
        let recording = menu.addItem(withTitle: recorder == nil ? "录屏（含系统声音）" : "停止录屏",
                                     action: #selector(toggleRecording), keyEquivalent: "")
        recording.target = self
        if recorder != nil {
            recording.attributedTitle = NSAttributedString(string: recording.title,
                attributes: [.foregroundColor: NSColor.systemRed])
        }
        let pauseItem = NSMenuItem(title: stopRequested ? "▶ 继续下雪" : "⏸ 暂停下雪", action: #selector(togglePause), keyEquivalent: "")
        pauseItem.target = self
        menu.addItem(pauseItem)
        let gifts = menu.addItem(withTitle: "🎁 召唤巨型圣诞老人", action: #selector(summonGiant), keyEquivalent: "")
        gifts.target = self
        let hourly = menu.addItem(withTitle: "整点礼物雨", action: #selector(toggleHourly), keyEquivalent: "")
        hourly.target = self
        hourly.state = hourlyEnabled ? .on : .off
        menu.addItem(.separator())
        let displays = menu.addItem(withTitle: "显示器", action: nil, keyEquivalent: "")
        displays.submenu = displayMenu()
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出 Snowlit 3", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let btn = self.statusItem.button else { return }
            self.statusItem.menu = menu
            btn.performClick(nil)
            self.statusItem.menu = nil
        }
    }

    func fitSettings(_ panel: NSPanel, to visible: CGRect) {
        guard let scroll = panel.contentView as? NSScrollView, let content = scroll.documentView else { return }
        content.layoutSubtreeIfNeeded()
        let full = content.fittingSize
        let height = min(full.height, max(100, visible.height - 16))
        scroll.hasVerticalScroller = height < full.height
        panel.setContentSize(NSSize(width: full.width, height: height))
        content.setFrameSize(full)
        content.scroll(NSPoint(x: 0, y: content.isFlipped ? 0 : full.height - height))
    }

    // Store an offset from the screen's top left, independent of the snow overlay.
    private let panelPositionKey = "winterPanelPlacement"
    func finishPanelMove(at point: NSPoint) {
        guard let panel = settingsPanel,
              let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? panel.screen else { return }
        let top = NSPoint(x: panel.frame.minX, y: panel.frame.maxY)
        placePanel(panel, top: top, on: screen)
        UserDefaults.standard.set(["screen": DisplayTarget.key(screen),
                                   "x": Double(panel.frame.minX - screen.frame.minX),
                                   "y": Double(screen.frame.maxY - panel.frame.maxY)], forKey: panelPositionKey)
    }

    private func placePanel(_ panel: SettingsPanel, top: NSPoint, on screen: NSScreen) {
        let vis = screen.visibleFrame
        fitSettings(panel, to: vis)
        // Allow a panel to straddle displays, keeping enough of its header reachable.
        let x = min(vis.maxX - 90, max(vis.minX + 90 - panel.frame.width, top.x))
        let y = min(vis.maxY, max(vis.minY + 64, top.y))
        panel.setFrameTopLeftPoint(NSPoint(x: x.rounded(), y: y.rounded()))
    }

    func positionSettings(reset: Bool = false) {
        guard let p = settingsPanel else { return }
        if reset { UserDefaults.standard.removeObject(forKey: panelPositionKey) }
        if let saved = UserDefaults.standard.dictionary(forKey: panelPositionKey),
           let key = saved["screen"] as? String,
           let x = saved["x"] as? Double, let y = saved["y"] as? Double,
           let screen = NSScreen.screens.first(where: { DisplayTarget.key($0) == key }) {
            placePanel(p, top: NSPoint(x: screen.frame.minX + x, y: screen.frame.maxY - y), on: screen)
            return
        }
        guard let button = statusItem?.button, let bw = button.window else { return }
        let b = bw.convertToScreen(button.convert(button.bounds, to: nil))
        let vis = (bw.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        fitSettings(p, to: vis)
        let size = p.frame.size
        let x = max(vis.minX + 6, min(b.midX - size.width / 2, vis.maxX - size.width - 6))
        let y = max(vis.minY + 6, b.minY - 6 - size.height)
        p.setFrameOrigin(NSPoint(x: round(x), y: round(y)))
    }

    func openSettings() {
        guard let p = settingsPanel else { return }
        refreshSettingsView()
        positionSettings()

        p.alphaValue = 1
        p.orderFrontRegardless()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.statusItem.button?.highlight(self.settingsShown)
        }
        statsTimer?.invalidate()
        statsTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshStatsLabels()
            }
        }
    }

    func closeSettings() {
        statsTimer?.invalidate()
        statsTimer = nil
        statusItem.button?.highlight(false)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.statusItem.button?.highlight(self.settingsShown)
        }
        guard let p = settingsPanel, p.isVisible else { return }
        p.orderOut(nil)
    }

    func installDismissMonitors() {
        removeDismissMonitors()
        let mouseDown: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseDown) { [weak self] _ in
            guard let self = self, self.settingsShown else { return }
            self.closeSettings()
        }
        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: mouseDown) { [weak self] event in
            if let self = self, self.settingsShown, let w = event.window, w === self.window {
                self.closeSettings()
            }
            return event
        }
    }

    func removeDismissMonitors() {
        if let m = globalClickMonitor { NSEvent.removeMonitor(m); globalClickMonitor = nil }
        if let m = localEventMonitor { NSEvent.removeMonitor(m); localEventMonitor = nil }
    }

    // MARK: - 原创「暖夜圣诞」Bento 面板构建

    private func sliderRow(title: String, min: Double, max: Double, value: Double,
                           leftHint: String, rightHint: String,
                           symbol: String, colors: [NSColor], iconTint: NSColor,
                           centered: Bool = false, hasSnow: Bool = false,
                           onChange: @escaping (Double) -> Void) -> (NSView, FestiveSliderView, NSTextField) {
        let wrap = NSStackView()
        wrap.orientation = .vertical
        wrap.alignment = .leading
        wrap.spacing = 2.5
        wrap.translatesAutoresizingMaskIntoConstraints = false

        let top = NSStackView()
        top.orientation = .horizontal
        top.alignment = .centerY
        top.translatesAutoresizingMaskIntoConstraints = false
        let name = makeLabel(title, size: 11, weight: .semibold)
        let badge = makeLabel("", size: 9.5, weight: .semibold, color: colors.last ?? PanelTheme.accentGold)
        badge.alignment = .right
        badge.wantsLayer = true
        badge.layer?.backgroundColor = (colors.last ?? PanelTheme.accentGold).withAlphaComponent(0.18).cgColor
        badge.layer?.cornerRadius = 5
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        top.addArrangedSubview(name)
        top.addArrangedSubview(spacer)
        top.addArrangedSubview(badge)

        let slider = FestiveSliderView(min: min, max: max, value: value, symbol: symbol,
                                       colors: colors, iconTint: iconTint,
                                       centered: centered, hasSnowInTrack: hasSnow)
        slider.onChange = onChange

        let hints = NSStackView()
        hints.orientation = .horizontal
        hints.translatesAutoresizingMaskIntoConstraints = false
        let lh = makeLabel(leftHint, size: 8.5, color: PanelTheme.subText)
        let rh = makeLabel(rightHint, size: 8.5, color: PanelTheme.subText)
        let hSpacer = NSView()
        hSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        hints.addArrangedSubview(lh)
        hints.addArrangedSubview(hSpacer)
        hints.addArrangedSubview(rh)

        wrap.addArrangedSubview(top)
        wrap.addArrangedSubview(slider)
        wrap.addArrangedSubview(hints)
        NSLayoutConstraint.activate([
            top.widthAnchor.constraint(equalTo: wrap.widthAnchor),
            slider.widthAnchor.constraint(equalTo: wrap.widthAnchor),
            hints.widthAnchor.constraint(equalTo: wrap.widthAnchor),
        ])
        return (wrap, slider, badge)
    }

    private func inlineStatChip(icon: String) -> (CardView, NSTextField) {
        let chip = CardView(radius: 9, bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                            border: PanelTheme.accentGold.withAlphaComponent(0.18))
        let ic = makeLabel(icon, size: 10)
        let num = makeLabel("0", size: 10, weight: .bold)
        let row = NSStackView(views: [ic, num])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 4
        row.edgeInsets = NSEdgeInsets(top: 3, left: 6.5, bottom: 3, right: 7.5)
        row.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: chip.topAnchor),
            row.bottomAnchor.constraint(equalTo: chip.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: chip.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: chip.trailingAnchor),
        ])
        return (chip, num)
    }

    func buildSettingsView() -> NSView {
        let outer = PanelBackdropView(frame: .zero)

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 14
        root.edgeInsets = NSEdgeInsets(top: 14, left: 16, bottom: 16, right: 16)
        root.translatesAutoresizingMaskIntoConstraints = false
        outer.addSubview(root)
        NSLayoutConstraint.activate([
            outer.widthAnchor.constraint(equalToConstant: 584),
            root.topAnchor.constraint(equalTo: outer.topAnchor),
            root.bottomAnchor.constraint(equalTo: outer.bottomAnchor),
            root.leadingAnchor.constraint(equalTo: outer.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: outer.trailingAnchor),
        ])

        // 1. 顶部圣诞贺卡标题栏（标题 + 统计 + 暂停/继续 + 退出）
        let heroCard = WinterHeader(frame: .zero)
        heroCard.onMoveEnd = { [weak self] point in self?.finishPanelMove(at: point) }
        heroCard.onReset = { [weak self] in self?.positionSettings(reset: true) }
        let heroRow = NSStackView()
        heroRow.orientation = .horizontal
        heroRow.alignment = .centerY
        heroRow.spacing = 8
        heroRow.edgeInsets = NSEdgeInsets(top: 0, left: 21, bottom: 0, right: 10)
        heroRow.translatesAutoresizingMaskIntoConstraints = false
        heroCard.addSubview(heroRow)
        NSLayoutConstraint.activate([
            heroRow.topAnchor.constraint(equalTo: heroCard.topAnchor),
            heroRow.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor),
            heroRow.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor),
            heroRow.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor),
        ])

        let titleTf = makeLabel("Snowlit 3", size: 34, weight: .bold)
        titleTf.font = NSFont(name: "Georgia-Bold", size: 34) ?? titleTf.font
        let sDot = NSView()
        sDot.wantsLayer = true
        sDot.layer?.cornerRadius = 3.5
        sDot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([sDot.widthAnchor.constraint(equalToConstant: 7), sDot.heightAnchor.constraint(equalToConstant: 7)])
        statusDot = sDot
        let sLbl = makeLabel("正在飘雪", size: 10, weight: .medium, color: PanelTheme.subText)
        statusBadgeLabel = sLbl
        let statusLine = NSStackView(views: [sDot, sLbl])
        statusLine.orientation = .horizontal
        statusLine.alignment = .centerY
        statusLine.spacing = 5
        let titleCol = NSStackView(views: [titleTf, statusLine])
        titleCol.orientation = .vertical
        titleCol.alignment = .leading
        titleCol.spacing = 6

        let (c1, n1) = inlineStatChip(icon: "❄️")
        let (c2, n2) = inlineStatChip(icon: "⛄")
        let (c3, n3) = inlineStatChip(icon: "🚜")
        flakesStatChip = n1; snowmenStatChip = n2; tripsStatChip = n3
        let chipRow = NSStackView(views: [c1, c2, c3])
        chipRow.orientation = .horizontal
        chipRow.spacing = 5

        let pauseBtn = PillButton(title: "⏸ 暂停", size: 11, weight: .semibold,
                                  textColor: .white,
                                  bg: PanelTheme.cardBg,
                                  activeBg: PanelTheme.accentMint.withAlphaComponent(0.26),
                                  radius: 13, height: 26)
        pauseBtn.onTap = { [weak self] in self?.togglePause() }
        pausePill = pauseBtn

        let quitBtn = PillButton(title: "退出", size: 11, weight: .bold,
                                 bg: NSColor(calibratedWhite: 1, alpha: 0.09),
                                 radius: 13, height: 26)
        quitBtn.onTap = { [weak self] in self?.quitApp() }

        let hSpacer = NSView()
        hSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        heroRow.addArrangedSubview(titleCol)
        heroRow.addArrangedSubview(hSpacer)
        root.addArrangedSubview(heroCard)
        let contentWidth: CGFloat = 552
        heroCard.widthAnchor.constraint(equalToConstant: contentWidth).isActive = true
        let nav = NSStackView()
        nav.orientation = .horizontal
        nav.alignment = .centerY
        nav.spacing = 7
        tabButtons = ["雪夜", "圣诞伙伴", "桌面设置"].enumerated().map { index, name in
            let tab = PillButton(title: "  " + name + "  ", size: 13, weight: .semibold,
                                 textColor: PanelTheme.titleText, bg: .clear,
                                 activeBg: PanelTheme.accentViolet.withAlphaComponent(0.23), radius: 10, height: 32)
            tab.layer?.borderWidth = 0
            tab.isSelectedState = index == 0
            tab.onTap = { [weak self] in self?.selectPage(index) }
            nav.addArrangedSubview(tab)
            return tab
        }
        nav.addArrangedSubview(NSView())
        nav.addArrangedSubview(pauseBtn)
        nav.addArrangedSubview(quitBtn)
        root.addArrangedSubview(nav)
        nav.widthAnchor.constraint(equalToConstant: contentWidth).isActive = true

        let modes = NSStackView()
        modes.orientation = .horizontal
        modes.distribution = .fillEqually
        modes.spacing = 10
        let titles = ["🌙  安静模式", "🎉  一键嗨起来", "🏡  屏保模式"]
        let hints = ["暂停音乐，静音铃声和礼物音效", "播放当前音乐，召唤圣诞老人并下一阵大雪", "无人操作后进入屏保，时间可在桌面设置里调整"]
        let colors = [PanelTheme.accentCyan, PanelTheme.accentRed, PanelTheme.accentViolet]
        moodButtons = Mood.allCases.map { mode in
            let i = mode.rawValue
            let button = PillButton(title: titles[i], size: 13, weight: .semibold,
                                    textColor: .white, bg: colors[i].withAlphaComponent(0.10),
                                    activeBg: colors[i].withAlphaComponent(0.40), radius: 10, height: 34)
            button.toolTip = hints[i]
            button.onTap = { [weak self] in
                guard let self else { return }
                self.selectMood(mode)
                if mode == .party && self.scene.giantSanta != nil && self.settingsShown { self.closeSettings() }
            }
            modes.addArrangedSubview(button)
            return button
        }
        root.insertArrangedSubview(modes, at: 1)
        modes.widthAnchor.constraint(equalToConstant: contentWidth).isActive = true

        let wTog = StripTogglePill(icon: "🏠", title: "窗口积雪", accent: PanelTheme.accentCyan)
        wTog.onTap = { [weak self] in self?.toggleSnowOnWindows() }
        let wAct = ActionStripButton(icon: "💨", title: "摇落积雪", accent: PanelTheme.accentCyan)
        wAct.onTap = { [weak self] in self?.shakeItOffNow() }

        let dTog = StripTogglePill(icon: "🏔️", title: "Dock 积雪", accent: PanelTheme.accentRed)
        dTog.onTap = { [weak self] in self?.toggleSnowOnDock() }
        let dAct = ActionStripButton(icon: "🌨️", title: "暴雪爆发", accent: PanelTheme.accentRed)
        dAct.onTap = { [weak self] in self?.snowBurstNow() }

        let pTog = StripTogglePill(icon: "🚜", title: "自动铲雪", accent: PanelTheme.accentGold)
        pTog.onTap = { [weak self] in self?.toggleAutoClear() }
        let pAct = ActionStripButton(icon: "🚜", title: "立即铲雪", accent: PanelTheme.accentGold)
        quickPlow = pAct
        pAct.onTap = { [weak self] in self?.sweepNow() }

        let bTog = StripTogglePill(icon: "⛄", title: "雪球雪人", accent: PanelTheme.accentMint)
        bTog.onTap = { [weak self] in self?.toggleSnowballs() }
        let bAct = ActionStripButton(icon: "⛄", title: "堆个雪人", accent: PanelTheme.accentMint)
        bAct.onTap = { [weak self] in self?.buildSnowmanNow() }

        winToggle = wTog; dockToggle = dTog; plowToggle = pTog; ballsToggle = bTog
        func group(_ views: [NSView], vertical: Bool = false, equal: Bool = false) -> NSStackView {
            let stack = NSStackView(views: views)
            stack.orientation = vertical ? .vertical : .horizontal
            stack.alignment = vertical ? .leading : .centerY
            stack.spacing = 12
            if equal { stack.distribution = .fillEqually }
            if vertical {
                for view in views { view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
            }
            return stack
        }

        // 3A. 圣诞八音盒卡片（正版 CC-BY 圣诞音乐 + 鸣谢 + 本地导入）
        let musicCard = CardView()
        let musicStack = NSStackView()
        musicStack.orientation = .vertical
        musicStack.alignment = .leading
        musicStack.spacing = 10
        musicStack.edgeInsets = NSEdgeInsets(top: 14, left: 10, bottom: 14, right: 10)
        musicStack.translatesAutoresizingMaskIntoConstraints = false
        musicCard.addSubview(musicStack)
        NSLayoutConstraint.activate([
            musicStack.topAnchor.constraint(equalTo: musicCard.topAnchor),
            musicStack.bottomAnchor.constraint(equalTo: musicCard.bottomAnchor),
            musicStack.leadingAnchor.constraint(equalTo: musicCard.leadingAnchor),
            musicStack.trailingAnchor.constraint(equalTo: musicCard.trailingAnchor),
        ])

        let mHeader = NSStackView()
        mHeader.orientation = .horizontal
        mHeader.alignment = .centerY
        mHeader.spacing = 5
        let mTag = makeLabel("圣诞八音盒", size: 14, weight: .semibold, color: PanelTheme.accentGold)
        let creditsBtn = PillButton(title: "鸣谢", size: 9.5, weight: .medium,
                                    bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                                    radius: 8, height: 19)
        creditsBtn.onTap = { [weak self] in self?.showMusicCredits() }
        let addBtn = PillButton(title: "+ 本地", size: 9.5, weight: .semibold,
                                bg: PanelTheme.accentMint.withAlphaComponent(0.24),
                                radius: 8, height: 19)
        addBtn.onTap = { [weak self] in self?.importLocalMusic() }
        let mSp = NSView()
        mSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        mHeader.addArrangedSubview(mTag)
        mHeader.addArrangedSubview(mSp)
        mHeader.addArrangedSubview(creditsBtn)
        mHeader.addArrangedSubview(addBtn)
        musicStack.addArrangedSubview(mHeader)
        mHeader.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        let tTitle = makeLabel("", size: 12, weight: .bold)
        let tSub = makeLabel("", size: 9.5, color: PanelTheme.subText)
        trackTitleLabel = tTitle
        trackSubLabel = tSub
        let tBox = NSStackView(views: [tTitle, tSub])
        tBox.orientation = .vertical
        tBox.alignment = .leading
        tBox.spacing = 1
        musicStack.addArrangedSubview(tBox)
        tTitle.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        let playlist = NSScrollView(frame: NSRect(x: 0, y: 0, width: 250, height: 156))
        playlist.drawsBackground = false
        playlist.hasVerticalScroller = true
        playlist.scrollerStyle = .overlay
        playlist.autohidesScrollers = true
        playlist.translatesAutoresizingMaskIntoConstraints = false
        let list = TrackListView(frame: NSRect(x: 0, y: 0, width: 250, height: 156))
        list.autoresizingMask = [.width]
        playlist.documentView = list
        trackList = list
        musicStack.addArrangedSubview(playlist)
        playlist.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true
        playlist.heightAnchor.constraint(equalToConstant: 156).isActive = true
        rebuildTrackList()

        let controlsRow = NSStackView()
        controlsRow.orientation = .horizontal
        controlsRow.alignment = .centerY
        controlsRow.spacing = 7
        let prevBtn = PillButton(title: "⏮", size: 10.5, weight: .bold, radius: 12, height: 24)
        prevBtn.onTap = { HolidayPlayer.shared.prevTrack() }
        let playBtn = PillButton(title: "▶", size: 11.5, weight: .bold,
                                 textColor: NSColor(calibratedWhite: 0.08, alpha: 1.0),
                                 bg: PanelTheme.accentGold,
                                 activeBg: PanelTheme.accentMint,
                                 radius: 14, height: 28)
        playBtn.onTap = { HolidayPlayer.shared.togglePlay() }
        playPausePill = playBtn
        let nextBtn = PillButton(title: "⏭", size: 10.5, weight: .bold, radius: 12, height: 24)
        nextBtn.onTap = { HolidayPlayer.shared.nextTrack() }
        let shufBtn = PillButton(title: "🔀", size: 10.5, weight: .medium,
                                 activeBg: PanelTheme.accentMint.withAlphaComponent(0.35),
                                 radius: 12, height: 24)
        shufBtn.onTap = { [weak self] in self?.toggleShuffle() }
        shufflePill = shufBtn
        let cSpL = NSView()
        cSpL.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let cSpR = NSView()
        cSpR.setContentHuggingPriority(.defaultLow, for: .horizontal)
        controlsRow.addArrangedSubview(cSpL)
        controlsRow.addArrangedSubview(prevBtn)
        controlsRow.addArrangedSubview(playBtn)
        controlsRow.addArrangedSubview(nextBtn)
        controlsRow.addArrangedSubview(shufBtn)
        controlsRow.addArrangedSubview(cSpR)
        musicStack.addArrangedSubview(controlsRow)
        controlsRow.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        let volRow = NSStackView()
        volRow.orientation = .horizontal
        volRow.alignment = .centerY
        volRow.spacing = 6
        let volLo = makeLabel("🔈", size: 10, color: PanelTheme.subText)
        let volS = FestiveSliderView(min: 0, max: 1, value: Double(HolidayPlayer.shared.volume),
                                     symbol: "music.note",
                                     colors: [PanelTheme.accentAmber, PanelTheme.accentGold],
                                     iconTint: NSColor(calibratedRed: 0.25, green: 0.16, blue: 0.04, alpha: 1))
        volS.onChange = { v in HolidayPlayer.shared.volume = Float(v) }
        volumeSlider = volS
        let volHi = makeLabel("🔊", size: 10, color: PanelTheme.subText)
        volRow.addArrangedSubview(volLo)
        volRow.addArrangedSubview(volS)
        volRow.addArrangedSubview(volHi)
        musicStack.addArrangedSubview(volRow)
        volRow.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true



        // 3B. 圣诞伙伴与场景装饰卡片（驯鹿 + 圣诞老人驾车 + 圣诞树 + 6 位桌面宠伙伴）
        let partyCard = CardView()
        let partyStack = NSStackView()
        partyStack.orientation = .vertical
        partyStack.alignment = .leading
        partyStack.spacing = 13
        partyStack.edgeInsets = NSEdgeInsets(top: 15, left: 10, bottom: 15, right: 10)
        partyStack.translatesAutoresizingMaskIntoConstraints = false
        partyCard.addSubview(partyStack)
        NSLayoutConstraint.activate([
            partyStack.topAnchor.constraint(equalTo: partyCard.topAnchor),
            partyStack.bottomAnchor.constraint(equalTo: partyCard.bottomAnchor),
            partyStack.leadingAnchor.constraint(equalTo: partyCard.leadingAnchor),
            partyStack.trailingAnchor.constraint(equalTo: partyCard.trailingAnchor),
        ])
        let partyHeader = NSStackView()
        partyHeader.orientation = .horizontal
        partyHeader.alignment = .centerY
        let partyTag = makeLabel("驯鹿与雪橇", size: 14, weight: .semibold, color: PanelTheme.accentGold)
        let santaAutoBtn = PillButton(title: "定时飞过时带上圣诞老人", size: 12, weight: .medium,
                                      activeBg: PanelTheme.accentRed.withAlphaComponent(0.38),
                                      showDot: true, radius: 8, height: 25)
        santaAutoBtn.onTap = { [weak self] in self?.toggleSantaWithReindeer() }
        santaPill = santaAutoBtn
        let phSp = NSView()
        phSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        partyHeader.addArrangedSubview(partyTag)
        partyHeader.addArrangedSubview(phSp)
        partyHeader.addArrangedSubview(santaAutoBtn)
        partyStack.addArrangedSubview(partyHeader)
        partyHeader.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        let deerTop = NSStackView()
        deerTop.orientation = .horizontal
        deerTop.spacing = 4.5
        deerTop.alignment = .centerY
        let summonSantaBtn = PillButton(title: "🎅  乘雪橇送礼", size: 12, weight: .semibold,
                                        bg: PanelTheme.accentRed.withAlphaComponent(0.22),
                                        radius: 10, height: 26)
        summonSantaBtn.onTap = { [weak self] in self?.summonSantaNow() }
        let flyBtn = PillButton(title: "🦌  放飞驯鹿", size: 12, weight: .semibold,
                                bg: NSColor(calibratedWhite: 1, alpha: 0.10),
                                radius: 10, height: 26)
        flyBtn.onTap = { [weak self] in self?.flyNow() }
        let jingleBtn = PillButton(title: "🔔  雪橇铃声", size: 12, weight: .medium,
                                   activeBg: PanelTheme.accentGold.withAlphaComponent(0.35),
                                   showDot: true, radius: 10, height: 26)
        jingleBtn.onTap = { [weak self] in self?.toggleJingle() }
        jinglePill = jingleBtn
        let dSpacer = NSView()
        dSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        deerTop.addArrangedSubview(summonSantaBtn)
        deerTop.addArrangedSubview(flyBtn)
        deerTop.addArrangedSubview(dSpacer)
        deerTop.addArrangedSubview(jingleBtn)
        partyStack.addArrangedSubview(deerTop)
        deerTop.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        let rain = PillButton(title: "🎁  召唤圣诞老人", size: 13, weight: .semibold,
                              textColor: NSColor(srgbRed: 0.21, green: 0.13, blue: 0.11, alpha: 1),
                              bg: PanelTheme.accentGold, radius: 11, height: 34)
        rain.onTap = { [weak self] in
            guard let self, !self.stopRequested, !self.hiddenForFullscreen else { return }
            self.summonGiant()
            self.closeSettings()
        }
        let hourly = PillButton(title: "整点礼物雨", size: 12, weight: .medium,
                                activeBg: PanelTheme.accentGold.withAlphaComponent(0.35), showDot: true, radius: 10, height: 26)
        hourly.isSelectedState = hourlyEnabled
        hourly.onTap = { [weak self] in self?.toggleHourly() }
        hourlyButton = hourly
        let sound = PillButton(title: "音效", size: 12, weight: .medium,
                               activeBg: PanelTheme.accentGold.withAlphaComponent(0.35), showDot: true, radius: 10, height: 26)
        sound.isSelectedState = GiftSounds.enabled
        giftAudioButton = sound
        sound.onTap = { [weak self, weak sound] in
            let muted = Cfg.muteEffects
            self?.leaveSilentMode()
            GiftSounds.enabled = muted || !GiftSounds.enabled
            sound?.isSelectedState = GiftSounds.enabled
        }
        let display = PillButton(title: "显示器 ▾", size: 12, radius: 9, height: 28)
        let record = PillButton(title: recorder == nil ? "录屏" : "停止录屏", size: 12,
                                activeBg: .systemRed, radius: 9, height: 28)
        record.toolTip = "录制雪景所在的整块屏幕和系统声音（含通知），不录麦克风。点击面板或右键菜单中的「停止录屏」保存。"
        record.isSelectedState = recorder != nil
        record.onTap = { [weak self] in self?.toggleRecording() }
        recordButton = record
        let row = NSStackView(views: [rain, sound, hourly, NSView(), record, display])
        row.spacing = 9
        row.orientation = .horizontal


        let intervalRow = NSStackView()
        intervalRow.orientation = .horizontal
        intervalRow.spacing = 4
        intervalRow.alignment = .centerY
        let intLbl = makeLabel("飞过间隔", size: 12, color: PanelTheme.subText)
        intLbl.setContentHuggingPriority(.required, for: .horizontal)
        intervalRow.addArrangedSubview(intLbl)
        let intPillsRow = NSStackView()
        intPillsRow.orientation = .horizontal
        intPillsRow.distribution = .fillEqually
        intPillsRow.spacing = 4
        deerIntervalPills.removeAll()
        for (idx, mins) in reindeerOptions.enumerated() {
            let p = PillButton(title: "\(mins)分", size: 12, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentCyan.withAlphaComponent(0.42),
                               radius: 7, height: 25)
            p.onTap = { [weak self] in self?.selectReindeerInterval(idx) }
            intPillsRow.addArrangedSubview(p)
            deerIntervalPills.append(p)
        }
        intervalRow.addArrangedSubview(intPillsRow)
        partyStack.addArrangedSubview(intervalRow)
        intervalRow.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        // 圣诞树开关 + 增加/逐一清除按钮 + 位置选项（Dock / 底部 / 全部）
        let treeTopRow = NSStackView()
        treeTopRow.orientation = .horizontal
        treeTopRow.alignment = .centerY
        treeTopRow.spacing = 4
        let treeLbl = makeLabel("圣诞树", size: 14, weight: .semibold, color: PanelTheme.accentGold)
        let addTreeBtn = PillButton(title: "+ 加树", size: 9, weight: .semibold,
                                    bg: PanelTheme.accentMint.withAlphaComponent(0.28),
                                    radius: 7, height: 25)
        addTreeBtn.onTap = { [weak self] in self?.addTreeNow() }
        let clearTreeBtn = PillButton(title: "清除", size: 9, weight: .medium,
                                      bg: PanelTheme.accentRed.withAlphaComponent(0.26),
                                      radius: 7, height: 25)
        clearTreeBtn.onTap = { [weak self] in self?.clearTreesNow() }
        let tSp = NSView()
        tSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let tSw = ToggleSwitchView()
        tSw.onTint = PanelTheme.accentMint
        tSw.isOn = Cfg.christmasTreesEnabled
        tSw.onTap = { [weak self] in self?.toggleChristmasTrees() }
        treeSwitch = tSw
        treeTopRow.addArrangedSubview(treeLbl)
        treeTopRow.addArrangedSubview(tSp)
        treeTopRow.addArrangedSubview(addTreeBtn)
        treeTopRow.addArrangedSubview(clearTreeBtn)
        treeTopRow.addArrangedSubview(tSw)
        partyStack.addArrangedSubview(treeTopRow)
        treeTopRow.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        let treePosRow = NSStackView()
        treePosRow.orientation = .horizontal
        treePosRow.spacing = 4
        treePosRow.alignment = .centerY
        let posLbl = makeLabel("摆放位置", size: 12, color: PanelTheme.subText)
        posLbl.setContentHuggingPriority(.required, for: .horizontal)
        treePosRow.addArrangedSubview(posLbl)
        let treePillsRow = NSStackView()
        treePillsRow.orientation = .horizontal
        treePillsRow.distribution = .fillEqually
        treePillsRow.spacing = 4
        treePlacementPills.removeAll()
        for (idx, label) in ["Dock", "底部", "全部"].enumerated() {
            let p = PillButton(title: label, size: 12, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentMint.withAlphaComponent(0.45),
                               radius: 7, height: 25)
            p.onTap = { [weak self] in self?.selectChristmasTreePlacement(idx) }
            treePillsRow.addArrangedSubview(p)
            treePlacementPills.append(p)
        }
        treePosRow.addArrangedSubview(treePillsRow)
        partyStack.addArrangedSubview(treePosRow)
        treePosRow.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        // 圣诞伙伴团总开关 + 6 位角色自由留/加增减胶囊（点 − 移出 / 点中切留去 / 点 + 增员）
        let pupRow = NSStackView()
        pupRow.orientation = .horizontal
        pupRow.alignment = .centerY
        pupRow.spacing = 6
        let totalB = Cfg.buddyCounts.reduce(0, +)
        let pupT1 = makeLabel("桌面伙伴（\(totalB)位）", size: 14, weight: .semibold, color: PanelTheme.accentGold)
        buddyHeaderLabel = pupT1
        let pupT2 = makeLabel("Shift ±10，点名字清空。右击伙伴变大，20 次到 2 倍，⌥ 右击复原。", size: 8.5, color: PanelTheme.subText)
        let pupTextCol = NSStackView(views: [pupT1, pupT2])
        pupTextCol.orientation = .vertical
        pupTextCol.alignment = .leading
        pupTextCol.spacing = 5
        let pupSw = ToggleSwitchView()
        pupSw.onTint = PanelTheme.accentGold
        pupSw.isOn = Cfg.dockBuddyEnabled
        pupSw.onTap = { [weak self] in self?.toggleDockBuddy() }
        buddySwitch = pupSw
        let pupSp = NSView()
        pupSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        pupRow.addArrangedSubview(pupTextCol)
        pupRow.addArrangedSubview(pupSp)
        pupRow.addArrangedSubview(pupSw)
        partyStack.addArrangedSubview(pupRow)
        pupRow.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        let buddyRowsStack = NSStackView()
        buddyRowsStack.orientation = .vertical
        buddyRowsStack.spacing = 8
        buddyRowsStack.alignment = .leading
        buddyChips.removeAll()
        let buddyGroups: [[(SnowScene.BuddyKind, String)]] = [
            [(.puppy, "🐶  小狗"), (.penguin, "🐧  企鹅"), (.reindeer, "🦌  麋鹿")],
            [(.gingerbread, "🧁  姜饼人"), (.polarBear, "🐻‍❄️  北极熊"), (.elf, "🧝  精灵")],
        ]
        for group in buddyGroups {
            let row = NSStackView()
            row.orientation = .horizontal
            row.distribution = .fillEqually
            row.spacing = 8
            for (kind, emoji) in group {
                let cnt = Cfg.buddyCounts.indices.contains(kind.rawValue) ? Cfg.buddyCounts[kind.rawValue] : 1
                let chip = BuddyStepperChip(icon: emoji, count: cnt)
                chip.onDelta = { [weak self] delta in self?.adjustBuddy(kind, delta: delta) }
                row.addArrangedSubview(chip)
                buddyChips.append(chip)
            }
            buddyRowsStack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: buddyRowsStack.widthAnchor).isActive = true
        }
        partyStack.addArrangedSubview(buddyRowsStack)
        buddyRowsStack.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true



        let weatherCard = CardView()
        let weatherStack = NSStackView()
        weatherStack.orientation = .vertical
        weatherStack.alignment = .leading
        weatherStack.spacing = 15
        weatherStack.edgeInsets = NSEdgeInsets(top: 14, left: 10, bottom: 14, right: 10)
        weatherStack.translatesAutoresizingMaskIntoConstraints = false
        weatherCard.addSubview(weatherStack)
        NSLayoutConstraint.activate([
            weatherStack.topAnchor.constraint(equalTo: weatherCard.topAnchor),
            weatherStack.bottomAnchor.constraint(equalTo: weatherCard.bottomAnchor),
            weatherStack.leadingAnchor.constraint(equalTo: weatherCard.leadingAnchor),
            weatherStack.trailingAnchor.constraint(equalTo: weatherCard.trailingAnchor),
        ])
        weatherStack.addArrangedSubview(makeLabel("雪与风", size: 14, weight: .semibold, color: PanelTheme.accentGold))

        let (sfRow, sfSlider, sfBadge) = sliderRow(
            title: "下雪强度", min: 40, max: 950, value: Double(Cfg.targetFlakes),
            leftHint: "微雪", rightHint: "暴雪",
            symbol: "snowflake",
            colors: [NSColor(calibratedRed: 0.36, green: 0.68, blue: 0.90, alpha: 1),
                     NSColor(calibratedRed: 0.78, green: 0.90, blue: 0.98, alpha: 1)],
            iconTint: NSColor(calibratedRed: 0.14, green: 0.34, blue: 0.68, alpha: 1),
            hasSnow: true
        ) { [weak self] v in self?.applySnowfall(v) }
        snowfallSlider = sfSlider; snowfallBadge = sfBadge
        weatherStack.addArrangedSubview(sfRow)

        let (fszRow, fszSlider, fszBadge) = sliderRow(
            title: "雪花大小", min: 0.55, max: 1.65, value: Double(Cfg.flakeSizeScale),
            leftHint: "细雪", rightHint: "鹅毛",
            symbol: "circle.hexagongrid.fill",
            colors: [PanelTheme.accentViolet, PanelTheme.accentCyan],
            iconTint: NSColor(calibratedRed: 0.22, green: 0.26, blue: 0.64, alpha: 1)
        ) { [weak self] v in self?.applyFlakeSize(v) }
        flakeSizeSlider = fszSlider; flakeSizeBadge = fszBadge
        weatherStack.addArrangedSubview(fszRow)

        let (wdRow, wdSlider, wdBadge) = sliderRow(
            title: "风力风向", min: -1.0, max: 1.0, value: Double(Cfg.windBias),
            leftHint: "← 左风", rightHint: "右风 →",
            symbol: "wind",
            colors: [PanelTheme.accentMint, PanelTheme.accentCyan],
            iconTint: NSColor(calibratedRed: 0.08, green: 0.42, blue: 0.52, alpha: 1),
            centered: true
        ) { [weak self] v in self?.applyWind(v) }
        windSlider = wdSlider; windBadge = wdBadge
        weatherStack.addArrangedSubview(wdRow)

        let (ddRow, ddSlider, ddBadge) = sliderRow(
            title: "积雪厚度", min: 10, max: 48, value: Double(Cfg.driftDepth),
            leftHint: "薄霜", rightHint: "深雪",
            symbol: "mountain.2.fill",
            colors: [NSColor(calibratedRed: 0.62, green: 0.80, blue: 0.96, alpha: 1), .white],
            iconTint: NSColor(calibratedRed: 0.14, green: 0.30, blue: 0.60, alpha: 1)
        ) { [weak self] v in self?.applyDrift(v) }
        driftSlider = ddSlider; driftBadge = ddBadge
        weatherStack.addArrangedSubview(ddRow)

        for r in [sfRow, fszRow, wdRow, ddRow] {
            r.widthAnchor.constraint(equalTo: weatherStack.widthAnchor, constant: -20).isActive = true
        }


        // 铲雪小推车自定义卡片（4 款圣诞涂装 + 推车速度 + 清扫间隔）
        let plowCard = CardView()
        let plowStack = NSStackView()
        plowStack.orientation = .vertical
        plowStack.alignment = .leading
        plowStack.spacing = 13
        plowStack.edgeInsets = NSEdgeInsets(top: 14, left: 10, bottom: 14, right: 10)
        plowStack.translatesAutoresizingMaskIntoConstraints = false
        plowCard.addSubview(plowStack)
        NSLayoutConstraint.activate([
            plowStack.topAnchor.constraint(equalTo: plowCard.topAnchor),
            plowStack.bottomAnchor.constraint(equalTo: plowCard.bottomAnchor),
            plowStack.leadingAnchor.constraint(equalTo: plowCard.leadingAnchor),
            plowStack.trailingAnchor.constraint(equalTo: plowCard.trailingAnchor),
        ])
        let plowHeader = NSStackView()
        plowHeader.orientation = .horizontal
        plowHeader.alignment = .centerY
        let plowTitle = makeLabel("铲雪车", size: 14, weight: .semibold, color: PanelTheme.accentGold)
        let previewBtn = PillButton(title: "实时预览", size: 9.2, weight: .medium,
                                    activeBg: PanelTheme.accentMint.withAlphaComponent(0.28),
                                    showDot: true, radius: 8, height: 19)
        previewBtn.onTap = { [weak self] in self?.togglePlowLivePreview() }
        plowPreviewPill = previewBtn
        let plSp = NSView()
        plSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        plowHeader.addArrangedSubview(plowTitle)
        plowHeader.addArrangedSubview(plSp)
        let dispatch = PillButton(title: "立即铲雪", size: 12, weight: .semibold,
                                  textColor: .black, bg: PanelTheme.accentGold, radius: 9, height: 26)
        dispatch.onTap = { [weak self] in self?.sweepNow() }
        manualPlow = dispatch
        plowHeader.spacing = 6
        plowHeader.addArrangedSubview(previewBtn)
        plowHeader.addArrangedSubview(dispatch)
        plowStack.addArrangedSubview(plowHeader)
        plowHeader.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        let plowStylesRow = NSStackView()
        plowStylesRow.orientation = .horizontal
        plowStylesRow.distribution = .fillEqually
        plowStylesRow.spacing = 5
        let plowDefs: [(String, [NSColor], NSColor)] = [
            ("经典黄", [NSColor(calibratedRed: 0.96, green: 0.72, blue: 0.14, alpha: 1), .black], PanelTheme.accentGold),
            ("圣诞红", [NSColor(calibratedRed: 0.84, green: 0.14, blue: 0.18, alpha: 1), .white], PanelTheme.accentRed),
            ("姜饼糖", [NSColor(calibratedRed: 0.64, green: 0.36, blue: 0.18, alpha: 1), NSColor(calibratedRed: 0.95, green: 0.25, blue: 0.30, alpha: 1), .white], PanelTheme.accentMint),
            ("冰晶雪", [NSColor(calibratedRed: 0.38, green: 0.74, blue: 0.98, alpha: 1), .white], PanelTheme.accentCyan),
        ]
        plowStylePills.removeAll()
        for (idx, item) in plowDefs.enumerated() {
            let p = PresetPill(title: item.0, dots: item.1, activeColor: item.2)
            p.onTap = { [weak self] in self?.selectPlowStyle(idx) }
            plowStylesRow.addArrangedSubview(p)
            plowStylePills.append(p)
        }
        plowStack.addArrangedSubview(plowStylesRow)
        plowStylesRow.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        let (psRow, psSlider, psBadge) = sliderRow(
            title: "推车速度", min: 0.5, max: 2.2, value: Double(Cfg.plowSpeedScale),
            leftHint: "悠闲", rightHint: "疾风",
            symbol: {
                if #available(macOS 14.0, *) { return "gauge.with.dots.needle.67percent" }
                return "speedometer"
            }(),
            colors: [PanelTheme.accentRed, PanelTheme.accentGold],
            iconTint: NSColor(calibratedRed: 0.55, green: 0.16, blue: 0.10, alpha: 1)
        ) { [weak self] v in self?.applyPlowSpeed(v) }
        plowSpeedSlider = psSlider; plowSpeedBadge = psBadge
        plowStack.addArrangedSubview(psRow)
        psRow.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        psRow.heightAnchor.constraint(equalToConstant: 54).isActive = true
        let sweepRow = NSStackView()
        sweepRow.orientation = .horizontal
        sweepRow.spacing = 4
        sweepRow.alignment = .centerY
        let swLbl = makeLabel("自动间隔", size: 9.5, color: PanelTheme.subText)
        swLbl.setContentHuggingPriority(.required, for: .horizontal)
        sweepRow.addArrangedSubview(swLbl)
        let swPillsRow = NSStackView()
        swPillsRow.orientation = .horizontal
        swPillsRow.distribution = .fillEqually
        swPillsRow.spacing = 4
        sweepIntervalPills.removeAll()
        for (idx, mins) in sweepOptions.enumerated() {
            let p = PillButton(title: "\(mins)分", size: 9.5, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentGold.withAlphaComponent(0.45),
                               radius: 7, height: 19)
            p.onTap = { [weak self] in self?.selectSweepInterval(idx) }
            swPillsRow.addArrangedSubview(p)
            sweepIntervalPills.append(p)
        }
        sweepRow.addArrangedSubview(swPillsRow)
        plowStack.addArrangedSubview(sweepRow)
        sweepRow.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true



        let status = makeLabel("距定时出车", size: 11, color: PanelTheme.subText)
        let time = makeLabel("00:00", size: 12, weight: .semibold, color: PanelTheme.accentGold)
        time.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        let info = group([status, NSView(), time])
        let bar = NSProgressIndicator()
        bar.style = .bar
        bar.isIndeterminate = false
        bar.minValue = 0
        bar.maxValue = 1
        bar.controlSize = .small
        bar.toolTip = "积雪堆满时会提前出车"
        plowStatus = status
        plowTime = time
        plowProgress = bar
        for item in [info, bar] as [NSView] {
            plowStack.addArrangedSubview(item)
            item.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true
        }

        // 顶部彩灯 + 全屏设置卡片
        let garlandCard = CardView()
        let garlandStack = NSStackView()
        garlandStack.orientation = .vertical
        garlandStack.alignment = .leading
        garlandStack.spacing = 14
        garlandStack.edgeInsets = NSEdgeInsets(top: 14, left: 10, bottom: 14, right: 10)
        garlandStack.translatesAutoresizingMaskIntoConstraints = false
        garlandCard.addSubview(garlandStack)
        NSLayoutConstraint.activate([
            garlandStack.topAnchor.constraint(equalTo: garlandCard.topAnchor),
            garlandStack.bottomAnchor.constraint(equalTo: garlandCard.bottomAnchor),
            garlandStack.leadingAnchor.constraint(equalTo: garlandCard.leadingAnchor),
            garlandStack.trailingAnchor.constraint(equalTo: garlandCard.trailingAnchor),
        ])

        let gHeader = NSStackView()
        gHeader.orientation = .horizontal
        gHeader.alignment = .centerY
        let gTitle = makeLabel("屋檐彩灯", size: 14, weight: .semibold, color: PanelTheme.accentGold)
        let gSpacer = NSView()
        gSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let gSwitch = ToggleSwitchView()
        gSwitch.onTint = PanelTheme.accentGold
        gSwitch.isOn = Cfg.garlandsEnabled
        gSwitch.onTap = { [weak self] in self?.toggleGarlands() }
        garlandSwitch = gSwitch
        gHeader.addArrangedSubview(gTitle)
        gHeader.addArrangedSubview(gSpacer)
        gHeader.addArrangedSubview(gSwitch)
        garlandStack.addArrangedSubview(gHeader)
        gHeader.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true

        let presetsRow = NSStackView()
        presetsRow.orientation = .horizontal
        presetsRow.distribution = .fillEqually
        presetsRow.spacing = 5
        let presetDefs: [(String, [NSColor])] = [
            ("经典", [.systemRed, .systemYellow, .systemGreen, .systemBlue]),
            ("暖光", [NSColor(calibratedRed: 1, green: 0.85, blue: 0.5, alpha: 1),
                    NSColor(calibratedRed: 1, green: 0.72, blue: 0.3, alpha: 1),
                    NSColor(calibratedRed: 1, green: 0.92, blue: 0.7, alpha: 1)]),
            ("冰晶", [NSColor(calibratedRed: 0.6, green: 0.86, blue: 1, alpha: 1),
                    NSColor(calibratedRed: 0.35, green: 0.68, blue: 1, alpha: 1),
                    .white]),
            ("糖果", [.systemPink, .systemMint, .systemRed, .white]),
        ]
        presetPills.removeAll()
        for (idx, item) in presetDefs.enumerated() {
            let pill = PresetPill(title: item.0, dots: item.1, activeColor: PanelTheme.accentCyan)
            pill.onTap = { [weak self] in self?.selectGarlandPreset(idx) }
            presetsRow.addArrangedSubview(pill)
            presetPills.append(pill)
        }
        garlandStack.addArrangedSubview(presetsRow)
        presetsRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true

        let (twRow, twSlider, twBadge) = sliderRow(
            title: "闪烁频率", min: 0.0, max: 1.0, value: Double(Cfg.garlandTwinkle),
            leftHint: "慢呼吸", rightHint: "派对",
            symbol: "sparkles",
            colors: [NSColor(calibratedRed: 0.98, green: 0.52, blue: 0.24, alpha: 1), PanelTheme.accentGold],
            iconTint: NSColor(calibratedRed: 0.55, green: 0.24, blue: 0.04, alpha: 1)
        ) { [weak self] v in self?.applyTwinkle(v) }
        twinkleSlider = twSlider; twinkleBadge = twBadge
        garlandStack.addArrangedSubview(twRow)
        twRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true

        let fsRow = NSStackView()
        fsRow.orientation = .horizontal
        fsRow.alignment = .centerY
        fsRow.spacing = 6
        let fsT1 = makeLabel("🎬 全屏上方下雪", size: 10.5, weight: .semibold)
        let fsT2 = makeLabel("关掉看视频更省电", size: 8.5, color: PanelTheme.subText)
        let fsTextCol = NSStackView(views: [fsT1, fsT2])
        fsTextCol.orientation = .vertical
        fsTextCol.alignment = .leading
        fsTextCol.spacing = 0.5
        let fsSw = ToggleSwitchView()
        fsSw.onTint = PanelTheme.accentCyan
        fsSw.isOn = Cfg.showOverFullscreen
        fsSw.onTap = { [weak self] in self?.toggleShowOverFullscreen() }
        fullscreenSwitch = fsSw
        let fsSp = NSView()
        fsSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        fsRow.addArrangedSubview(fsTextCol)
        fsRow.addArrangedSubview(fsSp)
        display.toolTip = "选择雪景和屏保所在的显示器"
        display.onTap = { [weak self, weak display] in
            guard let display else { return }
            self?.displayMenu().popUp(positioning: nil, at: .zero, in: display)
        }

        fsRow.addArrangedSubview(fsSw)
        garlandStack.addArrangedSubview(fsRow)
        fsRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true

        // Dock 放大是否震落积雪与雪球开关（默认关闭，防止鼠标轻触 Dock 误震落雪球）
        let ddDockRow = NSStackView()
        ddDockRow.orientation = .horizontal
        ddDockRow.alignment = .centerY
        ddDockRow.spacing = 6
        let ddt1 = makeLabel("🧲 Dock 放大震落积雪", size: 10.5, weight: .semibold)
        let ddt2 = makeLabel("关闭后触碰 Dock 不掉雪球", size: 8.5, color: PanelTheme.subText)
        let ddCol = NSStackView(views: [ddt1, ddt2])
        ddCol.orientation = .vertical
        ddCol.alignment = .leading
        ddCol.spacing = 0.5
        let ddSw = ToggleSwitchView()
        ddSw.onTint = PanelTheme.accentViolet
        ddSw.isOn = Cfg.dockHoverDropSnow
        ddSw.onTap = { [weak self] in self?.toggleDockHoverDropSnow() }
        dockDropSwitch = ddSw
        let ddSp = NSView()
        ddSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        ddDockRow.addArrangedSubview(ddCol)
        ddDockRow.addArrangedSubview(ddSp)
        ddDockRow.addArrangedSubview(ddSw)
        garlandStack.addArrangedSubview(ddDockRow)
        ddDockRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true



        // 桌面设置与屏保
        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.alignment = .centerY
        footer.spacing = 7
        let batBtn = PillButton(title: "🍃 省电模式", size: 10, weight: .medium,
                                activeBg: PanelTheme.accentMint.withAlphaComponent(0.32),
                                showDot: true, radius: 12, height: 23)
        batBtn.onTap = { [weak self] in self?.toggleSaveBattery() }
        batteryPill = batBtn

        let logBtn = PillButton(title: "⏻ 开机自启", size: 10, weight: .medium,
                                activeBg: PanelTheme.accentMint.withAlphaComponent(0.32),
                                showDot: true, radius: 12, height: 23)
        logBtn.onTap = { [weak self] in self?.toggleLogin() }
        loginPill = logBtn

        let saverBtn = PillButton(title: "🎄 圣诞屏保", size: 10, weight: .semibold,
                                  bg: PanelTheme.accentViolet.withAlphaComponent(0.34),
                                  radius: 12, height: 23)
        saverBtn.onTap = { [weak self] in self?.startAuroraScreensaverNow() }

        let idleBtn = PillButton(title: "⏱ 关", size: 9.5, weight: .medium,
                                 activeBg: PanelTheme.accentCyan.withAlphaComponent(0.32),
                                 showDot: true, radius: 12, height: 23)
        idleBtn.onTap = { [weak self] in self?.cycleScreensaverIdle() }
        saverIdlePill = idleBtn

        let axBtn = PillButton(title: "🎯 精确贴合 Dock（去授权）", size: 10, weight: .semibold,
                               textColor: NSColor(calibratedWhite: 0.08, alpha: 1.0),
                               bg: PanelTheme.accentGold.withAlphaComponent(0.95),
                               activeBg: PanelTheme.accentMint.withAlphaComponent(0.26),
                               showDot: true, radius: 12, height: 23)
        axBtn.onTap = { [weak self] in
            guard let self = self else { return }
            if self.scene.dockTracker.refreshTrust() {
                self.scene.dockAcc = 1.0
                self.refreshSettingsView()
            } else {
                self.scene.dockTracker.requestTrustAndOpenSettings()
                self.closeSettings()
            }
        }
        axPill = axBtn

        let tipTf = makeLabel("拖动雪球叠三层可成雪人 · 点击小狗互动", size: 9.5, color: PanelTheme.subText)
        tipLabel = tipTf

        let fSp = NSView()
        fSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        footer.addArrangedSubview(batBtn)
        footer.addArrangedSubview(logBtn)
        footer.addArrangedSubview(saverBtn)
        footer.addArrangedSubview(idleBtn)
        footer.addArrangedSubview(fSp)
        footer.addArrangedSubview(tipTf)
        footer.addArrangedSubview(axBtn)
        let actions = group([bAct, wAct, dAct, pAct], equal: true)
        let switches = group([wTog, dTog, bTog, pTog], equal: true)
        let night = group([weatherCard, musicCard], equal: true)
        night.alignment = .top
        let desk = group([plowCard, garlandCard], equal: true)
        desk.alignment = .top
        let stats = group([makeLabel("今日落雪 · 雪人 · 出车", size: 11, color: PanelTheme.subText), NSView(), chipRow])
        pages = [group([night, actions], vertical: true), group([partyCard], vertical: true),
                 group([switches, desk, footer, stats], vertical: true)]
        for page in pages {
            page.wantsLayer = true
            page.widthAnchor.constraint(equalToConstant: contentWidth).isActive = true
        }
        refreshSettingsView()
        let pageHeight = pages.map { $0.fittingSize.height }.max() ?? 0
        for page in pages {
            page.heightAnchor.constraint(greaterThanOrEqualToConstant: pageHeight).isActive = true
        }
        activePage = 0
        panelRoot = root
        root.addArrangedSubview(pages[0])
        root.addArrangedSubview(row)
        row.widthAnchor.constraint(equalToConstant: contentWidth).isActive = true

        return outer
    }

    // MARK: - 控件状态同步

    func refreshSettingsView() {
        if stopRequested {
            statusBadgeLabel?.stringValue = "已暂停"
            statusDot?.layer?.backgroundColor = NSColor.systemGray.cgColor
            pausePill?.setTitle("▶ 继续")
            pausePill?.isSelectedState = true
        } else if hiddenForFullscreen {
            statusBadgeLabel?.stringValue = "全屏省电中"
            statusDot?.layer?.backgroundColor = PanelTheme.accentGold.cgColor
            pausePill?.setTitle("⏸ 暂停")
            pausePill?.isSelectedState = false
        } else {
            statusBadgeLabel?.stringValue = "正在飘雪"
            statusDot?.layer?.backgroundColor = PanelTheme.accentMint.cgColor
            pausePill?.setTitle("⏸ 暂停")
            pausePill?.isSelectedState = false
        }

        winToggle?.isOn = Cfg.snowOnWindows
        dockToggle?.isOn = Cfg.snowOnDock
        plowToggle?.isOn = Cfg.autoClear
        ballsToggle?.isOn = Cfg.snowballsEnabled

        snowfallSlider?.doubleValue = Double(Cfg.targetFlakes)
        snowfallBadge?.stringValue = " \(snowfallLabel(Cfg.targetFlakes)) "

        flakeSizeSlider?.doubleValue = Double(Cfg.flakeSizeScale)
        flakeSizeBadge?.stringValue = " \(flakeSizeLabel(Cfg.flakeSizeScale)) "

        windSlider?.doubleValue = Double(Cfg.windBias)
        windBadge?.stringValue = " \(windLabel(Cfg.windBias)) "

        driftSlider?.doubleValue = Double(Cfg.driftDepth)
        driftBadge?.stringValue = " \(Int(round(Cfg.driftDepth))) pt "

        for (idx, pill) in plowStylePills.enumerated() {
            pill.isSelectedState = (idx == Cfg.plowStyle)
        }
        plowPreviewPill?.isSelectedState = Cfg.plowLivePreview
        plowSpeedSlider?.doubleValue = Double(Cfg.plowSpeedScale)
        plowSpeedBadge?.stringValue = String(format: " %.1fx ", Cfg.plowSpeedScale)

        garlandSwitch?.isOn = Cfg.garlandsEnabled
        for (idx, pill) in presetPills.enumerated() {
            pill.isSelectedState = (idx == Cfg.garlandPreset)
        }
        twinkleSlider?.doubleValue = Double(Cfg.garlandTwinkle)
        twinkleBadge?.stringValue = " \(twinkleLabel(Cfg.garlandTwinkle)) "

        jinglePill?.isSelectedState = Cfg.jingle
        santaPill?.isSelectedState = Cfg.santaWithReindeer
        for (idx, pill) in sweepIntervalPills.enumerated() {
            pill.isSelectedState = (CGFloat(sweepOptions[idx] * 60) == Cfg.sweepInterval)
        }
        for (idx, pill) in deerIntervalPills.enumerated() {
            pill.isSelectedState = (CGFloat(reindeerOptions[idx] * 60) == Cfg.reindeerInterval)
        }
        treeSwitch?.isOn = Cfg.christmasTreesEnabled
        for (idx, pill) in treePlacementPills.enumerated() {
            pill.isSelectedState = (idx == Cfg.christmasTreePlacement)
        }
        buddySwitch?.isOn = Cfg.dockBuddyEnabled
        refreshBuddyUI()
        dockDropSwitch?.isOn = Cfg.dockHoverDropSnow
        fullscreenSwitch?.isOn = Cfg.showOverFullscreen

        let trusted = scene.dockTracker.refreshTrust()
        let needDockAX = (Cfg.snowOnDock || Cfg.christmasTreesEnabled || Cfg.dockBuddyEnabled)
        axPill?.isHidden = !needDockAX
        tipLabel?.isHidden = needDockAX
        if trusted || !scene.dockIsEstimated {
            axPill?.setTitle("✅ 精确贴合 Dock 已开启")
            axPill?.setTextColor(PanelTheme.titleText)
            axPill?.isSelectedState = true
        } else {
            axPill?.setTitle("🎯 精确贴合 Dock（去授权）")
            axPill?.setTextColor(NSColor(calibratedWhite: 0.08, alpha: 1.0))
            axPill?.isSelectedState = false
        }

        batteryPill?.isSelectedState = Cfg.saveBattery
        loginPill?.isSelectedState = loginEnabled()
        refreshMoodButtons()
        refreshMusicUI()
        refreshStatsLabels()
    }

    func rebuildTrackList() {
        guard let list = trackList else { return }
        trackRowViews.forEach { $0.removeFromSuperview() }
        trackRowViews.removeAll()
        lastShownTrack = nil
        let tracks = HolidayPlayer.shared.tracks
        list.setFrameSize(NSSize(width: list.frame.width, height: CGFloat(tracks.count) * 32 - 4))
        for (idx, track) in tracks.enumerated() {
            let prefix = track.isBuiltIn ? "\(idx + 1)." : "♫"
            let row = PillButton(title: "\(prefix)  \(track.title)", size: 11, weight: .medium,
                                 bg: .clear, activeBg: PanelTheme.accentCyan.withAlphaComponent(0.16),
                                 showDot: true, radius: 7, height: 28)
            row.layer?.borderWidth = 0
            row.toolTip = track.title
            row.onTap = { HolidayPlayer.shared.playTrack(at: idx) }
            list.addSubview(row)
            NSLayoutConstraint.activate([
                row.topAnchor.constraint(equalTo: list.topAnchor, constant: CGFloat(idx) * 32),
                row.leadingAnchor.constraint(equalTo: list.leadingAnchor),
                row.trailingAnchor.constraint(equalTo: list.trailingAnchor, constant: -6)
            ])
            trackRowViews.append(row)
        }
    }

    func refreshMusicUI() {
        let p = HolidayPlayer.shared
        let track = p.currentTrack
        trackTitleLabel?.stringValue = track.title
        trackSubLabel?.stringValue = p.playbackError ?? (p.isPlaying ? "正在播放 · \(track.subtitle)" : track.subtitle)
        trackSubLabel?.textColor = p.playbackError == nil ? PanelTheme.subText : PanelTheme.accentRed
        playPausePill?.setTitle(p.isPlaying ? "⏸" : "▶")
        playPausePill?.isSelectedState = p.isPlaying
        shufflePill?.isSelectedState = p.isShuffle
        volumeSlider?.doubleValue = Double(p.volume)
        if trackRowViews.count != p.tracks.count { rebuildTrackList() }
        guard lastShownTrack != p.currentIndex else { return }
        if let old = lastShownTrack, trackRowViews.indices.contains(old) { trackRowViews[old].isSelectedState = false }
        lastShownTrack = p.currentIndex
        trackRowViews[p.currentIndex].isSelectedState = true
        trackList?.scrollToVisible(NSRect(x: 0, y: CGFloat(p.currentIndex) * 32, width: 1, height: 28))
    }

    func refreshStatsLabels() {
        let plowTitle: String
        if scene.cleanupActive { plowTitle = "铲雪中…" }
        else if stopRequested || scene.isPaused { plowTitle = "已暂停" }
        else if hiddenForFullscreen { plowTitle = "全屏隐藏" }
        else { plowTitle = "立即铲雪" }
        manualPlow?.setTitle(plowTitle)
        quickPlow?.setTitle("🚜  " + plowTitle)
        let elapsed = max(0, scene.t - scene.lastSweepT)
        let left = max(0,Int(ceil(Cfg.sweepInterval - elapsed)))
        let suspended = stopRequested || scene.isPaused || hiddenForFullscreen || scene.hasFullscreenApp
        if scene.cleanupActive {
            plowStatus?.stringValue = "正在清理积雪"
            let truck = scene.sweepers.first
            let progress = 1 - min(1,max(0,(truck?.node.position.x ?? 0) / max(scene.size.width,1)))
            plowTime?.stringValue = "\(Int(progress * 100))%"
            plowProgress?.doubleValue = Double(progress)
        } else {
            plowStatus?.stringValue = !Cfg.autoClear ? "手动模式" : (suspended ? "自动铲雪暂停" : "距定时出车")
            plowTime?.stringValue = Cfg.autoClear ? String(format:"%02d:%02d",left/60,left%60) : "自动铲雪已关闭"
            plowProgress?.doubleValue = Cfg.autoClear ? Double(min(1, elapsed / Cfg.sweepInterval)) : 0
        }
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        flakesStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.flakesToday)) ?? "\(Stats.shared.flakesToday)"
        snowmenStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.snowmenBuilt)) ?? "\(Stats.shared.snowmenBuilt)"
        tripsStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.plowTrips)) ?? "\(Stats.shared.plowTrips)"
    }

    private func snowfallLabel(_ n: Int) -> String {
        switch n {
        case ..<140: return "微雪"
        case ..<280: return "小雪"
        case ..<460: return "中雪"
        case ..<700: return "大雪"
        default: return "暴雪"
        }
    }

    private func flakeSizeLabel(_ s: CGFloat) -> String {
        switch s {
        case ..<0.75: return "细雪"
        case ..<0.95: return "轻盈"
        case ..<1.18: return "适中"
        case ..<1.42: return "蓬松"
        default: return "鹅毛"
        }
    }

    private func windLabel(_ w: CGFloat) -> String {
        if abs(w) < 0.08 { return "无风" }
        let dir = w < 0 ? "左风" : "右风"
        return abs(w) > 0.55 ? "强\(dir)" : dir
    }

    private func twinkleLabel(_ t: CGFloat) -> String {
        switch t {
        case ..<0.25: return "慢呼吸"
        case ..<0.55: return "微暖"
        case ..<0.80: return "欢快"
        default: return "派对"
        }
    }

    // MARK: - 交互动作

    func applySnowfall(_ v: Double) {
        let oldSpeed = Cfg.fallSpeed
        Cfg.targetFlakes = Int(round(v))
        snowfallBadge?.stringValue = " \(snowfallLabel(Cfg.targetFlakes)) "
        scene.rescaleFlakeSpeeds(from: oldSpeed, to: Cfg.fallSpeed)
    }

    func applyFlakeSize(_ v: Double) {
        Cfg.flakeSizeScale = CGFloat(v)
        flakeSizeBadge?.stringValue = " \(flakeSizeLabel(Cfg.flakeSizeScale)) "
    }

    func applyWind(_ raw: Double) {
        var v = CGFloat(raw)
        if abs(v) < 0.05 { v = 0; windSlider?.doubleValue = 0 }
        Cfg.windBias = v
        windBadge?.stringValue = " \(windLabel(v)) "
    }

    func applyDrift(_ v: Double) {
        Cfg.driftDepth = CGFloat(round(v))
        driftBadge?.stringValue = " \(Int(Cfg.driftDepth)) pt "
        scene.syncDriftDepth()
    }

    func applyTwinkle(_ v: Double) {
        Cfg.garlandTwinkle = CGFloat(v)
        twinkleBadge?.stringValue = " \(twinkleLabel(Cfg.garlandTwinkle)) "
    }

    func applyPlowSpeed(_ v: Double) {
        Cfg.plowSpeedScale = CGFloat(v)
        plowSpeedBadge?.stringValue = String(format: " %.1fx ", Cfg.plowSpeedScale)
        if Cfg.plowLivePreview && !scene.isPaused {
            scene.updatePlowSpeedLive(spawnIfIdle: false)
            speedPreviewTimer?.invalidate()
            speedPreviewTimer = Timer.scheduledTimer(withTimeInterval: 0.32, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self = self, Cfg.plowLivePreview, !self.scene.isPaused else { return }
                    self.scene.updatePlowSpeedLive(spawnIfIdle: true)
                    self.refreshStatsLabels()
                }
            }
        }
    }

    func addTreeNow() {
        guard !scene.isPaused else { return }
        scene.addExtraTree()
        treeSwitch?.isOn = true
    }

    func clearTreesNow() {
        scene.clearTreesOneByOne()
    }

    func toggleDockHoverDropSnow() {
        Cfg.dockHoverDropSnow.toggle()
        dockDropSwitch?.isOn = Cfg.dockHoverDropSnow
    }

    func startAuroraScreensaverNow() {
        closeSettings()
        auroraSaver.start()
    }

    private func idleLabel(_ sec: Int) -> String {
        if sec <= 0 { return "⏱ 关" }
        return sec < 60 ? "⏱ \(sec)秒" : "⏱ \(sec / 60)分"
    }

    func cycleScreensaverIdle() {
        let options = [0, 30, 60, 180, 300, 600]
        let idx = options.firstIndex(of: Cfg.screensaverIdleSeconds) ?? 0
        Cfg.screensaverIdleSeconds = options[(idx + 1) % options.count]
        if Cfg.screensaverIdleSeconds > 0 {
            awayDelay = Cfg.screensaverIdleSeconds
            selectMood(.away)
        } else if mood == .away {
            leaveSilentMode()
        }
    }

    func selectPlowStyle(_ idx: Int) {
        Cfg.plowStyle = max(0, min(3, idx))
        for (i, pill) in plowStylePills.enumerated() { pill.isSelectedState = (i == Cfg.plowStyle) }
        if Cfg.plowLivePreview && !scene.isPaused {
            scene.previewPlowStyle()
            refreshStatsLabels()
        }
    }

    func togglePlowLivePreview() {
        Cfg.plowLivePreview.toggle()
        plowPreviewPill?.isSelectedState = Cfg.plowLivePreview
    }

    func toggleSantaWithReindeer() {
        Cfg.santaWithReindeer.toggle()
        santaPill?.isSelectedState = Cfg.santaWithReindeer
    }

    func toggleChristmasTrees() {
        Cfg.christmasTreesEnabled.toggle()
        treeSwitch?.isOn = Cfg.christmasTreesEnabled
        scene.setChristmasTrees(Cfg.christmasTreesEnabled, placement: Cfg.christmasTreePlacement)
    }

    func selectChristmasTreePlacement(_ idx: Int) {
        Cfg.christmasTreePlacement = max(0, min(2, idx))
        if !Cfg.christmasTreesEnabled {
            Cfg.christmasTreesEnabled = true
            treeSwitch?.isOn = true
        }
        for (i, pill) in treePlacementPills.enumerated() {
            pill.isSelectedState = (i == Cfg.christmasTreePlacement)
        }
        scene.setChristmasTrees(Cfg.christmasTreesEnabled, placement: Cfg.christmasTreePlacement)
    }

    func refreshBuddyUI() {
        let activeTotal = Cfg.dockBuddyEnabled ? Cfg.buddyCounts.reduce(0, +) : 0
        buddyHeaderLabel?.stringValue = "桌面伙伴（\(activeTotal)位）"
        buddySwitch?.isOn = Cfg.dockBuddyEnabled
        for (idx, chip) in buddyChips.enumerated() where Cfg.buddyCounts.indices.contains(idx) {
            chip.count = Cfg.dockBuddyEnabled ? Cfg.buddyCounts[idx] : 0
        }
    }

    func adjustBuddy(_ kind: SnowScene.BuddyKind, delta: Int) {
        scene.adjustBuddyCount(kind: kind, delta: delta)
        refreshBuddyUI()
    }

    func toggleDockBuddy() {
        Cfg.dockBuddyEnabled.toggle()
        scene.setDockBuddyEnabled(Cfg.dockBuddyEnabled)
        refreshBuddyUI()
    }

    private func activateApp() {
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func showMusicCredits() {
        closeSettings()
        let alert = NSAlert()
        alert.messageText = "内置圣诞配乐与开源鸣谢"
        alert.informativeText = HolidayPlayer.creditsText
        alert.addButton(withTitle: "好的")
        activateApp()
        alert.runModal()
    }

    func toggleShuffle() {
        HolidayPlayer.shared.isShuffle.toggle()
        shufflePill?.isSelectedState = HolidayPlayer.shared.isShuffle
    }

    func importLocalMusic() {
        closeSettings()
        let panel = NSOpenPanel()
        panel.title = "选择本地圣诞歌曲（MP3 / M4A / WAV）"
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.mp3, .mpeg4Audio, .wav, .aiff, .audio]
        activateApp()
        panel.begin { [weak self] res in
            if res == .OK && !panel.urls.isEmpty {
                HolidayPlayer.shared.addLocalFiles(panel.urls)
                self?.openSettings()
            }
        }
    }

    func toggleGarlands() {
        Cfg.garlandsEnabled.toggle()
        garlandSwitch?.isOn = Cfg.garlandsEnabled
        scene.rebuildGarlands()
    }

    func selectGarlandPreset(_ idx: Int) {
        Cfg.garlandPreset = idx
        if !Cfg.garlandsEnabled {
            Cfg.garlandsEnabled = true
            garlandSwitch?.isOn = true
        }
        for (i, pill) in presetPills.enumerated() { pill.isSelectedState = (i == idx) }
        scene.rebuildGarlands()
    }

    func toggleSnowOnWindows() {
        let next = !Cfg.snowOnWindows
        scene.setSnowOnWindows(next)
        winToggle?.isOn = next
    }

    func toggleSnowOnDock() {
        let next = !Cfg.snowOnDock
        scene.setSnowOnDock(next)
        dockToggle?.isOn = next
        refreshSettingsView()
    }

    func toggleAutoClear() {
        Cfg.autoClear.toggle()
        plowToggle?.isOn = Cfg.autoClear
        refreshStatsLabels()
    }

    func toggleSnowballs() {
        Cfg.snowballsEnabled.toggle()
        ballsToggle?.isOn = Cfg.snowballsEnabled
    }

    func buildSnowmanNow() {
        guard !scene.isPaused else { return }
        scene.buildRandomSnowman()
        refreshStatsLabels()
    }

    func shakeItOffNow() {
        guard !scene.isPaused else { return }
        scene.shakeItOff()
    }

    func snowBurstNow() {
        guard !scene.isPaused else { return }
        scene.snowBurst()
    }

    func selectSweepInterval(_ idx: Int) {
        guard sweepOptions.indices.contains(idx) else { return }
        Cfg.sweepInterval = CGFloat(sweepOptions[idx] * 60)
        refreshStatsLabels()
        for (i, pill) in sweepIntervalPills.enumerated() { pill.isSelectedState = (i == idx) }
    }

    func selectReindeerInterval(_ idx: Int) {
        guard reindeerOptions.indices.contains(idx) else { return }
        Cfg.reindeerInterval = CGFloat(reindeerOptions[idx] * 60)
        for (i, pill) in deerIntervalPills.enumerated() { pill.isSelectedState = (i == idx) }
    }

    func toggleShowOverFullscreen() {
        Cfg.showOverFullscreen.toggle()
        fullscreenSwitch?.isOn = Cfg.showOverFullscreen
        handleFullscreenState(scene.hasFullscreenApp)
    }

    func toggleSaveBattery() {
        Cfg.saveBattery.toggle()
        batteryPill?.isSelectedState = Cfg.saveBattery
        (window.contentView as? SKView)?.preferredFramesPerSecond = targetFrameRate()
    }

    @objc func quitApp() {
        Stats.shared.flush()
        closeSettings()
        NSApp.terminate(nil)
    }

    @objc func toggleLogin() {
        let on = !loginEnabled()
        loginPill?.isSelectedState = on
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            self.setLogin(on)
            DispatchQueue.main.async {
                self.loginPill?.isSelectedState = self.loginEnabled()
            }
        }
    }

    func refreshStatusTitle() {
        let spinning = !stopRequested && !hiddenForFullscreen
        statusIconView?.setSpinning(spinning, dimmed: stopRequested)
    }

    @objc func togglePause() {
        pauseGeneration += 1
        let generation = pauseGeneration
        if !scene.isPaused && !stopRequested {
            stopRequested = true
            scene.snowfallEnabled = false
            scene.clearAll()
            (window.contentView as? SKView)?.isPaused = false
            refreshStatusTitle()
            refreshSettingsView()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                guard let self = self,
                      self.pauseGeneration == generation,
                      self.stopRequested else { return }
                self.scene.clearAll()
                self.scene.isPaused = true
                (self.window.contentView as? SKView)?.isPaused = true
                self.window.orderOut(nil)
            }
        } else {
            stopRequested = false
            hiddenForFullscreen = false
            stopFullscreenMonitor()
            scene.clearAll()
            scene.snowfallEnabled = true
            scene.isPaused = false
            (window.contentView as? SKView)?.isPaused = false
            window.orderFrontRegardless()
            refreshStatusTitle()
            refreshSettingsView()
        }
    }

    @objc func sweepNow() {
        guard !stopRequested, !hiddenForFullscreen, !scene.isPaused, !scene.cleanupActive else { return }
        scene.startCleanup(force: true)
        refreshStatsLabels()
    }

    @objc func flyNow() {
        guard !scene.isPaused else { return }
        scene.startReindeer()
    }

    @objc func summonSantaNow() {
        guard !scene.isPaused else { return }
        scene.startReindeer(forceWithSanta: true)
    }

    @objc func toggleJingle() {
        let muted = Cfg.muteEffects
        leaveSilentMode()
        Cfg.jingle = muted || !Cfg.jingle
        jinglePill?.isSelectedState = Cfg.jingle
    }

    @objc private func toggleHourly() {
        hourlyEnabled.toggle()
        hourlyButton?.isSelectedState = hourlyEnabled
    }

    @objc private func hourTimerTick() {
        checkHour(at: Date())
    }

    func checkHour(at now: Date) {
        guard let hour = Calendar.current.dateInterval(of: .hour, for: now)?.start,
              hour != lastShowHour else { return }
        lastShowHour = hour
        if hourlyEnabled && now.timeIntervalSince(hour) < 5 { summonGiant() }
    }

    @objc private func summonGiant() {
        guard !stopRequested, !hiddenForFullscreen, !auroraSaver.isActive,
              !scene.isPaused, (window.contentView as? SKView)?.isPaused == false else { return }
        scene.startGiftShow()
    }

    private func displayMenu() -> NSMenu {
        let menu = NSMenu()
        let saved = DisplayTarget.preference
        func option(_ title: String, _ key: String) {
            let item = menu.addItem(withTitle: title, action: #selector(selectDisplay(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = key
            item.state = key == saved ? .on : .off
        }
        option("跟随系统主屏", "")
        for (i, screen) in NSScreen.screens.enumerated() {
            let size = screen.frame.size
            option("\(i+1) · \(screen.localizedName)  \(Int(size.width)) × \(Int(size.height))", DisplayTarget.key(screen))
        }
        if !menu.items.contains(where: { $0.state == .on }) {
            menu.addItem(withTitle: "所选屏幕已断开，暂用主屏", action: nil, keyEquivalent: "")
        }
        return menu
    }

    @objc private func selectDisplay(_ item: NSMenuItem) {
        guard let key = item.representedObject as? String else { return }
        guard recorder == nil else { NSSound.beep(); return }
        DisplayTarget.preference = key
        screensChanged()
    }

    @objc func screensChanged() {
        if let recorder, DisplayTarget.selected.map(DisplayTarget.id) != recorder.id { recorder.stop() }
        if settingsShown { positionSettings() }
        guard let screen = DisplayTarget.selected else { return }
        if window.frame != screen.frame {
            scene.clearAll()
            scene.noteSpaceChange()
            window.setFrame(screen.frame, display: true)
            if scene.size == screen.frame.size {
                scene.rebuildGarlands()
            } else {
                scene.size = screen.frame.size
            }
            scene.lastMouse = scene.localMouse
            scene.dockAcc = 1
            scene.updateDock()
            if auroraSaver.isActive { auroraSaver.stop() }
            handleFullscreenState(detectFullscreenWindow())
        }
        (window.contentView as? SKView)?.preferredFramesPerSecond = targetFrameRate()
    }
}
