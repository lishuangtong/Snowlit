import Cocoa
import SpriteKit
import AVFoundation

@MainActor final class GiftSounds {
    static let shared = GiftSounds()
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "giftSounds") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "giftSounds")
            if !newValue { shared.stop() }
        }
    }
    private var players = [Int:AVAudioPlayer]()
    func play(_ cue: Int) {
        guard Self.enabled, !Cfg.muteEffects else { return }
        if players[cue] == nil {
            let file = "santa-\(cue)"
            let url = Bundle.main.url(forResource: file, withExtension: "wav") ??
                URL(fileURLWithPath: "assets/effects/\(file).wav")
            players[cue] = try? AVAudioPlayer(contentsOf: url)
        }
        players[cue]?.currentTime = 0
        players[cue]?.play()
    }
    func stop() { for player in players.values { player.stop() } }
}

extension SnowScene {
    func cancelGiftShow() {
        if giantSanta != nil { GiftSounds.shared.stop() }
        giantSanta?.removeAllActions()
        giantSanta?.removeFromParent()
        giantSanta = nil
    }

    func startGiftShow() {
        guard giantSanta == nil, size.width > 100 else { return }
        let santa = GrandSanta()
        santa.dress(in: self)
        let scale = min(size.height / 685, size.width / 775)
        santa.setScale(scale)
        santa.position = CGPoint(x: size.width / 2, y: -650 * scale)
        santa.zPosition = 6
        world.addChild(santa)
        giantSanta = santa
        showWave += 1
        GiftSounds.shared.play(0)
        let show = SKAction.customAction(withDuration: 9.3) { [weak self] node, t in
            guard let self, let actor = node as? GrandSanta else { return }
            let entry = 1 - pow(max(0,1-t/0.93), 3)
            let exit = pow(max(0,(t-8.35)/0.95), 2)
            actor.position.y = scale * (-650 + 680*(entry-exit) + 7*sin(t*5))
            actor.pose(t)
            if actor.throwsMade < 5 && t >= 1.1 + (CGFloat(actor.throwsMade)+0.52)*1.28 {
                actor.throwsMade += 1
                GiftSounds.shared.play(actor.throwsMade)
                self.tossGifts(actor)
            } else if actor.throwsMade == 5 && t >= 7.65 {
                actor.throwsMade += 1
                GiftSounds.shared.play(6)
            }
        }
        santa.run(.sequence([show, .removeFromParent(), .run { [weak self] in self?.giantSanta = nil }]))
    }

    private func tossGifts(_ actor: GrandSanta) {
        let gravity = Cfg.gravity * 0.34
        for (side, parcel) in actor.parcels.enumerated() {
            let start = actor.convert(parcel.position, to: world)
            spawnBurstParticles(at: start, hearts: true)
            for lane in 0..<6 {
                if droppedGifts.count >= 72 {
                    guard let index = droppedGifts.firstIndex(where: { $0.resting && !$0.claimed }) else { break }
                    let old = droppedGifts.remove(at: index)
                    old.node.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
                }
                let style = lane == 0 ? (side == 0 ? 0 : 2) : Int.random(in: 0...3)
                let (node, half) = makeChristmasGiftBox(style: style)
                node.position = start
                node.zPosition = 16
                node.setScale(lane == 0 ? actor.xScale * 4.6 : 2.4)
                let shrink = SKAction.scale(to: 1.7, duration: 0.66)
                shrink.timingMode = .easeOut
                node.run(.sequence([shrink, .wait(forDuration: 0.9), .scale(to: 1, duration: 0.52)]))
                if lane == 0 {
                    let trail = SKEmitterNode()
                    trail.particleBirthRate = 36
                    trail.numParticlesToEmit = 38
                    trail.particleLifetime = 0.45
                    trail.particleSize = CGSize(width: 6, height: 6)
                    trail.particleColor = .systemYellow
                    trail.particleAlphaSpeed = -2.2
                    trail.particleScaleSpeed = -1.8
                    trail.particleSpeed = 40
                    trail.emissionAngleRange = 2 * .pi
                    trail.targetNode = world
                    node.addChild(trail)
                    trail.run(.sequence([.wait(forDuration: 1.7), .removeFromParent()]))
                }
                world.addChild(node)
                // Solve the ballistic arc for a chosen apex and landing lane.
                let apex = size.height * rnd(0.77, 1.04)
                let vy = sqrt(2 * gravity * max(1, apex - start.y))
                let flight = (vy + sqrt(2 * gravity * apex)) / gravity
                let fraction = (CGFloat(lane) + rnd(0.15,0.85))/12
                let target = size.width * (side == 0 ? fraction : 1-fraction)
                let vx = (target-start.x)/flight - Cfg.windBias * 14 * flight
                droppedGifts.append(DroppedGift(node: node, vel: CGVector(dx: vx, dy: vy),
                                                rotVel: rnd(-4,4), halfH: half, waveID: showWave))
            }
        }
    }
}
