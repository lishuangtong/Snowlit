import Cocoa

// MARK: - 轻量自定义面板控件（无系统复选框/毛玻璃合成卡顿）

enum PanelTheme {
    static let panelBorder = NSColor(srgbRed: 1.000, green: 1.000, blue: 1.000, alpha: 0.188)
    static let cardBg = NSColor(srgbRed: 0.161, green: 0.216, blue: 0.286, alpha: 1.000)
    static let cardBorder = NSColor(srgbRed: 0.886, green: 0.918, blue: 1.000, alpha: 0.082)
    static let accentCyan = NSColor(srgbRed: 0.651, green: 0.812, blue: 0.918, alpha: 1.000)
    static let accentMint = NSColor(srgbRed: 0.596, green: 0.843, blue: 0.741, alpha: 1.000)
    static let accentAmber = NSColor(srgbRed: 0.929, green: 0.718, blue: 0.525, alpha: 1.000)
    static let accentRed = NSColor(srgbRed: 0.965, green: 0.647, blue: 0.627, alpha: 1.000)
    static let accentGold = NSColor(srgbRed: 1.000, green: 0.855, blue: 0.624, alpha: 1.000)
    static let accentViolet = NSColor(srgbRed: 0.765, green: 0.694, blue: 0.859, alpha: 1.000)
    static let subText = NSColor(srgbRed: 0.757, green: 0.796, blue: 0.847, alpha: 1.000)
    static let titleText = NSColor(srgbRed: 1.000, green: 0.976, blue: 0.941, alpha: 1.000)

    static let dotCG: CGImage? = {
        let s = 12
        guard let ctx = CGContext(data: nil, width: s, height: s, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: 1, y: 1, width: 10, height: 10))
        return ctx.makeImage()
    }()
}

final class PanelBackdropView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor(srgbRed: 0.105, green: 0.143, blue: 0.197, alpha: 1).cgColor
        layer?.cornerRadius = 20
        layer?.borderWidth = 1
        layer?.borderColor = PanelTheme.panelBorder.cgColor
        layer?.masksToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }
}

func makeLabel(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular,
                       color: NSColor = PanelTheme.titleText) -> NSTextField {
    let tf = NSTextField(labelWithString: text)
    tf.font = .systemFont(ofSize: max(11, size), weight: weight)
    tf.textColor = color
    tf.lineBreakMode = .byTruncatingTail
    tf.translatesAutoresizingMaskIntoConstraints = false
    return tf
}

/// 菜单栏旋转雪花视图：SF Symbol 大小对齐系统图标，下雪时绕中心平滑旋转，暂停时停止并变淡
final class RotatingSnowflakeView: NSView {
    private let recordingDot = CALayer()

    // The status button owns both mouse buttons, including clicks on the dot.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func setRecording(_ active: Bool) {
        recordingDot.isHidden = !active
        recordingDot.removeAnimation(forKey: "recordingPulse")
        if active && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let pulse = CABasicAnimation(keyPath: "opacity")
            pulse.fromValue = 1.0
            pulse.toValue = 0.45
            pulse.duration = 0.75
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            recordingDot.add(pulse, forKey: "recordingPulse")
        }
        needsLayout = true
    }

    private let imgView = NSImageView()
    private var spinning = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        let cfg = NSImage.SymbolConfiguration(pointSize: 15.5, weight: .medium)
        let img = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "Snowlit")?
            .withSymbolConfiguration(cfg)
        img?.isTemplate = true
        imgView.image = img
        imgView.imageScaling = .scaleProportionallyDown
        imgView.wantsLayer = true
        addSubview(imgView)
        recordingDot.backgroundColor = NSColor.systemRed.cgColor
        recordingDot.cornerRadius = 3.5
        recordingDot.isHidden = true
        layer?.addSublayer(recordingDot)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let s: CGFloat = 18
        recordingDot.frame = CGRect(x: bounds.width - 10, y: round(bounds.midY - 3.5), width: 7, height: 7)
        imgView.frame = NSRect(x: recordingDot.isHidden ? round((bounds.width - s) * 0.5) : 4,
                               y: round((bounds.height - s) * 0.5),
                               width: s, height: s)
        if let l = imgView.layer {
            l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            l.position = CGPoint(x: imgView.frame.midX, y: imgView.frame.midY)
        }
        if spinning { ensureAnimation() }
    }

    func setSpinning(_ on: Bool, dimmed: Bool) {
        spinning = on
        imgView.alphaValue = dimmed ? 0.42 : 1.0
        if on {
            ensureAnimation()
        } else {
            imgView.layer?.removeAnimation(forKey: "wic_spin")
        }
    }

    private func ensureAnimation() {
        guard let l = imgView.layer else { return }
        if l.animation(forKey: "wic_spin") == nil {
            let anim = CABasicAnimation(keyPath: "transform.rotation.z")
            anim.fromValue = 0
            anim.toValue = -CGFloat.pi * 2
            anim.duration = 6.5
            anim.repeatCount = .infinity
            anim.isRemovedOnCompletion = false
            l.add(anim, forKey: "wic_spin")
        }
    }
}

