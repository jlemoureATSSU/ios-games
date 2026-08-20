//
//  ContentView.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = GameMenuViewModel()

    var body: some View {
        ZStack {
            if let selectedGame = viewModel.selectedGame {
                SelectedGameView(game: selectedGame) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewModel.returnToMenu()
                    }
                }
                .transition(.opacity)
            } else {
                GameMenuView(games: viewModel.gameOptions) { game in
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewModel.select(game)
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.selectedGame)
    }
}

#Preview {
    ContentView()
}
