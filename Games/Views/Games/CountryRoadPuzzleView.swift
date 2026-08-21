//
//  CountryRoadPuzzleView.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
//

import SwiftUI

struct CountryRoadPuzzleView: View {
    let game: GameOption

    @State private var viewModel = CountryRoadPuzzleViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            CountryRoadBoardView(
                puzzle: viewModel.puzzle,
                selectedPathCells: viewModel.selectedPathCells,
                selectedPathOrder: viewModel.selectedPathOrder,
                incorrectSelectedCells: viewModel.finishResult?.incorrectSelectedCells ?? [],
                isPathClosed: viewModel.isPathClosed,
                onCellDragSelect: viewModel.selectCellInPath,
                onCellDragDeselect: viewModel.deselectCellInPath,
                onCellDragClose: viewModel.closePathIfPossible
            )
            .frame(maxWidth: 520)
            .aspectRatio(1, contentMode: .fit)

            controls

            if let finishResult = viewModel.finishResult {
                Text(finishResult.message)
                    .font(.headline)
                    .foregroundStyle(finishResult.isSolved ? .green : .red)
            }
        }
        .padding(20)
        .frame(maxWidth: 720, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.systemGroupedBackground))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(game.title, systemImage: game.symbolName)
                .font(.largeTitle.bold())
                .foregroundStyle(game.accentColor)

            Text("6x6 puzzle")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.undoMostRecentAction()
            } label: {
                Label("Undo", systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(.bordered)
            .disabled(!viewModel.canUndo)

            Button {
                viewModel.finish()
            } label: {
                Label("Finish", systemImage: "checkmark.circle")
            }
            .buttonStyle(.borderedProminent)
            .disabled(!viewModel.canFinish)
        }
    }
}

private struct CountryRoadBoardView: View {
    let puzzle: CountryRoadPuzzle
    let selectedPathCells: Set<GridCoordinate>
    let selectedPathOrder: [GridCoordinate]
    let incorrectSelectedCells: Set<GridCoordinate>
    let isPathClosed: Bool
    let onCellDragSelect: (GridCoordinate) -> Void
    let onCellDragDeselect: (GridCoordinate) -> Void
    let onCellDragClose: (GridCoordinate, GridCoordinate) -> Bool

    @State private var dragMode: CountryRoadDragMode?
    @State private var pendingDragStart: GridCoordinate?

    private let regionColors: [Color] = [
        .green.opacity(0.18),
        .blue.opacity(0.16),
        .orange.opacity(0.18),
        .pink.opacity(0.16),
        .mint.opacity(0.20),
        .purple.opacity(0.16),
        .yellow.opacity(0.20),
        .cyan.opacity(0.18),
        .red.opacity(0.14),
        .indigo.opacity(0.16)
    ]

    var body: some View {
        GeometryReader { proxy in
            let boardLength = min(proxy.size.width, proxy.size.height)
            let cellLength = boardLength / CGFloat(puzzle.size)
            let pathLineWidth = max(5, min(12, cellLength * 0.16))

            ZStack(alignment: .topLeading) {
                ForEach(0..<puzzle.size, id: \.self) { row in
                    ForEach(0..<puzzle.size, id: \.self) { column in
                        cellView(row: row, column: column, cellLength: cellLength)
                    }
                }

                CountryRoadCandidatePathShape(size: puzzle.size, pathSegments: selectedPathSegments())
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: pathLineWidth, lineCap: .round, lineJoin: .round))
                    .frame(width: boardLength, height: boardLength)

                ForEach(sortedCoordinates(selectedPathCells)) { coordinate in
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: pathLineWidth, height: pathLineWidth)
                        .position(center(for: coordinate, cellLength: cellLength))
                }

