# Inset opaque wall cores

**Disabled by default.** To enable this experimental path for one launch,
append `-- --wall-cores` after Godot engine arguments (or pass the user flag
to the exported game). Closing and launching normally restores the default.
No user preferences are written, no proxies are created by default, and the
viewport is not touched on a normal launch.

The opted-in street has fourteen conservative CPU occluders on the measured source
(`bcb34d2`). Each is inset 12.5 cm on **all** six faces of a large authored
solid BoxMesh. We select only ordinary opaque, backface-culled materials or
the specific undisplaced opaque tile shader. No standalone collision-only
box, storefront opening, actor, lamp, effect, road shader or transparent
surface is promoted to an occluder. The original visible geometry, instance
transforms, materials, lights, shadow flags and colliders are unedited.
This is conservative occlusion culling, not a distance fade or hidden LOD.

**Native fixed-clock acceptance.** Godot 4.8, Mesa 25.0.7 llvmpipe GL
Compatibility, 640×360, default wet retail scene and normal player camera.
Three independent launches: uncull → cull → uncull with the same keys/physics
ticks. The same nine viewports matched bit-for-bit in all RGB channels;
position, grounding and roof shelter matched at every checkpoint. This is a
sample, not a claim about every camera angle or renderer.

| Playing camera | Draws off → on | Submitted primitives off → on |
|---|---:|---:|
| Spawn | 1502 → 1502 | 510217 → 510217 |
| Canopy | 1550 → 1519 | 473067 → 468247 |
| Clear canopy | 1466 → 1431 | 491807 → 485703 |
| Walk | 1448 → 1394 | 484459 → 474161 |
| Sprint | 1386 → 1341 | 486439 → 481525 |
| Brake | 1374 → 1326 | 485809 → 470575 |
| After pivot | 1447 → 1421 | 454723 → 452557 |
| Ramp | 1388 → 1383 | 497723 → 497277 |
| Lookout | 1450 → 1387 | 510251 → 500293 |

**Live, normal-clock cross-check.** The existing native renderlab (same
renderer/resolution, 10 post-draw intervals per shot) gave street 1787 →
1760 draws / 607041 → 604821 primitives; quay 678 → 678 / 261087 → 261087.
This run did **not** demonstrate lower frame times. The measured paired p50s
were actually *longer*: street 306.87 → 338.862 ms; quay 157.215 →
161.294 ms. This was software rendering on shared CPUs, not a causal
hardware speed test. Unchanged sampled pixels and lower submissions alone
are not a reason to enable this by default. Test on the target before changing
the default; old-PC 4K/120 is not established.

**Reproduce.** Use a clean imported copy on an authorized local display.
Use a fresh, empty save directory; compare the same binary and content.
Run the following native capture with no trial flag, with `--wall-cores`
after `--submission-audit`, then without it again, using new output paths.
All other arguments must remain identical.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
WUGANG_WALK_REEL=/absolute/output/off godot --path /path/to/game \
  --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 \
  --resolution 640x360 --script res://district/tests/opening_walk_reel.gd \
  -- --wugang-smoke --submission-audit
```

Compare every decoded PNG and nine named records in route.json at the same
ticks. Use the regular native renderlab for wall-time measurements; a fixed
clock only reproduces workload. CPU culling is not free.
