//
//  CountryRoadPuzzleGenerator.swift
//  test
//
//  Created by Joseph LeMoure on 8/19/26.
//

import Foundation

struct CountryRoadGenerationAttempt {
    let attemptNumber: Int
    let pathCellCount: Int
    let regionCount: Int
    let largestUnvisitedComponentSize: Int
    let validationMessage: String
    let rejectionReason: String?
}

struct CountryRoadPuzzleGenerator {
    static let defaultSize = 6

    private let targetPathLengthRange = 24...32
    private let targetRegionCountRange = 10...16
    private let maximumUnvisitedComponentSize = 6

    func generate(size: Int = Self.defaultSize, printsDebugOutput: Bool = true) -> CountryRoadPuzzle {
        precondition(size == Self.defaultSize, "Only 6x6 Country Road puzzles are supported in the first implementation.")

        var generator = SystemRandomNumberGenerator()
        var rejectionCounts: [String: Int] = [:]
        var lastRejectedAttempt: CountryRoadGenerationAttempt?

        if printsDebugOutput {
            print("Country Road generation started")
            print("Targets: path cells \(targetPathLengthRange.lowerBound)...\(targetPathLengthRange.upperBound), regions \(targetRegionCountRange.lowerBound)...\(targetRegionCountRange.upperBound), max unvisited component \(maximumUnvisitedComponentSize)")
        }

        for attemptNumber in 1...250 {
            let puzzle = makePuzzle(size: size, using: &generator)
            let validation = CountryRoadPuzzleValidator.validate(puzzle)
            let attempt = makeAttemptSummary(attemptNumber: attemptNumber, puzzle: puzzle, validation: validation)

            if validation.isValid && attempt.rejectionReason == nil {
                if printsDebugOutput {
                    print("Generation accepted on attempt \(attemptNumber)")
                    printDebugOutput(for: puzzle, validation: validation)
                }

                return puzzle
            }

            let reason = attempt.rejectionReason ?? validation.message
            rejectionCounts[reason, default: 0] += 1
            lastRejectedAttempt = attempt

            if printsDebugOutput && shouldPrintAttempt(attemptNumber) {
                print("Rejected attempt \(attemptNumber): \(reason) [path: \(attempt.pathCellCount), regions: \(attempt.regionCount), largest unvisited component: \(attempt.largestUnvisitedComponentSize)]")
            }
        }

        let fallbackPuzzle = makeFallbackPuzzle(size: size)
        let validation = CountryRoadPuzzleValidator.validate(fallbackPuzzle)

        if printsDebugOutput {
            print("Generation fallback used after 250 attempts")
            if let lastRejectedAttempt {
                print("Last rejected attempt: \(lastRejectedAttempt.rejectionReason ?? lastRejectedAttempt.validationMessage) [path: \(lastRejectedAttempt.pathCellCount), regions: \(lastRejectedAttempt.regionCount), largest unvisited component: \(lastRejectedAttempt.largestUnvisitedComponentSize)]")
            }
            printRejectionSummary(rejectionCounts)
            printDebugOutput(for: fallbackPuzzle, validation: validation)
        }

        precondition(validation.isValid, validation.message)
        return fallbackPuzzle
    }

    private func makeAttemptSummary(attemptNumber: Int, puzzle: CountryRoadPuzzle, validation: CountryRoadPuzzleValidationResult) -> CountryRoadGenerationAttempt {
        let largestComponentSize = largestUnvisitedComponentSize(in: puzzle)
        let rejectionReason: String?

        if !validation.isValid {
            rejectionReason = "validation failed: \(validation.message)"
        } else if !targetPathLengthRange.contains(puzzle.solutionPath.count) {
            rejectionReason = "path length outside target"
        } else if !targetRegionCountRange.contains(puzzle.regions.count) {
            rejectionReason = "region count outside target"
        } else {
            rejectionReason = largestComponentSize > maximumUnvisitedComponentSize ? "unvisited component too large" : nil
        }

        return CountryRoadGenerationAttempt(
            attemptNumber: attemptNumber,
            pathCellCount: puzzle.solutionPath.count,
            regionCount: puzzle.regions.count,
            largestUnvisitedComponentSize: largestComponentSize,
            validationMessage: validation.message,
            rejectionReason: rejectionReason
        )
    }

