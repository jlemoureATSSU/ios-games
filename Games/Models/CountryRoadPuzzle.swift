//
//  CountryRoadPuzzle.swift
//  test
//
//  Created by Joseph LeMoure on 8/19/26.
//

import Foundation

struct GridCoordinate: Hashable, Codable, Identifiable {
    let row: Int
    let column: Int

    var id: String {
        "\(row)-\(column)"
    }

    func isOrthogonallyAdjacent(to other: GridCoordinate) -> Bool {
        abs(row - other.row) + abs(column - other.column) == 1
    }
}

struct GridEdge: Hashable, Codable {
    let a: GridCoordinate
    let b: GridCoordinate

    init(_ first: GridCoordinate, _ second: GridCoordinate) {
        if first.row < second.row || (first.row == second.row && first.column <= second.column) {
            a = first
            b = second
        } else {
            a = second
            b = first
        }
    }
}

struct CountryRoadRegion: Identifiable, Codable {
    let id: Int
    var cells: Set<GridCoordinate>
    var clue: Int
}

struct CountryRoadPuzzle: Codable {
    let size: Int
    let regions: [CountryRoadRegion]
    let cellRegionIds: [[Int]]
    let solutionPath: [GridCoordinate]

    var solutionCells: Set<GridCoordinate> {
        Set(solutionPath)
    }

    var pathEdges: Set<GridEdge> {
        guard solutionPath.count > 1 else { return [] }

        return Set(solutionPath.indices.map { index in
            let nextIndex = solutionPath.index(after: index) == solutionPath.endIndex ? solutionPath.startIndex : solutionPath.index(after: index)
            return GridEdge(solutionPath[index], solutionPath[nextIndex])
        })
    }

    var regionByCell: [GridCoordinate: Int] {
        var lookup: [GridCoordinate: Int] = [:]

        for row in 0..<cellRegionIds.count {
            for column in 0..<cellRegionIds[row].count {
                lookup[GridCoordinate(row: row, column: column)] = cellRegionIds[row][column]
            }
        }

        return lookup
    }

    var cellsByRegion: [Int: Set<GridCoordinate>] {
        Dictionary(uniqueKeysWithValues: regions.map { ($0.id, $0.cells) })
    }

    func regionId(at coordinate: GridCoordinate) -> Int? {
        guard coordinate.row >= 0,
              coordinate.row < cellRegionIds.count,
              coordinate.column >= 0,
              coordinate.column < cellRegionIds[coordinate.row].count else {
            return nil
        }

        return cellRegionIds[coordinate.row][coordinate.column]
    }
}
