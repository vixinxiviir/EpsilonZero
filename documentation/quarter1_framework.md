# Quarter 1 Framework

This framework is the minimum reusable gameplay structure for Arithmetic World Quarter 1.

## Goals

- Keep room logic scene-driven instead of hardcoded per puzzle.
- Make answer objects self-describing so puzzle validation is not coupled to node names.
- Support the Quarter 1 teaching arc: constrained answer, free answer, chained addition, transition puzzle, subtraction introduction.

## Current Reusable Pieces

### Answer Tokens

- Scene: `scenes/misc/number_.tscn`
- Script: `scripts/puzzles/number_.gd`
- Each token exposes an `answerValue` and handles its own held/not-held collision state.

### Puzzle Panels

- Script: `scripts/puzzles/puzzle_panel.gd`
- Each panel validates submitted answer values against `expectedAnswer`.
- Panels emit `puzzle_solved(panel)` and `answer_submitted(panel, answerValue, isCorrect)` for room logic and future feedback systems.

### Puzzle Rooms

- Script: `scripts/puzzles/level_setup.gd`
- Each room explicitly lists its `puzzlePanelPaths` and `doorPaths`.
- A room opens its doors when every configured panel is solved.

### Quarter Progression

- Script: `scripts/puzzles/quarter_progression.gd`
- Progression scene: `scenes/levels/quarter1/arithmetic_q1_intro.tscn`
- Loads rooms one at a time, repositions the player at each room's `playerSpawn`, and advances when a room emits `room_completed`.

## Quarter 1 Room Pattern

Use one room scene per teaching beat.

1. Room 01: constrained addition answer
2. Room 02: free addition answer
3. Room 03: chained addition answer
4. Room 04: bridge/environment translation puzzle
5. Room 05: subtraction introduction

## Current Prototype Scenes

- `scenes/levels/quarter1/room_01_addition_constrained.tscn`
- `scenes/levels/quarter1/room_02_addition_free.tscn`
- `scenes/levels/quarter1/room_03_addition_chain.tscn`
- `scenes/levels/quarter1/room_04_bridge_transition.tscn`
- `scenes/levels/quarter1/arithmetic_q1_intro.tscn`

The first three rooms reuse the same graybox shell to validate the notation-learning arc. Room 04 is the first environment-translation puzzle: the wall equation is already solved, and the player must place bridge segments whose lengths correspond to the terms of that equation.

## Build Rules

- Keep puzzle state on dedicated script nodes, not on mesh instances.
- Use exported NodePaths for room wiring instead of name-based scene searches.
- Treat doors, bridges, selectors, and future machines as room outputs that listen to puzzle completion signals.
- Extend the same room controller for multi-panel synthesis rooms later in Quarter 1 and Quarter 4.

## Next Recommended Scripts

- `bridge_puzzle.gd` for the first environmental translation puzzle.
- `answer_feedback.gd` for correct/wrong visual and audio responses.
- `quarter_progression.gd` for region-level sequencing, checkpoints, and mistake rules.