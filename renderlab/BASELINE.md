# First native qualifying run

Internal art QA on scene commit `90e6ffd` plus the render probe, not a release benchmark. Godot 4.8 official, X11, Debian Mesa 25.0.7, software driver llvmpipe (LLVM 19.1.7, 256 bits); no physical GPU. Frozen game+probe fingerprint: `5f8dd899f0a925a9f3f4023644727f688a4757f242b579adeeecb1665f6da238`. This predates the ferry and portrait additions. The source was reconstructed from the commit plus the frozen probe, and independently matched the archive fingerprint.

All six images were real 480×270 viewport captures, two staged views of the running scene in each mode. Direction, position and resolution match; rain and moving residents do not match pixel for pixel. Eight post-draw warmup frames per view, then 12 timed intervals in each. Entries below are p50 / nearest-rank p95 application post-draw intervals, milliseconds. With 12 samples, p95 is the largest sample.

| Tier | Market arcade | Ferry landing |
| --- | ---: | ---: |
| GL compatibility (OpenGL 4.5) | 144.64 / 177.26 | 65.12 / 74.63 |
| Forward+ (Vulkan 1.4.305, authored environment) | 104.49 / 122.29 | 61.15 / 104.45 |
| Forward+, optional Harbor environment | 120.16 / 3495.88 | 75.04 / 82.12 |

Native logs had no missing resources, script or shader errors. The GL X11 driver warned that it could not change VSync, so cross-backend timings are not a controlled throughput comparison. The Harbor arcade sample had a real multi-second spike; do not smooth it out or assume its cause. Images showed readable signs and the same composition in both Forward+ modes, without blown lamps or a black sky. These results establish real renderer compatibility. Retain the default GL profile; use a separately verified physical device and a longer run for frame-budget or quality-routing decisions.

The source archive, separate log, PNGs and raw timing arrays were used for validation. The repository stores the small report and repeatable scripts rather than bundling hardware/driver binaries or previous screenshots. The run wrapper now performs the source gate both before and after a run and records warmup/readback time separately. Use a fresh per-mode output directory when repeating.

## Integrated ferry and portrait: `37c299d`

Repeated on a fresh archive of the full game with its new courier portrait, ferry geometry and shipping `--harbor-look` hook. Cold Godot import passed. Same Mesa/CPU device, 480×270, 8 warmup + **60 sampled intervals per view**. The six PNGs, native logs and all 360 raw intervals satisfy the comparison gates. Game+probe source fingerprint: `66c58a00ed0f754ef71340c50a9d939f6d36f34d0e135de33c7e9f50ad8e74cd`.

| Tier | Market p50 / p95 ms | Landing p50 / p95 ms |
| --- | ---: | ---: |
| GL | 135.47 / 157.60 | 73.43 / 89.68 |
| Forward+ | 95.17 / 106.73 | 57.28 / 79.78 |
| Harbor look | 121.50 / 235.31 | 78.56 / 111.17 |

Cold market warmup itself took 39.0 s (GL), 142.3 s (Forward+) and 138.5 s (Harbor) on this CPU. After its eight warmup frames, Harbor still had a single market interval of **6425.35 ms**; p95 masks that event. None of this isolates the cause or measures hardware GPU performance. Readback itself was 0.51–1.62 ms per captured frame in this fixture. The CPU cost and cold spikes support leaving the optional look opt-in, not choosing it automatically. Visual review of all six screenshots found a legible cyan landing sign, retained player/street contrast, and a warmer reflection on the market asphalt in both Forward+ shots than in GL. The difference between plain Forward+ and Harbor on these particular views is subtle; this is not evidence of photorealism.

The running environment flags were all false (GL, Forward+) and all true (Harbor). A separate native Vulkan launch loaded the actual production main scene, checked its environment **without installing any effect from the probe** and logged `WUGANG_PRODUCTION_ENTRY_LOOK true`. The current timing harness also checks the game's own marker before testing idempotence, so bypassing the production launcher cannot turn a missing feature into a pass.
