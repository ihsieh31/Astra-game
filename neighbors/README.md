# Sidewalk rounds

Three residents work separate shop-side segments: Lin closes the market with a ten-panel oilcloth umbrella and woven basket; Chen checks fishing nets in a work apron, carrying a clipboard; Su waits for the last ferry, wearing a field cap and strap bag. These are original parametric designs, not scans or imported character assets.

1 metre = 1 engine unit. Each resident has a physical body, a waist-level obstacle fan, a forward player clearance envelope and momentary braking hysteresis. A resident yields to approaching players and resumes after they clear. A solid obstruction that persists closes the current segment; the resident turns and walks to the last available waypoint instead of stepping through it. This is an authored sidewalk routine, not citywide pathfinding. Walking into a stationary resident still gives normal physical contact.

Layered rainwear, cuffs, small sewn fittings and facial features share a vertex-painted surface per rigid joint. The three outfits currently draw 11, 10 and 10 visible segmented meshes before renderer passes; this is not a whole-scene draw-call count. Boots alternate a distance-locked stance and smooth forward swing. Head turns and breathing continue while waiting.

Run within Godot 4.8 from the game directory:

```sh
godot --headless --fixed-fps 60 --script res://neighbors/tests/sidewalk_walk.gd -- --wugang-smoke
```

Tests measure both real boot transforms, ground contact and pace; check three round trips, an actual W/S approach, stopping, release and blocked-route reversal. To capture the three actual integrated resident closeups on a real renderer, set WUGANG_NEIGHBORS_CAPTURES to an absolute private output folder and run res://neighbors/tests/portrait.gd with the same user flag. No physical device frame rate is implied by these tests.

### Resident stance and continuous tailoring

Each stance foot retains an anchor in world space while the body turns and
transfers weight. Swing releases to a predicted step and rolls through heel,
flat contact and toe off without changing the capsule, route planner or
yield rules. The coat and basket carrier use connected sleeve cuts, and the
umbrella uses a curved fabric canopy and shaped ribs instead of flat facets.

The main test series runs `neighbors/tests/resident_weight.gd` against real
entry input and actual joint positions. `neighbors/tests/crossing_reel.gd`
records matched native actor-perspective and close detail frames; it is a
visual diagnostic, not a frame-rate benchmark.

The lower cloth uses a continuous cut across each knee, with a common
seat seam and a rotation-bisector support over each anatomical hinge.
The stretch pose follows the existing solved joints and takes no part
in root motion or path decisions. The `street_cloth.gd` fixture checks
deformed knee widths, seat closure and boot reach on the real scene.
