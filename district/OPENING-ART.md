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

## Weather on the opening corner

The diner has two separate local effects. Condensation originates at the vent
in the lid, thins as it rises and curls toward the opening. It stays present
when the outdoor rain stops. Eleven distinct drainage points at the awning
lip produce gravity-stretched drops and matching expanding paving impacts.
The same rain intensity that drives the district's storm drives these local
drops; both drops and impacts disappear in dry weather. Each effect uses a
small instanced mesh; neither registers a new light, adds a collider or bakes
as shelter. The broad rain and existing roof atlas still own shelter behavior.

Use the actual viewport with `--fixed-fps 60 -- --wugang-smoke`, and
`--script res://district/tests/diner_steam_frames.gd` or
`--script res://district/tests/runoff_frames.gd` before the argument separator.
Set `WUGANG_DINER_STEAM_FRAMES` or `WUGANG_RUNOFF_FRAMES` to a private absolute
output directory. These fixtures capture the shipping environment and fixed
phases of the actual shader; they report bounded pixel changes where the
effects originate, not performance. The runoff fixture temporarily mutes only
other weather draw layers for the controlled comparisons. Its context frame
restores the rest of the storm.

## Parked scooters

Both parked scooters use one original generated model with distinct paint.
The tires enclose hollow spokes, the front fork and rear transmission are
separate modeled forms, and fender, seat, lenses, grips and stand retain their
silhouettes when seen from the sidewalk. The single material reads per-vertex
material classes; mesh LODs retain the major silhouette and wheels. Their
original transforms and walkable collision footprints are unchanged.

From the main checkout, `district/tests/scooter_geometry.gd` checks world
pavement contact, collision bounds, winding, usable open spokes, and all three
native mesh detail levels. With a native viewport and `-- --wugang-smoke`, use
`district/tests/scooter_views.gd` for the same player-cam and staged close views
in rainy and neutral inspection light.
