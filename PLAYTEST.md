# SLIP 10.5  /  Mac playtest

Apple silicon • macOS 14 or newer • built-in trackpad recommended

Unzip the whole folder and launch V10.5 SLIP.app. This is an ad hoc signed development build. If macOS blocks it, report the message to Jaiden. Keep your security settings intact. No account, server or external asset folders are needed.

## First five minutes

1. Choose Free Roam and a park. Rest two fingers at your natural angle. Shift them together to steer, tap a third finger to push, and lift to coast. Press D to show the board and finger positions if hidden.
2. Slide the rear finger quickly toward the tail to ollie. Flick the front finger sideways just after popping to flip. Try B for the trick book and R to retry.
3. Keep two fingers on the pad. Click down and vary the pressure. Watch PRESS under the board diagram. This measures one combined press after a primary click. If it stays at zero, report the Mac model and whether two-finger clicks normally open a context menu. Hold 8 to simulate 85% pressure. Press 9 to disable or restore pressure controls.
4. Compare a light turn with a loaded carve. At cruising speed, turn sharply with more than 67% pressure for a moment to slide. Ease up to regain grip. Press into an ollie to get more height. A press alone should never pop.
5. Jump onto a rail facing forward or arm a sideways slide with I. Aim for about 48% pressure to steady it. A hard press scrubs speed. Pop off before the end.
6. Try Expert with M. Catch a flip by lifting and returning a finger late in the jump, then squeeze just before landing. SOFT LAND means the squeeze registered. A rough landing costs less speed. Missed catches still bail.
7. Try a one-minute Score Attack. Listen for surface changes, the wheels going quiet in the air and the impact on landing. Press 0 for sound, H for haptics, Esc to pause. Look in Settings under Controls for sound level and pressure.

## Feedback

Send Jaiden the Mac model, macOS version, park, difficulty and what happened. Which gesture felt natural? Which one needed several tries? Did the pressure meter respond smoothly? Note any accidental slides, lost touches, late sounds, or distracting taps. A short screen recording with the board diagram visible helps reproduce problems.

## Performance overlay

Press the backtick key above Tab to hide or restore the panel. Readings refresh twice a second. FPS counts completed SceneKit render callbacks. The mean and P95 show the typical frame interval and the interval that 95% of frames stayed within. At 60 FPS the target is 16.7 ms, at 120 FPS it is 8.3 ms.

Render CPU measures time between the SceneKit render callbacks. Update covers the game loop and HUD. These can overlap and do not measure GPU execution. CPU is for the game process, where 100% means one fully occupied core. Memory is the app's physical footprint in MiB.

For a useful comparison, revisit each park after its initial load, skate the same line, and note the frame limit, graphics setting, FPS and P95 near any hitch.

If SceneKit has no timing samples available the panel explicitly labels display-link cadence in Hz and milliseconds per tick. This is the game update rate. The Render line shows the CPU time spent inside the SceneKit render callbacks when available.
