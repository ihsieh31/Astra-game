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
  with filtered cloth and seam detail. Each downlight starts just below a
  ferrule and casts onto the blind, paving and passing actors. The café
  opals use their mesh coordinates to position shadowed lamps. Street
  surfaces are drawn in 12 m sections to keep per-mesh light lists local
  in Compatibility. Their continuous collision boxes are unchanged.
  See the [title-to-ferry lighting check](../weather/README.md#opening-lighting-check).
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

## Night Tea streetfront

The upper row uses genuine recessed tiled returns through an ochre lime
wall, separate jade-painted frames, shadowed backs and half-open shutters.
Plaster is spatially shaded in metres with grain bandwidth fading to avoid
distance aliasing. The original upper collision remains continuous, since
the upper floor has no public path. Neutral inspection and rainy eye-level
views use the same architectural mesh.

The two grade-level display openings have actual masonry sides and lintels,
cedar shelves, celadon and clay pieces, small fittings and local lighting.
The display windows and the existing shutter retain the original closed
collision; the tea doorway is unchanged. The display shop and the separate
playable south-yard brewing interaction remain independent.

Run `district/tests/tea_upper_views.gd` with a native viewport,
`--fixed-fps 60 -- --wugang-smoke` and an absolute `WUGANG_TEA_VIEWS`
directory. It walks with the real retail camera, then captures fixed
street, upper-close and display viewpoints in wet and neutral light.

## Fisherman's Lamp café

The opposite café has an actual 3.46 m interior with three open window bays,
a recessed doorway, a fitted coffee counter, original copper lever press,
grounded seating, and a shaped awning. The street remains traversable and
the sill, mullions and structure continue to collide. The roof atlas was
regenerated from these combined elevations so it follows actual geometry.

`district/tests/cafe_geometry.gd` validates open sightlines and solid fixture
and doorway limits from the running game. Use `district/tests/cafe_views.gd`
for matched wet and neutral views of the passing angle, counter and tables.

## Opening street paving

The actual raised sidewalk uses staggered slate courses with metre-scale
joints; the curb uses a separate granite course. Tile-to-tile mineral
variation, mortar, wear and close normal relief replace the old evenly
spaced decorative lines. Geometry and collision heights are unchanged.
Wetting reads the same roof-height texture as the game's eaves and actual
rain intensity. Covered slabs keep a drier core while the exposed curb
darkens and grows smoother; the small gutter-bound runoff term can still
reach the edge of sheltered pavement.

`district/tests/paving_views.gd` captures the real follow camera and same
night-light dry/wet inspection crop. Use native Godot with
`--fixed-fps 60 -- --wugang-smoke` and absolute `WUGANG_PAVING_VIEWS`.
It hides only the unrelated rain draws for the controlled comparison and also
takes a wet street view and a neutral detail view.

## Hardware store row

The forwarding hardware shop uses mineral brick, structural piers, actual
recessed tool and parts displays, a separate center shutter and a small door
visor. This is an architectural replacement, not a color swap over the old
flat storefront. The original walk boundary and RNG stream are retained.
The regenerated roof atlas removes only the replaced oversized overhang.

Use `district/tests/hardware_geometry.gd` to exercise the installed collision
and modeled bays in the actual main scene. `district/tests/hardware_views.gd`
captures matching rainy and neutral street and detail views.