final class CardView: NSView {
    init(radius: CGFloat = 12, bg: NSColor = PanelTheme.cardBg, border: NSColor = PanelTheme.cardBorder) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = bg.cgColor
        layer?.cornerRadius = radius
        layer?.borderWidth = 1
        layer?.borderColor = border.cgColor
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// 精致定制滑块：彩色渐变进度槽 + 发光白色图标圆形滑块（雪花/风/山峰/星光/音符）+ 雪量槽内动态飘雪粒子
final class FestiveSliderView: NSView {
    var minValue: Double
    var maxValue: Double
    var doubleValue: Double {
        didSet {
            doubleValue = max(minValue, min(maxValue, doubleValue))
            updateVisuals()
        }
    }
    var onChange: ((Double) -> Void)?
    private let centered: Bool
    private let hasSnowInTrack: Bool

    private let trackBg = CALayer()
    private let fillMask = CALayer()
    private let fillGrad = CAGradientLayer()
    private var trackSnow: CAEmitterLayer?
    private let thumbLayer = CALayer()
    private let iconView = NSImageView()
    private let trackHeight: CGFloat
    private let thumbSize: CGFloat = 20

    init(min: Double, max: Double, value: Double, symbol: String,
         colors: [NSColor], iconTint: NSColor,
         centered: Bool = false, hasSnowInTrack: Bool = false) {
        self.minValue = min
        self.maxValue = max
        self.doubleValue = Swift.max(min, Swift.min(max, value))
        self.centered = centered
        self.hasSnowInTrack = hasSnowInTrack
        self.trackHeight = hasSnowInTrack ? 12 : 7
        super.init(frame: .zero)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([heightAnchor.constraint(equalToConstant: 22)])

        trackBg.backgroundColor = centered
            ? NSColor(calibratedRed: 0.16, green: 0.34, blue: 0.38, alpha: 0.55).cgColor
            : NSColor(calibratedWhite: 1.0, alpha: 0.12).cgColor
        trackBg.cornerRadius = trackHeight * 0.5
        trackBg.borderWidth = 0.6
        trackBg.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.14).cgColor
        trackBg.masksToBounds = true
        if centered {
            // 为风力风向槽底填充柔美双向气流渐变与细腻风纹粒子，居中无风时也充满质感
            let windBgGrad = CAGradientLayer()
            windBgGrad.colors = [
                NSColor(calibratedRed: 0.28, green: 0.66, blue: 0.94, alpha: 0.42).cgColor,
                NSColor(calibratedRed: 0.34, green: 0.86, blue: 0.74, alpha: 0.24).cgColor,
                NSColor(calibratedRed: 0.28, green: 0.66, blue: 0.94, alpha: 0.42).cgColor,
            ]
            windBgGrad.startPoint = CGPoint(x: 0, y: 0.5)
            windBgGrad.endPoint = CGPoint(x: 1, y: 0.5)
            trackBg.addSublayer(windBgGrad)
            if let dot = PanelTheme.dotCG {
                let wem = CAEmitterLayer()
                wem.emitterShape = .line
                let wc = CAEmitterCell()
                wc.contents = dot
                wc.birthRate = 12
                wc.lifetime = 2.2
                wc.velocity = 16
                wc.velocityRange = 8
                wc.emissionLongitude = 0
                wc.emissionRange = 0.2
                wc.scale = 0.20
                wc.scaleRange = 0.10
                wc.color = NSColor(calibratedRed: 0.78, green: 0.96, blue: 1.0, alpha: 0.72).cgColor
                wem.emitterCells = [wc]
                trackBg.addSublayer(wem)
            }
        }
        layer?.addSublayer(trackBg)

