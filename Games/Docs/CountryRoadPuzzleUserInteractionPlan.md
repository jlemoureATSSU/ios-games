# Country Road Puzzle User Interaction Plan

## Goal

Add the first playable interaction layer for Country Road puzzles while keeping the input model simple:

- The user taps grid cells to mark whether each cell is part of their proposed path.
- No drag or drawing gestures in this pass.
- No correctness feedback while the user is building the path.
- `Finish` becomes available only when the selected cells form one closed, non-branching loop.
- After `Finish`, validate the selected loop against the generated puzzle solution and identify selected cells that are not correct.

This plan builds on the generator plan's deferred user interaction and validation work. The generated puzzle validator should remain separate from the user-solution validator.

## Current Context

The current puzzle model already includes useful solution data:

- `CountryRoadPuzzle.solutionPath`
- `CountryRoadPuzzle.solutionCells`
- `CountryRoadPuzzle.pathEdges`
- `CountryRoadPuzzle.regionByCell`
- `CountryRoadPuzzle.cellsByRegion`

The first user interaction pass can store the user's candidate as selected cells instead of edges because tapping cells is the only planned input. Edge storage may become useful later if drawing gestures are added.

## Interaction Scope

In scope:

- Tap a grid cell to toggle it between selected and unselected.
- Drag across grid cells to select newly entered cells in drag order.
- Render selected cells as the user's candidate path.
- Add bottom controls to `CountryRoadPuzzleView`:
  - `Undo`
  - `Finish`
- Store only the most recent toggle action for undo.
- Disable `Undo` when there is no stored action.
- Disable `Finish` until the selected cells form one valid closed loop shape.
- On finish, show validation feedback for incorrect selected cells.
- Clear stale finish feedback when the user changes the selected path after a finished attempt.

Out of scope:

- Drag drawing gestures.
- Sequential undo history.
- Real-time correctness feedback.
- Hinting.
- Auto-completion.
- Alternate valid solution detection.
- Solver-based uniqueness checks.
- Edge-level input.
- Animations beyond basic selected/error states.

## Proposed State

Add user-solution state to `CountryRoadPuzzleViewModel` rather than storing it directly in the view.

Suggested state:

```swift
private(set) var selectedPathCells: Set<GridCoordinate> = []
private(set) var selectedPathOrder: [GridCoordinate] = []
private(set) var isPathClosed = false
private(set) var mostRecentAction: CountryRoadCellToggleAction?
private(set) var finishResult: CountryRoadUserValidationResult?
```

Suggested action type:

```swift
struct CountryRoadCellToggleAction {
    let coordinate: GridCoordinate
    let previousValue: Bool
    let newValue: Bool
    let previousOrderIndex: Int?
}
```

Suggested validation result:

```swift
struct CountryRoadUserValidationResult {
    let isSolved: Bool
    let incorrectSelectedCells: Set<GridCoordinate>
    let missingSolutionCells: Set<GridCoordinate>
    let message: String
}
```

For the first UI pass, only `incorrectSelectedCells` needs to be shown on the board. `missingSolutionCells` is useful internally and for future feedback, but does not need to be rendered immediately unless we decide the user needs more direct correction.

## Tap Behavior

When the user taps a cell:

1. Determine whether the cell is currently selected.
2. If the cell is unselected, add it to `selectedPathCells`, append it to `selectedPathOrder`, and clear `isPathClosed`.
3. If the cell is selected and it is the first cell in `selectedPathOrder`, the path has at least 4 cells, and the last ordered cell is orthogonally adjacent to it, set `isPathClosed = true` instead of deselecting it. This lets a user tap cells 0 through 27, then tap cell 0 again to close the loop.
4. If the cell is selected but does not meet the close condition, remove it from `selectedPathCells` and `selectedPathOrder`, remember its previous order index for undo, and clear `isPathClosed`.
5. Store non-closure toggles as `mostRecentAction`, replacing any previous undo action.
6. Clear `finishResult`, because the board has changed since the last finish attempt.
7. Recompute whether `Finish` should be enabled.

This means undo is intentionally shallow. It only reverses the most recent tap or drag-added cell. After undo is used, `mostRecentAction` should become `nil`.

## Drag Behavior

Drag input should use the same ordered path model as taps. The drag mode is determined from the first cell and, when needed, the next distinct cell:

- If the drag starts on an unselected cell, the drag immediately enters selection mode.
- If the drag starts on a selected cell, mode is pending until the drag enters a different cell.
- If the pending selected start moves into an unselected cell, the drag enters selection mode so the user can continue an existing path from its endpoint.
- If the pending selected start moves into the selected cell immediately before it in `selectedPathOrder`, the drag enters deselection mode and removes selected cells as the user moves backward through the path.
- If the pending selected start moves into any other selected cell, treat the gesture as a loop-closing/connection no-op instead of deselecting. If that selected cell is the first ordered cell and the last ordered cell is adjacent to it, set `isPathClosed = true` so dragging through cells 0 through 27 and back into 0 closes the loop.

