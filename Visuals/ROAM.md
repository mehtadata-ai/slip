# SLIP 10 free-roam locations

Four complete places, finished on every side, built around the obstacles in `Explore.swift`. Everything is in `Visuals/`. Gameplay, UI, `build.sh` and `Slip10.app` were not edited.

| id | Location | North | East | South | West | Overhead |
|---|---|---|---|---|---|---|
| 1 | The Slipway | Ship on her cradle | Container clubhouse | Orange gate | Crane, open water | Twin highway decks |
| 2 | Cold Store | Ice-blue freezer | Painted brick wall | Three loading docks | Orange-lit pro shop | Eleven-metre fish made of decks |
| 3 | Ninth & Canal | Meridian theatre | Bank behind the railway | Glass tower, mint ribbon | Laundry and skate shop | Truss bridge with a stopped train |
| 0 | Tideworks Quay | Lighthouse (north-west) | Boathouse, Pier 9 | Mural hall and shops | Night ferry (south-west), crane | Festoon lights |

A compass in the middle of each floor names what stands in each direction.

## Integrate

1. Copy `Visuals/Handoff/PracticeScene.swift` over `PracticeScene.swift`. It keeps the class name and both calls, so `Slip.swift` needs no change. `Slip10Playtest` already runs this way.
2. `bash build.sh`.

Until step 1 is done the game keeps drawing the temporary scene. Installing `Visuals/` alone changes nothing on screen.

**If you copied files from `work/env10` earlier, such as into `Slip10Playtest`, copy the whole `Visuals` folder again.** The final light bakes only match the final Swift files.

### How it works

- `world.freeRoam = true` turns the locations on. The adapter sets it.
- `World.render(ride)` draws the location for `ride.arena`, for the menu's idle ride as well as the player. It turns the board, leans it across slopes, and hides wheels in `ride.found`.
- `World.chase(ride)` swings the camera behind the board. Call it last, after `Stage.frame`. It applies the bearing once. Nothing else should.
- Framing is the V10 chase pose (1.12 m up, 2.15 m back, pitch -0.26). `chase` smooths turns, keeps the camera inside the location near the edge, and lifts it over ramps and platforms.
- `World.prepareRoam(id)` is optional. It loads a location early, for example while its card is on screen. A first visit takes 0.7 to 0.9 s. Later visits are immediate.
- School, Time Trial and the attract mode still use the V9 streets.

## Physics match

`Visuals/Features.swift` builds every obstacle from `Arena.features`. `Tools/yardalign.swift` compares them:

- 19,721 sample points on 37 obstacles, worst difference 4 mm.
- Nothing solid sticks out past a footprint. Rail feet and paint lie flat on the floor.
- No scenery inside 32.6 m, and nothing between 0.62 and 2.4 m high inside 34.15 m, where the camera travels.

The curved transitions around the Slipway and Cold Store are scenery. The rider turns back at `Arena.radius`, which is where they begin.

