# Dawnbridge mechanics experiment
A standalone Godot slice preserved for branch review, not part of Mystic Run's current Android build. This is the mechanics and procedural environment subset of the 24-hour refinement loop. The art direction did not pass review: the private reference-derived meshes, source images, renders and logs are not included. The public branch uses the procedural character and texture fallbacks. Do not use its look as the release target.

Open this directory as its own Godot 4 project. Swipe left/right to change lanes, swipe up to jump, down to slide, and tap to strike. The challenge is a finite authored route, not endless generation.

From this folder:
```sh
godot --headless --editor --import --quit --path .
godot --headless --path . --script res://tests/castle_slice.gd
```

This runs the actual prototype scene and verifies gestures, lane and timing behavior, reusable track and scenery, hazards, retry, and finish state. The optional private rig and capture evidence modes are not part of this handoff.
