import Cocoa

/// A small winter postcard drawn in points so it stays sharp on either screen.
final class WinterHeader: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        toolTip = "拖动到任意屏幕，双击回到菜单栏下方"
        wantsLayer = true
        layer?.cornerRadius = 15
        layer?.masksToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 116).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    var onMoveEnd: ((NSPoint) -> Void)?
    var onReset: (() -> Void)?
    private var grab: NSPoint?
    private var moved = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    // The title, status dot and decorative views all belong to the drag surface.
    override func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) == nil ? nil : self
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(visibleRect, cursor: .openHand)
    }

    override func mouseDown(with event: NSEvent) {
        moved = false
        grab = nil
        if event.clickCount == 2 {
            onReset?()
            return
        }
        grab = event.locationInWindow
        NSCursor.closedHand.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let grab, let window else { return }
        let cursor = window.convertPoint(toScreen: event.locationInWindow)
        let origin = NSPoint(x: cursor.x - grab.x, y: cursor.y - grab.y)
        if !moved && hypot(origin.x - window.frame.minX, origin.y - window.frame.minY) < 2 { return }
        moved = true
        window.setFrameOrigin(origin)
    }

    override func mouseUp(with event: NSEvent) {
        defer { grab = nil; moved = false }
        guard grab != nil, let window else { return }
        NSCursor.openHand.set()
        if moved { onMoveEnd?(window.convertPoint(toScreen: event.locationInWindow)) }
    }

    override func draw(_ dirtyRect: NSRect) {
        func color(_ rgb: Int, _ alpha: CGFloat = 1) -> NSColor {
            NSColor(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat(rgb >> 8 & 255)/255,
                    blue: CGFloat(rgb & 255)/255, alpha: alpha)
        }
        func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ c: NSColor) {
            c.setFill()
            NSBezierPath(ovalIn: NSRect(x: x-radius, y: y-radius, width: radius*2, height: radius*2)).fill()
        }
        func shape(_ c: Int, _ pts: [(CGFloat, CGFloat)]) {
            let path = NSBezierPath()
            for (i,p) in pts.enumerated() {
                let v = CGPoint(x:p.0,y:p.1)
                if i == 0 { path.move(to:v) } else { path.line(to:v) }
            }
            path.close()
            color(c).setFill()
            path.fill()
        }
        func pine(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, _ c: Int) {
            for i in 0...3 {
                let w = h*(0.24-0.041*CGFloat(i)), b = y+h*0.2*CGFloat(i)
                shape(c, [(x-w,b),(x,b+h*0.4),(x+w,b),(x,b+h*0.03)])
            }
        }
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: Int, _ r: CGFloat = 0) {
            color(hex).setFill()
            NSBezierPath(roundedRect: CGRect(x:x,y:y,width:w,height:h), xRadius:r, yRadius:r).fill()
        }
        func halo(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ hex: Int, _ opacity: CGFloat) {
            NSGradient(starting: color(hex,opacity), ending: color(hex,0))?.draw(
                fromCenter: CGPoint(x:x,y:y), radius:0, toCenter:CGPoint(x:x,y:y), radius:radius, options:[])
        }
        func spark(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
            shape(0xffefca,[(x-s,y),(x-s*0.18,y+s*0.22),(x,y+s*1.5),(x+s*0.18,y+s*0.22),
                            (x+s,y),(x+s*0.18,y-s*0.22),(x,y-s*1.5),(x-s*0.18,y-s*0.22)])
        }
        NSGradient(colors:[color(0xe6a697),color(0x716889),color(0x303f66),color(0x192941)])?.draw(in:bounds,angle:90)
        halo(278,40,102,0xffb082,0.5)
        dot(277,66,11,color(0xffe6b7))
        shape(0x72627e, [(0,0),(0,43),(164,33),(212,59),(259,32),(315,51),(372,25),(524,66),(552,42),(552,0)])
        for i in 0..<74 {
            pine(CGFloat(i)*8, 8, CGFloat(16+i*13%21), 0x495371)
        }
        for i in 0..<28 {
            pine(CGFloat(i)*21, 4, CGFloat(29+i*29%25), 0x2b405a)
        }
        shape(0x8993ae,[(0,0),(0,27),(172,17),(240,29),(340,14),(520,28),(555,12),(555,0)])
        // Distant warm windows across the valley
        for (x,y) in [(233,28),(301,24),(330,20)] as [(CGFloat,CGFloat)] {
            rect(x,y,17,9,0x423142)
            shape(0xe6d3d1,[(x-3,y+8),(x+5,y+16),(x+13,y+16),(x+20,y+8)])
            rect(x+3,y+3,3,4,0xffcf7a)
            rect(x+10,y+3,3,4,0xffcf7a)
            halo(x+8,y+5,15,0xff9755,0.5)
        }
        for (x,h) in [(184,72),(205,52),(354,56),(371,85),(480,74),(507,99),(535,126)] as [(CGFloat,CGFloat)] {
            pine(x,0,h,0x192f43)
            for i in 0...2 {
                let b = CGFloat(i)*0.20*h
                let w = h*(0.24-0.041*CGFloat(i))
                shape(0x64738c,[(x-w,b),(x-w*0.46,b+0.22*h),(x-w*0.64,b+0.09*h),(x+0.2*w,b+0.07*h)])
            }
        }
        for i in 1...155 {
            let x = CGFloat(i*223%553), y = CGFloat((i*79+i*i*17)%113)
            dot(x,y,[0.55,0.8,1,1.55,0.72][i%5],color(0xfff8ec,CGFloat(4+i%6)/10))
        }
        NSGradient(colors:[color(0x192c43),color(0x1e304c,0.92),color(0x203350,0)])?.draw(
            in: CGRect(x:0,y:0,width:243,height:116),angle:0)
        for (x,y,s) in [(20,99,2),(170,86,4),(132,18,2),(45,16,1),(216,88,2),(313,99,3),(385,68,2),(471,98,3)] as [(CGFloat,CGFloat,CGFloat)] {
            spark(x,y,s)
        }
        // A string of miniature bulbs over the Christmas party.
        let wire = NSBezierPath()
        wire.move(to: CGPoint(x: 145, y: 119))
        wire.curve(to: CGPoint(x: 348, y: 119), controlPoint1: CGPoint(x: 222,y: 82), controlPoint2: CGPoint(x: 293,y: 86))
        color(0x243650).setStroke()
        wire.lineWidth = 1.6
        wire.stroke()
        let lights = [0xff5c61,0xffdc68,0x5ee8ba,0xff9e61,0x93dfff]
        for i in 0..<9 {
            let t = CGFloat(i+1)/10
            let x = 145+231*t-18*t*t-10*t*t*t
            let y = 116 - 3*t*(1-t)*(37-4*t)
            let c = lights[i%5]
            halo(x,y,11,c,0.58)
            dot(x,y,3.4,color(c))
            dot(x-0.6,y+1,1.2,color(0xfff6d4))
        }
        shape(0xbacde2,[(156,0),(251,11),(335,16),(428,13),(523,22),(555,20),(555,0)])
        shape(0xfff3e4,[(220,0),(303,13),(395,6),(480,18),(557,16),(556,0)])
        // Snow-covered tree and its five-pointed star.
        for i in 0..<4 {
            let y = CGFloat(9+i*17), w = CGFloat(48-i*7)
            shape(0x0b4142,[(325-w,y),(325,y+38),(325+w,y),(325,y-5)])
            shape(0x19745b,[(325-w,y+4),(325,y+40),(325+w,y+4),(325,y+1)])
            shape(0xe4f3ee,[(325-w,y+4),(325-w*0.45,y+24),(325-w*0.56,y+13),(325,y+11),(325+w,y+4),(325,y+6)])
        }
        for (i,xy) in [(316,71),(334,62),(310,51),(325,44),(347,42),(301,29),(333,24),(357,21),(320,17)].enumerated() {
            let x = CGFloat(xy.0), y = CGFloat(xy.1), c = lights[i%4]
            halo(x,y,10,c,0.7)
            dot(x,y,3.5,color(c))
            dot(x-1,y+1,1,color(0xfff6cf))
        }
        halo(325,98,23,0xffce58,0.82)
        shape(0xffdf65,[(325,111),(329,102),(339,102),(331,95),(334,85),(325,91),(316,85),(319,95),(311,102),(321,102)])
        // Santa leans out of the snow, with a mitten raised in greeting.
        let red = 0xe33440, white = 0xfff8e9, dark = 0x392036
        halo(421,52,74,0xffac72,0.56)
        dot(421,-8,53,color(0xb8213a))
        dot(421,-15,54,color(red))
        shape(red,[(446,0),(478,43),(491,34),(465,0)])
        dot(485,46,13,color(0x0d6954))
        dot(474,44,5,color(0x168662))
        rect(469,31,26,9,white,4)
        for d: CGFloat in [-1,1] {
            dot(421+32*d,53,9,color(0xffae7e))
            dot(421+31*d,35,13,color(white))
            dot(421+22*d,22,14,color(white))
        }
        dot(421,32,32,color(white))
        dot(421,56,34,color(0xffbe8c))
        dot(421,38,27,color(white))
        dot(421,31,11,color(0x801637))
        dot(421,26,5,color(0xff7074))
        for d: CGFloat in [-1,1] {
            let x = 421 + d*14
            dot(421+23*d,48,6,color(0xf9846a))
            let smile = NSBezierPath()
            smile.move(to: CGPoint(x:x-4,y:53))
            smile.curve(to: CGPoint(x:x+4,y:53),controlPoint1:CGPoint(x:x-3,y:60),controlPoint2:CGPoint(x:x+3,y:60))
            smile.lineWidth = 3
            smile.lineCapStyle = .round
            color(dark).setStroke()
            smile.stroke()
            rect(x-7,62,14,4,white,2)
            rect(421+d*13-14,34,28,12,0xffffff,6)
        }
        dot(421,45,8,color(0xef5950))
        dot(419,48,2,color(0xffbc94))
        shape(0xb52238,[(382,72),(395,96),(432,111),(462,102),(464,82),(445,89),(455,71)])
        shape(red,[(385,75),(396,96),(432,111),(462,102),(464,87),(438,96),(450,74)])
        rect(380,67,81,14,0xead7db,7)
        rect(380,69,81,14,white,7)
        dot(465,84,11,color(white))
        spark(501,66,5)
        spark(366,87,4)
        func present(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ paper: Int, _ ribbon: Int) {
            let h = w*0.75
            rect(x,y,w,h,paper,2)
            rect(x-2,y+h-6,w+4,7,paper,2)
            rect(x,y+h-8,w,2,0x8a4047)
            rect(x+w*0.4,y,w*0.2,h,ribbon)
            for d: CGFloat in [-1,1] {
                let bow = NSBezierPath(ovalIn:NSRect(x:x+w*0.5+d*w*0.13-w*0.13,y:y+h,width:w*0.26,height:w*0.17))
                color(ribbon).setStroke()
                bow.lineWidth = 2.5
                bow.stroke()
            }
        }
        present(285,2,25,0xd82c46,0xffcf60)
        present(342,2,34,0xef4c47,0xffd667)
        present(370,0,22,0x2c9a87,0xffe6af)
        present(499,3,35,0xf4ad34,0xbd2442)
        present(479,0,25,0xee3948,0xffefa3)
        spark(320,35,3)
        spark(457,18,3)
    }
}
