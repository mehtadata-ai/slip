# SLIP 9 environments

Three new maps are dressed around the existing park course. The original quay is unchanged. Everything lives in `Visuals/`. Gameplay, UI, `Slip.swift` and `build.sh` were not edited, and `Slip9.app` was not rebuilt.

| Map | Setting | Used by |
|---|---|---|
| Tideworks Quay | The original street | Street modes (default) |
| The Slipway | Shipyard skatepark under a flyover | Park modes (default) |
| Cold Store | Indoor skatepark in an old fish cold store | Park modes |
| Ninth & Canal | Downtown corner, half finished | Park or street modes |

Park modes are Free Skate in the park and Score Attack. Street modes are Free Skate on the street, Time Trial and Skate School.

## Integrate

1. **Build as usual.** `bash build.sh` compiles `Visuals/*.swift` and embeds the assets. No code change is required. The park modes will open in The Slipway instead of on the quay. The app grows to about 163 MB.
2. **Add the map picker (optional, recommended).** This puts a "Map" item next to "Light" on the spot screen, and saves the choice:

       python3 Visuals/Tools/integrate_maps.py .            # checks only
       python3 Visuals/Tools/integrate_maps.py . --write

   It edits `Slip.swift`, `UI/SettingsStore.swift` and `UI/SpotSelect.swift`, and stops without writing if those lines have changed. It was tested on copies in the preview app.

To keep the park modes on the quay, set `world.parkVenue = .quay` after `World` is created. The new obstacles still show there, but without baked shadows under them.

### API on `World`

- `parkVenue`, `streetVenue`: set from a menu or between runs. The change shows on the next frame. Both persist.
- `prepare(_:)`: optional. Loads a map early. First load took 0.2 to 0.4 s on an M1 Pro.
- `venue`: what is showing now. `venue.title` is the display name.

`World.scene`, `cam`, `deck`, `render(_:)`, `setMood`, `setQuality`, `adaptive` and `board.customize` work as before. The camera and the looks are untouched. Indoors, the light comes from the ceiling lamps because there is no open sky.

### Rail stand-ins

`Slip.swift` still creates its orange box rails. `ParkScene` hides the boxes and attaches the finished rail to the same nodes, so gameplay keeps control of position and visibility. The box code in `props()` can stay.

## Collision

`Visuals/Course.swift` builds every ramp, barrier and rail from `Park.swift` and `Balance`. No obstacle was moved, resized or added.

- Ramp tops lie on the plane `Ride.ground` returns, within 4 mm.
- Scenery stays outside |x| 4.55, up to 3.4 m high.
- The banks and quarter pipes beside the lane are scenery. The rider is clamped at |x| 4.4 and can't reach them.

Orange marks a take-off, mint marks a grind, and orange and white stripes mark something to clear. Each obstacle has painted ground marks before it and a sign beside the lane.

**If you change a number in `Park.swift` or `Balance`,** the models follow by themselves but the baked light no longer fits. The game then uses flat light and logs "light bake … does not match Park.swift". Rebake:

    mkdir -p work/envtools/bake work/envtools/align
    cp Visuals/Tools/bake.swift work/envtools/bake/main.swift
    cp Visuals/Tools/align.swift work/envtools/align/main.swift
    G="Park.swift Ride.swift Arcade.swift Physics.swift School.swift"; F="-O -D SLIP_ARCADE -D SLIP_BALANCE"
    swiftc $F $G Visuals/*.swift work/envtools/align/main.swift -o work/envtools/align/run && work/envtools/align/run
    swiftc $F $G Visuals/*.swift work/envtools/bake/main.swift -o work/envtools/bake/run
    for v in 1 2 3; do work/envtools/bake/run 8 $v; done

Run it in bash. The bake takes about 6 minutes on an M1 Pro. Map numbers are 0 Quay, 1 Slipway, 2 Cold Store, 3 Ninth & Canal. The quay only needs it if its scenery changes. `Tools/envshot.swift` renders stills and GPU timings.

## Performance

M1 Pro, quality fixed at 100%, adaptive scaling off, frame cap at 120. Each run is about 8 seconds of riding in the real app.

| Map | Mode | 2880×1760 mean | 3024×1898 mean | Slowest frame |
|---|---|---|---|---|
| The Slipway | Park | 8.6 ms | 9.7 ms | 17.2 ms |
| Cold Store | Park | 8.5 ms | 9.6 ms | 16.9 ms |
| Ninth & Canal | Park | 9.7 ms | 10.9 ms | 17.3 ms |
| Ninth & Canal | Street | 9.7 ms | 10.9 ms | 17.0 ms |
| Tideworks Quay | Street | 8.8 ms | 9.8 ms | 16.9 ms |

No frame took longer than 20 ms. An M2 Air was not available to test. Ninth & Canal is the heaviest map, so test that one first. Adaptive quality still lowers the resolution if frames run late.

## Files

New: `Venue`, `Course`, `Props`, `Slipway`, `ColdStore`, `Downtown` (Swift), nine files in `Assets/bake`, `Concepts/`, and in `Tools/`: `align.swift`, `envshot.swift`, `integrate_maps.py`.
Changed: `World`, `Looks`, `Shaders`, `ParkScene` (Swift), `Tools/bake.swift`, `README.md`.
All Swift files in `Visuals/` must stay together. The replaced originals are in `work/env-preview/original-Visuals/`.

No new downloads or licences. New surfaces and props are generated in code, and the rest reuse the CC0 scans already listed in `README.md`.

## Next maps

`Concepts/MAP-CONCEPTS.md` has custom courses for Cold Store and Ninth & Canal. They need new obstacle types, so nothing from them is in the game.
