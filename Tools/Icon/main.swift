import Cocoa

MainActor.assumeIsolated {
    let header = WinterHeader(frame: NSRect(x: 0, y: 0, width: 552, height: 116))
    let folder = URL(fileURLWithPath: CommandLine.arguments[1])
    for size in [16,32,128,256,512] {
        for scale in [1,2] {
            let n = size * scale
            let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)!
            let ctx = NSGraphicsContext.current!.cgContext
            let unit = CGFloat(n) / 136
            ctx.scaleBy(x: unit,y: unit)
            ctx.translateBy(x: 10-363,y: 10)
            let clip = NSBezierPath(roundedRect: NSRect(x:363,y:0,width:116,height:116),xRadius:26,yRadius:26)
            clip.addClip()
            header.draw(header.bounds)
            NSColor.white.withAlphaComponent(0.24).setStroke()
            clip.lineWidth = 1.6
            clip.stroke()
            NSGraphicsContext.restoreGraphicsState()
            let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
            try! image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
        }
    }
}
