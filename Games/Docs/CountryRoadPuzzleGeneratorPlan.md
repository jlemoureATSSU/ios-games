# Country Road Puzzle Generator Plan

## Goal

Build the first version of a Country Road puzzle generator that produces one fixed-size generated puzzle for development:

- A `6x6` grid of region assignments.
- A numeric clue for every region.
- A known solved loop represented as ordered grid-cell coordinates.
- A solution loop that visits every region, but deliberately does not visit every grid cell.
- Debug output that makes the generated map, regions, clues, and solution easy to inspect.
- A debug rendering in `CountryRoadPuzzleView` that shows both the puzzle and the normally hidden solution.

This first implementation is generation-only. It should not include user drawing, user-solution validation, configurable puzzle options, clue removal, or uniqueness checking yet.

The generator should still be written with future options in mind. Grid size, random seed, clue visibility, and difficulty should be easy to expose later, but they should not appear as user-facing controls in this pass.

## First Implementation Scope

For the first pass:

- Generate only `6x6` boards.
- Generate a solved loop that visits every region, but leaves at least one cell unvisited.
- Split the solved loop into contiguous region segments.
- Assign unvisited cells to adjacent regions while preserving region connectivity.
- Number every region.
- Render the generated puzzle and the normally hidden solution for debugging.
- Print useful generation details during the initial implementation.
- Keep the generator API shaped so configurable size and seed can be added later.

Out of scope for this pass:

- User interaction with the grid.
- Candidate solution validation.
- Configurable grid size.
- Seed entry or puzzle sharing.
- Unnumbered regions.
- Solver-based uniqueness checks.
- Clue removal.

## Puzzle Rules Used For Generation

The generated solution must satisfy these rules:

1. The solution is a single continuous loop.
2. The loop connects centers of orthogonally adjacent cells.
3. The loop does not intersect or branch.
4. The loop enters and exits every region exactly once.
5. Each region's number equals the number of cells the solution passes through in that region.
6. Every region has at least one solution cell.
7. If two neighboring cells are both unvisited by the loop, they must belong to the same region.

The solution does not need to visit every grid cell. In this implementation, it should not visit every grid cell, because unvisited cells are important to the actual puzzle structure.

## Core Data Model

### Coordinates

Use zero-based row and column coordinates.

```swift
struct GridCoordinate: Hashable, Codable {
    let row: Int
    let column: Int
}
```

### Region

A region is a connected set of cells. In the first implementation, every region has a numeric clue.

```swift
struct CountryRoadRegion: Identifiable, Codable {
    let id: Int
    var cells: Set<GridCoordinate>
    var clue: Int
}
```

If unnumbered regions are added later, `clue` can become optional or clue visibility can move into a separate puzzle presentation model.

### Puzzle

The generated puzzle stores both the public puzzle data and the hidden solution used for debugging.

```swift
struct CountryRoadPuzzle: Codable {
    let size: Int
    let regions: [CountryRoadRegion]
    let cellRegionIds: [[Int]]
    let solutionPath: [GridCoordinate]
}
```

`solutionPath` should be cyclic. The last coordinate is adjacent to the first coordinate, but the first coordinate does not need to be repeated at the end.

## Derived Values

For validation of generated puzzles and debug rendering, derive these from the puzzle:

- `solutionCells: Set<GridCoordinate>` from `solutionPath`.
- `regionByCell: [GridCoordinate: Int]` from `cellRegionIds`.
- `cellsByRegion: [Int: Set<GridCoordinate>]` from `regions`.
- `pathEdges: Set<GridEdge>` where each edge connects two adjacent coordinates.

```swift
struct GridEdge: Hashable, Codable {
    let a: GridCoordinate
    let b: GridCoordinate
}
```

Normalize `GridEdge` so `a-b` and `b-a` compare equal.

## Generation Strategy

Generate a solved board first, then derive regions and clues around that known solution.

### Stage 1: Fixed Grid Size

The first implementation always generates a `6x6` puzzle.

Implementation notes:

- Use an internal constant such as `defaultSize = 6`.
- Keep the generator function shaped for future options, for example `generate(size:)`, but only call it with `6` for now.
- If a size parameter exists internally, reject unsupported values until configurable sizes are intentionally added.

### Stage 2: Generate A Partial Loop

The loop is the backbone of the puzzle.

Requirements:

- It must be a simple cycle on grid cells.
- It must visit at least one cell in every generated region.
- It must leave at least one grid cell unvisited.
- Every visited cell has exactly two path neighbors.
- Consecutive coordinates in the path must be orthogonally adjacent.
- The final coordinate must be orthogonally adjacent to the first coordinate.

Practical first implementation:

1. Start with a small valid seed loop.
2. Randomly choose loop edges and try safe local expansions.
3. A safe expansion replaces one edge with a short detour through two unused adjacent cells.
4. Keep an expansion only if the path is still one simple cycle.
5. Stop when the loop reaches a target path length, such as `24...32` visited cells for `6x6`, or after a fixed number of failed expansion attempts.
6. Rotate the ordered path by a random offset so region `0` does not always begin at the same coordinate.
7. Validate that the path leaves at least one cell unvisited.

Example edge expansion:

```text
A -- B
```

can become:

```text
A -- C
     |
     D -- B
```

where `C` and `D` are unused cells and every step is orthogonally adjacent.

This mutation-based approach gives more varied loops than plain rectangles while preserving solvability by construction. The generated puzzle is solvable because the generator stores the known solution loop. This does not prove uniqueness; uniqueness requires a solver that can count alternate valid loops.

### Stage 3: Seed Regions Along The Loop

Because every region must be entered and exited exactly once, each region's solution cells should form one contiguous run along the solution path.

