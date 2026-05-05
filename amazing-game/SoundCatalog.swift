//
//  SoundCatalog.swift
//  amazing-game
//
//  Created by Tahir on 05/05/2026.
//

import Foundation

enum SoundCatalog {
    static let jump      = "bird_jump.wav"
    static let hit       = "bird_hit.wav"
    static let score     = "score_chirp.wav"
    static let tierChime = "tier_chime.wav"
    static let milestone = "milestone_chime.wav"
    static let whoosh    = "whoosh_pass.wav"
    static let uiTap     = "ui_tap.wav"
    static let startGame = "start_game.wav"

    static func hasFile(named name: String) -> Bool {
        let url = URL(fileURLWithPath: name)
        let basename = url.deletingPathExtension().lastPathComponent
        let fileExtension = url.pathExtension
        return Bundle.main.url(forResource: basename, withExtension: fileExtension) != nil
    }
}
