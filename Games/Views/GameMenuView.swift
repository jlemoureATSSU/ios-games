//
//  GameMenuView.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import SwiftUI

struct GameMenuView: View {
    let games: [GameOption]
    let onSelectGame: (GameOption) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Game Hub")
                        .font(.largeTitle.bold())

                    Text("Choose a game to play.")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(games) { game in
                        Button {
                            onSelectGame(game)
                        } label: {
                            GameOptionCard(game: game)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 680, alignment: .leading)
        }
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    GameMenuView(games: GameCatalog.options) { _ in }
}
