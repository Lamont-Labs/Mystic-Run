# Mystic Run visual direction: 3D play, illustrated frames

The owner supplied a front-and-back concept sheet: confident open-faced Knight (blue/gold armor and red cape), compact jade Gargoyle (purple wing membranes), purple Witch (silver braid and teal staff). The concept art is the visual target, not a photoreal material or a black outline pass. The uploaded reference is not included in or republished by this branch.

This prototype starts from signed Build 2015. The separate Stormhold realism and Iron Vanguard closed-helmet trials are intentionally not merged. Gameplay remains lane-based 3D: same live skeletal rigs, collisions, camera, obstacles, input, progression and Aether Glide. The new actor shader builds broad hand-painted-looking bands, warm/lavender temperature shifts, and gentle colored edge shading without pre-rendered pose swaps. The Castle Heights matte painting is original generated background art, not used as a gameplay composite, and the road and runners are rendered 3D.

Scope: three live character material treatments and one representative Castle Heights art direction. The underlying models are not exact matches to the concept sheet; eventually the sculpted faces, wing/cloak silhouettes, authored animation posing, and the remaining biome and UI art must follow the same target.

Reproduce after import in Godot 4.7.2: render `res://tests/preview_painted_storybook.gd` at 720×1280 via `tools/render_preview.py`. It prepares the same course station and features for all three actual runners, and confirms that their live rigs are active. These captures demonstrate desktop rendering, not Android performance.