    private func shouldPrintAttempt(_ attemptNumber: Int) -> Bool {
        attemptNumber <= 5 || attemptNumber % 25 == 0
    }

    private func printRejectionSummary(_ rejectionCounts: [String: Int]) {
        guard !rejectionCounts.isEmpty else { return }

        print("Rejection summary:")
        for (reason, count) in rejectionCounts.sorted(by: { $0.key < $1.key }) {
            print("- \(reason): \(count)")
        }
    }

    private func makePuzzle(size: Int, using generator: inout SystemRandomNumberGenerator) -> CountryRoadPuzzle {
        let solutionPath = makeExpandedLoop(size: size, using: &generator)
        let segmentLengths = makeSegmentLengths(pathCount: solutionPath.count, using: &generator)
        var regions = makeRegions(from: solutionPath, segmentLengths: segmentLengths)
        regions = assignUnvisitedComponents(size: size, solutionPath: solutionPath, regions: regions, using: &generator)

        return CountryRoadPuzzle(
            size: size,
            regions: regions,
            cellRegionIds: makeCellRegionIds(size: size, regions: regions),
            solutionPath: solutionPath
        )
    }

    private func makeFallbackPuzzle(size: Int) -> CountryRoadPuzzle {
        let solutionPath = makeRectangularLoop(top: 0, bottom: size - 1, left: 0, right: size - 1)
        let segmentLengths = [2, 3, 2, 3, 2, 3, 2, 3]
        let pathRegions = makeRegions(from: solutionPath, segmentLengths: segmentLengths)
        var generator = SystemRandomNumberGenerator()
        let regions = assignUnvisitedComponents(size: size, solutionPath: solutionPath, regions: pathRegions, using: &generator)

        return CountryRoadPuzzle(
            size: size,
            regions: regions,
            cellRegionIds: makeCellRegionIds(size: size, regions: regions),
            solutionPath: solutionPath
        )
    }

    private func makeExpandedLoop(size: Int, using generator: inout SystemRandomNumberGenerator) -> [GridCoordinate] {
        let top = Int.random(in: 0..<(size - 1), using: &generator)
        let left = Int.random(in: 0..<(size - 1), using: &generator)
        var path = makeRectangularLoop(top: top, bottom: top + 1, left: left, right: left + 1)
        let targetLength = randomEvenTargetLength(maximumCellCount: size * size, using: &generator)
        var failedExpansionPasses = 0

        while path.count < targetLength && failedExpansionPasses < 40 {
            if let expandedPath = expandedLoop(path, size: size, using: &generator) {
                path = expandedPath
                failedExpansionPasses = 0
            } else {
                failedExpansionPasses += 1
            }
        }

        return rotate(path, by: Int.random(in: 0..<path.count, using: &generator))
    }

    private func randomEvenTargetLength(maximumCellCount: Int, using generator: inout SystemRandomNumberGenerator) -> Int {
        let maximumLength = min(targetPathLengthRange.upperBound, maximumCellCount - 1)
        let minimumLength = min(targetPathLengthRange.lowerBound, maximumLength)
        var targetLength = Int.random(in: minimumLength...maximumLength, using: &generator)

        if targetLength % 2 != 0 {
            targetLength -= 1
        }

        return max(4, targetLength)
    }