                ForEach(sortedCoordinates(incorrectSelectedCells)) { coordinate in
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.red.opacity(0.30))
                        .frame(width: cellLength * 0.72, height: cellLength * 0.72)
                        .overlay {
                            Image(systemName: "xmark")
                                .font(.system(size: max(10, cellLength * 0.28), weight: .bold))
                                .foregroundStyle(.red)
                        }
                        .position(center(for: coordinate, cellLength: cellLength))
                }

                CountryRoadRegionBoundaryShape(puzzle: puzzle)
                    .stroke(Color.primary, style: StrokeStyle(lineWidth: 3, lineCap: .square, lineJoin: .miter))
                    .frame(width: boardLength, height: boardLength)

                CountryRoadGridShape(size: puzzle.size)
                    .stroke(Color.primary.opacity(0.18), lineWidth: 1)
                    .frame(width: boardLength, height: boardLength)

                ForEach(puzzle.regions) { region in
                    Text("\(region.clue)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                        .frame(width: 22, height: 22)
                        .background(.regularMaterial, in: Circle())
                        .position(cluePosition(for: region, cellLength: cellLength))
                }
            }
            .frame(width: boardLength, height: boardLength)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        if let coordinate = coordinate(at: value.location, cellLength: cellLength) {
                            handleDrag(at: coordinate)
                        }
                    }
                    .onEnded { _ in
                        dragMode = nil
                        pendingDragStart = nil
                    }
            )
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private func cellView(row: Int, column: Int, cellLength: CGFloat) -> some View {
        let coordinate = GridCoordinate(row: row, column: column)
        let regionId = puzzle.regionId(at: coordinate) ?? 0
        let color = regionColors[regionId % regionColors.count]

        return Rectangle()
            .fill(color)
            .frame(width: cellLength, height: cellLength)
            .contentShape(Rectangle())
            .position(center(for: coordinate, cellLength: cellLength))
    }

    private func center(for coordinate: GridCoordinate, cellLength: CGFloat) -> CGPoint {
        CGPoint(
            x: CGFloat(coordinate.column) * cellLength + cellLength / 2,
            y: CGFloat(coordinate.row) * cellLength + cellLength / 2
        )
    }

    private func coordinate(at location: CGPoint, cellLength: CGFloat) -> GridCoordinate? {
        guard location.x >= 0,
              location.y >= 0,
              location.x < cellLength * CGFloat(puzzle.size),
              location.y < cellLength * CGFloat(puzzle.size) else {
            return nil
        }

        return GridCoordinate(
            row: Int(location.y / cellLength),
            column: Int(location.x / cellLength)
        )
    }

    private func handleDrag(at coordinate: GridCoordinate) {
        if let dragMode {
            applyDragMode(dragMode, to: coordinate)
            return
        }

        if let pendingDragStart {
            guard pendingDragStart != coordinate else { return }
            resolveDragMode(from: pendingDragStart, to: coordinate)
            self.pendingDragStart = nil
            return
        }

        if selectedPathCells.contains(coordinate) {
            pendingDragStart = coordinate
        } else {
            dragMode = .selecting
            onCellDragSelect(coordinate)
        }
    }

    private func resolveDragMode(from start: GridCoordinate, to next: GridCoordinate) {
        if selectedPathCells.contains(start) && selectedPathCells.contains(next) {
            if next == orderedCellBefore(start) {
                dragMode = .deselecting
                onCellDragDeselect(start)
                onCellDragDeselect(next)
            } else if onCellDragClose(start, next) {
                dragMode = .closing
            } else {
                dragMode = .closing
            }
        } else {
            dragMode = .selecting
            if !selectedPathCells.contains(start) {
                onCellDragSelect(start)
            }
            onCellDragSelect(next)
        }
    }

    private func applyDragMode(_ dragMode: CountryRoadDragMode, to coordinate: GridCoordinate) {
        switch dragMode {
        case .selecting:
            onCellDragSelect(coordinate)
        case .deselecting:
            onCellDragDeselect(coordinate)
        case .closing:
            break
        }
    }

    private func orderedCellBefore(_ coordinate: GridCoordinate) -> GridCoordinate? {
        guard let index = selectedPathOrder.firstIndex(of: coordinate),
              index > selectedPathOrder.startIndex else {
            return nil
        }

        return selectedPathOrder[selectedPathOrder.index(before: index)]
    }

    private func cluePosition(for region: CountryRoadRegion, cellLength: CGFloat) -> CGPoint {
        let anchorCell = topLeftCell(in: region)
        let inset = min(14, cellLength * 0.28)

        return CGPoint(
            x: CGFloat(anchorCell.column) * cellLength + inset,
            y: CGFloat(anchorCell.row) * cellLength + inset
        )
    }

    private func topLeftCell(in region: CountryRoadRegion) -> GridCoordinate {
        region.cells.sorted { lhs, rhs in
            lhs.row == rhs.row ? lhs.column < rhs.column : lhs.row < rhs.row
        }.first ?? GridCoordinate(row: 0, column: 0)
    }

    private func sortedCoordinates(_ coordinates: Set<GridCoordinate>) -> [GridCoordinate] {
        coordinates.sorted { lhs, rhs in
            lhs.row == rhs.row ? lhs.column < rhs.column : lhs.row < rhs.row
        }
    }

    private func selectedPathSegments() -> [CountryRoadPathSegment] {
        guard selectedPathOrder.count > 1 else { return [] }

        var segments: [CountryRoadPathSegment] = selectedPathOrder.indices.dropLast().compactMap { index in
            let start = selectedPathOrder[index]
            let end = selectedPathOrder[selectedPathOrder.index(after: index)]

            guard start.isOrthogonallyAdjacent(to: end) else { return nil }
            return CountryRoadPathSegment(start: start, end: end)
        }

        if isPathClosed,
           let first = selectedPathOrder.first,
           let last = selectedPathOrder.last,
           first.isOrthogonallyAdjacent(to: last) {
            segments.append(CountryRoadPathSegment(start: last, end: first))
        }

        return segments
    }
}

