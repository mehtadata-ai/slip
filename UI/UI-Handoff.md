# SLIP 10 interface handoff

Everything lives in `UI/`. The preview is in `work/ui-preview/`. Gameplay, graphics, `Slip.swift` and `build.sh` were not edited.

**It drops straight in.** `Slip.swift` already starts free roam, saves wheels and passes each frame through `RideBridge`. The next `bash build.sh` picks this up.

## Try it without touching Slip10.app

    bash work/ui-preview/build.sh
    open "work/ui-preview/SLIP 10 UI Preview.app"

The preview compiles a fresh copy of the host under its own identity and saves. `bash work/ui-preview/check.sh all` runs the logic checks and photographs every screen into `work/ui-preview/shots`, from a window that never takes focus. Pass `menu`, `sheets`, `settings`, `roam`, `lessons`, `attack` or `none` for one part, then a width and height for another window size.

## New files

| File | Job |
| --- | --- |
| `Rails.swift` | Reads `Ride` and works out where the board will meet a rail. Runs the three rail lessons. |
| `RailMeter.swift` | Draws the approach bracket |
| `Parks.swift` | Overhead plans, minimap, challenges, completion |

## What is real and what isn't

- **Maps** are drawn from `Arena.features` and `Arena.secrets`. Nothing is traced by hand, so a changed arena changes the map.
- **The rail guide** uses the contact rules in `Ride.freeStep` and `railContact`: 0.30 m either side (0.16 in expert), a 10 cm contact band, 0.40 for the slide angle, `slideArmed`. It learns each player's usual pop strength.
- **Wheels** are read from the host's `wheels.<id>` keys. The interface doesn't keep a second copy.
- **Park previews** are a real board riding real physics in that arena, drawn by `PracticeScene`.
- **Invented:** one thing. The map shown behind Settings tours the Slipway on a made-up path, because the Settings demo has no arena.

**If you change a rail limit, change it in `RailReader.read` too.** `check.sh none` rides about 2,500 lines at every rail and fails if the guide stops matching the physics.

**If you reorder an arena's features,** update the indices in `Parks.jobs` and `Logbook.roam`. The checks catch a wrong obstacle type.

## Missing interfaces, most useful first

1. **Score Attack at Tideworks Quay.** `fresh()` picks the arena from `parkVenue`, which has no Quay. That stone shows WET PAINT for now. To open it, implement these two optional `GameLink` methods and start `ride.explore(arena)` directly:

       func start(_ run:RunKind,arena:Int)
       func offers(_ run:RunKind,arena:Int)->Bool      // return true

2. **Rail lesson setup.** The boardslide lesson starts Cold Store and restarts after each try, at full speed with a 9 m run-up. I'd like a start pose and slow practice in an arena: `railLesson(rail:Int, runUp:Double, slow:Bool)`. The other two lessons use the School rail, which already slows down.
3. **A reason with each haptic.** `Slip.swift` calls `shell.tap(pattern)` with no reason. I infer it from the frame, so the per-type switches work, but a wood seam just after landing counts as a landing. `shell.feel(.rail, pattern)` exists and is exact. The kinds are `pop catching land rail bail ground find`.
4. **Wheels in Score Attack** aren't saved. The sticker tells the player they only count in Free Roam. Either save them or hide them in timed runs.
5. **Contact result.** `lastRail: (index, offset, reason)` when a rail is passed or hit. I work it out from height and position.
6. **Which block was cleared.** I use the nearest block when `clearBonus` rises.
7. **Still open from V9:** reject reasons from `Ride.input`, a landing report, push result, and choosing a lesson by number.

For graphics: when the full venues replace `PracticeScene`, the menu needs them to draw `Ride.arena` for the idle ride as well as the player's. `Stage.shots["arena"]` is the preview camera, applied before `follow` rotates it.

## Behaviour worth knowing

- **HUD.** Speed, flow and the map fade while the board is in the air, on a rail or closing on one. A plain pop toward a rail shows the bracket and not the flight arc. Settings, Feedback, "Follow the trick" turns this off.
- **Settings order.** `smoke()` opens page 6, which must keep a `.hud` or `.world` demo. Page 6 is now Feedback, which does.
- **Completion** counts three wheels, every obstacle and five challenges, each worth one.
- **Pop-out points.** A pop-out scores the grind, and the jump after it scores by itself.
- **Pop-out lesson.** On the School rail an early pop lands back on the same rail. The lesson asks for a pop in the last 3 m, where the bar turns yellow.
- The bridge ignores the host's `WHEEL n/3` bonus text, because a sticker replaces it.
- New saves: `ui.parks`, `ui.rails`. Slip9 records load unchanged.