        fillMask.masksToBounds = true
        fillMask.cornerRadius = trackHeight * 0.5
        fillGrad.colors = colors.map { $0.cgColor }
        fillGrad.startPoint = CGPoint(x: 0, y: 0.5)
        fillGrad.endPoint = CGPoint(x: 1, y: 0.5)
        fillMask.addSublayer(fillGrad)

        if hasSnowInTrack, let dot = PanelTheme.dotCG {
            let em = CAEmitterLayer()
            em.emitterShape = .line
            let c1 = CAEmitterCell()
            c1.contents = dot
            c1.birthRate = 18
            c1.lifetime = 2.6
            c1.velocity = 11
            c1.velocityRange = 6
            c1.emissionLongitude = -.pi / 2
            c1.emissionRange = 0.3
            c1.scale = 0.24
            c1.scaleRange = 0.14
            c1.color = NSColor(calibratedWhite: 1.0, alpha: 0.88).cgColor
            em.emitterCells = [c1]
            fillMask.addSublayer(em)
            trackSnow = em
        }
        layer?.addSublayer(fillMask)

        thumbLayer.backgroundColor = NSColor(calibratedRed: 0.94, green: 0.97, blue: 1.0, alpha: 1.0).cgColor
        thumbLayer.cornerRadius = thumbSize * 0.5
        thumbLayer.borderWidth = 1.0
        thumbLayer.borderColor = NSColor.white.cgColor
        thumbLayer.shadowColor = (colors.last ?? .white).cgColor
        thumbLayer.shadowOpacity = 0.65
        thumbLayer.shadowRadius = 4.5
        thumbLayer.shadowOffset = .zero
        layer?.addSublayer(thumbLayer)

        let symCfg = NSImage.SymbolConfiguration(pointSize: 10.5, weight: .semibold)
        let baseImg = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            ?? NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil)
        let img = baseImg?.withSymbolConfiguration(symCfg)
        img?.isTemplate = true
        iconView.image = img
        iconView.contentTintColor = iconTint
        iconView.imageScaling = .scaleProportionallyDown
        addSubview(iconView)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func layout() {
        super.layout()
        updateVisuals()
    }

    private func updateVisuals() {
        let w = bounds.width
        let h = bounds.height
        guard w > thumbSize else { return }
        let usable = w - thumbSize
        let frac = CGFloat((doubleValue - minValue) / max(0.0001, maxValue - minValue))
        let thumbCenterX = thumbSize * 0.5 + frac * usable
        let ty = (h - trackHeight) * 0.5

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        trackBg.frame = CGRect(x: 2, y: ty, width: w - 4, height: trackHeight)
        if centered {
            trackBg.sublayers?.forEach { sub in
                if let g = sub as? CAGradientLayer { g.frame = trackBg.bounds }
                if let em = sub as? CAEmitterLayer {
                    em.frame = trackBg.bounds
                    em.emitterPosition = CGPoint(x: 6, y: trackHeight * 0.5)
                    em.emitterSize = CGSize(width: 1, height: trackHeight)
                }
            }
            let midX = w * 0.5
            let lo = min(midX, thumbCenterX)
            let hi = max(midX, thumbCenterX)
            fillMask.frame = CGRect(x: lo, y: ty, width: max(0, hi - lo), height: trackHeight)
        } else {
            fillMask.frame = CGRect(x: 2, y: ty, width: max(trackHeight, thumbCenterX), height: trackHeight)
        }
        fillGrad.frame = CGRect(x: 0, y: 0, width: w, height: trackHeight)
        if let em = trackSnow {
            em.frame = fillMask.bounds
            em.emitterPosition = CGPoint(x: fillMask.bounds.midX, y: trackHeight + 2)
            em.emitterSize = CGSize(width: max(8, fillMask.bounds.width), height: 1)
        }
        thumbLayer.frame = CGRect(x: thumbCenterX - thumbSize * 0.5, y: (h - thumbSize) * 0.5,
                                  width: thumbSize, height: thumbSize)
        iconView.frame = CGRect(x: thumbCenterX - 6.5, y: (h - 13) * 0.5, width: 13, height: 13)
        CATransaction.commit()
    }