Selection-mode drag behavior:

1. Convert the drag location into a grid coordinate.
2. If the coordinate is already selected, ignore it.
3. If the coordinate is not selected, add it to `selectedPathCells` and append it to `selectedPathOrder`.
4. Store the added cell as `mostRecentAction`, replacing any previous undo action.
5. Clear `finishResult`, because the board has changed since the last finish attempt.
6. Recompute whether `Finish` should be enabled.

Deselection-mode drag behavior:

1. Convert the drag location into a grid coordinate.
2. If the coordinate is not selected, ignore it.
3. If the coordinate is selected, remove it from `selectedPathCells` and `selectedPathOrder`.
4. Remember its previous order index for undo.
5. Store the removed cell as `mostRecentAction`, replacing any previous undo action.
6. Clear `finishResult`, because the board has changed since the last finish attempt.
7. Recompute whether `Finish` should be enabled.

Once resolved, dragging should stay in that mode until the gesture ends. This avoids accidental mode switching mid-drag while still allowing users to continue from a selected endpoint or erase through an existing selected path.

## Undo Behavior

When the user taps `Undo`:

1. Read `mostRecentAction`.
2. Restore `selectedPathCells` for that coordinate to `previousValue`.
3. Restore `selectedPathOrder` for that coordinate: remove it if undoing a selection, or reinsert it at its previous order index if undoing a deselection.
4. Clear `mostRecentAction`.
5. Clear `finishResult`.
6. Recompute whether `Finish` should be enabled.

Undo should not restore older finish feedback because the candidate path has changed.

## Finish Button Enablement

The overall idea says there should be no validation until the user has finished. To also keep `Finish` disabled until the user has created a valid path that connects and loops, the app needs one lightweight structural check before finish.

This pre-finish check should answer only: "Do the selected cells form one closed loop shape?"

It should not check whether the selected loop is the correct solution for the puzzle.

Enable `Finish` only when all of these are true:

- `isPathClosed` is true.
- At least 4 cells are selected.
- Every selected cell is inside the grid.
- `selectedPathOrder` contains no duplicate cells.
- Every consecutive pair in `selectedPathOrder` is orthogonally adjacent.
- The last ordered cell is orthogonally adjacent to the first ordered cell.

These conditions make finishability order-based instead of raw-adjacency-based. That matters because valid Country Road paths can pass next to themselves; a selected cell may have more than two selected orthogonal neighbors when some of those neighbors are not consecutive in the user's ordered path.

## Finish Validation

When the user taps `Finish`, compare the selected cells with the puzzle's known solution cells.

Validation output for the first pass:

- `incorrectSelectedCells = selectedPathCells.subtracting(puzzle.solutionCells)`
- `missingSolutionCells = puzzle.solutionCells.subtracting(selectedPathCells)`
- `isSolved = incorrectSelectedCells.isEmpty && missingSolutionCells.isEmpty`

The user-facing feedback should focus on cells they selected that are not part of the solution, matching the current product direction.

Recommended first feedback states:

- Solved: show a concise success message. The selected path can remain visible, but no completed-state lock or celebration flow is needed in this pass.
- Not solved: visually mark each incorrect selected cell and show a concise message that those marked cells are not part of the correct path.

Do not reveal missing solution cells in this first pass unless later playtesting shows the failure state feels too vague.

## Board Rendering

Update `CountryRoadBoardView` so it can render candidate state:

- Normal unselected cells keep the region color.
- Selected cells render as center-to-center path segments using `selectedPathOrder`, not raw adjacency.
- Draw a segment only between consecutive cells in `selectedPathOrder` when those two cells are orthogonally adjacent.
- When `isPathClosed` is true, also draw the closing segment between the last and first cells in `selectedPathOrder` if those two cells are orthogonally adjacent.
- Do not visually connect all adjacent selected cells. Adjacent selected cells should only connect if the user tapped them consecutively in the path order, except for the final ordered closing segment described above.
- If consecutive ordered cells are not orthogonally adjacent, skip that visual segment while keeping both cells selected.
- Incorrect selected cells after finish receive an error treatment that is visually distinct from normal selection.
- Clue numbers and region borders should remain readable above the selected path treatment.

The first implementation should not include or reintroduce hidden solution/debug rendering. The board view should receive state and callbacks from the parent rather than owning game logic directly.

Possible board inputs:

```swift
let puzzle: CountryRoadPuzzle
let selectedPathCells: Set<GridCoordinate>
let selectedPathOrder: [GridCoordinate]
let incorrectSelectedCells: Set<GridCoordinate>
let isPathClosed: Bool
let onCellTap: (GridCoordinate) -> Void
let onCellDragSelect: (GridCoordinate) -> Void
let onCellDragDeselect: (GridCoordinate) -> Void
```

