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
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                CountryRoadBoardView(puzzle: viewModel.puzzle)
                    .frame(maxWidth: 520)
                    .aspectRatio(1, contentMode: .fit)
            }
            .padding(20)
            .frame(maxWidth: 720, alignment: .leading)
        }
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

}

private struct CountryRoadBoardView: View {
    let puzzle: CountryRoadPuzzle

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

            ZStack(alignment: .topLeading) {
                ForEach(0..<puzzle.size, id: \.self) { row in
                    ForEach(0..<puzzle.size, id: \.self) { column in
                        cellView(row: row, column: column, cellLength: cellLength)
                    }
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
            .position(
                x: CGFloat(column) * cellLength + cellLength / 2,
                y: CGFloat(row) * cellLength + cellLength / 2
            )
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
