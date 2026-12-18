# 西防波堤・潮位觀測所 | West Breakwater Recording House

An original, walkable municipal tide station on the west side of Wugang's
existing ferry apron. From the main street, take the **west** opening in
the quay (opposite the tender). Follow the short railed spur, then turn
toward the glazed reading gallery. The fictional overnight chart and
two moving pen-register drums are environmental storytelling, not another
quest or a real tide forecast.

- Main component: `res://landmark/landmark.tscn`, mounted at its authored
  origin (−33, 0, −77.5). One existing shader is shared with the district
  so the small inlet meets its water. No baseline rails, mission targets,
  crossing docks or return-yard objects are moved.
- Geometry: chamfered formwork, tapered stilling well/lit lantern, three
  sawtooth roofs with fitted ventilation blades, fluted panes with real
  instruments behind them, drain, enamel staff, valves, chart and dial.
  `fabrication.gd` bakes static pieces by finish, separate from simple
  collision shapes. The paper wraps around two independent slowly rotating
  cylinders. No external runtime service, model download, or display font.
- `art/make_*.py` regenerate the concrete/metal detail atlas, chart and ink
  traces locally with Pillow/NumPy. Only the resulting PNGs are needed at
  runtime. The typeface is a subset of Noto Sans CJK TC; attribution and the
  SIL Open Font License are in `type/OFL.txt`. Gallery text is Traditional
  Chinese with English station identifiers.
- Regression from normal spawn, using physical WASD/sprint events, checks
  the real gate, gallery slab, back wall, water-edge rail and return:
  `godot --headless --fixed-fps 60 --path . --script res://landmark/tests/roundtrip.gd -- --wugang-smoke`.
- Real rendering: run `landmark/tests/visual.gd` with a graphical renderer
  and `WUGANG_CAPTURE_DIR` set to an absolute private directory. The four
  frames use the shipping third-person player/camera; staging these poses
  is separate from the unteleported traversal test. No frame-time or
  target-hardware performance is inferred from screenshots.

### Material layers at the recorder

The original 256×256 linear aggregate atlas stores two height slopes, graded
stone colour and casting-pore coverage; art/make_aggregate.py regenerates it.
Mip-filtered grain, discontinuous formwork seams, tie recesses and sill drips
are anchored in metres. The landing retains standing water in expansion cuts
and near the slotted drain; it darkens the exposed aggregate and smooths its
surface while the sheltered floor stays matte. The retained_water parameter
scales the static post-rain film, not a fluid simulation or live rain sensor.
Actual light sources shade the rippled window normal without a screen copy.

tests/finishes.gd captures four frozen eye-height views in the shipping level.
Set WUGANG_FINISH_DIR to an existing absolute private directory on the real
renderer. WUGANG_FINISH_PROBE=1 also compares the same paving at zero film
and normal film under matched light/camera, outdoors and in the dry gallery.
This is a material diagnostic, not a physical playthrough or FPS benchmark.
