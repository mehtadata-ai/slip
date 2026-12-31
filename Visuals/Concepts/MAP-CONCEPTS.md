# Map concepts and obstacle handoff

Owner: environment art. For: gameplay.
Status: **proposal**. None of the obstacles below exist in the game, and none are drawn. The Cold Store and Ninth & Canal environments already ship around the current `Park.swift` course, so gameplay can take these layouts later, or not at all.

Conventions match `Park.swift`. `x` is the centre across the lane, right is positive. `z` is where the obstacle starts, in course metres. `rise`, `height` and `top` are above the floor. The loop is 72 m and the rider is clamped to |x| 4.4.

The landing distances assume a roll-in of 6.8 to 11 m/s, a linear ramp and no ollie. They were worked out on paper, not played. An ollie off the lip goes further.

## Cold Store (indoor skatepark)

A disused fish cold store that skaters took over. One loop goes through the loading bay, main hall, freezer room and workshop, then back to the bay. Plan: `cold-store-plan.png`.

| ID | Type | x | z | width | length | height | Purpose |
|---|---|---|---|---|---|---|---|
| K1 | up-ramp | -2.7 | 8 | 2.4 | 3.6 | 0.70 | Left opening line, lands 14.5 to 18.2, sets up R1 |
| K2 | up-ramp | 2.7 | 8 | 2.4 | 3.6 | 0.70 | Right opening line, sets up P1 |
| B1 | barrier | 0 | 15.5 | 2.2 | n/a | 0.27 | Closes the middle, so the rider picks a side |
| R1 | rail | -2.9 | 20 | n/a | 7 | 0.26 | First grind |
| P1 | platform | 2.5 | 20.5 | 2.4 | 4.5 | 0.18 | Manual pad |
| F1 | up-ramp | 0 | 34 | 3.6 | 3.8 | 0.80 | Funbox, up |
| F2 | platform | 0 | 37.8 | 3.6 | 3.2 | 0.80 | Funbox, table |
| R2 | rail | 0 | 37.8 | n/a | 3.2 | 1.06 | Rail along the table, 0.26 above it |
| F3 | down-ramp | 0 | 41 | 3.6 | 3.8 | 0.80 | Funbox, down |
| L1 | ledge | -3.3 | 52 | 0.7 | 6 | 0.36 | Workshop bench grind |
| B2 | barrier | 2.4 | 53 | 2.2 | n/a | 0.32 | Hop on the right line |
| K3 | up-ramp | 1.9 | 59.5 | 2.8 | 4.0 | 0.95 | Biggest air, lands 66.6 to 71.1 in the bay |

## Ninth & Canal (downtown street)

A corner that is half finished: a bank, a building site, a railway bridge, a theatre and a plaza. Plan: `ninth-canal-plan.png`.

| ID | Type | x | z | width | length | height | Purpose |
|---|---|---|---|---|---|---|---|
| L1 | ledge | 3.2 | 8 | 0.7 | 7 | 0.36 | Bank steps ledge |
| K1 | up-ramp | -1.4 | 10 | 2.4 | 2.8 | 0.48 | Site plate over a kerb, lands 15.4 to 18.6 |
| B1 | barrier | -1.4 | 21 | 2.0 | n/a | 0.30 | Hop, 2.4 m after the longest landing |
| R1 | rail | 1.2 | 25 | n/a | 8 | 0.26 | Handrail grind |
| P1 | platform | -2.9 | 26.5 | 2.6 | 4.5 | 0.17 | Raised paving, manual pad |
| K2 | up-ramp | 2.2 | 39 | 2.6 | 3.6 | 0.74 | Launch past the theatre, lands 45.6 to 49.4 |
| B2 | barrier | -2.4 | 41 | 2.4 | n/a | 0.32 | Hop on the left line |
| L2 | ledge | -3.4 | 47 | 0.7 | 4 | 0.42 | Planter edge grind |
| D1 | up-ramp | 0 | 54 | 4.2 | 3.4 | 0.60 | Bank up to the plaza deck |
| D2 | platform | 0 | 57.4 | 4.2 | 4.0 | 0.60 | Plaza deck, drops off the far end |
| L3 | ledge | 2.05 | 57.4 | 0.3 | 4.0 | 0.86 | Hubba along the deck, 0.26 above it |

## What gameplay would need to add

`Park.swift` has up-ramps, barriers and one rail at x = 0. These layouts need five more things:

1. **A course per map.** `Park.ramps`, `Park.barriers` and `Park.rail` are fixed values today. A `Course` value picked before the run starts would do it.
2. **Rails with their own x, start, length and top.** At present every rail uses x = 0 and `Balance.length` / `Balance.top`.
3. **Platforms.** `Ride.ground` returns a flat height over the footprint. The rider rolls off the end into the air. The front face needs the same treatment as a barrier unless an up-ramp feeds it.
4. **Down-ramps.** The same linear plane with a negative slope. The rider should stay attached when rolling from table to down-ramp.
5. **Ledges.** A grind along the edge nearest the rider, with the body solid from the side.

A smaller first step is possible: items 1 and 2 alone allow K1, K2, B1, R1, B2 and K3 in the Cold Store, and K1, B1, R1, K2 and B2 downtown.

## Suggested order

1. Gameplay agrees or changes the tables, then adds the numbers as data.
2. Gameplay tests it with plain boxes.
3. Art extends `Layout` in `Visuals/Course.swift` to read the new data. Ramps, barriers and rails already build from it. Platforms, down-ramps and ledges need new builders.
4. Art runs `Tools/align.swift` and rebakes the light.

Please don't move scenery to fit new obstacles. Scenery stays out of |x| 4.55 up to 3.4 m high, and `Tools/align.swift` checks that.
