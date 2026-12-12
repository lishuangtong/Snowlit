import Cocoa
import SpriteKit

/// Front-facing puppet. Coordinates are in design points, with the belt at y = 0.
final class GrandSanta: SKNode {
    let face = SKNode(), sack = SKNode(), pom = SKNode(), mouth = SKNode()
    var eyes = [SKNode](), hands = [SKNode](), sleeves = [SKNode]()
    var parcels = [SKNode]()
    var throwsMade = 0
    let cherry = 0xe92a3c, wine = 0x941631, cream = 0xfff8e6, gold = 0xffcc55

    @discardableResult
    func oval(_ parent: SKNode, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
              _ color: Int, _ z: CGFloat, corner: CGFloat? = nil) -> SKShapeNode {
        let size = CGSize(width: w, height: h)
        let n = corner.map { SKShapeNode(rectOf: size, cornerRadius: $0) } ?? SKShapeNode(ellipseOf: size)
        n.fillColor = NSColor(srgbRed: CGFloat(color >> 16)/255, green: CGFloat(color >> 8 & 255)/255,
                              blue: CGFloat(color & 255)/255, alpha: 1)
        n.strokeColor = .clear
        n.position = CGPoint(x: x, y: y)
        n.zPosition = z
        parent.addChild(n)
        return n
    }

    func dress(in scene: SnowScene) {
        oval(self, 0, 33, 437, 417, wine, 0)
        oval(self, 0, 57, 410, 379, cherry, 0.1)
        oval(self, 0, 10, 427, 54, 0x372136, 0.2, corner: 14)
        face.zPosition = 1
        addChild(face)
        // Fur silhouette, ears and warm reflected light under the cap.
        oval(face, 0, -30, 301, 319, 0xe7def0, 0)
        for d: CGFloat in [-1,1] {
            oval(face, 133*d, 2, 52, 67, 0xf08a67, 0.1)
            oval(face, 128*d, 3, 32, 43, 0xffb485, 0.2)
        }
        oval(face, 0, 17, 266, 243, 0xf9a271, 0.3)
        oval(face, 0, 9, 252, 202, 0xffc18f, 0.4)
        oval(face, 0, -103, 251, 183, 0xe0d9eb, 0.5)
        oval(face, 0, -92, 249, 181, cream, 0.6)
        for d: CGFloat in [-1,1] {
            oval(face, d*90, -7, 53, 36, 0xff816a, 0.5)
            for i in 0...3 {
                let x = d * (122 - CGFloat(i)*32)
                let y = -43 - CGFloat(i)*35
                oval(face, x, y-10, 85, 97, 0xe0d9eb, 0.55)
                oval(face, x, y, 85, 97, cream, 0.7)
            }
            let eye = SKNode()
            eye.position = CGPoint(x: d*54, y: 26)
            eye.zPosition = 1
            face.addChild(eye)
            eyes.append(eye)
            oval(eye, 0, 0, 22, 32, 0x392033, 0)
            oval(eye, -3, 6, 8, 9, 0xffffff, 0.1)
            oval(face, 56*d, 58, 57, 19, cream, 1.1).zRotation = -d*0.12
            let rim = oval(face, d*56, 4, 81, 63, gold, 1.2)
            rim.strokeColor = rim.fillColor
            rim.lineWidth = 6
            rim.strokeColor = NSColor(srgbRed: 0.74, green: 0.38, blue: 0.09, alpha: 1)
            rim.fillColor = NSColor.white.withAlphaComponent(0.07)
        }
        mouth.zPosition = 1.25
        mouth.position.y = -70
        face.addChild(mouth)
        oval(mouth, 0, 0, 56, 48, 0x61182a, 0)
        oval(mouth, 0, -11, 34, 19, 0xf36467, 0.1)
        for d: CGFloat in [-1,1] {
            oval(face, d*44, -44, 110, 52, 0xe8d4d0, 1.3).zRotation = -d*0.2
            oval(face, d*44, -37, 110, 52, 0xffffff, 1.4).zRotation = -d*0.2
        }
        oval(face, 0, -14, 68, 52, 0xe85548, 1.5)
        oval(face, 0, -9, 65, 45, 0xff7960, 1.6)
        oval(face, -10, 1, 19, 9, 0xffc9a2, 1.7)
        oval(face, 0, 161, 296, 163, wine, 2)
        oval(face, 15, 167, 291, 156, cherry, 2.1)
        oval(face, 105, 174, 212, 92, cherry, 2.2).zRotation = -0.52
        oval(face, 0, 111, 321, 59, 0xe6ddea, 2.3, corner: 32)
        oval(face, 0, 117, 321, 56, cream, 2.4, corner: 29)
        pom.zPosition = 2.6
        face.addChild(pom)
        oval(pom, 0, -6, 85, 85, 0xe0d9eb, 0)
        oval(pom, -3, 2, 82, 82, cream, 0.1)

        sack.zPosition = 4
        addChild(sack)
        oval(sack, 0, -55, 318, 248, 0x084540, 0)
        oval(sack, -8, -46, 290, 225, 0x107564, 0.1)
        oval(sack, 0, 65, 239, 78, gold, 0.2)
        oval(sack, 0, 68, 218, 55, 0x462239, 0.3)
        for i in -1...1 {
            let gift = scene.makeChristmasGiftBox(style: i+1).0
            gift.position = CGPoint(x: CGFloat(i)*55, y: 86)
            gift.zRotation = CGFloat(i) * -0.32
            gift.setScale(3.2)
            gift.zPosition = 0.4
            sack.addChild(gift)
        }
        oval(sack, 0, 42, 243, 41, 0xffb538, 2, corner: 20)
        oval(sack, 0, 52, 241, 30, gold, 2.1, corner: 15)
        for d: CGFloat in [-1,1] {
            oval(sack, d*29, 25, 67, 38, 0xf64042, 2.2).zRotation = d*0.35
            oval(sack, d*22, 0, 25, 61, wine, 2.15, corner: 4).zRotation = d*0.45
            let sleeve = SKNode()
            sleeve.zPosition = 3.8
            addChild(sleeve)
            sleeves.append(sleeve)
            oval(sleeve, 80, 0, 252, 98, wine, 0, corner: 49)
            oval(sleeve, 80, 6, 240, 86, cherry, 0.1, corner: 43)
            let hand = SKNode()
            hand.zPosition = 7
            addChild(hand)
            hands.append(hand)
            oval(hand, 0, -27, 92, 42, 0xeee5e6, 0, corner: 19)
            oval(hand, 0, 18, 79, 84, 0x115348, 0.1)
            oval(hand, -d*34, 12, 35, 52, 0x187763, 0.2).zRotation = d*0.55
            oval(hand, 0, -20, 92, 32, cream, 0.3, corner: 14)
            let parcel = scene.makeChristmasGiftBox(style: d < 0 ? 0 : 2).0
            parcel.zPosition = 8
            addChild(parcel)
            parcels.append(parcel)
        }
        oval(sack, 0, 27, 32, 32, cherry, 2.3)
    }