    private func applyMouse(_ event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        let usable = max(1, bounds.width - thumbSize)
        let frac = max(0, min(1, Double((pt.x - thumbSize * 0.5) / usable)))
        let v = minValue + frac * (maxValue - minValue)
        doubleValue = v
        onChange?(v)
    }

    override func mouseDown(with event: NSEvent) { applyMouse(event) }
    override func mouseDragged(with event: NSEvent) { applyMouse(event) }
}

/// 轻量交互基类：按下即响应，hover/按下只改 layer 透明度/边框，不阻塞主循环
class TapView: NSView {
    var onTap: (@MainActor () -> Void)?
    private var tracking: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        tracking = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self)
        addTrackingArea(tracking!)
    }

    override func mouseEntered(with event: NSEvent) { alphaValue = 0.90 }
    override func mouseExited(with event: NSEvent) { alphaValue = 1.0 }
    override func mouseDown(with event: NSEvent) {
        alphaValue = 0.76
        onTap?()
    }
    override func mouseUp(with event: NSEvent) { alphaValue = 1.0 }
}

final class ToggleSwitchView: TapView {
    var isOn: Bool = false { didSet { refreshAppearance() } }
    var onTint: NSColor = PanelTheme.accentCyan { didSet { refreshAppearance() } }
    private let knob = CALayer()
    private let iconView = NSImageView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 40),
            heightAnchor.constraint(equalToConstant: 22),
        ])
        layer?.cornerRadius = 11
        knob.backgroundColor = NSColor(calibratedRed: 0.96, green: 0.98, blue: 1.0, alpha: 1.0).cgColor
        knob.cornerRadius = 9
        knob.shadowColor = NSColor.black.cgColor
        knob.shadowOpacity = 0.25
        knob.shadowRadius = 2
        knob.shadowOffset = .zero
        knob.frame = CGRect(x: 2, y: 2, width: 18, height: 18)
        layer?.addSublayer(knob)

        let symCfg = NSImage.SymbolConfiguration(pointSize: 9.5, weight: .semibold)
        let img = NSImage(systemSymbolName: "snowflake", accessibilityDescription: nil)?.withSymbolConfiguration(symCfg)
        img?.isTemplate = true
        iconView.image = img
        iconView.imageScaling = .scaleProportionallyDown
        addSubview(iconView)
        refreshAppearance()
    }
    required init?(coder: NSCoder) { fatalError() }

    func refreshAppearance() {
        let kx: CGFloat = isOn ? 20 : 2
        layer?.backgroundColor = (isOn ? onTint : NSColor(calibratedWhite: 1, alpha: 0.20)).cgColor
        knob.frame = CGRect(x: kx, y: 2, width: 18, height: 18)
        iconView.frame = CGRect(x: kx + 3, y: 5, width: 12, height: 12)
        iconView.contentTintColor = isOn
            ? (onTint.blended(withFraction: 0.35, of: .black) ?? onTint)
            : NSColor(calibratedRed: 0.32, green: 0.44, blue: 0.64, alpha: 0.85)
    }
}

final class PillButton: TapView {
    private let label: NSTextField
    private let dot = NSView()
    private var hasDot = false
    private let baseColor: NSColor
    private let activeColor: NSColor
    var isSelectedState = false { didSet { refresh() } }

