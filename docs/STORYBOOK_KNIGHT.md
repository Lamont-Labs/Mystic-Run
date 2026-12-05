# Storybook Knight geometry pass

The owner-approved art direction is the open-faced, blue-and-gold Knight with red swept crest and cloak from their illustrated front/rear lineup. This is a new sculpting pass on the **painted-animation** branch. It does not carry over the Stormhold realism or closed helmet.

The geometry changes reshape cheeks and jaw, lids, nose, brows, and helmet edges. Painted blush/cool jaw tones and new iris placement give the eye and expression a clearer read. Blue segmented plates at the shoulders, forearms, waist and boots replace inflated shapes while retaining the equipment, cape and rig. The roster now uses the same live Knight mesh as the run; the other two runners retain their existing models and roster art.

Geometry verification: 21,646 triangles, below the existing 25,000 budget, one material surface, six live morph streams and the exact same 65-bone rest rig as Build 2015. Existing movement, controls, collision shapes, saves and signing are unchanged. The source generator rejects any meaningful rig drift, then pins tiny Blender serialization differences to the admitted rig before recording hashes.

To reproduce the visual proof after Godot import, use `tests/preview_storyknight.gd` for live model front/rear/expression and `tests/preview_painted_storybook.gd` for actual gameplay. The stage is not a separate image or a new APK. Model changes are specific to Knight; the Gargoyle and Witch need their own silhouette and acting passes.
