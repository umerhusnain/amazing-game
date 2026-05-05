//
//  GameScene.swift
//  amazing-game
//

import SpriteKit
#if os(macOS)
import AppKit
#elseif os(iOS) || os(tvOS) || os(visionOS)
import UIKit
#endif

final class GameScene: SKScene, SKPhysicsContactDelegate {

    // MARK: - Categories

    private enum PhysicsCategory {
        static let bird: UInt32      = 1 << 0
        static let obstacle: UInt32  = 1 << 1
        static let scoreGate: UInt32 = 1 << 2
    }

    private enum GameState { case ready, playing, gameOver }

    // MARK: - Background layers

    /// Bottom of the stack: gradient sky tinted by tier.
    private let skySprite = SKSpriteNode()
    /// Above the gradient: dawn mountains. Fades and tints as we climb.
    private let farSprite = SKSpriteNode()
    /// Two stacked sprites that scroll downward as a tiling parallax band.
    private let midLayerNodes = [SKSpriteNode(), SKSpriteNode()]
    private let nearLayerNodes = [SKSpriteNode(), SKSpriteNode()]
    /// Tier-tinted atmospheric wash that pushes the parallax back so
    /// obstacles read clearly against it. Sits above the near layer and
    /// below the obstacle layer.
    private let hazeSprite = SKSpriteNode(color: .clear, size: .zero)

    // MARK: - Gameplay nodes

    private let obstacleLayer = SKNode()
    private let bird          = SKSpriteNode()

    private let bezelLeft   = SKShapeNode()
    private let bezelRight  = SKShapeNode()
    private let bezelTop    = SKShapeNode()
    private let bezelBottom = SKShapeNode()

    // MARK: - HUD nodes

    private let scoreLabel        = SKLabelNode(fontNamed: GameTheme.Font.display)
    private let altitudeUnitLabel = SKLabelNode(fontNamed: GameTheme.Font.body)
    private let tierLabel         = SKLabelNode(fontNamed: GameTheme.Font.body)
    private let titleLogo         = SKSpriteNode()
    private let promptPlate       = SKSpriteNode()
    private let promptLabel       = SKLabelNode(fontNamed: GameTheme.Font.body)
    private let gameOverPlate     = SKSpriteNode()
    private let gameOverLabel     = SKLabelNode(fontNamed: GameTheme.Font.display)
    private let restartLabel      = SKLabelNode(fontNamed: GameTheme.Font.body)

    // MARK: - State

    private var state: GameState = .ready
    private var birdFrames: [SKTexture] = []
    private var birdAspect: CGFloat = 1
    private var altitude = 0
    private var lastUpdateTime: TimeInterval = 0
    private var obstacleTimer: TimeInterval = 0
    private var nextObstacleInterval: TimeInterval = 1.25
    private var currentTier: GameTheme.Tier = GameTheme.tiers[0]
    private var currentTierIndex: Int = 0

    private var playArea: CGRect = .zero
    private var unit: CGFloat = 1

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        anchorPoint = .zero
        physicsWorld.gravity = CGVector(dx: 0, dy: -7.4)
        physicsWorld.contactDelegate = self

        configureBackground()
        addChild(obstacleLayer)
        configureBezels()
        configureBird()
        configureHUD()

        recomputeLayout()
        applyTier(currentTier, index: 0, animated: false)
        resetGame()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        recomputeLayout()
        applyTier(currentTier, index: currentTierIndex, animated: false)
        if state != .playing {
            bird.position = idleBirdPosition
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = lastUpdateTime == 0
            ? 0
            : min(currentTime - lastUpdateTime, 1.0 / 30.0)
        lastUpdateTime = currentTime

        switch state {
        case .ready:
            let phase = currentTime.truncatingRemainder(dividingBy: 2)
            let bob = CGFloat(sin(phase * .pi)) * 8 * unit
            bird.position.y = idleBirdPosition.y + bob
        case .playing:
            tickPlaying(dt: dt)
        case .gameOver:
            break
        }

        scrollParallax(dt: dt)
    }