**If an arena changes,** the obstacles, floor markings and compass follow, but the light bake no longer fits. The game then uses flat light and logs "does not match Explore.swift". From the project folder, in bash:

    mkdir -p work/yard; F="-O -D SLIP_ARCADE -D SLIP_BALANCE"; G="Explore.swift Park.swift Ride.swift Arcade.swift Physics.swift School.swift"
    for t in yardalign yardbake; do mkdir -p work/yard/$t; cp Visuals/Tools/$t.swift work/yard/$t/main.swift; swiftc $F $G Visuals/*.swift work/yard/$t/main.swift -o work/yard/$t/run; done
    work/yard/yardalign/run && work/yard/yardbake/run 10 1     # samples, location id

Add any new gameplay files that `Ride.swift` needs to `G`. A location takes 4 to 6 minutes to bake on an M1 Pro.

## Reading the obstacles

Same language as V9, now readable from any side.

- **Orange** is a take-off. Chevrons lead to the low side. The tall side has a striped edge and graffiti, so it never looks like a way up.
- **Mint** is a grind. Rails have markings at both ends.
- **Cream** is something to hop onto or clear. Platforms have barred ends, and blocks have stripes on both faces.
- Cream lines past each ramp mark the landing.

## Lighting

Looks, reflections and the post chain are unchanged. One addition applies to free roam only: exposure rises when the rider faces away from the sun (up to 62% at golden hour, 24% at last light, 6% at night). The V9 camera only ever faced the sun, so looking back was too dark. Facing the sun is identical to V9.

Landing spray is smaller in free roam, and off inside Cold Store.

## Performance

M1 Pro, 100% quality, measured by the same tool back to back with the V9 quay.

| Location | 1650×1020 | V9 quay | 3024×1898 | V9 quay |
|---|---|---|---|---|
| The Slipway | 3.3 ms | 3.7 ms | 9.7 ms | 9.8 ms |
| Cold Store | 3.1 ms | 3.7 ms | 8.8 ms | 9.9 ms |
| Ninth & Canal | 3.7 ms | 3.7 ms | 11.1 ms | 9.8 ms |
| Tideworks Quay | 3.5 ms | 3.8 ms | 10.2 ms | 10.2 ms |

These are GPU times per frame at last light, on a lap that turns through every direction. **They are the fastest 5% of frames.** `Slip10.app` and `Slip10Playtest.app` were both open during the test and kept the GPU at 100%, so typical frames were slowed for V9 and V10 alike (medians 7 to 10 ms small, 17 to 26 ms large). The comparison is fair, but clean frame pacing still has to be measured with other copies of the game closed.

To check it, close them and run:

    mkdir -p /tmp/roam; SLIP_BIG=1 SLIP_DEMO=/tmp/roam "work/env10/SLIP 10 Environment Preview.app/Contents/MacOS/Slip"; cat /tmp/roam/pace.txt

An M2 Air has not been tested. Ninth & Canal has the most geometry (about 350,000 triangles), so try it first. Adaptive quality still works.

The baked light adds about 57 MB to the app.

## Things to find

Kept out of the interface on purpose. Gus the gull is stencilled once in each location, in a different hat. Every clock stopped at 7:40, which is high water. Tiny fingerboard parks sit on the clubhouse picnic table and the pro-shop counter. Faint mint wheels on the floor point toward each hidden wheel. There are more.

All names, art and lettering are original. There are no new downloads or licences.

## Gameplay bug: rails trap the board

Rolling into any rail holds the board inside it for good. Speed drops to zero, `crashObstacle` repeats every frame, and steering has no effect. It happens at all nine rails, in both `Slip10` and `Slip10Playtest`. In The Slipway and Cold Store, riding straight ahead from the start does it.

In `Ride.freeStep`, the grounded rail contact never moves the board back. This change was tested in a copy. No rail traps the board any more, and `Tests.swift` still passes:

    if abs(q.side)<0.15 && clearance<Balance.top && (air==0 || flight.vertical>0) {
        let was=f.local(fromX,fromZ)
        let entered=abs(was.side)>=0.15 || abs(was.along)>f.length/2
        if air>0 {flight.impact=true}
        else if entered {x=fromX;z=fromZ;crashObstacle();bearing += .pi}
        continue
    }

With it, riding straight from the Slipway start still bounces between the ramp and the rail. Moving the start or the rail a metre sideways would open that line.

## Requests for gameplay

None of these block anything. The locations are complete without them.

1. **Rideable edge.** `Arena.radius` turns the rider round where the Slipway and Cold Store transitions start. A transition obstacle would let them ride up. The drawn profile starts at radius 32.65 m. Slipway: arc radius 2.6 m, up to 62 degrees, bearings 22 to 166. Cold Store: arc radius 2.5 m, up to 64 degrees, bearings 19-76, 104-158, 202-247 and 293-341.
2. **Seat wall grinds.** The granite wall around Ninth & Canal is 0.42 m high at radius 32.65 m, and the quay edge is 0.34 m. A curved rail type would make them grindable.
3. **Solid columns.** With a round or square blocker, the highway piers and railway feet could move inside the riding area and create real lines. Art would supply positions.
4. **Stairs and hubbas** at Ninth & Canal, once down-ramps or stepped platforms exist.
5. **Longer ledges at the quay.** The brief asks for long ledges. Today's longest platform is 10 m and its blocks are 4 m wide. A grindable edge on `deck` features would do it with no new shapes, because the granite borders are already drawn.

Please send new obstacles as `Feature` values, so art and physics keep sharing one source.

## Files

New Swift: `Yard`, `YardKit`, `YardSlipway`, `YardCold`, `YardCanal`, `YardQuay`, `Features`, `Graf`. Changed: `World.swift`. New: `Assets/bake/yard-*.bin`, `Tools/yardalign.swift`, `Tools/yardbake.swift`, `Tools/yardshot.swift`, `Handoff/PracticeScene.swift`. Keep all Swift files in `Visuals/` together.

The previous `World.swift` and `README.md` are in `work/env10/original-Visuals/`.
