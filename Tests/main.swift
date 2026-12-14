import Cocoa
import AVFoundation
import SpriteKit

MainActor.assumeIsolated {
    precondition(RecordingSize.fit(3840, 2160) == (3840, 2160))
    precondition(RecordingSize.fit(2048, 1536) == (2048, 1536))
    precondition(RecordingSize.fit(2880, 5120) == (2160, 3840))
    precondition(RecordingSize.fit(1280, 720) == (1280, 720))
    _ = NSApplication.shared
    UserDefaults.standard.register(defaults: ["giftSounds": false])
    for cue in 0...6 {
        let sound = try! AVAudioPlayer(contentsOf: URL(fileURLWithPath: "assets/effects/santa-\(cue).wav"))
        precondition(sound.duration > 1.5)
    }
    print("PASS: all 7 audio clips decoded")
    print("Connected screens:", NSScreen.screens.count)
    for screen in NSScreen.screens {
        precondition(!DisplayTarget.key(screen).isEmpty)
    }
    let overlay = AppDelegate.makeSnowOverlay(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
    precondition(overlay.sharingType == .readOnly)
    precondition(overlay.ignoresMouseEvents && !overlay.isOpaque && overlay.backgroundColor == .clear)
    precondition(overlay.collectionBehavior.contains(.fullScreenAuxiliary))
    print("PASS: read-only display overlay with click-through and transparency")
    let delegate = AppDelegate()
    delegate.scene = SnowScene(size: CGSize(width: 1440, height: 900))
    let panel = delegate.buildSettingsView()
    let normalSize = panel.fittingSize
    delegate.statusItem = NSStatusBar.system.statusItem(withLength: 26)
    let icon = RotatingSnowflakeView(frame: NSRect(x: 0, y: 0, width: 35, height: 22))
    delegate.statusIconView = icon
    delegate.recordingIndicator(true)
    precondition(!icon.isHidden && icon.hitTest(NSPoint(x: 27, y: 11)) == nil)
    precondition(delegate.recordButton?.isSelectedState == true)
    precondition(panel.fittingSize == normalSize)
    delegate.recordingIndicator(false)
    precondition(delegate.recordButton?.isSelectedState == false)
    NSStatusBar.system.removeStatusItem(delegate.statusItem)
    print("PASS: recording indicator preserves status clicks and panel size")
    print("Settings size:", panel.fittingSize)
    let settings = SettingsPanel(contentRect: NSRect(origin: .zero, size: panel.fittingSize),
                           styleMask: .borderless, backing: .buffered, defer: false)
    let scroll = NSScrollView(frame: settings.frame)
    scroll.scrollerStyle = .overlay
    scroll.documentView = panel
    settings.contentView = scroll
    delegate.settingsPanel = settings
    let pageSize = panel.fittingSize
    for tab in [1, 2, 0] {
        delegate.selectPage(tab)
        delegate.fitSettings(settings, to: CGRect(x: 0, y: 0, width: 1024, height: 738))
        precondition(panel.fittingSize == pageSize && !scroll.hasVerticalScroller)
    }
    print("PASS: all three settings pages fit and keep their size")
    func headerIn(_ v: NSView) -> WinterHeader? {
        if let header = v as? WinterHeader { return header }
        for child in v.subviews {
            if let found = headerIn(child) { return found }
        }
        return nil
    }
    let header = headerIn(panel)!
    let prefs = UserDefaults.standard
    let oldPosition = prefs.object(forKey: "winterPanelPlacement")
    defer { prefs.set(oldPosition, forKey: "winterPanelPlacement") }
    func mouse(_ kind: NSEvent.EventType, _ point: NSPoint, clicks: Int = 1) -> NSEvent {
        NSEvent.mouseEvent(with: kind, location: point, modifierFlags: [], timestamp: 0,
                           windowNumber: settings.windowNumber, context: nil, eventNumber: 0,
                           clickCount: clicks, pressure: 1)!
    }
    for screen in NSScreen.screens {
        settings.contentView!.layoutSubtreeIfNeeded()
        panel.layoutSubtreeIfNeeded()
        let grab = header.convert(NSPoint(x: 66, y: 60), to: nil)
        precondition(scroll.hitTest(grab) === header)
        let target = NSPoint(x: screen.visibleFrame.minX + 67, y: screen.visibleFrame.minY + 44)
        let end = NSPoint(x: target.x + grab.x, y: target.y + grab.y)
        header.mouseDown(with: mouse(.leftMouseDown, grab))
        header.mouseDragged(with: mouse(.leftMouseDragged, settings.convertPoint(fromScreen: end)))
        header.mouseUp(with: mouse(.leftMouseUp, settings.convertPoint(fromScreen: end)))
        print("Dragged", settings.frame.origin, "expected", target)
        precondition(settings.frame.origin == target)
        delegate.selectPage(1)
        precondition(settings.frame.origin == target)
        settings.setFrameOrigin(.zero)
        delegate.positionSettings()
        precondition(settings.frame.origin == target)
        delegate.selectPage(0)
    }
    header.mouseDown(with: mouse(.leftMouseDown, .zero, clicks: 2))
    precondition(prefs.object(forKey: "winterPanelPlacement") == nil)
    print("PASS: title hit testing, cross-screen dragging, tab switching, restoring and resetting")
    func findView<T: NSView>(_ type: T.Type, in v: NSView, matching: (T) -> Bool) -> T? {
        if let item = v as? T, matching(item) { return item }
        for child in v.subviews {
            if let found = findView(type, in: child, matching: matching) { return found }
        }
        return nil
    }
    let playlist = findView(TrackListView.self, in: panel, matching: { _ in true })!
    let player = HolidayPlayer.shared
    let previousPaths = prefs.object(forKey: "wic_local_music_paths")
    defer { prefs.set(previousPaths, forKey: "wic_local_music_paths") }
    let songs = (0...6).map { URL(fileURLWithPath: "assets/effects/santa-\($0).wav") }
    player.volume = 0
    player.onStateChange = { delegate.refreshMusicUI() }
    player.addLocalFiles(songs)
    let count = player.tracks.count
    precondition(count >= 12)
    for index in [6, 0, 3, 1] {
        player.playTrack(at: 0)
        player.playTrack(at: player.tracks.firstIndex { $0.url == songs[index] }!)
        let row = findView(PillButton.self, in: playlist, matching: { $0.toolTip == "santa-\(index)" })!
        settings.contentView!.layoutSubtreeIfNeeded()
        playlist.layoutSubtreeIfNeeded()
        precondition(playlist.visibleRect.intersects(row.frame))
        precondition(row.frame.maxX <= playlist.visibleRect.width + 1)
        player.pause()
        let click = row.convert(NSPoint(x: 30,y: 13), to: nil)
        let hit = scroll.hitTest(click)
        precondition(hit === row)
        hit?.mouseDown(with: mouse(.leftMouseDown, click))
        hit?.mouseUp(with: mouse(.leftMouseUp, click))
        precondition(player.isPlaying && player.currentTrack.url == songs[index])
    }
    player.pause()
    player.addLocalFiles([songs[6]])
    precondition(player.tracks.count == count && player.currentTrack.url == songs[6] && player.isPlaying)
    player.pause()
    player.onStateChange = nil
    print("PASS: imported playlist scrolling, click playback and duplicate import")
    let saved = DisplayTarget.preference
    defer { DisplayTarget.preference = saved }
    delegate.window = OverlayWindow(contentRect: .init(x: 0, y: 0, width: 320, height: 240),
                                    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let view = OverlaySKView(frame: delegate.window.contentView!.bounds)
    delegate.window.contentView = view
    delegate.scene.scaleMode = .resizeFill
    view.presentScene(delegate.scene)
    for screen in NSScreen.screens {
        delegate.fitSettings(settings, to: screen.visibleFrame)
        precondition(settings.frame.height <= screen.visibleFrame.height)
        precondition(scroll.hasVerticalScroller == (panel.fittingSize.height > settings.frame.height))
        print("Panel", settings.frame.size, "scrolling", scroll.hasVerticalScroller)
        DisplayTarget.preference = DisplayTarget.key(screen)
        delegate.screensChanged()
        print("Screen", screen.frame, "visible", screen.visibleFrame, "overlay", delegate.window.frame)
        precondition(delegate.window.frame == screen.frame)
        precondition(delegate.scene.size == screen.frame.size)
        precondition(DisplayTarget.bounds == CGDisplayBounds(DisplayTarget.id(screen)))
        let global = NSEvent.mouseLocation
        let local = delegate.scene.localMouse
        precondition(abs(global.x - screen.frame.minX - local.x) < 5)
        precondition(abs(global.y - screen.frame.minY - local.y) < 5)
    }
    DisplayTarget.preference = "missing"
    delegate.screensChanged()
    precondition(delegate.window.frame == NSScreen.screens.first!.frame && DisplayTarget.preference == "missing")
    print("PASS: display selection, coordinates and fallback")
    delegate.selectPage(2)
    let sweep = findView(PillButton.self, in: panel) { button in
        findView(NSTextField.self, in: button) { $0.stringValue == "立即铲雪" } != nil
    }!
    Cfg.autoClear = false
    delegate.scene.clearAll()
    sweep.onTap?()
    precondition(delegate.scene.cleanupActive && !delegate.scene.sweepers.isEmpty)
    let firstTruck = delegate.scene.sweepers[0].node
    sweep.onTap?()
    precondition(delegate.scene.sweepers[0].node === firstTruck)
    for _ in 0..<1200 where delegate.scene.cleanupActive { delegate.scene.stepCleanup(1/60) }
    precondition(!delegate.scene.cleanupActive)
    delegate.selectPage(0)
    delegate.sweepNow()
    precondition(delegate.scene.cleanupActive)
    delegate.scene.finishCleanup()
    print("PASS: manual plow with auto off, no duplicate, completion and repeat")
    player.volume = 0.000001
    player.onStateChange = { delegate.syncPlaybackMode() }
    delegate.selectMood(.quiet)
    precondition(Cfg.muteEffects && !player.isPlaying && delegate.mood == .quiet)
    delegate.selectMood(.party)
    let partySanta = delegate.scene.giantSanta
    precondition(partySanta != nil && player.isPlaying && !Cfg.muteEffects)
    delegate.selectMood(.party)
    precondition(delegate.scene.giantSanta === partySanta)
    delegate.selectMood(.away)
    precondition(!player.isPlaying && delegate.scene.giantSanta == nil && Cfg.muteEffects)
    precondition(!delegate.shouldStartSaver(idle: 59) && delegate.shouldStartSaver(idle: 60))
    delegate.cycleScreensaverIdle()
    precondition(!delegate.shouldStartSaver(idle: 61) && delegate.shouldStartSaver(idle: 180))
    delegate.selectMood(.quiet)
    precondition(!delegate.shouldStartSaver(idle: 3600))
    player.playTrack(at: 0)
    precondition(delegate.mood == nil && player.isPlaying && !Cfg.muteEffects)
    player.pause()
    player.onStateChange = nil
    print("PASS: quiet, one-shot party, idle delay, switching back and manual playback")
    let hour = Calendar.current.dateInterval(of: .hour, for: Date())!.start
    view.isPaused = false
    delegate.checkHour(at: hour.addingTimeInterval(1))
    precondition(delegate.scene.giantSanta != nil)
    delegate.scene.cancelGiftShow()
    delegate.checkHour(at: hour.addingTimeInterval(2))
    precondition(delegate.scene.giantSanta == nil)
    delegate.checkHour(at: hour.addingTimeInterval(3610))
    precondition(delegate.scene.giantSanta == nil)
    print("PASS: hourly trigger, deduplication and skipped late event")
    let scene = SnowScene(size: CGSize(width: 1440, height: 900))
    scene.addChild(scene.world)
    scene.startGiftShow()
    let first = scene.giantSanta
    precondition(first != nil)
    scene.startGiftShow()
    precondition(scene.giantSanta === first)
    scene.clearAll()
    precondition(scene.giantSanta == nil && first?.parent == nil)
    print("PASS: duplicate prevention and cancellation")
    if let device = MTLCreateSystemDefaultDevice() {
        let renderer = SKRenderer(device: device)
        let stage = SKScene(size: scene.size)
        scene.world.removeFromParent()
        stage.addChild(scene.world)
        renderer.scene = stage
        scene.startGiftShow()
        for i in 0...600 {
            renderer.update(atTime: 1 + Double(i) / 60)
            if i == 120 {
                precondition(scene.droppedGifts.count == 12)
                precondition(scene.droppedGifts.allSatisfy { $0.vel.dy > 0 && $0.node.position.y < scene.size.height })
                precondition(scene.droppedGifts.first!.node.position.x < scene.size.width / 2)
                precondition(scene.droppedGifts.last!.node.position.x > scene.size.width / 2)
            }
        }
        print("Gifts:", scene.droppedGifts.count, "finished:", scene.giantSanta == nil)
        precondition(scene.droppedGifts.count == 60 && scene.giantSanta == nil)
    }
    let pets = delegate.scene!
    pets.setDockBuddyEnabled(false)
    Cfg.buddyCounts = Array(repeating: 0, count: SnowScene.BuddyKind.allCases.count)
    delegate.adjustBuddy(.puppy, delta: 1)
    precondition(pets.buddies.count == 1)
    for _ in 0..<10 { delegate.adjustBuddy(.puppy, delta: 10) }
    for kind in SnowScene.BuddyKind.allCases where kind != .puppy {
        delegate.adjustBuddy(kind, delta: 10)
    }
    precondition(pets.buddies.count == 151 && Cfg.buddyCounts[0] == 101)
    pets.ballTex = makeSnowballTexture()
    pets.speckTex = makeSpeckTexture()
    Cfg.snowballsEnabled = true
    for kind in SnowScene.BuddyKind.allCases {
        let b = pets.buddies.first { $0.kind == kind }!
        for step in 1...25 {
            pets.resizeBuddy(b, reset: false)
            precondition(b.growthSteps == min(step, 20))
            precondition(b.growth == 1 + CGFloat(min(step, 20)) / 20)
        }
        precondition(b.growth == 2 && pets.buddies.filter { $0.growthSteps != 0 }.count == 1)
        pets.buddyTossSnowball(b, towardX: b.x + 100)
        let tossed = pets.balls.last!
        precondition((14...21).contains(tossed.r) && abs(tossed.y - b.y - 36) < 0.01)
        let scaler = b.body.parent!
        scaler.removeAction(forKey: "buddyGrowth")
        let base = scaler.xScale
        scaler.setScale(base * b.growth)
        pets.deployParachute(b)
        let mount = b.parachuteNode!
        precondition(mount.parent === scaler)
        for factor: CGFloat in [2, 1.5, 1, 2] {
            scaler.setScale(base * factor)
            let tip = mount.convert(CGPoint(x: 0, y: 53), to: b.root)
            precondition(abs(tip.y - 53 * factor) < 0.01)
        }
        pets.removeParachute(b, floatAway: true)
        precondition(abs(mount.xScale - 2) < 0.01 && !b.hasParachute)
        mount.removeFromParent()
        scaler.setScale(base)
        pets.resizeBuddy(b, reset: true)
        precondition(b.growth == 1)
    }
    print("PASS: six buddy types, individual 20-step growth and reset")
    delegate.toggleDockBuddy()
    precondition(pets.buddies.isEmpty)
    delegate.toggleDockBuddy()
    precondition(pets.buddies.count == 151)
    precondition(Set(pets.buddies.filter { $0.kind == .puppy }.map { Int($0.x) }).count > 50)
    delegate.adjustBuddy(.puppy, delta: -10)
    precondition(pets.buddies.filter { $0.kind == .puppy }.count == 91)
    delegate.adjustBuddy(.puppy, delta: -91)
    precondition(pets.buddies.count == 50 && Cfg.buddyCounts[0] == 0)
    for kind in SnowScene.BuddyKind.allCases { delegate.adjustBuddy(kind, delta: -10) }
    precondition(pets.buddies.isEmpty && !Cfg.dockBuddyEnabled)
    delegate.adjustBuddy(.elf, delta: 1)
    precondition(pets.buddies.count == 1 && pets.buddies.first?.kind == .elf)
    print("PASS: 151 buddies, 101 puppies, toggle restore, batch removal, clear and restart")
}
