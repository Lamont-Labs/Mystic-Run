# Iron Vanguard: Knight mesh review

An authored geometry change on top of Stormhold, not a texture replacement. The closed sallet, shorter crest, angled shoulder lames, layered cuirass/waist and firm boot silhouette replace the prior round profile. The Knight preview uses the same live model as gameplay. Gargoyle and Witch are unchanged.

The export retains the exact original 65-bone rest rig, six facial/crest morph streams, one material surface and unchanged gameplay clearances. The existing face meshes and expressions remain under the cowl. The source generator reapplies the admitted rest values only after rejecting any structural or meaningful transform drift from the existing GLB. No new binaries sourced from third parties.

To reproduce from a normal repo checkout with the checked-in Knight GLB present, run Blender 4.3.2 in background on `tools/build_knight_asset.py`, then run `tools/verify_knight_glb.py --baseline <reference-Knight.glb>`. Render the live model with `res://tests/preview_iron_vanguard.gd` or the matched actual chase scene with `res://tests/preview_stormhold.gd`. Desktop visuals are not a physical phone test.
