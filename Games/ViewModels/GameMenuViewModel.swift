//
//  GameMenuViewModel.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import Foundation

@Observable
final class GameMenuViewModel {
    var selectedGame: GameOption?

    let gameOptions = GameCatalog.options

    func select(_ game: GameOption) {
        selectedGame = game
    }

    func returnToMenu() {
        selectedGame = nil
    }
}