    private func expandedLoop(_ path: [GridCoordinate], size: Int, using generator: inout SystemRandomNumberGenerator) -> [GridCoordinate]? {
        let usedCells = Set(path)
        var edgeIndexes = Array(path.indices)
        edgeIndexes.shuffle(using: &generator)

        for edgeIndex in edgeIndexes {
            let nextIndex = path.index(after: edgeIndex) == path.endIndex ? path.startIndex : path.index(after: edgeIndex)
            let a = path[edgeIndex]
            let b = path[nextIndex]
            var candidates = expansionCandidates(from: a, to: b)
            candidates.shuffle(using: &generator)

            for candidate in candidates where canUseExpansion(candidate, usedCells: usedCells, size: size) {
                let expandedPath = inserting(candidate, into: path, after: edgeIndex)

                if isSimpleCycle(expandedPath) {
                    return expandedPath
                }
            }
        }

        return nil
    }

    private func expansionCandidates(from a: GridCoordinate, to b: GridCoordinate) -> [(GridCoordinate, GridCoordinate)] {
        if a.row == b.row {
            return [-1, 1].map { rowOffset in
                (
                    GridCoordinate(row: a.row + rowOffset, column: a.column),
                    GridCoordinate(row: b.row + rowOffset, column: b.column)
                )
            }
        }

        if a.column == b.column {
            return [-1, 1].map { columnOffset in
                (
                    GridCoordinate(row: a.row, column: a.column + columnOffset),
                    GridCoordinate(row: b.row, column: b.column + columnOffset)
                )
            }
        }

        return []
    }

    private func canUseExpansion(_ candidate: (GridCoordinate, GridCoordinate), usedCells: Set<GridCoordinate>, size: Int) -> Bool {
        let first = candidate.0
        let second = candidate.1

        return isInBounds(first, size: size)
            && isInBounds(second, size: size)
            && !usedCells.contains(first)
            && !usedCells.contains(second)
            && first != second
    }

    private func inserting(_ candidate: (GridCoordinate, GridCoordinate), into path: [GridCoordinate], after edgeIndex: Array<GridCoordinate>.Index) -> [GridCoordinate] {
        if edgeIndex == path.index(before: path.endIndex) {
            return path + [candidate.0, candidate.1]
        }

        return Array(path[...edgeIndex]) + [candidate.0, candidate.1] + Array(path[path.index(after: edgeIndex)...])
    }

    private func isSimpleCycle(_ path: [GridCoordinate]) -> Bool {
        guard path.count > 3, Set(path).count == path.count else { return false }

        for index in path.indices {
            let nextIndex = path.index(after: index) == path.endIndex ? path.startIndex : path.index(after: index)
            guard path[index].isOrthogonallyAdjacent(to: path[nextIndex]) else {
                return false
            }
        }

        return true
    }

    private func isInBounds(_ coordinate: GridCoordinate, size: Int) -> Bool {
        coordinate.row >= 0 && coordinate.row < size && coordinate.column >= 0 && coordinate.column < size
    }

    private func makeRectangularLoop(top: Int, bottom: Int, left: Int, right: Int) -> [GridCoordinate] {
        var path: [GridCoordinate] = []

        for column in left...right {
            path.append(GridCoordinate(row: top, column: column))
        }

        if bottom > top {
            for row in (top + 1)...bottom {
                path.append(GridCoordinate(row: row, column: right))
            }
        }

        if right > left {
            for column in stride(from: right - 1, through: left, by: -1) {
                path.append(GridCoordinate(row: bottom, column: column))
            }
        }

        if bottom - top > 1 {
            for row in stride(from: bottom - 1, through: top + 1, by: -1) {
                path.append(GridCoordinate(row: row, column: left))
            }
        }

        return path
    }

    private func rotate(_ path: [GridCoordinate], by offset: Int) -> [GridCoordinate] {
        guard !path.isEmpty else { return path }

        let normalizedOffset = offset % path.count
        return Array(path[normalizedOffset...]) + Array(path[..<normalizedOffset])
    }

