# Late-run gameplay prototype

Baseline: signed Build 2012, source `1f58b619d1508af5e1f36fbd0819e7e7023ea811`. This is an experiment, not a release. Do not merge it on the strength of a desktop pass alone.

## References and what to borrow

- [SYBO's Subway Surfers listing](https://play.google.com/store/apps/details?id=com.kiloo.subwaysurf): use fast swipe navigation and recognizable obstacle roles as the control benchmark, not its UI, code or art.
- [Imangi's Temple Run 2](https://imangistudios.com/thegames/temple-run-2/): use clear action silhouettes and distinct route events as pacing references. Don't infer our reaction-time target from its marketing copy.
- [Unity's Trash Dash track manager](https://github.com/Unity-Technologies/EndlessRunnerSampleGame/blob/master/Assets/Scripts/Tracks/TrackManager.cs) and [input controller](https://github.com/Unity-Technologies/EndlessRunnerSampleGame/blob/master/Assets/Scripts/Characters/CharacterInputController.cs): reference material for track segments and how input relates to speed. No third-party code or artwork was imported. Godot, existing world art and permanent signing stay in place.

## What we reproduced in 2012

- An open-area left swipe in Endless at 1,200 m fires a strike and leaves the lane unchanged. The in-game death hint tells the player to tap to strike, but a normal tap does neither.
- Endless accelerates from 18.5 to 24 m/s. At full thumb-pad deflection and without reaction delay, travelling centre-to-centre across two lanes takes about 0.61 s or 14.7 m at top speed. The previous scripted character clears call game actions directly; they are not touch feel or Android latency tests.
- A gap's grace timer continues from its old value when the player briefly leaves the hazard. In a six-tick edge fixture (at 1,200 m, 24 m/s), two touches on different sides of a one-tick break are incorrectly combined and cause a fall. Continuous contact should still fail.
- In 24 seeds covering just the raw encounter director above 900 m, 500 distinct gap events had a worst terrain-only lip-visibility estimate of 1.30 s at 24 m/s. The fastest distinct hazard-row spacing was about 1.08 s. This is a sampled geometric bound, not visible-screen reactive time, and neither confirms nor rules out character occlusion, eyes-on-screen reaction, pose legibility, touch latency or phone performance.

## Prototype changes

- Settings → Steering → SWIPE: sideways swipes move one lane, up jumps and down slides. STRIKE replaces the thumb pad so combat remains separate. Tilt and Thumb retain their current behavior, and older profile values migrate as before. This mode is opt-in.
- Gaps reset their grace timer when the runner leaves the lane, clears the lip in the air or leaves the gap window. A continuous crossing at ground level still loses.
- Tutorial, menu and combat text reflect the active gesture. Character choice, powers, progression, art, Android package and signing are unchanged.

## How to verify

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/late_run_controls.gd
```

The desktop test starts at 1,200 m; it sends real viewport gestures for lane changes, jump and slide, clicks the actual Strike button, and verifies broken and continuous gap exposures. Existing navigation and motion suites provide backwards checks but not phone comfort.

## Next playable milestone

Make a fixed 60–90 second late-game route with all three characters and no start-up grind. Benchmark the same encounters in Swipe and the original controls at actual late speed on the Galaxy S23; use the same seed, graphics setting and motion setting. Record first readable cue to contact, accepted input to action, and death cause. Compare silhouette and ground contact for Knight and Gargoyle. Build directional cues and authored recovery spacing around measured shortfalls before tuning maximum speed or adding more scenery. A provisional acceptance target is 1.0 s of readable warning at top speed, a reachable escape from every forced pattern, and zero unclear failures in the scripted and hands-on replays.
