# Game flow, island map and minigames

How *Lonely Island* is put together as a game: the top-level loop, the island map, the
five minigames ("locations"), how they are won or lost, and the ending.  Engine
helpers (`LoadScreen`, `DrawMetasprite`, `QueueNametableRect`, the scroll engine, ...)
are described in [engine.md](engine.md), sound request numbers in [sound.md](sound.md)
and data formats in [graphics_data.md](graphics_data.md).  Symbols are in
`data/symbols/gameflow.sym`.

Everything here was measured with `furb_cli` (frame dumps, savestates, traces) and read
from the code.  Statements marked *(guess)* are interpretations that the code does not
prove.

ROM offset rule used below: bank 14 `$Cxxx/$Dxxx` → ROM `$1xxxx` (add `$10000`);
bank 11 `$Axxx/$Bxxx` → add `$C000`; bank 6 `$Axxx/$Bxxx` → add `$2000`.

---

## 1. Overview

* There is **no title screen**: after reset the island map is on screen about 60 frames
  after power-on and the player can walk at once.
* The player is a **penguin**; a **pink companion** follows one square behind it.
* The island has **five houses**, each with an icon next to it that hints at the game
  inside.  Walking onto a house's square starts its minigame one second later (no button
  press).
* Winning a minigame replaces the house with a smiling-face marker and turns its
  square into ordinary path: it cannot be played again.  Losing returns to the map
  with the house unchanged; it can be retried any number of times.  There are **no
  lives, no game over and no score carried between games**.
* When all five are cleared, a crossing appears over the pond on the right; walking onto
  it makes the pair walk up to the **volcano**, a **"VICTORY"** sprite is shown for about
  three seconds, and the game **restarts from scratch** (all houses back).
* Nothing is saved.  The work RAM at `$6000-$7FFF` is only scratch space (the header has
  no battery bit, and the reset code clears it).
* Controls: d-pad and A only.  No game-flow code reads B, Select or Start (every test
  of `pad1_held`/`pad1_new` in banks 6, 11 and 14 masks `$80`, `$08`, `$04`, `$02`
  or `$01`).  There is no pause and no cheat or debug input.

| # | Location (map icon) | Minigame | Entry (bank 14) | Frame logic | Screen | Win | Lose |
|---|---|---|---|---|---|---|---|
| 0 | top-centre house, purple window icon | **Shape house**: put shapes into matching windows | `RunShapesGame` `$C806` (ROM `$1C806`) | `ShapesFrameUpdate` bank 11 `$A001` (`$16001`) | screen 2 (house) | 5 shapes delivered | 60 s timer runs out |
| 1 | top-left house, landscape icon | **Runner**: auto-scrolling platform course | `RunRunnerGame` `$C6FC` (`$1C6FC`) | `RunnerFrameUpdate` bank 6 `$BD22` (`$0DD22`) | scrolling map 0 | reach the end of the course | fall in the water, touch a monkey, or get pushed off the left edge |
| 2 | centre house, hand icon | **Janken**: rock-paper-scissors | `RunJankenGame` `$C954` (`$1C954`) | `JankenFrameUpdate` bank 11 `$A3A4` (`$163A4`) | screen 1 (hands) | first to 5 points | opponent gets 5 points |
| 3 | right house, maze icon | **Strawberry maze** | `RunMazeGame` `$CB85` (`$1CB85`) | `MazeFrame` loop `$CC68` + bank 11 | screen 3 (maze) | 10 strawberries, then stand in front of the cage | 60 s timer, or touch a monkey |
| 4 | bottom house, bell icon | **Bell shell game** | `RunBellsGame` `$CA35` (`$1CA35`) | `BellsFrameUpdate` bank 11 `$B5E7` (`$175E7`) | screen 4 (space) | find the hidden penguin in 3 rounds | 3 failed rounds, or 60 s timer |
| – | volcano (top right) | none – goal of the ending | (cell code `$0F`, handler `CellVolcano` does nothing) | | | | |
| – | waterfall / cave (top) | none – scenery only, not on the walkable grid | | | | | |

Screen numbers are the `LoadScreen` argument (`screen_id`, `$52`); the island map is
screen 0.  The runner uses the scrolling-map loader instead (`LoadScrollMap`, map 0).

Images: [map](../images/map.png), [shapes](../images/shapes.png),
[runner](../images/runner.png), [janken](../images/janken.png),
[maze](../images/maze.png), [bells](../images/bells.png) /
[bells, choosing](../images/bells_select.png),
[all cleared](../images/map_all_cleared.png), [ending](../images/ending.png).

![island map](../images/map.png)

---

## 2. Top level

```
Reset -> Init -> MainLoop -> GameLoop ($C5D0, bank 14)
GameLoop:
    read $5000 (open bus, value discarded), video mode, SetSprites8x16, $A000 = bank 11
    InitMapVars   ($C5F2)  clear $0600-$06FF, map defaults (player cell $72, follower below)
    LoadMapGrid   ($D205)  copy the 16x14 island grid to map_grid ($6500)
    RunIslandMap  ($C676)  map scene; returns only after the ending
    jmp GameLoop           -> full restart
```

### State diagram

```
             +-----------------------------------------------------------+
             v                                                           |
   [GameLoop: init, load grid] --> [Island map] --step on house--> (1 s) |
                                     ^   |                         |     |
                                     |   | all 5 cleared            v     |
                                     |   v                  [minigame n] |
                                     | [pond crossing opens]    |   |    |
                                     |   | step on cell $8D     |   |    |
                                     |   v                     won lost  |
                                     | [auto-walk to volcano]   |   |    |
                                     |   v                      |   |    |
                                     | [VICTORY 3 s] -----------)---)----+
                                     |                          |   |
                                     +--- house cleared <-------+   |
                                     +--- house unchanged <---------+
```

