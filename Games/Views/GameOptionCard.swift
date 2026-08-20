//
//  GameOptionCard.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import SwiftUI

struct GameOptionCard: View {
    let game: GameOption

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: game.symbolName)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(game.accentColor)
                .frame(width: 52, height: 52)
                .background(game.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))

            Text(game.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
        }
    }
}

#Preview {
    GameOptionCard(game: GameCatalog.options[0])
        .padding()
}
