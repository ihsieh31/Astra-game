# Static district batch tradeoff

We compared the game at e32ec87 with two source snapshots differing only in
the district's spatial chunk extents: 14×14 m and 21×25 m. On a private native
GL Compatibility / llvmpipe display, we ran original → larger → larger →
original, 640×360, 24 sampled post-draw intervals per existing scene camera
per run. Timing includes world/render-loop load, with warmup/readback
reported separately by the lab.

| View | Original draw calls | Larger bins | Original primitives | Larger bins |
|---|---:|---:|---:|---:|
| Dense street | 1937 both runs | 1753 both runs | 290357 | 305537 |
| Quay | 679–680 | 699–701 | 171067–171275 | 174239–174591 |

The downtown change saves 184 draw submissions (9.5%) and submits 5.2% more
primitives. The quay costs about 3% more submissions. This is a rendering
structure decision; street p50 varied 177–227 ms in the old runs and 192–205
ms in the new ones, so there is no claim of an across-the-board speedup.
Lighting/materials/collider geometry are unchanged. The two staged windows
were inspected from actual screenshots; weather/traffic settled at slightly
different time values. The numbers are not target-hardware FPS and are not
transferable to another render resolution or advanced lighting configuration.