Each minigame is a separate routine in bank 14 that **does not return** to the map
loop: it ends with `jmp RunIslandMap`, which rebuilds the map scene from the saved
state (the map's own loop only returns for the ending).

### Entering a location

`UpdateWalkers` (`$CF71`) moves the player; when the target square holds a house code
`$0A-$0E`, the cell handler (`CellShapesHouse` … `CellBellsHouse`, `$D0A4-$D118`) sets
`entering_location` (`$0665`), freezes input (`input_frozen`, `$0664`), stores the
location number in `location_id` (`$06DC`, 0-4) and requests sound `$13`.  The player
still walks onto the square.  `CheckEnterLocation` (`$CB2F`, every frame) counts seconds
with `TickSeconds` and, once one second has passed, calls the minigame routine for
`location_id`:

| `location_id` | cell code | cell | routine |
|---|---|---|---|
| 0 | `$0A` | `$39` (row 3, col 9) | `RunShapesGame` |
| 1 | `$0B` | `$43` (row 4, col 3) | `SaveMapState`, `SaveMapGrid`, `RunRunnerGame` |
| 2 | `$0C` | `$78` (row 7, col 8) | `RunJankenGame` |
| 3 | `$0D` | `$9D` (row 9, col 13) | `RunMazeGame` |
| 4 | `$0E` | `$B6` (row 11, col 6) | `RunBellsGame` |

Common entry sequence (all five): clear OAM, screen off, save `$06DC-$06FE` to `$6C00`
(`SaveMapState`) and the grid to `$6B00` (`SaveMapGrid`), load the minigame screen,
clear `$0600-$06FF`, set the minigame's variables, select sprite CHR and palettes
(`SetSpriteChrBanks`, `LoadSpritePalettes` with bank 7 at `$8000`), screen on, then
loop once per frame until `scene_done` (`$0662`) = 1.

### Leaving a location (`RunnerExit`, `ShapesExit`, `JankenExit`, `MazeExit`, `BellsExit`)

The four bank-11 minigames end through `CheckSceneEnd` (bank 11 `$BD5F`): once
`stage_won` (`$06DA`) or `stage_lost` (`$06DB`) is set, it freezes input and waits
(2 s after a loss; `scene_wait_seconds` after a win, normally 2) before setting
`scene_done`.  The runner uses its own `RunnerCheckEnd` instead (3 s after a loss, 2 s
after a win; see [runner.md](runner.md)).  The exit code then:

1. copies `stage_won/stage_lost` to `$6060/$6061`,
2. runs `InitMapVars` (clears `$0600-$06FF` again),
3. restores the two flags, the grid (`RestoreMapGrid`, `$6B00` → `$6500`) and
   `$06DC-$06FE` (`RestoreMapState`, which brings back the player's cell and position),
4. **if `stage_lost` ≠ 1, writes 1 into `map_grid[player_cell]`**: the house square
   becomes plain path.  Note the test is "not lost", not "won".
5. `jmp RunIslandMap`.  `RunIslandMap` calls `DrawClearedLocations` (`$CCF7`), which
   draws a smiling-face block over the house of every location whose square now holds 1.

The runner's exit additionally switches the `$A000` window back to bank 11 (the runner
code lives in bank 6).

---

## 3. The island map

### Grid

The walkable map is a **16 × 14 grid of 16-pixel squares** (`map_grid`, work RAM
`$6500`, row-major, index = row × 16 + column, `$E0` bytes).  It is copied at start-up
from `MapGridIsland` (`$DBEE`, ROM `$1DBEE`) by `LoadMapGrid`, which picks the source
from `MapGridTable[map_index]`.  A walker standing on square `(r, c)` has its sprite at
`x = c*16 + 8`, `y = r*16 + 16`.

```
   col 0 1 2 3 4 5 6 7 8 9 A B C D E F
row 2  . . . . . . . . . . . . . F . .     F  volcano (code $0F, never entered)
row 3  . . . . . . . . 1 A . . . 1 . .     A  location 0 shapes   (cell $39)
row 4  . . . B . . . . 1 . . . . 1 . .     B  location 1 runner   (cell $43)
row 5  . . 1 1 . . . 1 1 . . . . 1 . .
row 6  . . 1 . . . . 1 . . . . . . . .     <- $6D, $7D, $8D are opened by the ending
row 7  . . 1 . . . . 1 C . . . . . . .     C  location 2 janken   (cell $78)
row 8  . . 1 . . . . 1 . . . . . . . .
row 9  . . 1 . . . 1 1 1 1 1 1 1 D . .     D  location 3 maze     (cell $9D)
row 10 . . 1 1 1 1 1 . . . . . . . . .
row 11 . . . . . . E . . . . . . . . .     E  location 4 bells    (cell $B6)
```

The player starts on `$72` (row 7, col 2), the follower one square below.  Rows 0-1 and
12-13 are empty.

### Cell codes

`CheckTargetCell` (`$CFE1`) reads the code of the square the walker wants to enter and
dispatches through a 16-entry table at `$D00C`:

| code | handler | meaning |
|---|---|---|
| 0 | (filtered before the table; `CellEmpty` `$D046` unreachable) | wall: no step |
| 1 | `CellPath` `$D049` | path: start the step |
| 2-6 | `$D054`-`$D060` (`jmp` back, do nothing) | unused: behave as walls |
| 7 | `CellPathAlt` `$D063` | path (maze: square in front of the cage) |
| 8 | `CellBlocked` `$D06B` | wall (maze: the cage) |
| 9 | `CellStrawberry` `$D073` | maze strawberry: collect it from the neighbouring square, no step |
| `$0A-$0E` | `CellShapesHouse` … `CellBellsHouse` | enter location 0-4 |
| `$0F` | `CellVolcano` `$D135` | does nothing (the volcano square is never entered) |

The same engine, grid layout and cell codes are reused by the maze (§4.4).

### Movement

* `ReadMapDpad` (`$CDF2`) is called only while the player is standing still.  It tests
  the **held** d-pad bits in the order Up, Down, Left, Right (first one wins), sets the
  target square (`player_cell` ± `$10` or ± 1) and the target pixel
  (`walker_target_px`, `$06EB`), the direction (`walker_dir`, `$06ED`: 1 up, 2 down, 3
  left, 4 right) and the facing animation (`$06F0`).
* If the target's code is 0 (or 2-6, 8, `$0F`) nothing happens.  So holding a direction
  walks square after square until a wall; diagonals do not exist and holding Up+Right
  walks up only.
* `StepWalker` (`$D238`) moves `walk_speed` (`$068D`, 1) pixel per frame plus one extra
  pixel every `$063F` (5) frames: about **13 frames per square**.  On arrival `EndStep`
  updates `player_cell` and the nametable cursor `$06E1/$06E2`.
* The follower (walker 1, `$06FA/$06FC`, cell `$06F5`) starts a step whenever the player
  starts one, heading for the square the player has just left (`FollowerChooseDir`).
  It has no game function.
* `DrawWalkers` draws the lower of the two sprites last so it overlaps the other.
* `AnimateMapPalette` (`$D225`, engine symbol) swaps two palette entries every 32
  frames (`water_anim_timer`, `$06FF`) to animate the water.

### The ending

All in bank 11, called every frame from the map loop:

1. `CheckAllCleared` (`$BED6`): if `map_grid` holds 1 on all five `LocationCells`
   (`$DBD2`: `$39,$43,$78,$9D,$B6`) it sets `all_cleared` (`$06BD`).
2. `OpenVolcanoPath` (`$BEFF`): when `all_cleared`, draws three 2×2 tile blocks over
   the pond (nametable offsets `BridgeTiles` `$021A,$01DA,$019A`), writes 1 into the
   squares `BridgeCells` `$8D,$7D,$6D` (column 13, rows 8-6) and sets `volcano_open`
   (`$06BC`).  This joins the dead-end column below the volcano to the rest of the path.
   (It runs again every frame; harmless.)
3. `CheckVolcanoPath` (`$BF4F`): player on square `$8D` with the path open → `volcano_walk`
   (`$06BB`).
4. `WalkToVolcano` (`$BF63`): forces an upward walk to `y = $38`; when the player's y
   drops below `$39` it sets `victory` (`$06BF`), requests sound `$13` and turns both
   walkers to face down.
5. `DrawVictorySprite` (`$D4AB`, engine symbol) draws metasprite `$62` (the word
   "VICTORY") at (128,128) every frame while `victory` is set.
6. `CheckSceneEnd` sees `victory`, freezes input, waits **3 seconds**
   (`scene_wait_seconds` = 3), sets `scene_done`; the map loop leaves through
   `IslandMapExit` (`$C6EE`): screen off, sound request `$FE` (stop), return to
   `GameLoop`, which re-initialises everything — the game starts over with all houses
   back.  There is no credits screen or ending text other than "VICTORY".

The ending was reached in the emulator by editing a savestate (see §6): the bell game
was won normally and, before returning to the map, the saved grid copy at `$6B00` was
patched so that the other four houses also counted as cleared.  The VICTORY text at the
end of the game was also reported by a player.

![ending](../images/ending.png)

---

## 4. The minigames

All bank-11 minigames except janken share a HUD near the bottom of the screen (`DrawHudBar` `$BB23`
fills tile rows 28-29 with 16 copies of the 2×2 block at source offset `$0340`; the
digits sit on row 26):
an animated hourglass (`AnimateHourglass` `$BE7C`: frame `hourglass_frame` from
`HourglassTiles` `$D9FB`, advanced when the frame loops' counter `hourglass_ticks`
reaches 9), the time left (`time_left` `$0631`, two digits, `UpdateCountdown` `$BA54`)
and a strawberry counter (`strawberries` `$0632`, `DrawStrawberryCount` `$B9B3`).
`UpdateCountdown` subtracts one second whenever the low byte of `second_ticks` (`$06D3`,
incremented by `TickCounters` once per frame) reaches 60 and sets `stage_lost` (sound
`$16`) when it reaches 0.  Both counters are redrawn only when their redraw flag
(`time_redraw`, `strawberries_redraw`) is set; the digits are split into `hud_digits`
(ones, tens) by repeated subtraction and drawn as single tiles (`DigitMetatiles`) at the
nametable columns in `TimerDigitCols` / `StrawberryDigitCols`.  The "strawberries" are
only the score of the current game; they are cleared on exit.

The minigames use `game_rng` (`$0600/$0601`) as their random source: it is just a
16-bit counter incremented every frame (and by some button presses), so with a fixed
input script every game plays out identically.  Every `RunXxxGame` routine keeps it
across `ClearGameVars`.

**Background tiles.**  The minigames change the background through `DrawTileRect`
(`$BB80`) and `QueueTileRect` (`$BC1F`), which take their arguments in RAM:
`rect_src` (`$06DD/$06DE`, an offset into the current screen's nametable *source data*:
`$00xx-$03xx` = the visible nametable, `$04xx-$07xx` = a second, never displayed
nametable that holds spare pictures), `nt_cursor` (`$06E1/$06E2`, destination
nametable offset), `rect_w`/`rect_h` (`$06DF/$06E0`, block size in tiles) and, for
`DrawTileRect`, `rect_cols`/`rect_rows` (`$0672/$0673`, a grid of blocks; block rows are
`$40` bytes = two tile rows apart).  Copying an area onto itself (`rect_src` =
`nt_cursor`) restores the screen's original tiles; this is how strawberries, bells and
janken hands are erased.  `QueueTileRectAttr` (`$BC41`) also queues the attribute bytes
(only `DrawClearedLocations` uses it).

### 4.0 Shape house (location 0)

![shapes](../images/shapes.png)

* Screen: a house front with five windows, each showing a shape (D-shape, diamond,
  rectangle, circle, triangle; window contents from `WindowShapesInit` `$DA5D` = shape
  ids 3,4,0,2,1, copied to `window_shapes` `$6000` by `InitWindowShapes` and drawn by
  `DrawWindowShapes`: picture of shape *s* at hidden-nametable offset
  `$0400 + ShapeTileSrc[s]`, window *w* at `$0100 + WindowTileDst[w]`).  The window
  contents are fixed: the same in every play.
* The penguin enters at the left door (x = `$0C`, y = `$CD`) carrying a shape above its
  head (`shape_x/shape_y` `$0668/$0669`, metasprite from `ShapeSpriteTable`).  The order
  of the five shapes comes from one of 16 permutations (`ShapePermTable` `$DB5E`), chosen
  at entry as `shape_perm = game_rng & $0F`; `ShapesTakeNext` advances
  `shape_order_pos` each time the penguin is back at the door, so the first shape handed
  out is entry 1 of the permutation, then 2, 3, 4, 0.
* **Left/Right** (only when nothing else is pressed: the code compares `pad1_held` with
  `$01`/`$02` exactly) walk to the next window position (`ShapesReadDpad`,
  `ShapesStepX`, step size from `ShapesSetStep`: 32 px from the door, then 40 px);
  positions are x = `$2C,$54,$7C,$A4,$CC`.
* **A throws the carried shape straight up** (the penguin itself does not move; checked
  in the emulator).  `UpdateJump` (`$BDC5`) is run on `shape_y`: the shape starts at
  `jump_speed_init` = 5 px/frame, slows by 1 every 6 frames, falls back the same way and
  stops at `jump_floor_y` = `$B6`.  While it falls, `CheckShapeDelivery` (`$A0FD`) looks
  at the window under the penguin (`GetWindowIndex`): from `shape_y` ≥ `$68` a matching
  shape goes into the window (sound `$17`, `strawberries` +1) and the penguin walks back
  to the door by itself to fetch the next one; a wrong shape falls back into the
  penguin's hands and stuns it (`hit_result` = 1, sound `$10`, `ShapesStunAnim`: the five
  `ShapesStunFrames`, 10 frames each, input frozen).
