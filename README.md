# Slip

Fingerboard skateboarding on your Mac trackpad. You need an Apple silicon Mac (M1 or newer) with macOS 14 or later and a trackpad.

[Download Slip for Mac](https://github.com/mehtadata-ai/slip/releases/latest/download/Slip.dmg), open it and drag V10.5 SLIP to Applications. The app is not notarised by Apple, so macOS blocks it the first time. Open System Settings > Privacy & Security, scroll down and choose Open Anyway.

## Try a line

1. Press Space, choose Skate, then Park Free Skate in The Slipway. Press Down to reach Light and Map, Return to cycle a choice, then Up to return to the modes.
2. Lift your fingers and place two down at your natural angle. Hold a small shift to curve around. Neutral goes straight. Lift to coast to a stop. Tap a third finger to push or press G.
3. Ride straight over the first orange ramp. Flick the front finger sideways after takeoff. Approach the centre rail and ollie at the mint stripes. Go straight for a 50-50 or press I before landing to try a boardslide. You can also approach diagonally or twist both fingers on descent.
4. Balance for a metre. Flick outward along the tail to pop off and then flick across for a flip. Press Space for a keyboard pop. Land with both fingers back. Try the same rail from the opposite end.
5. Find three orange wheels near the perimeter. Progress saves by location in Free Skate. Score Attack resets the wheels and runs for one minute. Try Cold Store for wood and Ninth & Canal for paving. H toggles haptics and 0 mutes the sound.
6. B opens the trick book, D shows tracking, Escape pauses, and R restarts. U switches between park and street. Skate School and Time Trial retain their lane layouts.

## Trackpad

Start with the pointer inside the game. Lift your fingers, then rest exactly two on the pad at your natural angle. The deck aligns to the two touches. The finger nearer the screen becomes the nose, with the left finger chosen for a level grip. Press F while grounded to swap the ends if needed. Both difficulties roll automatically. Lift one finger to coast. Replace it to establish a new neutral angle.

Shift both fingers left or right and hold to steer. You can also rotate the line between your fingers. Return to the starting position to drive straight. The board recalibrates at landing and when you replace a finger.

## Balance practice

While rolling with two fingers, tap W for a manual or O for a nose manual. Shift both fingers a little against the white marker. Return toward neutral as it recenters. Tap W or O to set down, lift a finger to coast out, or pop straight into another trick. You need at least one metre to add points. Balance tricks keep the combo alive. Falling loses unbanked points.

In Skate School, I cycles between 50-50, boardslide and rails off. Each change starts a new run. R restarts the same drill. Stay centered, ollie at the cue, and keep both fingers on the board for the descent. Land on the rail without a flip or spin. The selected drill aligns the board automatically. Balance until the end or lift a finger for an early exit. W and O are disabled in races. Ordinary lessons and free skate retain the original course.

## Flight and landing

Flick outward faster to pop higher. Jump height ranges from about 0.43 to 0.98 metres and airtime from 0.60 to 0.89 simulation seconds. Speed and finger spacing influence rotation. A longer sweep still selects a double or a 360. Forward and sideways momentum carry into the jump.

Assisted mode helps catch a turning deck near touchdown with both fingers down. Expert (M) requires a catch for flips and shove-its. After your flick, lift one finger and return it around the apex or during descent. Hold both down while CATCH ARMED is shown. CAUGHT confirms the catch. If the board is badly under-rotated the catch may never engage. Ollies and nollies without spin do not require a catch.

Clean landings earn full points. Rough landings halve that trick’s points and cost speed. A missed Expert catch, bad rotation or midair ledge strike causes a bail. Banked points survive. Allow about half a second of simulation time before retrying.

## Skate School

Skate School defaults to Kickflip practice at 0.55× on a clear lane. Switch lessons with J and K. Follow the lower-left cue and read the feedback after landing. Directions are relative to the nose. Press S for normal speed. Slow motion stretches airtime and the combo timer. Your physical flick still needs to be quick.

Press Y to replay up to the last 3.5 seconds of active practice at 55% of recorded speed. Press Y again to return early. The board and touch positions replay together. Replays stay in memory and never award points. Use Y soon after a trick. Starting a fresh run clears the recording.

The minus and equals keys adjust pop sensitivity. The bracket keys adjust flick sensitivity. Higher values require less movement. Settings apply in every mode and persist on this Mac. Return both to 100% for defaults.

B shows the 18 core discoveries. Late versions count toward the base trick. J and K select lessons on the ground. L switches School and free skate. T toggles the time trial. M switches difficulty. R resets the run. These resets preserve discoveries and sensitivity.

D toggles the tracking HUD. Blue marks the front finger and orange marks the rear. The HUD layout changes with 1, 2 and 3.

## Trick book

Press B for the trick book. On the ground, flick R outward along the tail to ollie or flick F outward along the nose to nollie. A short motion about 5.4% of the pad height in 0.1 seconds is enough in Assisted. Hold the other finger steady. **Pop before every sideways trick below.** While the orange countdown runs, flick one or both fingers across the deck. Read arrows relative to the nose, as if you were looking up the board from the tail. A wide flick covers just over a fifth of the pad width.

| Trick | Rear finger | Front finger |
| --- | --- | --- |
| Ollie | ↓ | Hold |
| Nollie | Hold | ↑ |
| Kickflip / Heelflip | Hold | → / ← |
| Backside / Frontside shove-it | → / ← | Hold |
| Varial flip | → | → |
| Hardflip | ← | → |
| Inward heelflip | → | ← |
| Varial heelflip | ← | ← |
| Tre flip | Wide → | → |
| Laser flip | Wide ← | ← |
| 360 inward heelflip | Wide → | ← |
| 360 hardflip | Wide ← | → |

Widen the front flick for a double flip. Start with a nollie for nose variations. Delay the second input until just before the apex for a late trick.

Land consecutive tricks before the combo bar expires. The bar pauses during a jump. Switch up tricks for a variety bonus. Clear orange ledges for 300 more points. Clipping one loses the pending combo. Coast until the bar runs out to bank points.

## Keys

Escape pauses and releases the pointer. P resumes. Command-Q quits. R resets. H toggles haptics. M switches between Assisted and Expert. Expert rolls faster, needs sharper flicks and gives you 1.6 seconds between tricks instead of 2.6. T switches to a 10-gate time trial with three seconds per missed gate.

For keyboard testing, Up rolls straight, Left and Right hold a carve and Down coasts. Space pops, N nollies, Z/X flip and C/V scoop. Press Space again on descent to request a catch.

## Building from source

Run `bash build.sh` from this folder with Xcode or its Command Line Tools installed. The merged game uses Slip.swift, Park.swift, UI, Visuals and the gameplay files. The script tests gameplay, compiles the game, embeds the assets and signs the local build. The download above already contains the built app. The board choices change appearance only.

## Charge and Focus

Normal pops still work. Hold A or a trackpad click while riding. Flick outward when the charge marker reaches the target zone (0.58–0.77 seconds), or release and flick within 0.24 seconds. A perfect pop adds 100 style points on a clean landing. Use A if macOS intercepts the click.

Build Flow with varied clean tricks and smooth alternating turns. Press E at 20 Flow to toggle 0.38× Focus. It costs 20 per real second. The race clock remains at normal speed. Focus-assisted jumps cannot refill Flow. Rough landings cost 8 Flow and bails cost 25.