    func pose(_ t: CGFloat) {
        func ease(_ v: CGFloat) -> CGFloat {
            let u = min(1, max(0,v))
            return u*u*(3-2*u)
        }
        let cycle = max(0, t-1.1)/1.28
        let p = cycle.truncatingRemainder(dividingBy: 1)
        let wave = t < 1.1 || t >= 7.5
        let lift = wave ? 0 : ease((p-0.22)/0.31) - ease((p-0.64)/0.36)
        let dip = wave ? 0 : sin(.pi*min(1,p/0.4))
        face.position = CGPoint(x: 10*sin(t*3), y: 343 + 9*sin(t*5) + 15*lift - 28*dip)
        face.zRotation = 0.065*sin(t*3)
        mouth.yScale = 0.78 + 0.22*cos(t*13)
        pom.position = CGPoint(x: 194 + 6*sin(t*5), y: 119 + 12*cos(t*5))
        for eye in eyes { eye.yScale = max(0.07, min(1, abs((t+0.6).truncatingRemainder(dividingBy: 2.2)-1)*12)) }
        sack.yScale = 1 - 0.14*dip + 0.06*lift
        for i in 0...1 {
            let d: CGFloat = i == 0 ? -1 : 1
            let hand = hands[i], sleeve = sleeves[i], parcel = parcels[i]
            let salute = wave ? min(ease(t/0.55), ease((1.1-t)/0.31) + ease((t-7.5)/0.34)) : 0
            let reach = lift + salute
            hand.position = CGPoint(x: d*(103 + 182*reach + 24*salute*sin(12*t)),
                                    y: 105 - dip*48 + reach*207 + 24*salute*cos(12*t))
            hand.zRotation = -d*(0.38*reach + 0.36*salute*sin(12*t))
            sleeve.position = CGPoint(x: d*166, y: 136)
            let dx = hand.position.x - sleeve.position.x, dy = hand.position.y - sleeve.position.y
            sleeve.zRotation = atan2(dy, dx)
            sleeve.xScale = max(0.35, hypot(dx,dy)/173)
            parcel.position = CGPoint(x: hand.position.x, y: hand.position.y+53)
            parcel.setScale(4.6*ease((p-0.16)/0.16))
            parcel.zRotation = -d*0.25
            parcel.isHidden = wave || p < 0.16 || p >= 0.52
        }
    }
}
