# The runner minigame (location 1, bank 6)

The top-left house of the island starts an auto-scrolling platform course: the penguin
runs and jumps over 12 screens of hills, slopes, floating islands and water while the
camera moves right by itself.  This document describes the code that runs it: bank 6
(`$B000-$BF0B`, mapped at `$A000`) plus its launcher in bank 14.  The game-level view
(how the house is entered and left) is in [gameflow.md](gameflow.md) §4.1, the scrolling
engine in [engine.md](engine.md) §5, and the level data in
[graphics_data.md](graphics_data.md) §4.  Symbols are in `data/symbols/runner_map.sym`
(plus the nine `Runner*` names already in `gameflow.sym`).

Address conventions: CPU addresses are given as the code sees them; ROM offsets are
`$0C000 + (addr - $A000)` for bank 6 (so `$B000` = ROM `$0D000`) and `addr + $10000` for
bank 14.  All behaviour below was read from the code and checked with
`furb_cli` RAM dumps of every frame of the recorded win script (gameflow.md §6) and of
an idle run from `states/runner.sav`.  *(guess)* marks interpretations.

---

## 1. Bank 6 layout

| CPU | ROM | Contents |
|---|---|---|
| `$A000-$A3FF` | `$0C000-$0C3FF` | `NametableBellParts`: nametable 8, the bell "parts sheet" of the space screen.  Read by `QueueNametableRect` with bank 6 at **`$8000`**, never as runner data. |
| `$A400-$AFFF` | `$0C400-$0CFFF` | zeros (room for nametables 9-11) |
| `$B000-$BF0B` | `$0D000-$0DF0B` | runner code (all of it reachable from `RunnerFrameUpdate`) |
| `$BF0C-$BFFF` | `$0DF0C-$0DFFF` | zeros |

There is no data table in bank 6: every constant (spawn positions, speeds, hitbox sizes)
is an immediate operand.  The two monkey frame lists live in bank 14
(`MonkeyFramesLeft` `$DA49`, `MonkeyJumpFrames` `$DBCE`).

## 2. Launcher and frame loop (bank 14)

`RunRunnerGame` (`$C6FC`, ROM `$1C6FC`), called from `CheckEnterLocation` after
`SaveMapState`/`SaveMapGrid`:

1. stop sound, clear OAM, screen off; map **bank 6 at `$A000`**;
2. camera (`cam_y`, `cam_x`) = 0, `LoadScrollMap` map 0, `scrollmap_attr_bank` = 9;
3. clear `$0600-$06FE` (the loop stops at `$FF`, so `water_anim_timer` `$06FF` survives);
4. player at x `$49`, y `$A9`; `player_facing` = 3 (right); `player_anim_len` = 3;
   `jump_speed_init` = 5; walker 1 (the monkey slot) at (`$F8`, `$88`), `monkey_move_left` = 1;
5. sprite CHR and palettes as in every minigame (bank 7 at `$8000`), screen on.

`RunnerFrame` (`$C788`) each frame: `ClearOam`, `ReadPads`, bank 7 at `$8000`, force
`player_facing` = 3 and `monkey_move_left` = 1, leave through `RunnerExit` when
`scene_done` = 1, else `RunnerFrameUpdate` and `EndFrame`.  `RunnerExit` (`$C7AF`) maps
bank 11 back and returns to the map exactly like the other games.

## 3. `RunnerFrameUpdate` (`$BD22`, ROM `$0DD22`)

```
RunnerCheckEnd                         ; win/lose delay -> scene_done
if cam_x_hi >= $0B and not jump_active:
    RunnerEndOfCourse ($BD2E)          ; see §8
    -> RunnerFrameDraw
RunnerPlayFrame ($BDAE):
    if stage_lost or stage_won -> RunnerFrameDraw
    RunnerCheckLeftEdge                ; clamp x to $0C..$F0, wall crush -> lose
    StartScrollRight                   ; scroll_dx = 1, scroll_flags = $80 (every frame)
    RunnerReadDpad                     ; ground walking intent
    UpdateScroll                       ; engine moves camera by scroll_dx (0 at the map's end)
    RunnerProbeGround                  ; coll_class[0] at the foot
    RunnerCollide                      ; collision response (walk step, snap, slopes, walls)
    walker_x/y -> walker_x_tmp/y_tmp
    RunnerAirPhysics                   ; jump start, air movement, gravity
    walker_x_tmp/y_tmp -> walker_x/y
    RunnerCheckFall, RunnerCheckMonkeyHit, RunnerCollectBananas, RunnerSpawnBananas,
    RunnerDespawnMonkey, RunnerSpawnMonkey, RunnerUpdateMonkey, RunnerDespawnBananas
RunnerFrameDraw ($BE0F):
    RunnerDrawPlayer, RunnerDrawMonkey, RunnerDrawBananas
```

