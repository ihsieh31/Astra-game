# Sidewalk rounds

Three residents work separate shop-side segments: Lin closes the market with a ten-panel oilcloth umbrella and woven basket; Chen checks fishing nets in a work apron, carrying a clipboard; Su waits for the last ferry, wearing a field cap and strap bag. These are original parametric designs, not scans or imported character assets.

1 metre = 1 engine unit. Each resident has a physical body, a waist-level obstacle fan, a forward player clearance envelope and momentary braking hysteresis. A resident yields to approaching players and resumes after they clear. A solid obstruction that persists closes the current segment; the resident turns and walks to the last available waypoint instead of stepping through it. This is an authored sidewalk routine, not citywide pathfinding. Walking into a stationary resident still gives normal physical contact.

Layered rainwear, cuffs, small sewn fittings and facial features share a vertex-painted surface per rigid joint. The three outfits currently draw 11, 10 and 10 visible segmented meshes before renderer passes; this is not a whole-scene draw-call count. Boots alternate a distance-locked stance and smooth forward swing. Head turns and breathing continue while waiting.

Run within Godot 4.8 from the game directory:

```sh
godot --headless --fixed-fps 60 --script res://neighbors/tests/sidewalk_walk.gd -- --wugang-smoke
```

Tests measure both real boot transforms, ground contact and pace; check three round trips, an actual W/S approach, stopping, release and blocked-route reversal. To capture the three actual integrated resident closeups on a real renderer, set WUGANG_NEIGHBORS_CAPTURES to an absolute private output folder and run res://neighbors/tests/portrait.gd with the same user flag. No physical device frame rate is implied by these tests.
