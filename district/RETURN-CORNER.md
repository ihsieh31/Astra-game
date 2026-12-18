# South weigh yard

Walk south from the ferry road across its old end at Z=27. The ice exchange is on the west side; two walkable inclines at X=8.0 and X=14.8 lead to a shared sheltered deck on the east. The northern route and starting orientation are unchanged. The lookout's retaining wall separates the playable yard from the terraced town behind it. No traversability is claimed for the distant roofs and ridgelines.

The yard uses the district's existing colliders, localized lights and spatial art batches. The distant town renders via its own material/mesh batches, with fixed seeded house placement and a pair of contour-meshed mountain ridges; it has no per-frame behavior or distant collision bodies. The hill windows include lit, shuttered, framed and sheltered variants with projecting balconies.

After ordinary Godot 4.8 import, from the project root:

    godot --headless --script res://district/tests/traversal.gd
    godot --headless --fixed-fps 60 --script res://district/tests/return_walk.gd -- --wugang-smoke

The second check follows a complete, physically walked loop from the real spawn using keyboard input. It verifies full-ramp support, landing height and return, not just ray hits. For the repeatable reverse-street evidence use the `courier` angle of the project's existing `res://tests/visual_capture.gd` on an actual graphics display; do not confuse headless output with a render.

The east retaining wall opens only between Z=30 and Z=35. From the main road, turn east at the lighted EAST TALLY sign, follow the painted arrows to the gap, and cross onto the working pier. The west sidewall and both east flanks are still physical; the old lookout loop remains intact. `district/tests/traversal.gd` tests the opening and both solid flanks; `district/tests/east_gate_visual.gd` makes two optional eye-height shots on a native display (`WUGANG_GATE_CAPTURE` is an absolute output directory). The shipping route test lives with the new pier module.