    init(title: String, size: CGFloat = 11.5, weight: NSFont.Weight = .medium,
         textColor: NSColor = PanelTheme.titleText,
         bg: NSColor = NSColor(calibratedWhite: 1, alpha: 0.08),
         activeBg: NSColor = PanelTheme.accentCyan.withAlphaComponent(0.32),
         showDot: Bool = false, radius: CGFloat = 12, height: CGFloat = 24) {
        self.baseColor = bg
        self.activeColor = activeBg
        self.hasDot = showDot
        self.label = makeLabel(title, size: size, weight: weight, color: textColor)
        if !showDot { label.alignment = .center }
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer?.cornerRadius = radius
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(calibratedWhite: 1, alpha: 0.13).cgColor

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 5
        stack.alignment = .centerY
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 9, bottom: 0, right: 9)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(label)
        if !showDot { label.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -18).isActive = true }
        if showDot {
            dot.wantsLayer = true
            dot.layer?.cornerRadius = 3
            dot.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                dot.widthAnchor.constraint(equalToConstant: 6),
                dot.heightAnchor.constraint(equalToConstant: 6),
            ])
            stack.addArrangedSubview(dot)
        }
        addSubview(stack)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: height),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    // Let the entire row, including the label and indicator, receive the first click.
    override func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) == nil ? nil : self
    }

    func setTitle(_ text: String) { label.stringValue = text }
    func setTextColor(_ color: NSColor) { label.textColor = color }

    func refresh() {
        layer?.backgroundColor = (isSelectedState ? activeColor : baseColor).cgColor
        if hasDot {
            dot.layer?.backgroundColor = (isSelectedState
                ? PanelTheme.accentMint
                : NSColor(calibratedWhite: 1, alpha: 0.28)).cgColor
        }
    }
}

/// 横排胶囊开关项（替代 2x2 方格，布局与视觉风格更轻盈紧凑）
final class StripTogglePill: TapView {
    private let dot = NSView()
    private let accent: NSColor
    var isOn: Bool = true { didSet { refresh() } }

    init(icon: String, title: String, accent: NSColor) {
        self.accent = accent
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer?.cornerRadius = 10
        layer?.borderWidth = 1

        dot.wantsLayer = true
        dot.layer?.cornerRadius = 3
        dot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([dot.widthAnchor.constraint(equalToConstant: 6), dot.heightAnchor.constraint(equalToConstant: 6)])

        let iconTf = makeLabel(icon, size: 13)
        let titleTf = makeLabel(title, size: 11, weight: .semibold)
        let row = NSStackView(views: [iconTf, titleTf, dot])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 5
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 32),
            row.centerXAnchor.constraint(equalTo: centerXAnchor),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            row.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 6),
            row.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -6),
        ])
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    func refresh() {
        layer?.backgroundColor = (isOn ? accent.withAlphaComponent(0.22) : PanelTheme.cardBg).cgColor
        layer?.borderColor = (isOn ? accent.withAlphaComponent(0.36) : PanelTheme.cardBorder).cgColor
        dot.layer?.backgroundColor = (isOn ? accent : NSColor(calibratedWhite: 1, alpha: 0.22)).cgColor
    }
}

final class TrackListView: NSView {
    override var isFlipped: Bool { true }
}

final class ActionStripButton: TapView {
    private weak var titleField: NSTextField?
    func setTitle(_ title: String) { titleField?.stringValue = title }
    init(icon: String, title: String, accent: NSColor) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer?.cornerRadius = 9
        layer?.backgroundColor = PanelTheme.cardBg.cgColor
        layer?.borderWidth = 1
        layer?.borderColor = PanelTheme.cardBorder.cgColor