    private func makeSegmentLengths(pathCount: Int, using generator: inout SystemRandomNumberGenerator) -> [Int] {
        let minimumLength = 1
        let maximumLength = 4
        let minimumFeasibleRegionCount = max(targetRegionCountRange.lowerBound, Int(ceil(Double(pathCount) / Double(maximumLength))))
        let maximumFeasibleRegionCount = min(targetRegionCountRange.upperBound, pathCount / minimumLength)
        let regionCount = minimumFeasibleRegionCount <= maximumFeasibleRegionCount
            ? Int.random(in: minimumFeasibleRegionCount...maximumFeasibleRegionCount, using: &generator)
            : max(1, min(pathCount, maximumFeasibleRegionCount))

        var lengths: [Int] = []
        var remainingCells = pathCount
        var remainingRegions = regionCount

        while remainingRegions > 1 {
            let minimumAllowed = max(minimumLength, remainingCells - maximumLength * (remainingRegions - 1))
            let maximumAllowed = min(maximumLength, remainingCells - minimumLength * (remainingRegions - 1))
            let length = Int.random(in: minimumAllowed...maximumAllowed, using: &generator)

            lengths.append(length)
            remainingCells -= length
            remainingRegions -= 1
        }

        lengths.append(remainingCells)
        lengths.shuffle(using: &generator)
        return lengths
    }

    private func makeRegions(from solutionPath: [GridCoordinate], segmentLengths: [Int]) -> [CountryRoadRegion] {
        precondition(segmentLengths.reduce(0, +) == solutionPath.count, "Region segment lengths must cover the entire solution path.")

        var regions: [CountryRoadRegion] = []
        var startIndex = solutionPath.startIndex

        for (regionId, length) in segmentLengths.enumerated() {
            let endIndex = solutionPath.index(startIndex, offsetBy: length)
            let cells = Set(solutionPath[startIndex..<endIndex])
            regions.append(CountryRoadRegion(id: regionId, cells: cells, clue: cells.count))
            startIndex = endIndex
        }

        return regions
    }

    private func assignUnvisitedComponents(
        size: Int,
        solutionPath: [GridCoordinate],
        regions: [CountryRoadRegion],
        using generator: inout SystemRandomNumberGenerator
    ) -> [CountryRoadRegion] {
        let solutionCells = Set(solutionPath)
        let components = unvisitedComponents(size: size, solutionCells: solutionCells)
        var updatedRegions = regions
        var regionBySolutionCell: [GridCoordinate: Int] = [:]

        for region in regions {
            for cell in region.cells where solutionCells.contains(cell) {
                regionBySolutionCell[cell] = region.id
            }
        }

        for component in components {
            let adjacentRegionIds = Set(component.flatMap { cell in
                neighbors(of: cell, size: size).compactMap { regionBySolutionCell[$0] }
            })

            guard let selectedRegionId = chooseRegion(for: component, adjacentRegionIds: adjacentRegionIds, regions: updatedRegions, using: &generator),
                  let selectedIndex = updatedRegions.firstIndex(where: { $0.id == selectedRegionId }) else {
                continue
            }

            updatedRegions[selectedIndex].cells.formUnion(component)
        }

        return updatedRegions
    }

    private func chooseRegion(
        for component: Set<GridCoordinate>,
        adjacentRegionIds: Set<Int>,
        regions: [CountryRoadRegion],
        using generator: inout SystemRandomNumberGenerator
    ) -> Int? {
        let candidates = adjacentRegionIds.compactMap { regionId in
            regions.first(where: { $0.id == regionId })
        }

        guard !candidates.isEmpty else { return nil }

        let smallestCellCount = candidates.map(\.cells.count).min() ?? 0
        let smallestCandidates = candidates.filter { $0.cells.count == smallestCellCount }
        return smallestCandidates.randomElement(using: &generator)?.id
    }

    private func largestUnvisitedComponentSize(in puzzle: CountryRoadPuzzle) -> Int {
        unvisitedComponents(size: puzzle.size, solutionCells: puzzle.solutionCells)
            .map(\.count)
            .max() ?? 0
    }

