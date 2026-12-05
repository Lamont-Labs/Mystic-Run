# Endless ride depth pass

Starting point: Android Build 2011 / main commit 4a16826. This is a gameplay presentation change; there are no save migrations, new collision objects, input changes, encounter changes or signing changes.

- The Endless route now has three visibly separated layers: roadside banners, woodland growth or broken pillars at world speed; the existing painted landmarks farther out; and slower haze below the deck.
- Castle stone walls, mossy Wilds shoulders and broken Ember parapets replace the shared gold-post silhouette. Paths keep their existing width, elevation and openings. Dark, narrow lava seams replace the old flat neon strip in Ember Ruins. Stone variation reduces identical tiles without adding cue-like decorative objects in the lanes.
- The lens and camera start in the live game's framing, so the end of the countdown does not zoom the view or lurch forward. Reduced Motion keeps a fixed lens, freezes cloth and suppresses atmospheric motion. Standard graphics omits haze and lowers the particle count.
- Atmospheric tint uses its own material and cannot recolor a shard. New prop and haze pools have 12 and 8 fixed slots. Practice and secret chambers keep their own presentation.

## Reproduce

```sh
godot --headless --path . --editor --import --quit
python3 tools/verify_core.py --godot "$(command -v godot)"
godot --headless --path . --script res://tests/fluid_world.gd
```

The visual review uses the actual Godot scene, Knight, the same automated inputs and the same seeded starts at 36, 420 and 804 m, not a mock-up. This is desktop-engine evidence, not a physical Android performance claim. Signed Android compatibility remains subject to the repository's release gate.
