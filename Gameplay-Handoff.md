# Slip 10 gameplay integration

Use the Slip10 folder. build.sh includes Explore.swift, FeedbackEngine.swift and PracticeScene.swift. Run bash test.sh for a pure simulation check. Keep a separate preview identity. Avoid replacing the main app.

## Map contract

- Ride.arena is present for Free Skate on both spot types and Score Attack. Arena.id matches Venue.rawValue (0 Quay, 1 Slipway, 2 Cold Store, 3 Downtown). School, Time Trial, the attract mode and menus retain the linear renderer.
- Arena.radius is 32 metres. The board starts at (0, −22), facing increasing z. Ride.bearing is in radians, with positive angles turning right. Direction is (sin(bearing), cos(bearing)). Ride.heading is the deck's trick rotation. Ride.odometer measures travel when roaming. Screen and scene coordinates have different signs. SceneKit uses (x, elevation, −z).
- Arena.features holds centred oriented boxes in metres. Feature.angle is clockwise from increasing z. Ramps start low at local −length/2 and rise toward +length/2. Deck tops are rideable. Blocks are clearance obstacles. Rails accept either direction. Use SkateMaterial for the surface enum. The existing graphics project already defines Surface.
- Arena.secrets holds three wheel centres. Ride.found stores collected indices by venue, saved in Free Skate. Score Attack uses a fresh set and no wheel points.
- In Slip.swift replace the temporary PracticeScene once the full scene handles both heading and camera. Do not apply bearing twice. For now PracticeScene hides world.street during free roam, suppresses the V9 lane props, renders obstacle geometry and rotates the chase camera after Stage.frame. The temporary map makes no changes in Visuals or UI.

## Rails and feedback

- Approach straight for a 50-50. At an angle above about 24 degrees to the rail, an ollie becomes a slide. A late twist past about 40 degrees, or I before landing, also selects a slide. A normal tail or nose pop from a locked rail exits it. The default dismount veers right. Correct left to exit left. The camera follows travel, including reverse rail entries.
- Ride.slideArmed, railIndex, balance.move, balance.error, terrain and incline are available for overlays. FeedbackEngine.sample returns a discrete pulse. The shell still owns initial impact taps, the global haptics toggle and focus checks. Avoid doubling those cues. Reset the engine on pause or restart.
- The V9 spot sheet still depicts the old straight lane in this mechanics build. Use Arena.features for the V10 plan. Use horizontal distance or speed to count travel, never a difference of z alone.