* **Win**: 5 strawberries (`CheckShapesWin` `$A2EA`, sound `$16`).  **Lose**: the
  60-second timer.

### 4.1 Runner (location 1)

![runner](../images/runner.png)

* Code in **bank 6** (mapped at `$A000` while it runs).  Background is the scrolling
  map 0 (`LoadScrollMap`), started scrolling right at 1 pixel/frame by
  `StartScrollRight` (`$D49E`); no HUD, no timer.
* **Left/Right** walk, **A** jumps.  The course scrolls by itself, so the penguin must
  keep up.
* Lose (`stage_lost`): crushed between a wall and the left screen edge
  (`RunnerCheckLeftEdge`: at x ≤ `$0C` the game is lost only when a wall, collision
  class 2, is at the penguin's feet; otherwise x is clamped), falling into the water
  (y ≥ `$E0`, `RunnerCheckFall`; it requests sound `$16` and then `$13` in the same
  frame, so only `$13` plays), or touching a monkey (`RunnerCheckMonkeyHit`).
  Monkeys appear at fixed camera positions (`RunnerSpawnMonkey`: camera page 2 and
  page 7 + `$60`), two behaviours
  (`$06B4` = 1 or 2, handlers `$B6CA`/`$B73E`).
* Bananas float at fixed camera positions (`RunnerSpawnBananas`, up to 4 at a time);
  touching one removes it with sound `$12`.  They do not count anything *(apparently
  decoration / leftover scoring)*.
* **Win**: when the camera reaches page `$0B` (the scroll engine has stopped at the
  map's right end, not because of runner code) the d-pad is ignored and the penguin
  walks right by itself to x ≥ `$C8` → `stage_won`, sound `$13`.  The
  course is therefore about 11 screens (~47 s) long.
* Details, RAM and collision rules: [runner.md](runner.md).

### 4.2 Janken (location 2)

![janken](../images/janken.png)

* Penguin against the pink companion, each with a board above.  The d-pad icon on the
  screen shows the controls: **Up = rock (fist), Down = paper (open hand),
  Left or Right = scissors (V)** (`JankenReadPad` `$A3D4`; the choice is kept in
  `janken_hand` `$067B`, default rock).  Up/Down *presses* also increment the high byte
  of `game_rng`, *holding* Left/Right increments the low byte every frame.
* Round sequence (all from `JankenFrameUpdate` `$A3A4`; there is no HUD and no timer):
  1. `JankenRoundTimer` (`$A527`): every **3 seconds** the opponent picks its hand
     (`JankenCpuChoice`), input is frozen, `janken_phase` = 1, and the hand chosen at
     that moment counts.
  2. `JankenDrawHands` stamps both hands on the boards (6×6 tiles from the hidden
     nametable: rock `$0400`, paper `$04C0`, scissors `$0580`); `JankenJudge` (`$A614`)
     sets `round_point[0/1]` and the animation lengths.  Rock beats scissors, paper beats
     rock, scissors beat paper; equal hands score nothing.
  3. `JankenDrawThrowPose` shows both players in a throwing pose; after 32 frames
     (`JankenRevealTimer`) `janken_phase` = 2 and `JankenAnimResult` plays a cheering
     (`JankenPlayerWinFrames` / `JankenCpuWinFrames`) or dizzy (`...LoseFrames`)
     animation for each player.  A draw skips the animation.
  4. When the animation ends `JankenDrawScore` adds a strawberry to the winner's row of
     five (`JankenPlayerScoreX` / `JankenCpuScoreX`); one second later
     `JankenEndRound` adds the point (`janken_player_score` / `janken_cpu_score`),
     erases the boards and unfreezes input.
* **The opponent is predictable.**  `JankenCpuChoice` computes
  `(rng_lo*4 + rng_hi/2) & 3` after rounding an odd `rng_lo` up (which also increments
  `rng_hi`).  `rng_lo*4` contributes nothing to the two low bits, so the hand is
  `((rng_hi + (rng_lo & 1)) >> 1) & 3`: it changes only every ~512 frames, or when the
  player presses Up/Down.  Values 2 and 3 are both scissors (the judge treats 3 like 2
  and `JankenDrawHands` draws the same picture), so the opponent shows scissors half of
  the time.
* **Win**: player reaches 5 points (sound `$13`); **lose**: opponent reaches 5 (sound
  `$16`) (`CheckJankenWin` `$A8C2`).  (The player-choice value 3 is handled by the
  judge but no input produces it.)

### 4.3 Strawberry maze (location 3)

![maze](../images/maze.png)

* Screen 3: a heart-walled maze.  The grid (`MazeGrid` `$DDB2`) is loaded into
  `map_grid` by `LoadMazeGrid` and the island-map movement engine is reused
  (`MazeMovePlayer` calls `ReadMapDpad` and `CheckTargetCell`; `StepWalker` /
  `EndStep` do the stepping), so movement is square by square with the held d-pad, about
  13 frames per square.  The player starts at square `$B1` (bottom left).  Only the
  penguin is drawn as a sprite (`DrawPlayerSprite`); the companion in the cage is part of
  the background.
* Ten squares hold strawberries (code 9, drawn by `DrawMazeStrawberries`, which walks
  the grid and stamps the 2×2 strawberry from source offset `$0398` on every code-9
  square).  Walking toward one collects it from the neighbouring square
  (`CellStrawberry`: sound `$12`, `strawberries` +1; `PickStrawberryCell` moves
  `player_cell`/`nt_cursor` onto the strawberry for a moment, the square is set to 1 and
  the 2×2 tiles are restored from the screen's own data, then the player's cell is put
  back).  The player does not step; still holding the direction then walks onto the
  emptied square.
* The pink companion sits in a cage in the middle (code 8, square `$58`).  With **10
  strawberries**, standing on the square in front of it (`$67`, code 7, x = `$78`,
  y = `$70`) wins (`CheckMazeExit` `$BD35`, sound `$16`, the penguin turns to face down)
  *(guess: this frees the companion)*.
* Three monkeys walk back and forth on fixed rows (`MazeMoveMonkeys` / `MoveMonkey`;
  `monkey_x` start `$C8,$18,$78`, `monkey_y` `$60,$80,$C0`, x limits in
  `MonkeyPatrolLimits`: `$C8-$E8`, `$18-$3B`, `$78-$B8`), one pixel every
  `walk_extra_interval` (5) frames, animated by `DrawMonkeys` (frame lists at `$DA49` / `MonkeyFramesRight`).
  They do not chase.  Touching one loses (`MazeCheckMonkeyHit`: player box x±8,
  y-16..y against monkey box x±6, y-8..y; sound `$16`).
* **The monkeys guard the three ways into the inner part of the maze** (the area with
  the cage, the goal square and four of the strawberries): row 5 columns 12-14, row 7
  columns 1-3 and row 11 columns 7-11.  Each monkey patrols its whole corridor, and the
  corridors in rows 5 and 7 end exactly at the squares where they meet the vertical
  paths, so they cannot be walked end to end without meeting the monkey (their end
  squares can only be *crossed* vertically while the monkey is at the other end).  The
  usable entrance is the bottom corridor: it is left upward at column 9, in its middle,
  so it can be entered from column 12 while its monkey is near its left end (x ≤ `$80`),
  or from column 6 while it is near its right end.  (Found while recording the win
  script in §6, which waits about 9 s at square `$BD` for this.)
* **Lose** also when the 60-second timer runs out.

```
maze grid (9 = strawberry, 8 = cage, 7 = goal square); rows 0-11 (12-13 are empty)
   . . . . . . . . . . . . . . . .
   . 1 1 1 1 9 1 1 1 1 1 1 1 1 9 .
   . 1 . . . . . . . . . . . . 1 .
   . 1 . 1 1 1 1 1 1 1 1 1 9 . 1 .
   . 1 . 1 . . . . . . . . 1 . 1 .
   . 9 . 1 1 9 . 1 8 1 1 . 1 1 1 .
   . 1 . . . 1 . 7 1 1 1 . 1 . 1 .
   . 1 1 1 . 1 1 1 1 1 1 . 1 . 1 .
   . 1 . 9 . . . . . . . . 1 . 9 .
   . 1 . 1 1 1 1 1 1 1 1 9 1 . 1 .
   . 1 . . . . . . . 1 . . . . 1 .
   . 1 1 1 1 1 9 1 1 1 1 1 9 1 1 .
```

### 4.4 Bell shell game (location 4)

![bells](../images/bells.png) ![bells, choosing](../images/bells_select.png)

* Screen 4: eight bells in two rows of four on a starry sky (`BellX`/`BellY`; their 4×4
  tile blocks at `BellTileLo/Hi`).  The bells are background tiles; the hidden
  nametable holds an "open bell" picture (offset `$0400`, `DrawBellOpen`) and empty sky
  (`$0408`, `EraseSwapBells`); `RestoreBellTiles` puts a closed bell back.
* A round (driven by `BellsFrameUpdate` `$B5E7`, all state in `$0687-$06B6`, see §8):
  1. **Hide.**  `BellsHideFriend` (`$A96F`) picks two different random bells with
     `RandomMod8` (the frame counter divided by 8, remainder).  At the start of a round
     the first one becomes `hiding_bell` and a penguin flies in from the left edge
     (x = 8) along that bell's row to `BellsPenguinStopX` (`BellsPenguinFlyIn`); the bell
     opens, and after one second the penguin hops into it (`BellsPenguinEnterBell`,
     `BellsPenguinJump` using `UpdateJump`) and disappears (`BellsCheckPenguinHidden`).
  2. **Swap** (5 times).  `BellsStartSwap` classifies the pair by relative position
     (`swap_type` 1-8: same column, same row, or one of the four diagonals), removes both
     bells from the background and moves them as sprites (metasprite `$52`) along a
     three-leg path (`BellsSwapType1`-`8`, `BellsMoveSwapSprites`; the two bells are
     driven as walkers 0 and 1 with `StepWalker`, speed `walk_speed` = 5, and `EndStep`
     advances `swap_leg` and counts `swap_count`).  At the end `BellsFinishSwap`
     restores both bells and `BellsTrackHidden` moves `hiding_bell` to the other bell if
     it was one of the pair.  `BellsSwapUpdate` then asks for a new pair until 5 swaps
     are done.
  3. **Choose.**  `bells_choosing` = 1: a cursor appears on bell 0 (`BellsCursorPos`,
     `BellsDrawCursor`, metasprite `$11` at `BellCursorX/Y`).  **D-pad presses** move it
     (Left/Right ±1, Up/Down ±4, no wrap-around, `BellsMoveCursor`), **A** picks the bell
     under it (`BellsCheckPick`).  Right bell: sound `$17`, the bell opens and the
     penguin jumps out (`BellsPenguinPopOut`).  Wrong bell: sound `$10`, the bell opens
     with an effect above it (`BellsMissFxFrames`) and closes again; up to three tries
     (`bell_misses`).  Each pick plays a 160-frame animation on the cursor
     (`BellsPickAnim`, `BellsPickRightFrames` / `BellsPickWrongFrames`); after the third
     miss the right bell is opened, the penguin jumps out, and two seconds later the
     round counts as failed.
* `BellsRoundResult` (`$B48B`): a found penguin adds to `bell_rounds_won` (shown as
  `strawberries`); **3 wins** win the game (sound `$13`).  **3 failed rounds**
  (`bell_rounds_failed`, sound `$16`) or the 60-second timer lose.  `BellsResetRound`
  clears the round state before the next round.

---

## 5. Key RAM

| Address | Name | Meaning |
|---|---|---|
| `$0600-$0601` | `game_rng` | frame counter used as random source |
| `$0631` | `time_left` | HUD timer (seconds) |
| `$0632` | `strawberries` | score of the current minigame |
| `$0661/$0663` | `scene_seconds`/`scene_frames` | second counter used for delays |
| `$0662` | `scene_done` | 1 = leave the current scene loop |
| `$0664` | `input_frozen` | d-pad ignored |
| `$0665` | `entering_location` | stepped on a house |
| `$067A` | `scene_wait_seconds` | delay length for `TickSeconds` |
| `$068D` | `walk_speed` | pixels per frame |
| `$06BB-$06BF` | `volcano_walk`, `volcano_open`, `all_cleared`, `victory` | ending state |
| `$06DA/$06DB` | `stage_won`/`stage_lost` | result of the current minigame |
| `$06DC` | `location_id` | location 0-4 |
| `$06E9`[2] | `walker_moving` | stepping |
| `$06EB`[2] | `walker_target_px` | coordinate the step ends at |
| `$06ED`[2] | `walker_dir` | 1 up, 2 down, 3 left, 4 right |
| `$06F4`[2] | `player_cell` | grid square of player / follower |
| `$06F9`[2], `$06FB`[2] | `walker_x`, `walker_y` | sprite position of player / follower |
| `$06FE` | `map_index` | always 0 (see §7) |
| `$6000-$6004` | `window_shapes` | shape game windows |
| `$6060-$6061` | `saved_result` | won/lost flags kept across re-initialisation |
| `$6500-$65DF` | `map_grid` | island or maze grid |
| `$6B00`, `$6C00` | `map_grid_backup`, `map_state_backup` | map saved while a minigame runs |

`$06DD-$06E2` are the arguments of the tile-block helpers (`QueueTileRect`,
`DrawTileRect`): source pointer, nametable address, width, height.

---

## 6. Emulator input scripts and savestates

All scripts are for `furb_cli rom/Lonely_Island.nes --input "..."` from power-on
(frame numbers are absolute).  The map is ready at frame 60.  Savestates taken inside
each game are in the shared scratchpad `states/` directory (`shapes.sav`, `runner.sav`,
`janken.sav`, `maze.sav`, `bells.sav`; saved at the frame given below).  All "win"
scripts were checked from power-on (`stage_won` = 1, then back on the map with the house
replaced).

Reaching each game (`NAVn`):

| Game | Script to reach it | in the game from | state saved at |
|---|---|---|---|
| shapes (0) | `60-119:Down;120-199:Right;200-259:Up;260-267:Right;320-399:Up;400-429:Right;430-469:Up;470-490:Right` | ~560 | 700 |
| runner (1) | `60-129:Up;130-159:Right;160-199:Up` | ~250 | 600 |
| janken (2) | `60-119:Down;120-199:Right;200-259:Up;260-267:Right;320-339:Up;400-430:Right` | ~520 | 700 |
| maze (3) | `60-119:Down;120-199:Right;200-259:Up;260-360:Right` | ~460 | 600 |
| bells (4) | `60-119:Down;120-199:Right;200-230:Down` | ~300 | 450 |

Winning (append to the matching `NAVn`):

* **shapes** (win at ~2050):
  `600-739:Right;779-784:A;1019-1119:Right;1159-1164:A;1359-1379:Right;1409-1414:A;1519-1579:Right;1609-1614:A;1759-1939:Right;1979-1984:A`
* **runner** (win at ~3180; found by a search over 40-frame input segments):
  `241-279:Right;241-248:A;281-319:Right;290-298:A;321-359:Right;330-338:A;361-399:Right;370-378:A;401-439:Right;430-438:A;721-759:Right;750-758:A;801-839:Right;830-838:A;881-919:Left;921-959:Right;940-948:A;1001-1039:Right;1030-1038:A;1100-1119:Right;1121-1159:Right;1140-1148:A;1161-1199:Right;1190-1198:A;1641-1679:Right;1670-1678:A;1681-1719:Right+A;1940-1959:Right;1980-1999:Right;2001-2039:Right;2010-2018:A;2041-2079:Right;2060-2068:A;2081-2119:Right+A;2121-2159:Right;2150-2158:A;2241-2279:Right;2270-2278:A;2281-2300:Right;2340-2359:Right;2361-2399:Right;2390-2398:A;2401-2439:Right+A;2620-2639:Right;2641-2679:Right;2660-2668:A;2761-2799:Right;2780-2788:A;2801-2839:Right+A;3041-3079:Right+A;3081-3119:Right;3110-3118:A`
* **janken** (win at ~1840): `600:Up;760:Up;1040:Left;1310:Up;1580:Down`
* **maze** (win at 2404, back on the map with the smiling face at ~2530; recorded with a
  small search that holds one direction until the target square or strawberry is
  reached and retries with longer waits when a monkey is hit; it collects the bottom
  strawberry first, goes round the outer ring, waits frames 1087-1631 at square `$BD`
  for the bottom monkey, then does the inner part):
  `440-498:Right;499-554:Left;555-698:Up;699-887:Right;928-1070:Down;1071-1086:Left;1632-1673:Left;1674-1701:Up;1702-1787:Left;1788-1789:Up;1790-1918:Right;2059-2144:Up;2145-2273:Left;2274-2302:Down;2303-2332:Right;2333-2360:Down;2361-2389:Right;2390-2404:Up`
* **bells** (win at ~2050): `615:Right;621:Right;627:A;1172:A;1817:Right;1823:Right;1829:A`

Because the games are deterministic, the win scripts only work with exactly these
`NAVn` prefixes (the random choices depend on the frame count).

Ending (`states/ending.sav`, VICTORY on screen): obtained by running `NAV4` + the bells
win script to frame 2000, saving a state, patching work RAM `$6B39`, `$6B43`, `$6B78`,
`$6B9D` (the backed-up grid squares of the other four houses) to `$01`, loading it and
then, from the map, `150-200:Up;201-300:Right;301-400:Up` (frames relative to the
load).  The state is saved at frame 470 after the load.  `states/bells_won_all_cleared.sav`
is the patched state itself.

---

## 7. Unused / curiosities

* **Duplicate grids selected by a variable that is never set.**  `map_index`
  (`$06FE`) chooses between two pointers in `MapGridTable` (`$DBEA`) and
  `MazeGridTable` (`$DDAE`).  It is cleared at init and never written otherwise, and
  the second grids (`MapGridIslandCopy` `$DCCE`, `MazeGridCopy` `$DE82`) are byte-for-
  byte identical to the first ones.  *(guess: room for alternative layouts that were
  never made)*
* **Volcano square.**  The volcano has its own cell code `$0F` with a handler
  (`CellVolcano`) that does nothing, so the square can never be entered; the ending is
  triggered from `y` < `$39` while walking up instead.  The cave/waterfall at the top
  is not on the grid at all.
* **Unused cell codes 2-6**: table entries `$D054-$D060` are plain `jmp` back to the
  dispatcher.  Code 7 (`CellPathAlt`, used once in the maze) duplicates code 1, and
  code 8 (`CellBlocked`) clears the moving flag of walker 0 only.
* **Exit code marks "not lost", not "won".**  A minigame that somehow ended with neither
  flag set would also clear the house; this cannot happen in normal play.
* **Dead code after each minigame routine**: every `RunXxxGame` ends with
  `jmp RunIslandMap` followed by an unreachable `lda #$FE / sta sound_request / rts`
  (e.g. `$C800`, `$C94E`, `$CA2F`, `$CB29`, `$CCF1`), and `IslandMapExit` is followed by
  five extra `rts` bytes (`$C6F7-$C6FB`) and `GameLoop` by one (`$C5F1`).
* **Open-bus reads**: `GameLoop` reads `$5000` and bank 11 `$BE5B` (end of a jump)
  reads `$5000`; bank 6 `$B360` reads `$5002`.  The values are discarded and nothing
  is mapped there.  *(guess: debugging hooks for development hardware)*
* **Bananas in the runner** are collected with a sound but are not counted anywhere.
* **Janken hand 3**: the judge has rules for a player hand 3 that cannot be selected,
  and the opponent's 4-way random value maps two values to scissors.  The opponent's
  hand depends only on `rng_hi` (§4.2), so it stays the same for ~512 frames.
* **Janken sounds are inconsistent**: `JankenJudge` requests sound `$17` only when the
  player wins with rock and sound `$10` only when the player loses with paper; the other
  five decided outcomes are silent (end-of-game sounds come from `CheckJankenWin`).
* **`MonkeyJumpFrames` (`$DBCE`, 4 bytes `$3F-$42`)**: the runner's monkey frames used
  whenever a monkey is airborne (see [runner.md](runner.md)).
* **`BellCursorY` (`$DAB6`, `$68 ×4`, `$C8 ×4`)**, earlier listed as unidentified, is
  the y of the bell-game cursor for the top and bottom rows (`BellsCursorPos`).
* **The shape windows never change**: `WindowShapesInit` is a constant table, only the
  order in which shapes are handed out is random.
* **Unreferenced bell-game routine `BellsDrawMissFxUnused`** (bank 11 `$B29F`, ROM
  `$1729F`, 62 bytes, right after `BellsDrawCursor`'s `rts`): draws the miss effect
  (`BellsMissFxFrames`) above the cursor with the *follower's* animation counters
  `$0625/$0627`.  `BellsPickAnim` contains the version that is used.  *(guess: an older
  copy left behind)*
* **Write-only variables**: `$0678` is set to 1 by `RunRunnerGame` and `RunShapesGame`,
  `$0692` is cleared by all eight swap handlers; neither is ever read.  Swap type 0
  (`BellsSwapNone`, the first entry of `BellsSwapStep`'s table) cannot occur.
* **`UpdateJump` always calls `CheckShapeDelivery`** while falling, also for the
  bell-game penguin; the delivery check is switched off there only because
  `delivery_check` (`$0698`) is 0 outside the shape game.
* **The shape game's "jump" is a throw**: `UpdateJump` works on whatever y it is given;
  the shape game passes the carried shape's y, so the shape flies and the penguin stays
  on the ground.
* **The maze monkeys block two of the three entrances** to the maze's inner part
  (§4.3).
* **Each minigame visit leaks 4 bytes of stack** (found by the runner analysis, agreed
  from the code): `CheckEnterLocation` reaches every minigame with `JSR` from the map
  loop, and every minigame ends with `jmp RunIslandMap`.  After the ending,
  `IslandMapExit`'s `RTS` therefore returns to `$CB84` in `CheckEnterLocation`
  instead of `GameLoop`; the map loop runs again, exits again, and the game restarts only
  after one extra frame per visit (details in [runner.md](runner.md)).
* **Bank 11 ends with 91 unused zero bytes** (`$BFA5-$BFFF`), and its first byte `$0B`
  (`Bank11Id`) is the bank number, never read.
* Coverage note: before this analysis the shared coverage run never entered the
  shape house or the janken game (their bank-11 code `$A001-$A8F7` was only
  linearly swept), and `RunIslandMap`'s exit, `CellShapesHouse`, `CellJankenHouse` and
  the whole ending were unexecuted.  The input scripts above reach all of it.

---

## 8. RAM used by the minigames

New names from this pass (in `data/symbols/gameflow.sym`; to be merged into
[RAM.md](../RAM.md)).  `[n]` = array of n bytes (index 0 = player / first item).
Variables shared with the map and the runner that were named in `runner_map.sym` are
listed after the table.  Everything in `$0600-$06FF` is cleared by `ClearGameVars`
when a minigame starts and again by `InitMapVars` when it ends.

| Address | Name | Meaning |
|---|---|---|
| `$0607` | `monkey_draw_index` | DrawMonkeys loop index 0-2 |
| `$0608` | `nt_step` | 16-bit nametable offset step (DrawMazeStrawberries, DrawHudBar) |
| `$0614` | `div_remainder` | RandomMod8: remainder of the 16-bit division (the result) |
| `$0628` | `strawberry_saved_nt` | [2] PickStrawberryCell: nt_cursor saved before erasing the strawberry |
| `$062A` | `hourglass_saved_nt` | [2] AnimateHourglass: nt_cursor saved around the redraw |
| `$062C` | `hourglass_frame` | HUD hourglass frame 0-6 (HourglassTiles) |
| `$062D` | `hourglass_redraw` | 1 = redraw the hourglass |
| `$062F` | `hud_digits` | [2] ones, tens of the number DrawStrawberryCount / UpdateCountdown is drawing |
| `$0635` | `hourglass_ticks` | frames since the last hourglass frame (incremented by the frame loops; 9 per frame) |
| `$0636` | `time_redraw` | 1 = redraw the timer digits |
| `$0638` | `counter_saved_nt` | [2] DrawStrawberryCount saves nt_cursor here (and rect_w/rect_h in snap_x/snap_y ($063A/$063B)) |
| `$0641` | `monkey_dir` | [3] maze monkey direction: 0 right, 1 left |
| `$0644` | `monkey_x` | [3] maze monkey x (start $C8,$18,$78) |
| `$0647` | `monkey_y` | [3] maze monkey y (fixed rows $60,$80,$C0) |
| `$064A` | `mg_scratch_lo` | scratch: window shape (CheckShapeDelivery), RandomMod8 dividend lo, monkey x (DrawMonkeys) |
| `$064B` | `mg_scratch_hi` | scratch: RandomMod8 dividend hi, monkey y (DrawMonkeys) |
| `$064E` | `monkey_dir_tmp` | MazeMoveMonkeys: direction of the monkey being moved |
| `$064F` | `monkey_limit_index` | [3] 0 = heading for the right limit, 1 = for the left limit (MonkeyPatrolLimits) |
| `$0652` | `monkey_tick` | [3] frames since the monkey last moved |
| `$065D` | `player_hit_x` | SetPlayerHitbox input x |
| `$065E` | `player_hit_y` | SetPlayerHitbox input y |
| `$065F` | `enemy_hit_x` | SetEnemyHitbox input x |
| `$0660` | `enemy_hit_y` | SetEnemyHitbox input y |
| `$0668` | `shape_x` | x of the shape carried above the penguin |
| `$0669` | `shape_y` | y of the carried shape (jumps with the penguin) |
| `$066F` | `window_index` | shape game window 0-4 under the penguin (GetWindowIndex) |
| `$0670` | `shape_carried` | 1 = draw the carried shape |
| `$0671` | `shape_fetch` | 1 = take the next shape when back at the door |
| `$0672` | `rect_cols` | DrawTileRect: blocks across |
| `$0673` | `rect_rows` | DrawTileRect: blocks down (rows of blocks are $40 bytes = 2 tile rows apart) |
| `$0674` | `shape_order_pos` | 0-4: position in the permutation of the carried shape |
| `$0675` | `shape_perm` | 0-15: permutation chosen at entry (game_rng & $0F) |
| `$0676` | `hit_result` | shapes: 1 = stunned (wrong window); bells: 1 = right bell picked, 2 = wrong bell |
| `$0678` | `unused_0678` | set to 1 by RunRunnerGame and RunShapesGame, never read |
| `$067B` | `janken_hand` | [2] hand of player / opponent: 0 rock, 1 paper, 2 scissors (opponent 3 = scissors) |
| `$067D` | `janken_phase` | 0 waiting, 1 hands shown, 2 result animation |
| `$067E` | `round_point` | [2] janken: 1 = player / opponent won the round; bells ($067E only): 1 found, 2 failed |
| `$0680` | `janken_round_busy` | 1 = a round is being resolved (the 3-second timer is stopped) |
| `$0681` | `janken_hands_redraw` | 1 = draw both hands on the boards |
| `$0682` | `result_pending` | janken: judge the hands; bells: resolve the pick |
| `$0683` | `janken_round_done` | result animation over: add the point after 1 s |
| `$0684` | `janken_player_score` | points of the player (5 wins) |
| `$0685` | `janken_cpu_score` | points of the opponent (5 loses) |
| `$0686` | `janken_score_redraw` | 1 = add a strawberry to the winner's row |
| `$0687` | `swap_bell_x` | [2] x of the two bells being swapped (moved as walkers); start of the block cleared by BellsResetRound |
| `$0689` | `swap_bell_y` | [2] y of the two bells being swapped |
| `$068B` | `swap_bells` | [2] indices 0-7 of the swapped pair (from RandomMod8) |
| `$068F` | `swap_type` | 1-8: relative position of the pair (selects the BellsSwapTypeN path) |
| `$0690` | `swap_leg` | leg 1-3 of the swap path (EndStep advances it); 4 = swap done |
| `$0691` | `bells_new_pair` | 1 = BellsHideFriend picks a new pair this frame |
| `$0692` | `unused_0692` | written 0 by every swap handler, never read |
| `$0693` | `penguin_launched` | 1 = the penguin has been sent in this round |
| `$0694` | `swap_count` | swaps done this round (EndStep; 5 per round) |
| `$0695` | `penguin_hop` | 1 = penguin stopped flying (drawn as metasprite 4, hopping in / out) |
| `$0697` | `jump_floor_y` | y at which a jump lands ($B6 in the shape game) |
| `$0698` | `delivery_check` | 1 = UpdateJump calls CheckShapeDelivery while falling (shape game only) |
| `$0699` | `swap_request` | 1 = BellsStartSwap starts the next swap |
| `$069A` | `swap_done` | 1 = the current swap has finished |
| `$069B` | `swapping` | 1 = bells are being swapped |
| `$069C` | `penguin_enter` | 1 = the penguin may fly in (start of a round) |
| `$069D` | `hiding_bell` | 0-7: bell the penguin is under |
| `$069E` | `cursor_bell` | 0-7: bell under the cursor |
| `$069F` | `cursor_x` | cursor x (BellCursorX) |
| `$06A0` | `cursor_y` | cursor y (BellCursorY) |
| `$06A1` | `bells_choosing` | 1 = choosing phase: cursor active, A picks |
| `$06A2` | `pick_anim` | 1 = the picked bell is animating |
| `$06A3` | `bell_misses` | wrong picks this round (3 = reveal; set to 4 after it) |
| `$06A4` | `bell_rounds_won` | rounds won (copied to strawberries; 3 wins) |
| `$06A5` | `penguin_hidden` | 1 = do not draw the penguin (it is under a bell) |
| `$06A6` | `bell_rounds_failed` | rounds failed (3 loses) |
| `$06A7` | `miss_fx` | 1 = show the effect above an empty bell (BellsMissFxFrames) |
| `$06A8` | `bell_reveal` | 1 = showing the right bell after the 3rd miss |
| `$06A9` | `swap_x0` | start x of swap bell 0 |
| `$06AA` | `swap_y0` | start y of swap bell 0 |
| `$06B6` | `penguin_out` | 1 = penguin out of its bell (picks ignored until the next round) |
| `$06D3` | `second_ticks` | 16-bit frame counter (TickCounters); UpdateCountdown takes a second off at 60 and clears the low byte |
| `$06DD` | `rect_src` | [2] DrawTileRect/QueueTileRect source: offset into the screen's nametable data ($04xx = hidden nametable) |
| `$06DF` | `rect_w` | DrawTileRect/QueueTileRect block width in tiles |
| `$06E0` | `rect_h` | block height in tiles |
| `$06E1` | `nt_cursor` | [2] destination nametable offset (map/maze: the player's square, kept up to date by EndStep) |

Shared variables named in `runner_map.sym` and used by the bank-11 games with these
meanings:

| Address | Name (runner_map.sym) | Use in the bank-11 games |
|---|---|---|
| `$0602`[2] | `pending_cell` | target cell of the maze step (`MazeMovePlayer` copies it to `target_cell`) |
| `$0604` | `jump_timer` | `UpdateJump`: frames since the last speed change (6 per change); column counter in `DrawMazeStrawberries` |
| `$060C-$060F` | `div8_rem`, ... | `UpdateCountdown` saves `nt_cursor`, `rect_w`, `rect_h` here while drawing |
| `$0610/$0611` | `snap_x_frac`/`snap_y_frac` | scratch: saved `player_cell` (`PickStrawberryCell`); x/y of swap bell 1 (`BellsStartSwap`) |
| `$061A` | `jump_active` | shape in flight (shapes) / penguin hopping (bells) |
| `$0624-$0627` | `player_/follower_anim_timer`, `..._frame` | walker animation; in janken and bells also the result / pick / miss animation counters |
| `$0634` | `step_active` | maze step running |
| `$063A/$063B` | `snap_x`/`snap_y` | scratch: `DrawTileRect` column counter and row stride, `RandomMod8` divisor, saved `rect_w/rect_h` |
| `$063F` | `walk_extra_interval` | also the maze monkeys' speed: one pixel every N (5) frames |
| `$064C/$064D` | `monkey_anim_timer/frame` | maze monkey animation |
| `$0655-$065C` | `hitbox_a_*`, `hitbox_b_*` | maze: player box / monkey box (`MazeCheckMonkeyHit`) |
| `$066B` | `dpad_lock` | d-pad and new throws ignored (shape step / flight, bell pick) |
| `$0696` | `jump_speed_init` | shapes: initial throw speed 5 |
| `$06D5` | `jump_falling` | shape / penguin past the top of its flight |
| `$06D8` | `a_lock` | A ignored (no throw, no bell pick) |
| `$06E5` | `jump_velocity` | speed of the shape / penguin hop (bells: 2 or 3) |
| `$06E7/$06E8` | `player_anim_len`/`follower_anim_len` | janken: length of the cheer (3) / dizzy (5) animation |
| `$06F0/$06F1` | `player_facing`/`follower_facing` | shapes / maze facing (0 up, 1 down, 2 left, 3 right) |
| `$06F2`, `$06F7` | `target_cell_code`, `target_cell` | maze cell lookup |
