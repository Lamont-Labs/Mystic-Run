# Stormhold rendering benchmark (one playable section)

This is a fidelity proof on the Castle Heights approach, not an overhaul of every biome or a new Android release. Two actual Godot renders use the same Knight, route station, camera and obstacle fixtures. No change to the input, obstacle, jump, progression, Android package or signing contract.

Changes: an original off-the-road storm skyline backdrop, physical cut-stone arches/pillars, procedural stone roughness and seams, color-separated key/fill lighting, and a metallic Knight finish. The prior cape shader inadvertently had its intended animated vertex statements inside a line comment; the new material restores hem movement while respecting reduced motion and replaces flat gold color with textured thread. The Knight mesh and rig are unchanged. The skyline is a 2D background layer; the road, masonry, hazards and character are live 3D.

Asset provenance: original text-to-image generated environment matte, made for this project with no third-party reference image. Reduced to a 1536 × 1024 JPEG for runtime. It is used as a distant environmental surface, not passed off as a gameplay screenshot.

Reproduce: import in Godot 4.7.2, then run `tools/render_preview.py --godot "$(command -v godot)" --output proof --resolution 720x1280 --script res://tests/preview_stormhold.gd` with Xvfb (or the supported dummy Xorg option). Proof measures the image, not mobile frame pacing. Next: character model proportions, materials and animation poses; then carry the validated bar to forest, rift, menus and the remaining game.
