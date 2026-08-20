//
//  CountryRoadPuzzleViewModel.swift
//  test
//
//  Created by Joseph LeMoure on 8/19/26.
//

import Foundation

@Observable
final class CountryRoadPuzzleViewModel {
    private let generator: CountryRoadPuzzleGenerator

    private(set) var puzzle: CountryRoadPuzzle
    private(set) var validation: CountryRoadPuzzleValidationResult
    private(set) var selectedPathCells: Set<GridCoordinate> = []
    private(set) var selectedPathOrder: [GridCoordinate] = []
    private(set) var isPathClosed = false
    private(set) var mostRecentAction: CountryRoadCellToggleAction?
    private(set) var finishResult: CountryRoadUserValidationResult?

    var canUndo: Bool {
        mostRecentAction != nil
    }

    var canFinish: Bool {
        CountryRoadUserPathValidator.canFinish(
            selectedPathOrder: selectedPathOrder,
            isClosed: isPathClosed,
            size: puzzle.size
        )
    }

    init(generator: CountryRoadPuzzleGenerator = CountryRoadPuzzleGenerator()) {
        self.generator = generator
        let generatedPuzzle = generator.generate()
        puzzle = generatedPuzzle
        validation = CountryRoadPuzzleValidator.validate(generatedPuzzle)
    }

    func regenerate() {
        let generatedPuzzle = generator.generate()
        puzzle = generatedPuzzle
        validation = CountryRoadPuzzleValidator.validate(generatedPuzzle)
        resetUserInteraction()
    }

    func toggleCell(_ coordinate: GridCoordinate) {
        let wasSelected = selectedPathCells.contains(coordinate)
        let previousOrderIndex = selectedPathOrder.firstIndex(of: coordinate)

        if wasSelected {
            if closePathIfPossible(at: coordinate) {
                return
            }

            selectedPathCells.remove(coordinate)
            selectedPathOrder.removeAll { $0 == coordinate }
        } else {
            selectedPathCells.insert(coordinate)
            selectedPathOrder.append(coordinate)
        }

        isPathClosed = false
        mostRecentAction = CountryRoadCellToggleAction(
            coordinate: coordinate,
            previousValue: wasSelected,
            newValue: !wasSelected,
            previousOrderIndex: previousOrderIndex
        )
        finishResult = nil
    }

    func selectCellInPath(_ coordinate: GridCoordinate) {
        guard !selectedPathCells.contains(coordinate) else {
            _ = closePathIfPossible(at: coordinate)
            return
        }

        selectedPathCells.insert(coordinate)
        selectedPathOrder.append(coordinate)
        isPathClosed = false
        mostRecentAction = CountryRoadCellToggleAction(
            coordinate: coordinate,
            previousValue: false,
            newValue: true,
            previousOrderIndex: nil
        )
        finishResult = nil
    }

    func deselectCellInPath(_ coordinate: GridCoordinate) {
        guard selectedPathCells.contains(coordinate) else { return }

        let previousOrderIndex = selectedPathOrder.firstIndex(of: coordinate)
        selectedPathCells.remove(coordinate)
        selectedPathOrder.removeAll { $0 == coordinate }
        isPathClosed = false
        mostRecentAction = CountryRoadCellToggleAction(
            coordinate: coordinate,
            previousValue: true,
            newValue: false,
            previousOrderIndex: previousOrderIndex
        )
        finishResult = nil
    }

    func undoMostRecentAction() {
        guard let mostRecentAction else { return }

        if mostRecentAction.previousValue {
            selectedPathCells.insert(mostRecentAction.coordinate)
            let insertionIndex = min(mostRecentAction.previousOrderIndex ?? selectedPathOrder.endIndex, selectedPathOrder.endIndex)
            selectedPathOrder.insert(mostRecentAction.coordinate, at: insertionIndex)
        } else {
            selectedPathCells.remove(mostRecentAction.coordinate)
            selectedPathOrder.removeAll { $0 == mostRecentAction.coordinate }
        }

        isPathClosed = false
        self.mostRecentAction = nil
        finishResult = nil
    }

    func finish() {
        guard canFinish else { return }

        finishResult = CountryRoadUserPathValidator.validate(
            selectedCells: selectedPathCells,
            puzzle: puzzle
        )
    }

    private func resetUserInteraction() {
        selectedPathCells = []
        selectedPathOrder = []
        isPathClosed = false
        mostRecentAction = nil
        finishResult = nil
    }

    private func closePathIfPossible(at coordinate: GridCoordinate) -> Bool {
        guard !isPathClosed,
              selectedPathOrder.count >= 4,
              coordinate == selectedPathOrder.first,
              let last = selectedPathOrder.last,
              last.isOrthogonallyAdjacent(to: coordinate) else {
            return false
        }

        isPathClosed = true
        finishResult = nil
        return true
    }
}
