# Combat HUD pass

UI/UX Pro Max was consulted at its pinned source revision. Target size, touch spacing, contrast, motion restraint, and meaningful labels informed the Godot implementation. Its web examples were not copied; the run retains deliberate lane swipes and taps. No runtime dependency was added.

- **Incoming:** “ENEMY AHEAD” on an opaque ink surface, with gold chevrons beside a visible threat.
- **Ready:** the bottom cue tells players to tap in Swipe mode or swipe in Thumb/Tilt. The enemy marker switches to mint brackets. Wording and shape, not color alone, distinguish states.
- **Priority:** combat text and markers yield to tutorial and portal instructions. Hit effects no longer cover the road center. The cue never captures input.
- **Buttons:** stable bottom thumb zones, a vector Pause icon with an accessible name, and a separate Attack fallback. Targets are at least 112 logical design units; actual Android scaling and TalkBack still need device confirmation. Fixed controls retain safe-area padding.

Verify with the existing Godot binary after import:

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/combat_hud.gd
godot --headless --path . --fixed-fps 60 --script res://tests/late_run_controls.gd
godot --headless --path . --fixed-fps 60 --script res://tests/late_run_lab.gd
godot --headless --path . --fixed-fps 60 --script res://tests/gameplay_navigation.gd
```

The capture fixture renders two actual in-game combat states. It is not a physical Android test.
