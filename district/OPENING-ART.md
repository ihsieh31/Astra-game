# Opening district art pass

The diner is the first facade intended to withstand both the playing camera and
a sidewalk close-up. Keep the path to the time clock, existing entrance and
original room dimensions. Continue the layered approach beyond this facade:
structural opening, material returns, usable sidewalk, occupied interior,
fixtures that have visible mounts, and restrained local lighting. Graphics
checks are independent of input/quest correctness.

* The counter aperture is part of the facade mesh and collision layout. Its
  visible sill and lintel remain collidable; a shallow barrier recessed inside
  separates the service area from standing space. Shelves, the cooktop and
  plates now have actual depth. Grain follows the counter boards, not the camera.
* The three diner lanterns share a profile mesh; the paper lights from within
  with filtered cloth and seam detail. The shades do not add per-lantern lights.
* Paint from the original marks is evaluated flush with the asphalt so wear,
  wheel paths and standing water alter one surface and cannot create floating
  white edges. Centre dashes and crosswalk positions remain in their old places.

Use the normal entry point for play and `tests/visual_capture.gd` for retail
camera comparisons. Use `district/tests/opening_refit_frames.gd` for same-camera
sidewalk close-ups on a native display, duplicating the harness into the
unmodified checkout for A/B. Its second lighting condition is inspection only,
not a new gameplay time-of-day. `district/tests/opening_geometry.gd` checks
dimensions, reusable shade orientation and facade collision independently.