        let tf = makeLabel("\(icon)  \(title)", size: 12, weight: .semibold,
                           color: accent.blended(withFraction: 0.65, of: .white) ?? .white)
        tf.alignment = .center
        titleField = tf
        addSubview(tf)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 28),
            tf.centerYAnchor.constraint(equalTo: centerYAnchor),
            tf.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 5),
            tf.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -5),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class PresetPill: TapView {
    private let borderColor: NSColor
    private let activeBg: NSColor
    var isSelectedState = false { didSet { refresh() } }

    init(title: String, dots: [NSColor], activeColor: NSColor = PanelTheme.accentGold) {
        self.borderColor = activeColor
        self.activeBg = activeColor.withAlphaComponent(0.20)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer?.cornerRadius = 9
        layer?.borderWidth = 1.2

        let dotRow = NSStackView()
        dotRow.orientation = .horizontal
        dotRow.spacing = 3
        for c in dots {
            let d = NSView()
            d.wantsLayer = true
            d.layer?.backgroundColor = c.cgColor
            d.layer?.cornerRadius = 2.8
            d.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([d.widthAnchor.constraint(equalToConstant: 5.5), d.heightAnchor.constraint(equalToConstant: 5.5)])
            dotRow.addArrangedSubview(d)
        }
        let lbl = makeLabel(title, size: 10, weight: .medium)
        let stack = NSStackView(views: [dotRow, lbl])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 2.5
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 32),
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    func refresh() {
        layer?.backgroundColor = (isSelectedState ? activeBg : NSColor(calibratedWhite: 1, alpha: 0.04)).cgColor
        layer?.borderColor = (isSelectedState ? borderColor : NSColor(calibratedWhite: 1, alpha: 0.11)).cgColor
    }
}

/// 圣诞伙伴团单个角色的紧凑增减胶囊（点左「−」移出 / 点中切留去 / 点右「+」增员）
final class BuddyStepperChip: NSView {
    let icon: String
    var count: Int = 1 { didSet { refreshVisual() } }
    var onDelta: ((Int) -> Void)?
    private let minusLbl = NSTextField(labelWithString: "−")
    private let midLbl = NSTextField(labelWithString: "")
    private let plusLbl = NSTextField(labelWithString: "+")
    private var hovered = false { didSet { refreshVisual() } }

    init(icon: String, count: Int) {
        self.icon = icon
        self.count = count
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.borderWidth = 1.0
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 38).isActive = true

        minusLbl.font = .systemFont(ofSize: 11, weight: .bold)
        minusLbl.alignment = .center
        midLbl.font = .systemFont(ofSize: 13, weight: .semibold)
        midLbl.alignment = .center
        plusLbl.font = .systemFont(ofSize: 11, weight: .bold)
        plusLbl.alignment = .center

        let row = NSStackView(views: [minusLbl, midLbl, plusLbl])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.distribution = .fill
        row.spacing = 1
        row.edgeInsets = NSEdgeInsets(top: 0, left: 4, bottom: 0, right: 4)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            minusLbl.widthAnchor.constraint(equalToConstant: 12),
            plusLbl.widthAnchor.constraint(equalToConstant: 12),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
        refreshVisual()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func refreshVisual() {
        let active = count > 0
        midLbl.stringValue = active ? "\(icon)  ×  \(count)" : icon
        midLbl.alphaValue = active ? 1.0 : 0.45
        minusLbl.textColor = active ? PanelTheme.titleText.withAlphaComponent(0.82) : PanelTheme.subText.withAlphaComponent(0.30)
        plusLbl.textColor = PanelTheme.accentGold
        midLbl.textColor = active ? PanelTheme.titleText : PanelTheme.subText
        layer?.backgroundColor = active
            ? PanelTheme.accentGold.withAlphaComponent(hovered ? 0.18 : 0.08).cgColor
            : NSColor(calibratedWhite: 1, alpha: hovered ? 0.09 : 0.04).cgColor
        layer?.borderColor = active
            ? PanelTheme.accentGold.withAlphaComponent(0.18).cgColor
            : PanelTheme.cardBorder.cgColor
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach { removeTrackingArea($0) }
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self, userInfo: nil))
    }
    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false }
    override func mouseUp(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        guard bounds.contains(pt) else { return }
        let step = event.modifierFlags.contains(.shift) ? 10 : 1
        if pt.x < bounds.width * 0.30 {
            onDelta?(-step)
        } else if pt.x > bounds.width * 0.70 {
            onDelta?(step)
        } else {
            onDelta?(count > 0 ? -count : 1)
        }
    }
}
