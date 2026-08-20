//
//  CountryRoadPuzzleUserInteraction.swift
//  test
//
//  Created by Joseph LeMoure on 8/20/26.
//

import Foundation

struct CountryRoadCellToggleAction {
    let coordinate: GridCoordinate
    let previousValue: Bool
    let newValue: Bool
    let previousOrderIndex: Int?
}

struct CountryRoadUserValidationResult {
    let isSolved: Bool
    let incorrectSelectedCells: Set<GridCoordinate>
    let missingSolutionCells: Set<GridCoordinate>
    let message: String
}

enum CountryRoadUserPathValidator {
    static func canFinish(selectedPathOrder: [GridCoordinate], isClosed: Bool, size: Int) -> Bool {
        guard isClosed,
              selectedPathOrder.count >= 4,
              Set(selectedPathOrder).count == selectedPathOrder.count,
              selectedPathOrder.allSatisfy({ isInBounds($0, size: size) }),
              let first = selectedPathOrder.first,
              let last = selectedPathOrder.last,
              last.isOrthogonallyAdjacent(to: first) else {
            return false
        }

        return selectedPathOrder.indices.dropLast().allSatisfy { index in
            selectedPathOrder[index].isOrthogonallyAdjacent(to: selectedPathOrder[selectedPathOrder.index(after: index)])
        }
    }

    static func validate(selectedCells: Set<GridCoordinate>, puzzle: CountryRoadPuzzle) -> CountryRoadUserValidationResult {
        let incorrectSelectedCells = selectedCells.subtracting(puzzle.solutionCells)
        let missingSolutionCells = puzzle.solutionCells.subtracting(selectedCells)
        let isSolved = incorrectSelectedCells.isEmpty && missingSolutionCells.isEmpty
        let message = isSolved ? "Solved!" : "Some selected cells are not part of the correct path."

        return CountryRoadUserValidationResult(
            isSolved: isSolved,
            incorrectSelectedCells: incorrectSelectedCells,
            missingSolutionCells: missingSolutionCells,
            message: message
        )
    }

    private static func selectedNeighborCount(for cell: GridCoordinate, in selectedCells: Set<GridCoordinate>) -> Int {
        neighbors(of: cell).filter { selectedCells.contains($0) }.count
    }

    private static func isConnected(_ cells: Set<GridCoordinate>) -> Bool {
        guard let start = cells.first else { return false }

        var visited: Set<GridCoordinate> = [start]
        var queue = [start]

        while let current = queue.popLast() {
            for neighbor in neighbors(of: current) where cells.contains(neighbor) && !visited.contains(neighbor) {
                visited.insert(neighbor)
                queue.append(neighbor)
            }
        }

        return visited == cells
    }

    private static func neighbors(of coordinate: GridCoordinate) -> [GridCoordinate] {
        [
            GridCoordinate(row: coordinate.row - 1, column: coordinate.column),
            GridCoordinate(row: coordinate.row + 1, column: coordinate.column),
            GridCoordinate(row: coordinate.row, column: coordinate.column - 1),
            GridCoordinate(row: coordinate.row, column: coordinate.column + 1)
        ]
    }

    private static func isInBounds(_ coordinate: GridCoordinate, size: Int) -> Bool {
        coordinate.row >= 0
            && coordinate.row < size
            && coordinate.column >= 0
            && coordinate.column < size
    }
}
