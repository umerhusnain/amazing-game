//
//  GameTheme.swift
//  amazing-game
//
//  Centralizes asset names, palettes, fonts, and tier transitions.
//  Drop new sprites into Assets.xcassets and update the names below to
//  swap art without touching gameplay code.
//

import SpriteKit
import CoreGraphics

enum GameTheme {

    // Reference design space. All gameplay numbers (gravity, gap widths,
    // font sizes, etc.) are tuned against this size, then scaled by `unit`
    // at runtime so the game feels identical on every screen.
    static let referenceSize = CGSize(width: 1080, height: 1920)
    static let aspect: CGFloat = referenceSize.width / referenceSize.height // 9:16

    // Names to swap when new artwork lands.
    enum Asset {
        static let birdSheet     = "HeroBirdSpriteSheet"
        static let birdColumns   = 4
        static let birdRows      = 2

        static let beanstalk     = "BeanstalkSegment"
        static let leafGateLeft  = "LeafGateLeft"
        static let leafGateRight = "LeafGateRight"

        static let bgFar         = "BgFarMountains"
        static let bgMid         = "BgMidIslands"
        static let bgNear        = "BgNearLeaves"

        static let titleLogo     = "TitleLogo"
        static let buttonPlate   = "UIButtonPlate"
        static let sparkle       = "SparkleParticle"
    }

    enum Font {
        static let display = "AvenirNext-Heavy"
        static let body    = "AvenirNext-DemiBold"
    }

    // Sky tiers traversed as the player climbs. The first tier whose
    // `upTo` exceeds the current altitude wins.
    struct Tier {
        let upTo: Int
        let skyTop: SKColor
        let skyBottom: SKColor
        let cloudTint: SKColor
        let label: String
    }

    static let tiers: [Tier] = [
        Tier(upTo: 8,
             skyTop:    SKColor(red: 0.55, green: 0.82, blue: 0.97, alpha: 1.0),
             skyBottom: SKColor(red: 0.99, green: 0.86, blue: 0.69, alpha: 1.0),
             cloudTint: SKColor(white: 1.00, alpha: 0.85),
             label: "Meadow"),
        Tier(upTo: 20,
             skyTop:    SKColor(red: 0.32, green: 0.60, blue: 0.93, alpha: 1.0),
             skyBottom: SKColor(red: 0.78, green: 0.92, blue: 1.00, alpha: 1.0),
             cloudTint: SKColor(white: 1.00, alpha: 0.80),
             label: "Open Sky"),
        Tier(upTo: 35,
             skyTop:    SKColor(red: 0.34, green: 0.20, blue: 0.55, alpha: 1.0),
             skyBottom: SKColor(red: 0.99, green: 0.52, blue: 0.36, alpha: 1.0),
             cloudTint: SKColor(red: 1.00, green: 0.78, blue: 0.62, alpha: 0.78),
             label: "Sunset"),
        Tier(upTo: 60,
             skyTop:    SKColor(red: 0.05, green: 0.05, blue: 0.18, alpha: 1.0),
             skyBottom: SKColor(red: 0.20, green: 0.14, blue: 0.42, alpha: 1.0),
             cloudTint: SKColor(white: 1.00, alpha: 0.45),
             label: "Stars"),
        Tier(upTo: .max,
             skyTop:    SKColor(red: 0.02, green: 0.02, blue: 0.08, alpha: 1.0),
             skyBottom: SKColor(red: 0.12, green: 0.04, blue: 0.30, alpha: 1.0),
             cloudTint: SKColor(red: 0.78, green: 0.68, blue: 1.00, alpha: 0.50),
             label: "Cosmos"),
    ]

    static func tier(forAltitude altitude: Int) -> Tier {
        tiers.first { altitude < $0.upTo } ?? tiers.last!
    }

    // Palette
    static let bezelColor      = SKColor(red: 0.04, green: 0.04, blue: 0.07, alpha: 1.0)
    static let beanstalkFill   = SKColor(red: 0.22, green: 0.50, blue: 0.22, alpha: 1.0)
    static let beanstalkStroke = SKColor(red: 0.10, green: 0.26, blue: 0.10, alpha: 1.0)
    static let leafFill        = SKColor(red: 0.36, green: 0.70, blue: 0.30, alpha: 1.0)
    static let leafStroke      = SKColor(red: 0.18, green: 0.40, blue: 0.18, alpha: 1.0)
    static let leafGlow        = SKColor(red: 1.00, green: 0.95, blue: 0.55, alpha: 0.55)
    static let titleColor      = SKColor(red: 1.00, green: 0.94, blue: 0.66, alpha: 1.0)
    static let crashColor      = SKColor(red: 1.00, green: 0.55, blue: 0.55, alpha: 1.0)
}

extension SKTexture {
    /// Vertical two-stop gradient texture rendered through Core Graphics so
    /// it works on both AppKit and UIKit without conditional code.
    static func verticalGradient(top: SKColor, bottom: SKColor, size: CGSize) -> SKTexture {
        let pixelSize = CGSize(width: max(1, size.width.rounded()),
                               height: max(1, size.height.rounded()))
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerRow = Int(pixelSize.width) * 4
        guard let context = CGContext(data: nil,
                                      width: Int(pixelSize.width),
                                      height: Int(pixelSize.height),
                                      bitsPerComponent: 8,
                                      bytesPerRow: bytesPerRow,
                                      space: colorSpace,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return SKTexture() }

        let colors = [bottom.cgColor, top.cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: colorSpace,
                                        colors: colors,
                                        locations: [0, 1])
        else { return SKTexture() }

        context.drawLinearGradient(gradient,
                                   start: .zero,
                                   end: CGPoint(x: 0, y: pixelSize.height),
                                   options: [])
        guard let cg = context.makeImage() else { return SKTexture() }
        return SKTexture(cgImage: cg)
    }
}
