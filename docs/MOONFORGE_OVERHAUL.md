# Mystic Run: The Moonforge Expeditions

A combined visual and gameplay overhaul. Existing runners, secrets, Journal progress, local settings and the Android package remain intact. This is not a production signer or workflow change.

## Presentation

- New opening, runner gallery, navigation, route catalog, settings, pause and results styling. Original brass/cyan sigil and portrait-scale launcher icon.
- Three original moonlit panoramas and three distinct sets of physical scenery; simplified road marks preserve the view ahead. Enemies use the live 3D rigs. Lower controls, health glyphs and combat feedback stay off the center road.
- One advance glyph per approaching lane: gold up for barriers, cyan down for overhead beams and an ember crack for gaps. Target shape and direction supplement color.

## Run feel

- Horizontal swipes change lanes, up jumps, down slides and tap attacks in the default controls. Jump trajectory and slide duration are normalized by speed to keep approximate track reach. A 60 Hz desktop fixture measured a ~16 m jump at both 18.5 m/s and 24 m/s.
- New encounter rhythms: vault for relics, alternate openings, or choose combat for extra relics. Seeded shuffles prevent adjacent repetitions. The layout planner protects at least one reachable route.
- Aether Glide is a real 72 m airborne section in regular Endless, starting at 315 m and recurring every 640 m. Steer between three elevated relic lines, then land back on the road. No ordinary obstacles or combat spend during the glide. Training, story missions, secret rooms and Late Run Lab do not enter it.

## Checks

Run Godot 4.7.2 editor import first. Then run `tests/moonforge_integration.gd`, `tests/aether_glide.gd`, `tests/combat_hud.gd`, `tests/encounter_rhythm.gd`, and the existing navigation, story, controls, fluid-world and late-run checks headless. The integration fixture also captures the hazard set and active glide using a rendering display. Keep phone feel, frame pacing and accessibility testing distinct from desktop evidence.