    private func tickPlaying(dt: TimeInterval) {
        obstacleTimer += dt
        if obstacleTimer >= nextObstacleInterval {
            obstacleTimer = 0
            spawnObstaclePair()           // sets nextObstacleInterval based on current difficulty
        }
        updateBirdRotation()
        clampBirdToPlayArea()

        if bird.position.y < playArea.minY - 80 * unit {
            endGame()
        }
    }

    // MARK: - Background

    private func configureBackground() {
        skySprite.zPosition = -1100
        skySprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        addChild(skySprite)

        farSprite.texture = SKTexture(imageNamed: GameTheme.Asset.bgFar)
        farSprite.zPosition = -900
        farSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        addChild(farSprite)

        let midTexture = SKTexture(imageNamed: GameTheme.Asset.bgMid)
        for node in midLayerNodes {
            node.texture = midTexture
            node.zPosition = -700
            node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            node.alpha = 0.92
            addChild(node)
        }

        let nearTexture = SKTexture(imageNamed: GameTheme.Asset.bgNear)
        for node in nearLayerNodes {
            node.texture = nearTexture
            node.zPosition = -400
            node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            node.alpha = 0.85
            addChild(node)
        }

        hazeSprite.zPosition = -200
        hazeSprite.alpha = 0.38
        hazeSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        hazeSprite.color = currentTier.skyTop
        addChild(hazeSprite)
    }

    private func configureBezels() {
        for bezel in [bezelLeft, bezelRight, bezelTop, bezelBottom] {
            bezel.lineWidth = 0
            bezel.fillColor = GameTheme.bezelColor
            bezel.strokeColor = .clear
            bezel.zPosition = 1000
            addChild(bezel)
        }
    }

    // MARK: - Layout

    private var idleBirdPosition: CGPoint {
        CGPoint(x: playArea.midX, y: playArea.midY - playArea.height * 0.05)
    }

    private func recomputeLayout() {
        let widthFromHeight = size.height * GameTheme.aspect
        let heightFromWidth = size.width / GameTheme.aspect
        if widthFromHeight <= size.width {
            playArea = CGRect(x: (size.width - widthFromHeight) * 0.5,
                              y: 0,
                              width: widthFromHeight,
                              height: size.height)
        } else {
            playArea = CGRect(x: 0,
                              y: (size.height - heightFromWidth) * 0.5,
                              width: size.width,
                              height: heightFromWidth)
        }
        unit = playArea.width / GameTheme.referenceSize.width

        // Sky covers entire scene so the bezels feel intentional.
        skySprite.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        skySprite.size = size

        // Haze fills the play area only — bezels cover the rest.
        hazeSprite.position = CGPoint(x: playArea.midX, y: playArea.midY)
        hazeSprite.size = playArea.size

        // Mountains fill the playArea exactly.
        farSprite.position = CGPoint(x: playArea.midX, y: playArea.midY)
        farSprite.size = playArea.size

        // Tiled parallax layers — two sprites stacked vertically.
        for (i, node) in midLayerNodes.enumerated() {
            node.size = playArea.size
            node.position = CGPoint(x: playArea.midX,
                                    y: playArea.midY + CGFloat(i) * playArea.height)
        }
        for (i, node) in nearLayerNodes.enumerated() {
            node.size = playArea.size
            node.position = CGPoint(x: playArea.midX,
                                    y: playArea.midY + CGFloat(i) * playArea.height)
        }

        // Bezels.
        bezelLeft.path   = CGPath(rect: CGRect(x: 0, y: 0,
                                               width: playArea.minX,
                                               height: size.height), transform: nil)
        bezelRight.path  = CGPath(rect: CGRect(x: playArea.maxX, y: 0,
                                               width: size.width - playArea.maxX,
                                               height: size.height), transform: nil)
        bezelTop.path    = CGPath(rect: CGRect(x: 0, y: playArea.maxY,
                                               width: size.width,
                                               height: size.height - playArea.maxY), transform: nil)
        bezelBottom.path = CGPath(rect: CGRect(x: 0, y: 0,
                                               width: size.width,
                                               height: playArea.minY), transform: nil)

        // Bird display size derived from texture aspect.
        let targetHeight = playArea.height * 0.075
        bird.size = CGSize(width: targetHeight * birdAspect, height: targetHeight)

        let savedVelocity = bird.physicsBody?.velocity ?? .zero
        let savedDynamic  = bird.physicsBody?.isDynamic ?? false
        bird.physicsBody = makeBirdPhysicsBody()
        bird.physicsBody?.velocity = savedVelocity
        bird.physicsBody?.isDynamic = savedDynamic

        layoutHUD()
    }