The first implementation should not grow regions freely from grid coordinates like `(0, 0) -> (0, 1) -> (0, 2)` or `(1, 1)`. That style of flood-fill region placement can create connected regions, but it does not automatically guarantee that the solution loop enters and exits each region exactly once. It would require extra checks, repair logic, or a solver.

Instead, place initial sections by partitioning the already-known `solutionPath`:

1. Generate the partial `solutionPath` first.
2. Pick a target region count based on the path length.
3. Split the path positions into that many contiguous segment lengths.
4. Create one region per segment.
5. Assign each path cell in the segment to that region.
6. Store the segment length as that region's clue.

Example using path indexes instead of coordinates:

```text
Region 0: path[0..<3]
Region 1: path[3..<6]
Region 2: path[6..<10]
...
```

Those path indexes map back to concrete grid cells through `solutionPath[index]`. The physical region shape begins with where those path cells sit in the grid.

Technical approach for choosing segment lengths:

1. Use the actual `solutionPath.count`, not the full grid cell count.
2. For `6x6`, target roughly `10...16` regions.
3. Prefer short readable clue sizes, such as segment lengths in `1...4` for the first version.
4. For each region, choose a length while preserving enough cells for the remaining regions.
5. Give the final region all remaining path cells.
6. Shuffle the segment lengths so large and small regions are not always in the same path positions.
7. Rotate the solution path before segmenting so the same coordinate is not always assigned to region `0`.

The region count range is a playability and variety control. It helps avoid puzzles with only a few huge regions, but it does not guarantee uniqueness.

Important invariants:

- Each region must contain at least one solution cell.
- A region may contain multiple solution cells, but those solution cells must appear consecutively along the loop.
- Segment lengths must sum to exactly `solutionPath.count`.
- Because consecutive path cells are orthogonally adjacent, each initial path segment is connected.

This makes the loop valid by construction at the region level: it enters the region at the first solution cell in the segment and exits at the last solution cell.

### Stage 4: Assign Unvisited Cells To Regions

After path regions are created, assign every unvisited grid cell to a region.

The adjacency rule is important:

- If two neighboring cells are both unvisited by the loop, they must have the same region id.

This means each connected component of unvisited cells must belong entirely to one region.

Algorithm:

1. Compute `solutionCells` from `solutionPath`.
2. Compute connected components of cells not in `solutionCells`.
3. For each unvisited component, find adjacent solution cells.
4. Convert those adjacent solution cells to candidate region ids.
5. Assign the whole component to one adjacent region.
6. Prefer a candidate region with fewer cells so one region does not absorb everything unless necessary.
7. Rebuild `cellRegionIds` after all components are assigned.

This preserves the rule that adjacent unvisited cells do not cross region boundaries.

Generation quality target:

- Reject and regenerate puzzles where the largest unvisited component is too large, such as more than `6` cells on a `6x6` board.
- This matters because an entire connected unvisited component must be assigned to one region. More path segments alone cannot split that component without violating the puzzle rule.

### Stage 5: Add Numeric Clues

For each region, the clue value is the number of solution cells in that region:

```swift
let clue = region.cells.intersection(solutionCells).count
```

The clue is not the total region size once unvisited cells are assigned.

### Stage 6: Validate Generated Puzzle

After generating the puzzle, validate these invariants:

- `size == 6`.
- `cellRegionIds` has exactly `6` rows and `6` columns.
- Every grid cell belongs to exactly one region.
- Every region is orthogonally connected.
- Every region has at least one solution cell.
- Every region's solution cells form exactly one contiguous run in `solutionPath`.
- The loop crosses each region boundary exactly twice.
- The solution path does not repeat cells.
- The solution path leaves at least one cell unvisited.
- The solution path is one continuous non-branching cycle.
- Every clue equals its region's solution-cell count.
- Every pair of neighboring unvisited cells belongs to the same region.

If any check fails, log the failure and regenerate or fall back to a known-good deterministic puzzle.

## Debug Rendering And Printing

The first implementation should make generation easy to inspect.

Render in `CountryRoadPuzzleView`:

- Region boundaries.
- Region clue numbers.
- The generated solution loop, even though it will normally be hidden later.

Print during generation:

- Grid size.
- Solution path cell count.
- Unvisited cell count.
- Solution path coordinates.
- Region id grid.
- Region total cell counts.
- Region visited cell counts and clues.
- Validation result and any validation failure reason.

The print output is temporary development support and can be removed or moved behind a debug flag later.

## Swift Implementation Milestones

1. Add model types for coordinates, edges, regions, and puzzles.
2. Add a `CountryRoadPuzzleGenerator` with a fixed `6x6` first path.
3. Implement partial solution loop generation.
4. Implement path segmentation into initial regions.
5. Implement unvisited-cell component assignment.
6. Implement clue assignment for every region.
7. Implement generated-puzzle validation.
8. Add generation debug printing.
9. Render the generated puzzle in `CountryRoadPuzzleView`.
10. Render the normally hidden solution path for debugging.

## Future Required Features

These are intentionally deferred until the fixed `6x6` generator and debug rendering are working.

- User interaction with the grid to solve the puzzle.
- Candidate path storage using selected `GridEdge` values.
- Validation of user input against the puzzle rules.
- Clear success and failure feedback after validation.
- Configurable grid size.
- Seedable generation for reproducible puzzles.
- A user-facing new-puzzle flow.
- Optional unnumbered regions.
- Clue removal.
- Solver-based uniqueness checking.
- Difficulty levels.
- More varied solution-loop generation.
- More varied region segmentation and region shape scoring.
- Hiding the solution in normal play while keeping a development/debug option.
- Unit tests for generator invariants.
- UI tests for puzzle rendering and later interaction.
- Puzzle persistence if saved or shareable puzzles become useful.