## Bottom Controls

Add bottom controls below the puzzle board in `CountryRoadPuzzleView`.

Controls:

- `Undo`: enabled when `mostRecentAction != nil`.
- `Finish`: enabled when `canFinish` is true.

Recommended placement:

- Keep the board as the main focus.
- Place buttons below the board inside the existing vertical layout.
- Use system button styling and SF Symbols or simple labels consistent with the rest of the app.

The puzzle view should not wrap the board in a `ScrollView` for this interaction pass. Vertical scrolling competes with drag selection and makes path entry unreliable. Keep the board and controls in a fixed vertical layout; a different compact layout can be considered later if small screens need more space.

## User-Solution Validator

Create a separate validator for user input, distinct from `CountryRoadPuzzleValidator`.

Suggested responsibilities:

- `CountryRoadUserPathValidator.canFinish(selectedPathOrder:isClosed:size:)`
- `CountryRoadUserPathValidator.validate(selectedCells:puzzle:)`

`canFinish` performs structural loop checks only.

`validate` compares the candidate loop against the generated puzzle solution and returns incorrect selected cells, missing solution cells, and solved status.

Keeping these separate avoids mixing generator invariants with gameplay validation.

## Implementation Milestones

1. Add candidate-path state and actions to `CountryRoadPuzzleViewModel`.
2. Add a `CountryRoadUserPathValidator` for structural finish enablement and finish-time correctness validation.
3. Update `CountryRoadBoardView` to accept selected and incorrect cell sets.
4. Render selected cells as center-to-center path segments between consecutive cells in `selectedPathOrder`.
5. Add tap handling to grid cells.
6. Add drag handling that selects or deselects cells based on the drag's starting cell.
7. Remove scrolling around the board so drag selection and deselection are reliable.
8. Add `Undo` and `Finish` buttons below the board.
9. Show incorrect selected cells after finish.
10. Clear finish feedback on subsequent edits or undo.
11. Add focused unit tests for `canFinish` and finish validation.
12. Build and manually verify the basic interaction flow.

## Test Plan

Unit tests are required for user-input validation. The main validation target is whether the user's selected cells connect into one loop, which determines whether they are allowed to tap `Finish`.

`CountryRoadUserPathValidator.canFinish(selectedPathOrder:isClosed:size:)` tests should cover:

- Empty selection cannot finish.
- Single selected cell cannot finish.
- Open line cannot finish.
- Path with a gap cannot finish.
- Branched shape cannot finish.
- Two disconnected loops cannot finish.
- One closed loop can finish.

`CountryRoadUserPathValidator.validate(selectedCells:puzzle:)` tests should cover:

- Exact solution validates as solved.
- Closed loop with extra selected cells is not solved and reports those cells as incorrect.
- Closed loop missing solution cells is not solved and tracks missing cells internally.
- Closed loop with both extra and missing cells reports both result sets correctly.

View-model interaction tests should cover:

- Tapping a cell toggles selection, updates `selectedPathOrder`, and replaces the undo action.
- Dragging from an unselected cell selects newly entered cells in drag order and replaces the undo action with the most recent added cell.
- Dragging from a selected cell deselects selected cells entered during that gesture and replaces the undo action with the most recent removed cell.
- Selection-mode drag does not duplicate already selected cells in `selectedPathOrder`.
- Deselection-mode drag ignores unselected cells.
- Undo restores only the most recent toggle, drag-added cell, or drag-removed cell, restores `selectedPathOrder`, and then clears undo state.
- Editing after finish clears the previous finish result.

Manual verification should cover:

- Cells toggle on tap.
- Dragging from an unselected cell selects cells in order.
- Dragging from a selected cell deselects selected cells in order.
- Dragging across the board does not scroll the puzzle view.
- `Undo` is disabled initially.
- `Undo` reverses the most recent tap only.
- `Finish` stays disabled for incomplete shapes.
- `Finish` enables for one closed loop shape.
- Selected cells render as center-to-center path segments between consecutive ordered cells, plus the final ordered closing segment when `isPathClosed` is true.
- Dragging from the last ordered selected cell into the first ordered selected cell marks the path closed and does not delete cells.
- Adjacent selected cells that were not tapped consecutively do not receive an invented visual segment.
- Incorrect selected cells are marked only after finish.
- A solved finish displays a success message without locking the board.
- Regenerating the puzzle resets selected cells, undo state, and finish result.

## Open Questions

- Should `Finish` require only a closed loop shape, or should it also require every region clue count to match before enabling? The current recommendation is closed-loop shape only, because clue correctness is gameplay validation and should wait until finish.
- Should failure feedback show only extra selected cells, or also missing solution cells? The current recommendation is extra selected cells only for the first pass.