    private func layoutHUD() {
        scoreLabel.fontSize = 110 * unit
        scoreLabel.position = CGPoint(x: playArea.midX,
                                      y: playArea.maxY - 130 * unit)

        altitudeUnitLabel.fontSize = 26 * unit
        altitudeUnitLabel.position = CGPoint(x: scoreLabel.position.x,
                                             y: scoreLabel.position.y - 78 * unit)

        tierLabel.fontSize = 22 * unit
        tierLabel.position = CGPoint(x: playArea.midX,
                                     y: playArea.maxY - 40 * unit)

        // Title logo: 1024×512 source — preserve 2:1 aspect.
        let logoWidth = playArea.width * 0.78
        titleLogo.size = CGSize(width: logoWidth, height: logoWidth * 0.5)
        titleLogo.position = CGPoint(x: playArea.midX,
                                     y: playArea.midY + playArea.height * 0.22)

        // Wooden plate behind the prompt — 512×160 source = 3.2:1.
        // The carved wooden frame eats ~14% of the plate width on each side
        // and ~18% of the height on top/bottom, so text must live inside that.
        let plateWidth = playArea.width * 0.70
        let plateHeight = plateWidth / 3.2
        promptPlate.size = CGSize(width: plateWidth, height: plateHeight)
        promptPlate.position = CGPoint(x: playArea.midX,
                                       y: playArea.midY - playArea.height * 0.22)

        let promptInnerWidth  = plateWidth  * 0.72
        let promptInnerHeight = plateHeight * 0.62
        promptLabel.fontSize = plateHeight * 0.46
        fitLabel(promptLabel, maxWidth: promptInnerWidth, maxHeight: promptInnerHeight)

        // Game-over plate is a bit larger because it carries two stacked lines.
        let goPlateWidth = plateWidth * 1.20
        let goPlateHeight = goPlateWidth / 3.2
        gameOverPlate.size = CGSize(width: goPlateWidth, height: goPlateHeight)
        gameOverPlate.position = CGPoint(x: playArea.midX,
                                         y: playArea.midY + playArea.height * 0.04)

        let goInnerWidth = goPlateWidth * 0.72
        gameOverLabel.fontSize = goPlateHeight * 0.42
        fitLabel(gameOverLabel,
                 maxWidth: goInnerWidth,
                 maxHeight: goPlateHeight * 0.40)
        gameOverLabel.position = CGPoint(x: 0, y: goPlateHeight * 0.14)

        restartLabel.fontSize = goPlateHeight * 0.22
        fitLabel(restartLabel,
                 maxWidth: goInnerWidth,
                 maxHeight: goPlateHeight * 0.22)
        restartLabel.position = CGPoint(x: 0, y: -goPlateHeight * 0.22)
    }

