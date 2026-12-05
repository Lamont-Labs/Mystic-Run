# Late Run Lab

From **Modes → Late Run Lab** choose Knight or Gargoyle and Swipe, Thumb, or Tilt. Start at the 1,200 m point of Endless, locked to 24 m/s for up to 60 seconds. Retry repeats the same seeded obstacles and uses the same setup. Change Test Setup lets you vary one option for a fair comparison.

The lab skips the tutorial, doesn't generate secret gates, and doesn't touch journal records, best runs, treasures, XP or saved settings. Normal controls are restored when leaving the lab. The ordinary game keeps its existing speed ramp. Swipe steering and the corrected gap grace window are included; Tilt and Thumb retain side-swipe attacks.

The finish card reports time and hits taken. It is not a latency or device-performance meter. Doom from a gap still stops the run; a brief exit from the hazard resets the grace window.

## Verify

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script res://tests/late_run_lab.gd
godot --headless --path . --fixed-fps 60 --script res://tests/late_run_controls.gd
godot --headless --path . --fixed-fps 60 --script res://tests/replay_late_run_lab.gd -- --character=knight
godot --headless --path . --fixed-fps 60 --script res://tests/replay_late_run_lab.gd -- --character=gargoyle
```

On Android, compare the same Knight run with Thumb and Swipe, then repeat the same control with Gargoyle. Note if a death followed a missed swipe, a cue appearing late, a character covering the road, or slow frames. Desktop checks don't establish touch feel, hardware sensor response, or frame pacing on a Galaxy S23.