    private func unvisitedComponents(size: Int, solutionCells: Set<GridCoordinate>) -> [Set<GridCoordinate>] {
        var remaining = Set(allCells(size: size)).subtracting(solutionCells)
        var components: [Set<GridCoordinate>] = []

        while let start = remaining.first {
            var component: Set<GridCoordinate> = [start]
            var queue = [start]
            remaining.remove(start)

            while let current = queue.popLast() {
                for neighbor in neighbors(of: current, size: size) where remaining.contains(neighbor) {
                    remaining.remove(neighbor)
                    component.insert(neighbor)
                    queue.append(neighbor)
                }
            }

            components.append(component)
        }

        return components
    }

    private func makeCellRegionIds(size: Int, regions: [CountryRoadRegion]) -> [[Int]] {
        var grid = Array(repeating: Array(repeating: -1, count: size), count: size)

        for region in regions {
            for cell in region.cells {
                grid[cell.row][cell.column] = region.id
            }
        }

        return grid
    }

    private func allCells(size: Int) -> [GridCoordinate] {
        (0..<size).flatMap { row in
            (0..<size).map { column in
                GridCoordinate(row: row, column: column)
            }
        }
    }

    private func neighbors(of coordinate: GridCoordinate, size: Int) -> [GridCoordinate] {
        [
            GridCoordinate(row: coordinate.row - 1, column: coordinate.column),
            GridCoordinate(row: coordinate.row + 1, column: coordinate.column),
            GridCoordinate(row: coordinate.row, column: coordinate.column - 1),
            GridCoordinate(row: coordinate.row, column: coordinate.column + 1)
        ].filter { cell in
            cell.row >= 0 && cell.row < size && cell.column >= 0 && cell.column < size
        }
    }

    private func printDebugOutput(for puzzle: CountryRoadPuzzle, validation: CountryRoadPuzzleValidationResult) {
        print("Country Road puzzle generated")
        print("Grid size: \(puzzle.size)x\(puzzle.size)")
        print("Solution path cell count: \(puzzle.solutionPath.count)")
        print("Unvisited cell count: \(puzzle.size * puzzle.size - puzzle.solutionPath.count)")
        print("Largest unvisited component: \(largestUnvisitedComponentSize(in: puzzle))")
        print("Solution path: \(puzzle.solutionPath.map { "(\($0.row),\($0.column))" }.joined(separator: " -> "))")
        printSolutionOrderGrid(for: puzzle)
        printSolutionRegionGrid(for: puzzle)
        print("Region id grid:")

        for row in puzzle.cellRegionIds {
            print(row.map { String(format: "%2d", $0) }.joined(separator: " "))
        }

        print("Regions:")
        let solutionCells = puzzle.solutionCells
        for region in puzzle.regions.sorted(by: { $0.id < $1.id }) {
            let cells = region.cells
                .sorted { lhs, rhs in lhs.row == rhs.row ? lhs.column < rhs.column : lhs.row < rhs.row }
                .map { "(\($0.row),\($0.column))" }
                .joined(separator: ", ")
            let visitedCount = region.cells.intersection(solutionCells).count
            print("Region \(region.id): clue \(region.clue), visited \(visitedCount), total cells \(region.cells.count), cells [\(cells)]")
        }

        print("Validation: \(validation.message)")
    }

    private func printSolutionOrderGrid(for puzzle: CountryRoadPuzzle) {
        let pathIndexByCell = Dictionary(uniqueKeysWithValues: puzzle.solutionPath.enumerated().map { index, cell in
            (cell, index)
        })

        print("Solution order grid (path index, .. = unvisited):")
        for row in 0..<puzzle.size {
            let values = (0..<puzzle.size).map { column in
                let cell = GridCoordinate(row: row, column: column)
                guard let pathIndex = pathIndexByCell[cell] else { return ".." }
                return String(format: "%02d", pathIndex)
            }
            print(values.joined(separator: " "))
        }
    }

