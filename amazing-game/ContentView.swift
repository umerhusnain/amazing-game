//
//  ContentView.swift
//  amazing-game
//

import SpriteKit
import SwiftUI

struct ContentView: View {
    @State private var scene: GameScene = {
        let scene = GameScene(size: GameTheme.referenceSize)
        scene.scaleMode = .resizeFill
        return scene
    }()

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
            .background(Color(red: 0.04, green: 0.04, blue: 0.07))
    }
}
