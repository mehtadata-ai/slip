# SLIP visuals handoff

**V10 free-roam locations: see `ROAM.md`.** One file to copy, `Handoff/PracticeScene.swift`.

**Maps, obstacles, light bake and the map picker: see `ENVIRONMENTS.md`.** Proposed courses: `Concepts/MAP-CONCEPTS.md`.

## Integrate

Nothing outside `Visuals/` was edited. `World.scene`, `World.cam`, `World.deck` and `World.render(_ a:Ride)` work as before, including the Session 07 calls in `Slip.swift`. `build.sh` already compiles `Visuals/*.swift`, so all the Swift files must stay together. If you copy sources into another preview, copy the whole folder.

Assets load from `Visuals/Assets` beside the app when you run it from the project folder. To move or ship the app, embed them after building:

    bash build.sh Slip
    bash Visuals/embed-assets.sh Slip.app

Without the assets the game still runs with plain materials.

### Requested from gameplay and UI

1. **Look switching.** `world.setMood(.golden)`, `.dusk` or `.night`. The choice is saved under `slip.look`. In the preview, keys 1, 2 and 3 call it: `case 18,19,20: self.clear(); self.world.setMood(Mood(rawValue: k==18 ? 0 : k==19 ? 1 : 2)!)`. It took 0.1 to 0.4 seconds on an M1 Pro, so call it from a menu or pause.
2. **Graphics quality.** Map the UI setting to `world.setQuality(_:)`: Low 0.55, Medium 0.7, High 0.85, Ultra 1.0. Set `world.adaptive = false` when the player picks a level. Leave `cam.camera?.screenSpaceAmbientOcclusionIntensity` alone, because the renderer has its own contact shading.
3. **Practice rails.** Finished rail models now replace the temporary boxes automatically. Gameplay still sets their position and visibility.

Do not set `cam.camera.technique` or `view.technique`. The post chain lives there. A menu may move `cam` freely; reflections follow it.

One question for gameplay: the HUD uses mint for the front finger, but the original board put its mint bar on the tail. I kept the board as it was.

## What is in it

- Structures and ground: diffuse light path traced offline (sun or moon, sky, lamps, three bounces), one bake per look. Sun shadows on scenery are baked.
- Live every frame: mirrored scene for puddles, damp concrete and water; board, ledge and gate shadows; contact shading; 4x multisampling; motion blur, bloom, haze, grade.
- This is not hardware ray tracing. M1 and M2 lack the hardware.
- Focus mode tightens the lens and cools the grade using `a.arcade.focus`.
- Collision sizes and positions are unchanged. Scenery stays outside x = ±5.

If frames keep arriving later than 19.5 ms, internal resolution drops one step at a time to a floor of 0.5.

## Rebuild the light bake

Steps are in `ENVIRONMENTS.md`. Use map 0 for the quay.

`Tools/shot.swift` renders stills and GPU timings. `Tools/fetch.py` and `Tools/cook_models.py` recreate the scans.

## Licences

All scans are CC0 from Poly Haven (polyhaven.com/license). No attribution is required.

- Skies: Belfast Sunset (Pure Sky), The Sky Is On Fire
- Materials: concrete_floor_worn_001, square_concrete_pavers, red_brick_03, factory_brick, concrete_slab_wall_02, painted_plaster_wall, rusty_painted_metal, corrugated_iron_02, weathered_planks, green_metal_rust, concrete_wall_007
- Models: fire_hydrant, metal_trash_can, modular_street_seating, modular_fire_escape, exterior_aircon_unit, covered_car, lifebuoy, utility_box_02, planter_box_02, shrub_02, Barrel_01, outdoor_table_chair_set_01, water_manhole_cover, concrete_road_barrier_02, plastic_crate_02

The skateboard, buildings, trees, signs, mural and deck art were made for this project. Signs use fonts installed with macOS.