    private func printSolutionRegionGrid(for puzzle: CountryRoadPuzzle) {
        let solutionCells = puzzle.solutionCells
        let clueByRegion = Dictionary(uniqueKeysWithValues: puzzle.regions.map { region in
            (region.id, region.clue)
        })

        print("Solution region grid (* = solution cell, . = unvisited):")
        for row in 0..<puzzle.size {
            let values = (0..<puzzle.size).map { column in
                let cell = GridCoordinate(row: row, column: column)
                let marker = solutionCells.contains(cell) ? "*" : "."
                let regionId = puzzle.regionId(at: cell) ?? -1
                let clue = clueByRegion[regionId] ?? 0
                return String(format: "%02d%@%02d", regionId, marker, clue)
            }
            print(values.joined(separator: " "))
        }
    }
}

struct CountryRoadPuzzleValidationResult {
    let isValid: Bool
    let message: String
}

enum CountryRoadPuzzleValidator {
    static func validate(_ puzzle: CountryRoadPuzzle) -> CountryRoadPuzzleValidationResult {
        guard puzzle.size == CountryRoadPuzzleGenerator.defaultSize else {
            return .init(isValid: false, message: "Expected size 6, got \(puzzle.size).")
        }

        guard puzzle.cellRegionIds.count == puzzle.size,
              puzzle.cellRegionIds.allSatisfy({ $0.count == puzzle.size }) else {
            return .init(isValid: false, message: "Region id grid dimensions do not match puzzle size.")
        }

        let expectedCells = Set(allCells(size: puzzle.size))
        let solutionCells = puzzle.solutionCells

        guard puzzle.solutionPath.count == solutionCells.count else {
            return .init(isValid: false, message: "Solution path must not repeat cells.")
        }

        guard solutionCells.isSubset(of: expectedCells) else {
            return .init(isValid: false, message: "Solution path contains cells outside the grid.")
        }

        guard solutionCells.count < expectedCells.count else {
            return .init(isValid: false, message: "Solution path should leave at least one cell unvisited.")
        }

        guard isContinuousCycle(puzzle.solutionPath) else {
            return .init(isValid: false, message: "Solution path is not one orthogonally adjacent cycle.")
        }

        var assignedCells: Set<GridCoordinate> = []
        for region in puzzle.regions {
            guard !region.cells.isEmpty else {
                return .init(isValid: false, message: "Region \(region.id) has no cells.")
            }

            guard isConnected(region.cells) else {
                return .init(isValid: false, message: "Region \(region.id) is not connected.")
            }

            let visitedCells = region.cells.intersection(solutionCells)
            guard !visitedCells.isEmpty else {
                return .init(isValid: false, message: "Region \(region.id) has no solution cells.")
            }

            guard region.clue == visitedCells.count else {
                return .init(isValid: false, message: "Region \(region.id) clue does not match its visited cell count.")
            }

            guard isContiguousRun(visitedCells, in: puzzle.solutionPath) else {
                return .init(isValid: false, message: "Region \(region.id) solution cells are not contiguous along the solution path.")
            }

            guard boundaryCrossingCount(for: visitedCells, in: puzzle.solutionPath) == 2 else {
                return .init(isValid: false, message: "Region \(region.id) does not have exactly two loop boundary crossings.")
            }

            let overlap = assignedCells.intersection(region.cells)
            guard overlap.isEmpty else {
                return .init(isValid: false, message: "Region \(region.id) overlaps another region.")
            }

            assignedCells.formUnion(region.cells)
        }

        guard assignedCells == expectedCells else {
            return .init(isValid: false, message: "Regions do not cover every cell exactly once.")
        }

        for cell in expectedCells {
            guard let regionId = puzzle.regionId(at: cell),
                  puzzle.regions.contains(where: { $0.id == regionId && $0.cells.contains(cell) }) else {
                return .init(isValid: false, message: "Cell (\(cell.row),\(cell.column)) has an invalid region id.")
            }
        }

        guard unvisitedNeighborsStayInSameRegion(puzzle: puzzle, solutionCells: solutionCells) else {
            return .init(isValid: false, message: "Adjacent unvisited cells cannot cross a region boundary.")
        }

        return .init(isValid: true, message: "Generated puzzle is valid.")
    }

