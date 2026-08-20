//
//  ConfirmationButton.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import SwiftUI

struct ConfirmationButton<Label: View>: View {
    let dialogTitle: String
    let message: String
    let confirmTitle: String
    let confirmRole: ButtonRole?
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    @State private var isConfirmationPresented = false

    var body: some View {
        Button {
            isConfirmationPresented = true
        } label: {
            label()
        }
        .confirmationDialog(dialogTitle, isPresented: $isConfirmationPresented, titleVisibility: .visible) {
            Button(confirmTitle, role: confirmRole, action: action)
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(message)
        }
    }
}

#Preview {
    ConfirmationButton(
        dialogTitle: "Go Back?",
        message: "Are you sure you want to go back?",
        confirmTitle: "Go Back",
        confirmRole: .destructive,
        action: { }
    ) {
        Label("Games", systemImage: "chevron.left")
    }
    .padding()
}