    /// Shrinks a label's font size so its rendered frame fits inside
    /// `maxWidth` × `maxHeight`. Never grows the label.
    private func fitLabel(_ label: SKLabelNode,
                          maxWidth: CGFloat,
                          maxHeight: CGFloat) {
        guard label.text?.isEmpty == false else { return }
        let frame = label.frame
        guard frame.width > 0, frame.height > 0 else { return }
        let widthScale = maxWidth / frame.width
        let heightScale = maxHeight / frame.height
        let scale = min(1.0, min(widthScale, heightScale))
        if scale < 1.0 {
            label.fontSize *= scale
        }
    }

    // MARK: - Bird

    private func configureBird() {
        birdFrames = Self.makeFrames(from: GameTheme.Asset.birdSheet,
                                     columns: GameTheme.Asset.birdColumns,
                                     rows: GameTheme.Asset.birdRows)
        if let first = birdFrames.first {
            bird.texture = first
            let texSize = first.size()
            birdAspect = texSize.height > 0 ? texSize.width / texSize.height : 1
        }
        bird.zPosition = 20
        addChild(bird)
    }

    private func makeBirdPhysicsBody() -> SKPhysicsBody {
        let radius = max(1, min(bird.size.width, bird.size.height) * 0.36)
        let body = SKPhysicsBody(circleOfRadius: radius)
        body.allowsRotation = false
        body.linearDamping = 0.08
        body.restitution = 0
        body.categoryBitMask = PhysicsCategory.bird
        body.contactTestBitMask = PhysicsCategory.obstacle | PhysicsCategory.scoreGate
        body.collisionBitMask = PhysicsCategory.obstacle
        return body
    }

    private func clampBirdToPlayArea() {
        let halfW = bird.size.width * 0.5
        if bird.position.x < playArea.minX + halfW {
            bird.position.x = playArea.minX + halfW
            if let v = bird.physicsBody?.velocity, v.dx < 0 {
                bird.physicsBody?.velocity.dx = 0
            }
        } else if bird.position.x > playArea.maxX - halfW {
            bird.position.x = playArea.maxX - halfW
            if let v = bird.physicsBody?.velocity, v.dx > 0 {
                bird.physicsBody?.velocity.dx = 0
            }
        }
        let halfH = bird.size.height * 0.5
        if bird.position.y > playArea.maxY - halfH {
            bird.position.y = playArea.maxY - halfH
            if let v = bird.physicsBody?.velocity, v.dy > 0 {
                bird.physicsBody?.velocity.dy = 0
            }
        }
    }

    private func updateBirdRotation() {
        let dy = bird.physicsBody?.velocity.dy ?? 0
        bird.zRotation = max(-0.7, min(0.55, dy / (820 * unit)))
    }

    // MARK: - HUD setup

    private func configureHUD() {
        // Numbers
        configureLabel(scoreLabel, text: "0", color: .white)
        configureLabel(altitudeUnitLabel, text: "altitude (m)",
                       color: SKColor(white: 1, alpha: 0.75))
        configureLabel(tierLabel, text: "",
                       color: SKColor(white: 1, alpha: 0.85))

        // Title logo (replaces text title)
        titleLogo.texture = SKTexture(imageNamed: GameTheme.Asset.titleLogo)
        titleLogo.zPosition = 100
        addChild(titleLogo)

        // Wooden plates behind prompts.
        let plateTexture = SKTexture(imageNamed: GameTheme.Asset.buttonPlate)

        promptPlate.texture = plateTexture
        promptPlate.zPosition = 99
        addChild(promptPlate)
        promptLabel.text = "TAP LEFT OR RIGHT"
        promptLabel.fontColor = SKColor(red: 1.00, green: 0.92, blue: 0.72, alpha: 1)
        promptLabel.zPosition = 1
        promptLabel.horizontalAlignmentMode = .center
        promptLabel.verticalAlignmentMode = .center
        promptPlate.addChild(promptLabel)

        gameOverPlate.texture = plateTexture
        gameOverPlate.zPosition = 99
        gameOverPlate.alpha = 0
        addChild(gameOverPlate)

        gameOverLabel.text = ""
        gameOverLabel.fontColor = SKColor(red: 1.00, green: 0.92, blue: 0.72, alpha: 1)
        gameOverLabel.zPosition = 1
        gameOverLabel.horizontalAlignmentMode = .center
        gameOverLabel.verticalAlignmentMode = .center
        gameOverPlate.addChild(gameOverLabel)

        restartLabel.text = "Tap to retry"
        restartLabel.fontColor = SKColor(red: 0.95, green: 0.86, blue: 0.62, alpha: 0.95)
        restartLabel.zPosition = 1
        restartLabel.horizontalAlignmentMode = .center
        restartLabel.verticalAlignmentMode = .center
        gameOverPlate.addChild(restartLabel)
    }