    private static func isContinuousCycle(_ path: [GridCoordinate]) -> Bool {
        guard path.count > 2 else { return false }

        for index in path.indices {
            let nextIndex = path.index(after: index) == path.endIndex ? path.startIndex : path.index(after: index)
            guard path[index].isOrthogonallyAdjacent(to: path[nextIndex]) else {
                return false
            }
        }

        return true
    }

    private static func isConnected(_ cells: Set<GridCoordinate>) -> Bool {
        guard let start = cells.first else { return false }

        var visited: Set<GridCoordinate> = [start]
        var queue = [start]

        while let current = queue.popLast() {
            for neighbor in rawNeighbors(of: current) where cells.contains(neighbor) && !visited.contains(neighbor) {
                visited.insert(neighbor)
                queue.append(neighbor)
            }
        }

        return visited == cells
    }

    private static func isContiguousRun(_ cells: Set<GridCoordinate>, in path: [GridCoordinate]) -> Bool {
        let indexes = path.indices.filter { cells.contains(path[$0]) }.sorted()
        guard indexes.count == cells.count else { return false }

        if indexes.count == path.count {
            return true
        }

        let gapCount = indexes.indices.reduce(0) { count, index in
            let current = indexes[index]
            let next = indexes[index == indexes.index(before: indexes.endIndex) ? indexes.startIndex : indexes.index(after: index)]
            return next == (current + 1) % path.count ? count : count + 1
        }

        return gapCount == 1
    }

    private static func boundaryCrossingCount(for cells: Set<GridCoordinate>, in path: [GridCoordinate]) -> Int {
        path.indices.reduce(0) { count, index in
            let nextIndex = path.index(after: index) == path.endIndex ? path.startIndex : path.index(after: index)
            return cells.contains(path[index]) == cells.contains(path[nextIndex]) ? count : count + 1
        }
    }

    private static func unvisitedNeighborsStayInSameRegion(puzzle: CountryRoadPuzzle, solutionCells: Set<GridCoordinate>) -> Bool {
        for row in 0..<puzzle.size {
            for column in 0..<puzzle.size {
                let cell = GridCoordinate(row: row, column: column)
                guard !solutionCells.contains(cell) else { continue }

                for neighbor in boundedNeighbors(of: cell, size: puzzle.size) where !solutionCells.contains(neighbor) {
                    if puzzle.regionId(at: cell) != puzzle.regionId(at: neighbor) {
                        return false
                    }
                }
            }
        }

        return true
    }

    private static func allCells(size: Int) -> [GridCoordinate] {
        (0..<size).flatMap { row in
            (0..<size).map { column in
                GridCoordinate(row: row, column: column)
            }
        }
    }

    private static func rawNeighbors(of coordinate: GridCoordinate) -> [GridCoordinate] {
        [
            GridCoordinate(row: coordinate.row - 1, column: coordinate.column),
            GridCoordinate(row: coordinate.row + 1, column: coordinate.column),
            GridCoordinate(row: coordinate.row, column: coordinate.column - 1),
            GridCoordinate(row: coordinate.row, column: coordinate.column + 1)
        ]
    }

    private static func boundedNeighbors(of coordinate: GridCoordinate, size: Int) -> [GridCoordinate] {
        rawNeighbors(of: coordinate).filter { cell in
            cell.row >= 0 && cell.row < size && cell.column >= 0 && cell.column < size
        }
    }
}
