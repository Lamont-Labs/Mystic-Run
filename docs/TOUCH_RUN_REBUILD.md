# Mystic Run rebuild: first playable slice

This branch targets the actual run loop, not only the Late Run Lab. It retains the three heroes, missions, abilities, journal, and package/signing setup. The existing published Build 2013 is unchanged.

- Swipe left/right to change one lane, up to jump, down to slide. Tap the playfield to attack; the Strike button is also available. A released swipe, drift back to the touch origin, hold, canceled gesture, or second pointer cannot trigger a stray tap. Existing profiles on the old Tilt default move to Swipe; Thumb stays unchanged. Tilt and Thumb remain optional in Settings.
- Lane changes carry lateral velocity through a quick reversal rather than restarting their easing curve.
- Runs use skinned 3D character rigs rather than pose-swapping gameplay cutouts. The illustrated character menus stay intact. Sprint, directional lean, upper-body attacks, jump and slide blend at runtime; jump uses a clamped clip through the flight.
- Road pieces bind to fixed world stations so the visible stretch keeps its nodes and mesh identities when an offscreen piece recycles. Late Run Lab now initializes its scenery at 1,200 m during the countdown instead of briefly drawing the start of the course.
- After two introductory phrases, each 96 m block adds an optional fight or obstacle alongside an open reward lane. It never adds a second hazard at that station. The next phrase starts at least 14 m after the extra encounter.

## Verify

```sh
godot --headless --path . --editor --import --quit
for test in runner_controls late_run_controls touch_run_lookahead late_run_lab rig_motion fluid_world gameplay_navigation adventure; do
  godot --headless --path . --fixed-fps 60 --script "res://tests/${test}.gd" || exit $?
done
for runner in knight gargoyle; do
  godot --headless --path . --fixed-fps 60 --script res://tests/replay_late_run_lab.gd -- --character="$runner" || exit $?
done
```

Desktop checks do not establish Android frame pacing, perceptual animation quality, or real touch comfort. Next acceptance gate: play on Android with each runner, review footing and contact frames, look for skyline faults through biome transitions, and tune encounter rhythm from short and late runs before calling the rebuild complete.
