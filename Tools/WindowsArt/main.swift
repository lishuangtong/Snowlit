import Cocoa
import SpriteKit

// Reuse the application's own artwork at build time. No SpriteKit runtime on Windows.
MainActor.assumeIsolated {
    _ = NSApplication.shared
    let dev = MTLCreateSystemDefaultDevice()!
    let q = dev.makeCommandQueue()!
    let scene = SnowScene(size: CGSize(width:1440,height:810))
    scene.tex = makeFlakeTexture()
    scene.speckTex = makeSpeckTexture()
    scene.bulbTex = makeBulbTexture()
    let renderer = SKRenderer(device:dev)
    let out = URL(fileURLWithPath:"Windows/Art",isDirectory:true)
    func render(_ name:String, _ width:Int, _ height:Int, _ draw:(CGContext)->Void) {
        let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        let ctx = NSGraphicsContext(bitmapImageRep:rep)!
        NSGraphicsContext.current = ctx
        draw(ctx.cgContext)
        NSGraphicsContext.restoreGraphicsState()
        try! rep.representation(using:.png,properties:[:])!.write(to:out.appendingPathComponent(name+".png"))
    }
    var frame = 0
    func sprite(_ node: SKNode, _ w:Int, _ h:Int, _ scale:CGFloat, _ x:CGFloat, _ y:CGFloat) -> CGImage {
        let stage = SKScene(size: CGSize(width:w,height:h))
        stage.backgroundColor = .clear
        let holder = SKNode()
        holder.setScale(scale)
        holder.position = CGPoint(x:x,y:y)
        node.removeFromParent()
        holder.addChild(node)
        stage.addChild(holder)
        renderer.scene = stage
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:w,height:h,mipmapped:false)
        desc.usage = [.renderTarget,.shaderRead]
        desc.storageMode = .shared
        let tex = dev.makeTexture(descriptor:desc)!
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = tex
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0,0,0,0)
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        frame += 1
        renderer.update(atTime:Double(frame)/60)
        let cmd = q.makeCommandBuffer()!
        renderer.render(withViewport:CGRect(x:0,y:0,width:w,height:h),commandBuffer:cmd,renderPassDescriptor:pass)
        cmd.commit()
        cmd.waitUntilCompleted()
        var data = Data(count:w*h*4)
        data.withUnsafeMutableBytes { p in tex.getBytes(p.baseAddress!,bytesPerRow:w*4,from:MTLRegionMake2D(0,0,w,h),mipmapLevel:0) }
        return CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:[.byteOrder32Little,CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedFirst.rawValue)],provider:CGDataProvider(data:data as CFData)!,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
    }
    render("winter",1104,232) { ctx in
        ctx.scaleBy(x:2,y:2)
        let banner = WinterHeader(frame:NSRect(x:0,y:0,width:552,height:116))
        banner.draw(banner.bounds)
    }
    render("santa",2560,3000) { ctx in
        let santa = GrandSanta()
        santa.dress(in:scene)
        for i in 0..<30 {
            let t = i<10 ? CGFloat(i)*0.11 : 1.1+CGFloat(i-10)*0.064
            santa.pose(t)
            ctx.draw(sprite(santa,512,500,0.72,256,24),in:CGRect(x:i%5*512,y:(5-i/5)*500,width:512,height:500))
        }
    }
    render("objects",960,416) { ctx in
        for (i,k) in SnowScene.BuddyKind.allCases.enumerated() {
            let node = scene.makeBuddyNode(kind:k).0
            ctx.draw(sprite(node,160,160,2.15,80,14),in:CGRect(x:i*160,y:256,width:160,height:160))
        }
        for i in 0..<4 {
            ctx.draw(sprite(scene.makeChristmasGiftBox(style:i).0,80,80,3,40,34),in:CGRect(x:i*80,y:176,width:80,height:80))
            ctx.draw(sprite(scene.makeSnowplow(style:i).0,240,144,2,120,14),in:CGRect(x:i*240,y:0,width:240,height:144))
        }
        ctx.draw(sprite(scene.makeReindeer(withSanta:true),600,110,1.12,300,40),in:CGRect(x:340,y:145,width:600,height:110))
    }
}