    private func configureLabel(_ label: SKLabelNode, text: String, color: SKColor) {
        label.text = text
        label.fontColor = color
        label.zPosition = 100
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center
        addChild(label)
    }

    // MARK: - Game flow

    private func startGame() {
        state = .playing
        titleLogo.run(.fadeOut(withDuration: 0.18))
        promptPlate.run(.fadeOut(withDuration: 0.18))
        gameOverPlate.run(.fadeOut(withDuration: 0.18))
        bird.physicsBody?.isDynamic = true
        lastUpdateTime = 0
        obstacleTimer = nextObstacleInterval
        playSoundIfAvailable(SoundCatalog.startGame)
    }

    private func resetGame() {
        state = .ready
        altitude = 0
        scoreLabel.text = "0"
        obstacleTimer = 0
        nextObstacleInterval = 1.0

        obstacleLayer.removeAllChildren()
        bird.removeAllActions()
        bird.position = idleBirdPosition
        bird.zRotation = 0
        bird.alpha = 1
        bird.physicsBody?.velocity = .zero
        bird.physicsBody?.angularVelocity = 0
        bird.physicsBody?.isDynamic = false
        if let first = birdFrames.first { bird.texture = first }

        currentTier = GameTheme.tiers[0]
        currentTierIndex = 0
        applyTier(currentTier, index: 0, animated: false)
        tierLabel.text = currentTier.label.uppercased()

        titleLogo.alpha = 1
        promptPlate.alpha = 1
        gameOverPlate.alpha = 0
    }

    private func endGame() {
        guard state == .playing else { return }
        state = .gameOver
        bird.removeAllActions()
        bird.texture = birdFrames[safe: 6] ?? bird.texture
        bird.physicsBody?.velocity = CGVector(dx: 0, dy: -160 * unit)
        playSoundIfAvailable(SoundCatalog.hit)
        gameOverLabel.text = "ALTITUDE \(altitude)m"
        layoutHUD()                 // re-fit the label to its plate at the new text length
        gameOverPlate.alpha = 0
        gameOverPlate.run(.fadeIn(withDuration: 0.25))
    }

    // MARK: - Input

