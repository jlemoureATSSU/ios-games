//
//  SelectedGameView.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import SwiftUI

struct SelectedGameView: View {
    let game: GameOption
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                ConfirmationButton(
                    dialogTitle: "Go Back?",
                    message: "Are you sure you want to go back?",
                    confirmTitle: "Go Back",
                    confirmRole: .destructive,
                    action: onBack
                ) {
                    Label("Games", systemImage: "chevron.left")
                }
                .buttonStyle(.bordered)

                Spacer()
            }
            .padding([.horizontal, .top], 20)

            CountryRoadPuzzleView(game: game)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(.systemBackground))
    }
}

#Preview {
    SelectedGameView(game: GameCatalog.options[0]) { }
}