Coordinates: the player and the monkey are kept in **screen** coordinates
(`walker_x`/`walker_y`, walker 0 = player, walker 1 = monkey, `walker1_x` `$06FA`,
`walker1_y` `$06FC`).  The sprite origin is the bottom centre: `y` is the row of the feet.
World position = camera + screen position.  Because the camera moves 1 px per frame,
every object that should stand still in the world subtracts `scroll_dx` from its screen x
each frame.

## 4. Collision layer and probing

The level has a second 12-screen map of 16×16 "collision blocks" (`ScrollCollisionScreens`,
ROM `$1311B`), each block made of four 8×8 values (`ScrollCollisionBlocks`, ROM `$13D33`).
`GetMapAttrAt` (bank 15 `$F5EF`) returns the value of the 8×8 cell at a world position.
The graphics doc calls this layer a *guess: collision*; the runner code confirms it.  The
values are **collision classes**:

| class | handler | meaning (from the code and the map) |
|---|---|---|
| 0 | `CollAir` `$B0C3` (ROM `$0D0C3`) | empty: start falling |
| 1 | `CollFloor` `$B0F8` (`$0D0F8`) | floor surface: stand, walk |
| 2 | `CollWall` `$B183` (`$0D183`) | wall (vertical side of a block): pushes back |
| 3 | `CollSlopeUp` `$B1DE` (`$0D1DE`) | 45° slope rising to the right (`/`) |
| 4 | `CollSlopeDown` `$B27B` (`$0D27B`) | 45° slope falling to the right (`\`) |

Excerpt (screens 0-3, 8×8 cells, rows 13-22; `.` = 0):

```
13 ..............................................................................................................111111....1111....
15 ...............................111111111..................3111111111114.............................11111111....................
16 ...............................2.....2...................331111111111144........................................................
17 .........................1111112.....211111.............333...........444.......................................................
18 .........................2.............................333.............444......................................................
19 ...................1111112............................333...............444.....11111111111111111111............................
20 ...................2.................................333.................444....2................2..............................
21 11111111111111111112...........................11111133...................4411112................2111111111111111111111....11111
22 ...............................................1111113.....................411112...............................................
```

Row 21 (y = `$A8` = 168) is the ground level; gaps in it are water.

**One probe point.**  `RunnerProbeCollision` (`$B000`, ROM `$0D000`) looks at a single
point: the walker's feet `y` and x + 1 (or x − 2 when `move_left` is set), plus the
camera (`arg_y` = `cam_y + y` (8-bit), `arg_x/arg_x_hi` = `cam_x + x`), and stores the class in
`coll_class[walker]` (`$06AB`).  There is no head or body collision: walls are only
"seen" by the feet, and nothing stops the player while rising.

`RunnerProbeGround` (`$B360`) calls it up to three times (`probe_try` `$06B2` = 0-2) until
the class is non-zero, after first offsetting `walker_y_tmp` by −8/0/+8 with
`RunnerProbeOffsetY` (`$B392`).  But `RunnerProbeCollision` reloads `walker_y_tmp` from
`walker_y`, so **all three probes test the same point**; the loop is equivalent to one
probe (see §11).

`RunnerCollide` (`$B04A`, ROM `$0D04A`) then dispatches on `coll_class` through
`JumpTableDispatch`, except:

* while **rising** (`jump_active` = 1, `jump_falling` = 0) nothing is dispatched: the
  player passes through floors, walls and slopes on the way up;
* while falling after an **A jump** (`jump_from_pad` `$06BA` = 1), only once
  `jump_velocity` ≥ 4.  Falling from the apex takes 3 frames at each speed 1, 2, 3
  (18 px) before that, so **a platform less than ~18 px below the apex is fallen
  through**.  Walking off a ledge (`jump_from_pad` = 0) collides at once.

After the handler, `RunnerLandCheck` (`$B07D`) lands the walker when the class is not 0
and it is falling: it clears `jump_active`, `jump_falling`, `a_lock`, `jump_velocity`,
`jump_timer` and, for the player, `move_left`, `move_right`, `dpad_lock`,
`jump_face_left`, `jump_from_pad`.  Any non-zero class, including a wall, stops a fall.

### Handlers

* **`CollAir`** (class 0): if not airborne, start falling (`jump_active` = 1,
  `jump_falling` = 1, `jump_velocity` = 1, `jump_timer` = 1, `dpad_lock` = 1).  Always
  sets `a_lock` (no jumping in the air).
* **`CollFloor`** (class 1), player only (the monkey just goes to `RunnerLandCheck`):
  * the **walk step**: `move_left` → x −3, `move_right` → x +1 (then both flags cleared);
  * clears `walker_moving`, `walker1_moving`, `dpad_lock`, `a_lock`;
  * **snaps** the feet to the 8-px grid (`RunnerSnapToCell` → `snap_y`), then probes
    8 px higher; if that cell is also floor, the player stays 8 px up (**step up**, used
    on the stair-like floor edges next to slopes), else y = `snap_y`.
* **`CollWall`** (class 2):
  * monkey: start a jump with `jump_speed_init` (5) — the walking monkey hops over walls;
  * player: x −1; if `move_left` is set x +1 again (the code compares x with zero-page
    `$0C`, which is always 0; the obvious intent is `#$0C`, see §11), clear the move flags.
  Since standing still already moves the player right in the world at the scroll speed
  (see §5), "x −1" makes a wall **stop** the player in the world; the scroll then carries
  him toward the left edge.
* **`CollSlopeUp`** (class 3) on the ground: y −1; with `move_left` x −3, y +3; with
  `move_right` y −1, x +1.  **`CollSlopeDown`** (class 4): y +1; `move_left` x −3,
  y −3; `move_right` y +1, x +1.  Together with the walk speeds of §5 this keeps the feet on
  a 45° slope in every case (idle: world dx +1, dy ∓1; Right: dx +2, dy ∓2; Left: dx −2,
  dy ±2).
  When the *player* (`jump_active` of walker 0, even when the monkey is being processed)
  is airborne, both handlers instead compute a y on the slope surface from
  `walker_x_tmp − snap_x` into `walker_y_tmp`; for the player this value is overwritten by
  `RunnerFrameUpdate` straight afterwards, so the branch only ever affects the monkey
  (see §11).

## 5. Player movement and physics

### Walking (on the ground)

`RunnerReadDpad` (`$B315`) does nothing once the camera reached page `$0B` or while
`dpad_lock` is set.  Right sets `player_facing` = 3 and `move_right` (unless
`blocked_right`), Left sets `player_facing` = 2 and `move_left` (unless `blocked_left`).
The step itself is done by `CollFloor` / the slope handlers.  `RunnerAirPhysics` returns
at once on the ground unless A is pressed, so the net speeds are:

| input | screen x per frame | world x per frame |
|---|---|---|
| none | 0 | +1 (carried by the scroll) |
| Right | +1 | +2 |
| Left | −3 | −2 |
| against a wall | −1 | 0 |

(measured: frames 254-279 of the win script, x +1/frame with Right; 883-892, −3/frame
with Left; 132-279 of the idle run, −1/frame against a wall.)

### Jumping (`RunnerAirPhysics`, `$B3CF`, ROM `$0D3CF`)

Per walker (Y = `loop_index`); the player uses index 0, the monkey index 1.

* **Start** (player only, camera page < `$0B`, on the ground, `a_lock` clear, A held):
  `jump_active` = 1, `jump_falling` = 0, `jump_timer` = 0,
  `jump_velocity` = `jump_speed_init` (**5**), `dpad_lock` = 1, `jump_from_pad` = 1, move
  flags cleared.  A is tested as *held*, so holding A jumps again on the frame after each
  landing.
* **Horizontal in the air** (player): Left: x −2 per frame (world −1), sets `move_left`,
  `player_facing` 2 and `jump_face_left`; Right: x ±0 (world +1), sets `move_right`,
  `player_facing` 3; none: x ±0.  At every speed change `RunnerAirDrift` (`$B534`) moves
  x by 1 in the direction of the set move flag and clears the flags, so Right in the air
  gains 1 px every 3-4 frames.  The monkey moves x −1 per frame (world-static).
* **Rising**: y −= `jump_velocity`; every **4** frames (`jump_timer`) the speed drops by 1;
  when it reaches 0, falling starts with speed 1.  Jump height from speed 5:
  4 × (5+4+3+2+1) = **60 px** (measured: y 168 → 108, frames 290-309); 20 frames up.
* **Falling**: y += `jump_velocity`; every **3** frames +1, up to a maximum of **6**.
* There is no ceiling check and no horizontal collision while rising.

### Edges and losing

* `RunnerCheckLeftEdge` (`$B566`): if x ≤ `$0C`: when `coll_class` = 2 (a wall at the
  feet) the game is **lost** (sound `$16`); otherwise x = `$0C` and `blocked_left` = 1.
  If x ≥ `$F0`: x = `$F0`, `blocked_right` = 1.  So the "pushed off the left edge" loss is
  really **being crushed between a wall and the left border**: in the idle run from
  `runner.sav` the wall at camera `$01DF` pushes the penguin from x 159 to 12 and the game
  is lost on frame 279.
* `RunnerCheckFall` (`$B5D0`): y ≥ `$E0` (fell into the water) → `stage_lost`,
  `player_hidden` = 1 (sprite no longer drawn), `scene_wait_seconds` = 2, second counters
  cleared.  It writes sound `$16` and then `$13` in the same frame, so only `$13` (the
  jingle also used for winning) is played.
* `RunnerCheckMonkeyHit` (`$BC44`): monkey active and the boxes overlap → lost, sound `$16`.
* `RunnerCheckEnd` (`$BE6A`, ROM `$0DE6A`; the runner's own version of `CheckSceneEnd`):
  while `stage_lost`, `scene_wait_seconds` is forced to **3** and `input_frozen` set; when
  `scene_seconds` reaches it, `scene_done` = 1.  While `stage_won` it waits
  `scene_wait_seconds` (2).  Only `RunnerCheckFall` resets the second counters, so after a
  wall crush or a monkey hit the delay starts from whatever `scene_seconds` holds; the hopping
  monkey uses the same counters, and in the idle run the "3 s" wait lasted 65 frames.

## 6. Monkeys

One monkey at a time, in walker slot 1 (`walker1_x/y`, `monkey_jump_active` `$061B`,
`monkey_falling` `$06D6`, `monkey_jump_velocity` `$06E6`, `monkey_jump_timer` `$0605`,
`monkey_move_left` `$06AF`).

`RunnerSpawnMonkey` (`$B600`), only while `monkey_active` = 0:

| camera | `monkey_type` | start (screen) | handler |
|---|---|---|---|
| `$0200` exactly (`cam_x_hi + 1 == 3`, `cam_x` < 1) | 2 hopper | x `$FF`, y `$98` | `MonkeyHopper` `$B73E` (ROM `$0D73E`) |
| `$0760` | 1 walker | x `$FF`, y `$A8` | `MonkeyWalker` `$B6CA` (ROM `$0D6CA`) |

`RunnerUpdateMonkey` (`$B7D9`) dispatches on `monkey_type` (0 = `MonkeyNone` `$B7D6`).

* **Walker** (type 1): each frame runs `RunnerAirPhysics` for slot 1, then (on the
  ground) x −2, then probes 8 px in front (x − 8, `monkey_move_left`) and runs
  `RunnerCollide`.  Net speed: 2 px/frame on screen, **1 px/frame to the left in the world**.
  A wall (class 2) makes it jump with speed 5 (`CollWall`), an edge makes it fall.  It
  comes toward the player.
* **Hopper** (type 2): `monkey_move_left` = 0.  While on the ground it only moves with the
  scroll (world-static) and counts **2 seconds** with `RunnerTickSeconds` (sharing
  `scene_seconds`/`scene_frames` with the end-of-game delay); then it jumps straight up
  with speed **6** (4 × (6+5+4+3+2+1) = 84 px high), lands, and waits 2 s again.  In the
  recorded run it spawned at frame 765 and jumped at 884 (apex y 68), landing at 930.
* `RunnerDespawnMonkey` (`$B7E6`): x < 4 → `monkey_active` = `monkey_type` = 0.  Nothing
  removes a monkey that falls into the water; it would fall until it scrolls off.
* `RunnerDrawMonkey` (`$B664`): animation frame (`monkey_anim_frame` 0-3) advances
  every `follower_anim_len` frames: **10** on the ground, **4** in the air; the frame list
  is `MonkeyFramesLeft` (`$DA49`: metasprites `$37-$3A`) on the ground and
  `MonkeyJumpFrames` (`$DBCE`: `$3F-$42`) in the air — for both monkey types, not only the
  hopper.  The animation stops when the game is lost.
* Hitbox (`RunnerMonkeyHitbox`, `$BBEF`): x −3..+3, y − `$12` (y − `$10` in the air)..y —
  much narrower than the player's (`RunnerPlayerHitbox` `$BBCD`: x −8..+8, y − `$16`..y).
  Overlap test (`RunnerCheckMonkeyHit`): `a.right ≥ b.left`, `a.left < b.right`,
  `a.top < b.bottom`, `a.bottom ≥ b.top` (unsigned bytes; `hitbox_a` = player,
  `hitbox_b` = monkey; all eight cleared afterwards).

## 7. Bananas

Four slots: `banana_active` `$06C4`[4], `banana_x` `$06C9`[4], `banana_y` `$06CE`[4];
`banana_slot` `$06C3` is the next slot (wraps at 4, `BananaSpawnWrap` `$BB3F`).

`RunnerSpawnBananas` (`$B803`) compares the camera with 20 fixed values (exact match, so
each fires once) and puts a banana at screen x `$FF`:

| camera | y | | camera | y | | camera | y |
|---|---|---|---|---|---|---|---|
| `$0020` | `$40` | | `$03D0` | `$70` | | `$0740` | `$70` |
| `$00C0` | `$50` | | `$0400` | `$70` | | `$0780` | `$70` |
| `$0198` | `$50` | | `$04A0` | `$30` | | `$0810` | `$60` |
| `$0240` | `$40` | | `$05A0` | `$30` | | `$0888` | `$28` and `$80` |
| `$0290` | `$38` | | `$05C0` | `$88` | | `$0970` | `$50` |
| `$0360` | `$50` | | `$05E0` | `$30` | | `$09B0` | `$28` |
| | | | `$06B0` | `$50` | | `$0A10` | `$60` |

(21 bananas.)  `RunnerDrawBananas` (`$BB4C`) moves each active banana with the scroll
(x −= `scroll_dx`, not while lost or during `end_walk`) and draws metasprite `$47`.
`RunnerDespawnBananas` (`$BB98`) frees a slot when its x reaches 0.

`RunnerCollectBananas` (`$BCB8`) tests the player box against each banana box
(`RunnerBananaHitbox` `$BC22`: x −8..+8, y − `$10`..y); a hit clears the slot and
requests sound `$12`.  **Nothing is counted**: no score, no strawberry, no effect on
winning.

## 8. End of the course

The map is 12 screens wide, so the scroll engine stops the camera at `$0B00` (it clamps
`scroll_dx` to 0 at the map edge; the runner code itself never stops scrolling).  From then
on, whenever the player is on the ground, `RunnerEndOfCourse` (`$BD2E`) takes over:
`end_walk` = 1 (bananas freeze), `dpad_lock` = `a_lock` = 1, facing right, and the penguin
walks **1 px per frame** toward x = `$C8` with the ground probe and `RunnerCollide`
only.  When x ≥ `$C8` and y ≥ `$A8`: `stage_won` = 1, facing 2, sound `$13`,
`scene_wait_seconds` = 2; two seconds later `RunnerCheckEnd` sets `scene_done`.  Camera
0 → `$0B00` takes 2816 frames (about 47 s).  In the win script the camera arrives at
frame 3069, the auto-walk starts at 3081 and the win is at frame 3118.

## 9. Drawing

`RunnerDrawPlayer` (`$BE39`, ROM `$0DE39`): not at all when `player_hidden`; on the ground
`DrawPlayerSprite` (bank 14, the map's walk animation with `player_facing`, a 3-frame cycle
because `player_anim_len` = 3); airborne metasprite `$60`, or `$61` while
`jump_face_left` (cleared after every draw, so only while Left is held).

## 10. Entry points and tables

| CPU (bank 6) | ROM | Name | Notes |
|---|---|---|---|
| `$B000` | `$0D000` | `RunnerProbeCollision` | foot probe → `coll_class` |
| `$B04A` | `$0D04A` | `RunnerCollide` | class dispatch (5 entries) |
| `$B07D` | `$0D07D` | `RunnerLandCheck` | landing |
| `$B0C2` | `$0D0C2` | `RunnerCollideDone` | shared `rts` |
| `$B0C3` | `$0D0C3` | `CollAir` | class 0 |
| `$B0F8` | `$0D0F8` | `CollFloor` | class 1 |
| `$B183` | `$0D183` | `CollWall` | class 2 |
| `$B1DE` | `$0D1DE` | `CollSlopeUp` | class 3 |
| `$B27B` | `$0D27B` | `CollSlopeDown` | class 4 |
| `$B315` | `$0D315` | `RunnerReadDpad` | |
| `$B360` | `$0D360` | `RunnerProbeGround` | |
| `$B392` | `$0D392` | `RunnerProbeOffsetY` | ineffective |
| `$B3CF` | `$0D3CF` | `RunnerAirPhysics` | jump/gravity |
| `$B534` | `$0D534` | `RunnerAirDrift` | |
| `$B566` | `$0D566` | `RunnerCheckLeftEdge` | |
| `$B5D0` | `$0D5D0` | `RunnerCheckFall` | |
| `$B600` | `$0D600` | `RunnerSpawnMonkey` | |
| `$B664` | `$0D664` | `RunnerDrawMonkey` | |
| `$B6CA` | `$0D6CA` | `MonkeyWalker` | type 1 |
| `$B73E` | `$0D73E` | `MonkeyHopper` | type 2 |
| `$B7D6` | `$0D7D6` | `MonkeyNone` | type 0 |
| `$B7D9` | `$0D7D9` | `RunnerUpdateMonkey` | dispatch (3 entries) |
| `$B7E5` | `$0D7E5` | `MonkeyUpdateDone` | shared `rts` |
| `$B7E6` | `$0D7E6` | `RunnerDespawnMonkey` | |
| `$B803` | `$0D803` | `RunnerSpawnBananas` | |
| `$BB3F` | `$0DB3F` | `BananaSpawnWrap` | |
| `$BB4C` | `$0DB4C` | `RunnerDrawBananas` | |
| `$BB98` | `$0DB98` | `RunnerDespawnBananas` | |
| `$BBCD` | `$0DBCD` | `RunnerPlayerHitbox` | |
| `$BBEF` | `$0DBEF` | `RunnerMonkeyHitbox` | |
| `$BC22` | `$0DC22` | `RunnerBananaHitbox` | |
| `$BC44` | `$0DC44` | `RunnerCheckMonkeyHit` | |
| `$BCB8` | `$0DCB8` | `RunnerCollectBananas` | |
| `$BD22` | `$0DD22` | `RunnerFrameUpdate` | called by `RunnerFrame` |
| `$BD2E` | `$0DD2E` | `RunnerEndOfCourse` | |
| `$BDAE` | `$0DDAE` | `RunnerPlayFrame` | |
| `$BE0F` | `$0DE0F` | `RunnerFrameDraw` | |
| `$BE19` | `$0DE19` | `RunnerTickSeconds` | copy of `TickSeconds` |
| `$BE39` | `$0DE39` | `RunnerDrawPlayer` | |
| `$BE6A` | `$0DE6A` | `RunnerCheckEnd` | |
| `$BEAB` | `$0DEAB` | `SplitBy8` | A → `div8_floor` (A), `div8_rem` |
| `$BED3` | `$0DED3` | `RunnerSnapToCell` | `snap_x/y`, `snap_x/y_frac` |

Bank-14 data used by the runner: `MonkeyFramesLeft` `$DA49` (ROM `$1DA49`, gameflow.sym),
`MonkeyJumpFrames` `$DBCE` (`$1DBCE`), and the map's `PlayerAnimTable` lists
(`PlayerFramesLeft/Right` `$DA20/$DA24`).

Bank-15 services: `GetMapAttrAt`, `UpdateScroll`, `DrawMetasprite`, `JumpTableDispatch`;
bank 14: `StartScrollRight`, `DrawPlayerSprite`.

## 11. RAM

Walker arrays are `[2]`: index 0 = player, 1 = monkey.  The jump variables are shared with
`UpdateJump` (bank 11, shape game).  Names are from `runner_map.sym` unless noted.

| Address | Name | Meaning |
|---|---|---|
| `$0604`[2] | `jump_timer` | frames since the last speed change (4 rising / 3 falling) |
| `$060C` | `div8_rem` | `SplitBy8` remainder |
| `$060E` | `div8_floor` | `SplitBy8` result (multiple of 8) |
| `$0610/$0611` | `snap_x_frac`/`snap_y_frac` | x & 7, y & 7 |
| `$061A`[2] | `jump_active` | airborne |
| `$063A/$063B` | `snap_x`/`snap_y` | x & ~7, y & ~7 |
| `$064C` | `monkey_anim_timer` | |
| `$064D` | `monkey_anim_frame` | 0-3 |
| `$0655-$0658` | `hitbox_a_left/right/top/bottom` | player box |
| `$0659-$065C` | `hitbox_b_left/right/top/bottom` | monkey / banana box |
| `$066B` | `dpad_lock` | walking input ignored (airborne, end walk) |
| `$0696` | `jump_speed_init` | 5 |
| `$06AB`[2] | `coll_class` | class at the foot probe |
| `$06AE`[2] | `move_left` | walk/drift left; probe at x − 2 |
| `$06B0`[2] | `move_right` | walk/drift right |
| `$06B2` | `probe_try` | `RunnerProbeGround` counter |
| `$06B4` | `monkey_type` | 0 / 1 walker / 2 hopper |
| `$06B7` | `end_walk` | course finished, auto-walk |
| `$06B8/$06B9` | `blocked_left`/`blocked_right` | at x `$0C` / `$F0` |
| `$06BA` | `jump_from_pad` | airborne from an A jump (late landing rule) |
| `$06C0` | `player_hidden` | fell into the water |
| `$06C1` | `jump_face_left` | pose `$61` this frame |
| `$06C3` | `banana_slot` | next slot 0-3 |
| `$06C4`[4], `$06C9`[4], `$06CE`[4] | `banana_active`, `banana_x`, `banana_y` | |
| `$06D5`[2] | `jump_falling` | 0 rising, 1 falling |
| `$06D8` | `a_lock` | A ignored |
| `$06E3` | `monkey_active` | |
| `$06E5`[2] | `jump_velocity` | 5..1 up, 1..6 down |
| `$06E8` | `follower_anim_len` | monkey frame delay (10 / 4) |
| `$06F0` | `player_facing` | 2 left, 3 right |
| `$06FA/$06FC` | `walker1_x`/`walker1_y` | monkey position |
| `$06DA/$06DB` | `stage_won`/`stage_lost` | (gameflow.sym) |
| `$0661/$0663/$067A/$0662` | `scene_seconds`, `scene_frames`, `scene_wait_seconds`, `scene_done` | end delay, hopper timer |
| `$8C-$8F`, `$7F` | `cam_y`, `cam_x`, `cam_x_hi`, `scroll_dx` | camera (engine.sym) |

---

## 12. Island-map code in bank 14: additional notes

The map routines are named in `gameflow.sym`; `runner_map.sym` adds the remaining
entries (`CellHandlerReturn` `$D02F`, `StepWalkerDone` `$D25A`, `StepNone` `$D25B`), the
eight walk-cycle frame lists (`PlayerFramesUp/Down/Left/Right` `$DA18-$DA24`,
`FollowerFramesUp/Down/Left/Right` `$DA35-$DA41`, metasprite ids, index =
`player_facing` 0 up, 1 down, 2 left, 3 right) and the map walker RAM:

| Address | Name | Meaning |
|---|---|---|
| `$0602`[2] | `pending_cell` | target cell chosen by `ReadMapDpad`; `UpdateWalkers` copies it to `target_cell` each frame (the runner reuses `$0602` as scratch) |
| `$060A/$060B` | `step_from_x`/`step_from_y` | player position when its step began; the follower walks there |
| `$0624/$0625` | `player_anim_timer`/`follower_anim_timer` | 10 frames per walk frame |
| `$0626/$0627` | `player_anim_frame`/`follower_anim_frame` | index in the frame list |
| `$0634` | `step_active` | a step is running; `CheckTargetCell` does no lookup meanwhile |
| `$063D`[2] | `walk_extra_timer` | counts to `walk_extra_interval` |
| `$063F` | `walk_extra_interval` | 5: the extra pixel that makes a 16-px square take ~13 frames |
| `$0640` | `walk_speed_off` | never set; 1 would leave only the extra-pixel movement |
| `$06E7/$06E8` | `player_anim_len`/`follower_anim_len` | 4 (up/down) or 3 (left/right) frames |
| `$06F0/$06F1` | `player_facing`/`follower_facing` | 0 up, 1 down, 2 left, 3 right |
| `$06F2`[2] | `target_cell_code` | `map_grid` code of the target |
| `$06F7`[2] | `target_cell` | cell being entered |
| `$06EA`, `$06EC`, `$06EE`, `$06F5`, `$06FA`, `$06FC` | `walker1_*` | second elements of `walker_moving`, `walker_target_px`, `walker_dir`, `player_cell`, `walker_x`, `walker_y` |

`InitMapVars` also writes `$06D7` = 1 and `$06E5` = 5, which nothing on the map reads.
`EndStep` increments `$0690`/`$0694` after each follower step (they are the bell game's
swap counters and mean nothing on the map).

### Each minigame visit leaks 4 bytes of stack

`CheckEnterLocation` reaches the minigames with `JSR` (`IslandMapFrame` → `JSR
CheckEnterLocation` → `JSR RunXxxGame`), and every minigame ends with `JMP RunIslandMap`
instead of returning.  The two return addresses stay on the stack: the stack pointer in
the map loop is `$FB` after power-on and `$F7` after one runner visit (checked in traces).
Consequences:

* After the ending, `IslandMapExit`'s `RTS` does **not** return to `GameLoop` but to the
  return address of the most recent visit (`$CB84` in `CheckEnterLocation`, verified with
  `states/ending.sav`); the map loop then runs once more, sees `scene_done` again and
  exits again.  The game restarts only after one extra frame per minigame visit, which
  also unwinds the stack.
* During a long session the stack keeps growing down.  The map's deepest call chain is
  23 bytes below its loop level (min SP `$E4`), and `attr_shadow` ends at `$01BF`, so from
  about the **10th visit** the deepest calls start overwriting the second attribute
  copy, and after many more visits `attr_shadow` and the row/column buffers
  (*estimate*; no visible effect was looked for, the island map and the runner use
  attribute 0 everywhere).

## 13. Unused / curiosities

* **Ineffective 3-try probe** (`RunnerProbeGround`/`RunnerProbeOffsetY`, `$B360-$B3CE`):
  the −8/0/+8 offsets are written to `walker_y_tmp` and immediately overwritten by
  `RunnerProbeCollision`; offset 1 is even `lda walker_y_tmp,y / sta walker_y_tmp,y`.
  *(guess: meant to look for ground above and below the feet)*
* **Open-bus read**: `RunnerProbeGround` starts with `lda $5002` (value discarded).
* **`cmp $0C` instead of `cmp #$0C`** in `CollWall` (`$B1B5`, `$B1BC`): zero page `$0C` is
  never written, so the test "x > left edge" is always true (unless x = 0) and a player
  walking left into a wall always gets the +1 correction.
* **Slope handlers test the player's air flag** (`lda $061A`, not indexed) even when the
  monkey is processed, and one compare and one store of `CollSlopeUp`'s airborne
  branch use `walker_y_tmp` without `,y` (`$B1FC`, `$B208`).  For the player the airborne branch's result is overwritten
  anyway; it can only move the monkey, and only while the player is in the air.
* **`RunnerCollectBananas` starts with `ldy #$00 / sta loop_index`** (stores A, not 0); A is
  0 there by luck (the previous routine ends with `lda #$00`).  Its loop runs 5 times for
  4 slots, so it also tests `$06C8/$06CD/$06D2` (always 0, box at x 0 / y 0, never hit), and
  it does not look at `banana_active` (cleared slots have x = y = 0).
* `RunnerCheckMonkeyHit` loops over `monkey_active,y` for Y < 1 only and takes the monkey
  box from fixed addresses: written for several monkeys, used for one.
* `RunnerDespawnMonkey` stores `monkey_type` twice (`$B7FC`, `$B7FF`).
* `RunnerSpawnMonkey` tests page 2 as `cam_x_hi + 1 == 3`.
* **Falling into the water plays `$13`** (the success jingle), because `RunnerCheckFall`
  writes sound `$16` and then `$13` before the NMI.
* **Loss delay shortened**: see §5 (`scene_seconds` shared with the hopping monkey and not
  reset by the wall-crush and monkey-hit losses).
* **Bananas** are collected with a sound but never counted.
* `RunRunnerGame` clears `$0600-$06FE` but not `$06FF`.
* The disassembly marks `CollSlopeUp`, `MonkeyWalker` and `RunnerEndOfCourse` as "not
  seen executing" because the shared coverage run never got that far; the recorded win
  script executes all of them (first class-3 slope at frame 516, walker monkey spawned at frame 2141, win at 3118).
* `LC6C6` (bank 14, inside `IslandMapFrame`) is not a code label: `LoadScrollMapData`
  reads `ScrollMapTable + $100` (`$C6C6`) for scroll map ids ≥ `$80`, a dead path.