    #if os(iOS) || os(tvOS) || os(visionOS)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        handleInput(at: touch.location(in: self))
    }
    #endif

    #if os(macOS)
    override func mouseDown(with event: NSEvent) {
        handleInput(at: event.location(in: self))
    }

    override func keyDown(with event: NSEvent) {
        let direction: CGFloat
        switch event.keyCode {
        case 123: direction = -1
        case 124: direction = 1
        default:  direction = bird.xScale < 0 ? -1 : 1
        }
        let virtualX = direction < 0 ? playArea.minX + 1 : playArea.maxX - 1
        handleInput(at: CGPoint(x: virtualX, y: playArea.midY))
    }
    #endif

    private func handleInput(at point: CGPoint) {
        switch state {
        case .ready:
            startGame()
            flap(toward: point.x < playArea.midX ? -1 : 1)
        case .playing:
            flap(toward: point.x < playArea.midX ? -1 : 1)
        case .gameOver:
            resetGame()
        }
    }

    private func flap(toward direction: CGFloat) {
        bird.physicsBody?.velocity = CGVector(dx: direction * 235 * unit,
                                              dy: 430 * unit)
        bird.removeAction(forKey: "flap")
        let frames = [birdFrames[safe: 1], birdFrames[safe: 2]].compactMap { $0 }
        if !frames.isEmpty {
            bird.run(.animate(with: frames,
                              timePerFrame: 0.06,
                              resize: false,
                              restore: true),
                     withKey: "flap")
        }
        bird.xScale = direction < 0 ? -abs(bird.xScale) : abs(bird.xScale)
        playSoundIfAvailable(SoundCatalog.jump)
    }

    // MARK: - Difficulty curve

    /// 0 at altitudes ≤ 2 (gentle warm-up), ramps linearly to 1.0 by
    /// altitude 30, then plateaus. All three difficulty levers (gap width,
    /// scroll duration, spawn cadence) read this so they ramp together.
    private var difficulty: CGFloat {
        let raw = (CGFloat(altitude) - 2) / 28.0
        return min(1.0, max(0, raw))
    }

    private struct SpawnParameters {
        let duration: TimeInterval        // seconds for an obstacle to traverse the screen
        let intervalRange: ClosedRange<TimeInterval>  // spacing between spawns
        let gapRange: ClosedRange<CGFloat>            // horizontal gap between left/right gates
    }

    private func currentSpawnParameters() -> SpawnParameters {
        let d = difficulty

        // Scroll duration: 4.2s at start → 2.7s at peak.
        let duration = 4.2 - 1.5 * Double(d)

        // Spawn cadence: hold roughly the same vertical density (interval / duration ratio).
        let intervalLow  = duration * 0.26
        let intervalHigh = duration * 0.34

        // Gap width: a generous easy floor, narrowing toward a hard floor that's
        // still ~1.7× the bird's width so the player can always thread through.
        let easyMin = max(280 * unit, bird.size.width * 2.6)
        let hardMin = max(165 * unit, bird.size.width * 1.7)
        let minGap = easyMin + (hardMin - easyMin) * d

        let easyMax = max(minGap + 60 * unit, playArea.width * 0.50)
        let hardMax = max(minGap + 40 * unit, playArea.width * 0.30)
        let maxGap = easyMax + (hardMax - easyMax) * d

        return SpawnParameters(
            duration: duration,
            intervalRange: intervalLow...intervalHigh,
            gapRange: minGap...max(minGap + 5 * unit, maxGap))
    }

    // MARK: - Obstacles (sprite-based leaf gates)

    private func spawnObstaclePair() {
        let params = currentSpawnParameters()
        nextObstacleInterval = Double.random(in: params.intervalRange)

        let gapWidth = CGFloat.random(in: params.gapRange)
        let lowerX = playArea.minX + gapWidth * 0.5 + 30 * unit
        let upperX = playArea.maxX - gapWidth * 0.5 - 30 * unit
        let gapCenterX = CGFloat.random(in: lowerX...max(lowerX, upperX))

        let spawnY = playArea.maxY + 160 * unit
        let travel = playArea.height + 360 * unit

        let leftWidth  = max(80 * unit, (gapCenterX - gapWidth * 0.5) - playArea.minX)
        let rightWidth = max(80 * unit, playArea.maxX - (gapCenterX + gapWidth * 0.5))

        addLeafGate(width: leftWidth,
                    position: CGPoint(x: playArea.minX + leftWidth * 0.5, y: spawnY),
                    side: .left,
                    travel: travel,
                    duration: params.duration)
        addLeafGate(width: rightWidth,
                    position: CGPoint(x: playArea.maxX - rightWidth * 0.5, y: spawnY),
                    side: .right,
                    travel: travel,
                    duration: params.duration)
        addScoreGate(position: CGPoint(x: gapCenterX, y: spawnY),
                     travel: travel,
                     duration: params.duration)
    }

    private enum GateSide { case left, right }

    private func addLeafGate(width: CGFloat,
                              position: CGPoint,
                              side: GateSide,
                              travel: CGFloat,
                              duration: TimeInterval) {
        let texName = side == .left
            ? GameTheme.Asset.leafGateLeft
            : GameTheme.Asset.leafGateRight
        let texture = SKTexture(imageNamed: texName)

        let height = 240 * unit
        let sprite = SKSpriteNode(texture: texture)
        sprite.size = CGSize(width: width, height: height)
        sprite.position = position
        sprite.zPosition = 10

        // Slightly inset physics so cosmetic leaf tips don't kill the player on a near-miss.
        let body = SKPhysicsBody(rectangleOf: CGSize(width: max(1, width * 0.94),
                                                     height: height * 0.62))
        body.isDynamic = false
        body.categoryBitMask = PhysicsCategory.obstacle
        body.contactTestBitMask = PhysicsCategory.bird
        body.collisionBitMask = PhysicsCategory.bird
        sprite.physicsBody = body

        sprite.run(.sequence([
            .moveBy(x: 0, y: -travel, duration: duration),
            .removeFromParent(),
        ]))
        obstacleLayer.addChild(sprite)
    }

    private func addScoreGate(position: CGPoint,
                              travel: CGFloat,
                              duration: TimeInterval) {
        let gate = SKNode()
        gate.name = "scoreGate"
        gate.position = position

        let body = SKPhysicsBody(rectangleOf: CGSize(width: playArea.width,
                                                    height: 18 * unit))
        body.isDynamic = false
        body.categoryBitMask = PhysicsCategory.scoreGate
        body.contactTestBitMask = PhysicsCategory.bird
        body.collisionBitMask = 0
        gate.physicsBody = body

        gate.run(.sequence([
            .moveBy(x: 0, y: -travel, duration: duration),
            .removeFromParent(),
        ]))
        obstacleLayer.addChild(gate)
    }

    // MARK: - Contact

    func didBegin(_ contact: SKPhysicsContact) {
        let mask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask
        if mask == (PhysicsCategory.bird | PhysicsCategory.scoreGate) {
            let gate = contact.bodyA.node?.name == "scoreGate"
                ? contact.bodyA.node
                : contact.bodyB.node
            gate?.removeFromParent()
            altitude += 1
            scoreLabel.text = "\(altitude)"
            playSoundIfAvailable(SoundCatalog.score)
            emitSparkleBurst(at: bird.position)
            evaluateTier()
            return
        }
        if (mask & PhysicsCategory.bird) != 0 && (mask & PhysicsCategory.obstacle) != 0 {
            endGame()
        }
    }

    // MARK: - Sparkle FX

    private func emitSparkleBurst(at point: CGPoint) {
        let texture = SKTexture(imageNamed: GameTheme.Asset.sparkle)
        for _ in 0..<8 {
            let sparkle = SKSpriteNode(texture: texture)
            sparkle.size = CGSize(width: 36 * unit, height: 36 * unit)
            sparkle.position = point
            sparkle.zPosition = 30
            sparkle.blendMode = .add
            sparkle.alpha = 0.95
            addChild(sparkle)

            let dx = CGFloat.random(in: -120...120) * unit
            let dy = CGFloat.random(in: -40...160) * unit
            let dur = TimeInterval.random(in: 0.45...0.75)
            sparkle.run(.group([
                .moveBy(x: dx, y: dy, duration: dur),
                .scale(by: 1.8, duration: dur),
                .fadeOut(withDuration: dur),
                .rotate(byAngle: CGFloat.random(in: -1.0...1.0), duration: dur),
            ]))
            sparkle.run(.sequence([.wait(forDuration: dur),
                                   .removeFromParent()]))
        }
    }

    // MARK: - Tier transitions

    private func evaluateTier() {
        let next = GameTheme.tier(forAltitude: altitude)
        guard next.label != currentTier.label else { return }
        let nextIndex = GameTheme.tiers.firstIndex(where: { $0.label == next.label })
            ?? currentTierIndex
        currentTier = next
        currentTierIndex = nextIndex
        applyTier(next, index: nextIndex, animated: true)
        tierLabel.text = next.label.uppercased()
        tierLabel.run(.sequence([
            .scale(to: 1.25, duration: 0.15),
            .scale(to: 1.00, duration: 0.20),
        ]))
        playSoundIfAvailable(SoundCatalog.tierChime)
    }

    private func applyTier(_ tier: GameTheme.Tier, index: Int, animated: Bool) {
        let next = SKTexture.verticalGradient(top: tier.skyTop,
                                              bottom: tier.skyBottom,
                                              size: CGSize(width: 64, height: 256))

        let mountainAlpha = max(0.05, 1.0 - CGFloat(index) * 0.22)
        let mountainBlend = min(1.0, CGFloat(index) * 0.28)

        if animated, let previous = skySprite.texture {
            // Cross-fade an overlay copy of the previous sky so the transition is smooth.
            let fade = SKSpriteNode(texture: previous)
            fade.size = skySprite.size
            fade.position = skySprite.position
            fade.zPosition = skySprite.zPosition + 1
            fade.anchorPoint = skySprite.anchorPoint
            addChild(fade)
            skySprite.texture = next
            fade.run(.sequence([.fadeOut(withDuration: 0.6), .removeFromParent()]))

            farSprite.run(.group([
                .fadeAlpha(to: mountainAlpha, duration: 0.6),
                .colorize(with: tier.skyTop, colorBlendFactor: mountainBlend, duration: 0.6),
            ]))
            hazeSprite.run(.colorize(with: tier.skyTop, colorBlendFactor: 1.0, duration: 0.6))
        } else {
            skySprite.texture = next
            farSprite.alpha = mountainAlpha
            farSprite.color = tier.skyTop
            farSprite.colorBlendFactor = mountainBlend
            hazeSprite.color = tier.skyTop
        }
    }

    // MARK: - Parallax scroll

    private func scrollParallax(dt: TimeInterval) {
        let intensity: CGFloat = state == .playing ? 1.0 : 0.45
        scrollLayer(midLayerNodes, speed: 110, dt: dt, intensity: intensity)
        scrollLayer(nearLayerNodes, speed: 220, dt: dt, intensity: intensity)
    }

    private func scrollLayer(_ nodes: [SKSpriteNode],
                             speed: CGFloat,
                             dt: TimeInterval,
                             intensity: CGFloat) {
        guard nodes.count == 2 else { return }
        let delta = -speed * unit * CGFloat(dt) * intensity
        for node in nodes {
            node.position.y += delta
        }
        // Leapfrog: when one drops below the play area, jump it above the other.
        for node in nodes {
            if node.position.y < playArea.midY - playArea.height {
                let other = nodes.first(where: { $0 !== node })!
                node.position.y = other.position.y + playArea.height
            }
        }
    }

    // MARK: - Audio

    private func playSoundIfAvailable(_ filename: String) {
        guard SoundCatalog.hasFile(named: filename) else { return }
        run(.playSoundFileNamed(filename, waitForCompletion: false))
    }

    // MARK: - Sprite sheet slicing

    private static func makeFrames(from imageName: String,
                                   columns: Int,
                                   rows: Int) -> [SKTexture] {
        let sheet = SKTexture(imageNamed: imageName)
        var frames: [SKTexture] = []
        for row in 0..<rows {
            for column in 0..<columns {
                let rect = CGRect(x: CGFloat(column) / CGFloat(columns),
                                  y: CGFloat(rows - row - 1) / CGFloat(rows),
                                  width: 1 / CGFloat(columns),
                                  height: 1 / CGFloat(rows))
                frames.append(SKTexture(rect: rect, in: sheet))
            }
        }
        return frames
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