private enum CountryRoadDragMode {
    case selecting
    case deselecting
    case closing
}

private struct CountryRoadPathSegment {
    let start: GridCoordinate
    let end: GridCoordinate
}

private struct CountryRoadCandidatePathShape: Shape {
    let size: Int
    let pathSegments: [CountryRoadPathSegment]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cellLength = rect.width / CGFloat(size)

        for pathSegment in pathSegments {
            path.move(to: center(for: pathSegment.start, cellLength: cellLength))
            path.addLine(to: center(for: pathSegment.end, cellLength: cellLength))
        }

        return path
    }

    private func center(for coordinate: GridCoordinate, cellLength: CGFloat) -> CGPoint {
        CGPoint(
            x: CGFloat(coordinate.column) * cellLength + cellLength / 2,
            y: CGFloat(coordinate.row) * cellLength + cellLength / 2
        )
    }
}

private struct CountryRoadGridShape: Shape {
    let size: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cellLength = rect.width / CGFloat(size)

        for index in 0...size {
            let offset = CGFloat(index) * cellLength
            path.move(to: CGPoint(x: offset, y: 0))
            path.addLine(to: CGPoint(x: offset, y: rect.height))
            path.move(to: CGPoint(x: 0, y: offset))
            path.addLine(to: CGPoint(x: rect.width, y: offset))
        }

        return path
    }
}

private struct CountryRoadRegionBoundaryShape: Shape {
    let puzzle: CountryRoadPuzzle

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cellLength = rect.width / CGFloat(puzzle.size)

        for row in 0..<puzzle.size {
            for column in 0..<puzzle.size {
                let coordinate = GridCoordinate(row: row, column: column)
                let regionId = puzzle.regionId(at: coordinate)
                let minX = CGFloat(column) * cellLength
                let minY = CGFloat(row) * cellLength
                let maxX = minX + cellLength
                let maxY = minY + cellLength

                if row == 0 || puzzle.regionId(at: GridCoordinate(row: row - 1, column: column)) != regionId {
                    path.move(to: CGPoint(x: minX, y: minY))
                    path.addLine(to: CGPoint(x: maxX, y: minY))
                }

                if column == 0 || puzzle.regionId(at: GridCoordinate(row: row, column: column - 1)) != regionId {
                    path.move(to: CGPoint(x: minX, y: minY))
                    path.addLine(to: CGPoint(x: minX, y: maxY))
                }

                if row == puzzle.size - 1 {
                    path.move(to: CGPoint(x: minX, y: maxY))
                    path.addLine(to: CGPoint(x: maxX, y: maxY))
                }

                if column == puzzle.size - 1 {
                    path.move(to: CGPoint(x: maxX, y: minY))
                    path.addLine(to: CGPoint(x: maxX, y: maxY))
                }
            }
        }

        return path
    }
}

#Preview {
    CountryRoadPuzzleView(game: GameCatalog.options[0])
}
