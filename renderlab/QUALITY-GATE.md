# Harbor quality and motion/performance evidence

Status: protocol and offline analyzer verified. There is no target-PC result.

## Image and animation review

Compare the same scene build, route, renderer, weather, camera, and time.
Review the game with its real follow-camera on the exported entry build.
Stage one supplemental inspection pass under neutral light, rather than
evaluating character geometry through haze or exposure. Judge each axis on its
own; neither a smooth frame count nor a dramatic screenshot replaces the rest.

| Axis | Evidence to inspect in the opening slice |
| --- | --- |
| Character and landmarks | Real proportions, readable head/hand/boot silhouettes, overlapping construction and plausible thickness at grazing angles; seams and distinct skin, cloth, wet masonry, metal and glass at both gameplay distance and close range. |
| Light and weather | Specific fixtures have readable light and occlusion, reflections respect position, viewing angle and roughness; compare wet/dry, sheltered/exposed and dark-to-bright transitions without crushing blacks. |
| Animation | Normal-speed actual input for walking, running, stopping, turning, ascent and descent, and the first interaction. Check planted contacts, speed and weight transfer, and no flashing cloth intersections. Inspect reverse/slope/clothing frames separately. |
| Continuity | Perform the dockside task sequence, not just a stationary screenshot. No regressions in movement, shelter, access or game feedback. |

References are visual goals, not a numerical ranking. Separate published
gameplay and promotional camera angles. [Rockstar's media
gallery](https://www.rockstargames.com/VI/media/screenshots),
[Playground Games' PC graphics overview](https://forza.net/news/forza-horizon-5-pc-specs/),
[HoYoverse's character and animation discussion](https://genshin.hoyoverse.com/en/news/detail/8642)
and [Game Science's rendering interview](https://www.unrealengine.com/developer-interviews/black-myth-wukong-wows-with-ue5-early-access-visuals?lang=en)
are reference material, not sources of licensed game assets.

## Legacy PC native 4K / 120 challenge

Start with a high-end representative of the era, [Core
i7-6700K](https://www.intel.com/content/www/us/en/products/sku/88195/intel-core-i76700k-processor-8m-cache-up-to-4-20-ghz/specifications.html)
and [GeForce GTX 1080](https://www.nvidia.com/en-us/geforce/news/geforce-gtx-1080/).
A result there does not generalize to all 2015–2016 PCs. Use a connected
display at 4K and sufficient refresh, with the **shipping visual profile**,
3840×2160 output and internal 3D render dimensions; no software- or
driver-generated display frames, dynamic resolution, render scale below 1.0, or
removed lights/actors to improve the score. Keep compatibility, scaling modes
and frame-generation modes in separately labeled results. Motion interpolation
between actual physics states is not frame synthesis by a frame-generation
driver; retain raw OS display evidence either way.

Record hardware, graphics backend and driver, display mode, build hash,
quality profile and confirmed render settings with every run. Capture a
continuous sequence of 60+ seconds, repeated three times. Document route,
camera and checkpoints, including the dense opening street, shelter entry,
turns and dock approach. Report cold startup/stutters separately from
established runs. Report real app presents and display cadence, frame p50 /
p95 / p99, 1% low, severe hitches and worst location. Frame time target is
exactly 1000/120 ms (8.333… ms), not merely a peak FPS. Prioritize render CPU
vs GPU profiling before changing batching, visibility, lights or shaders.

On Windows capture the actual exported game, not the editor/launcher.
Use the [PresentMon console](https://github.com/GameTechDev/PresentMon/blob/main/README-ConsoleApplication.md)
with v1 metrics and display tracking:

```text
PresentMon.exe --process_id <game-pid> --v1_metrics --output_file run.csv --timed 75 --terminate_after_timed
python renderlab/presentmon_gate.py run.csv --pid <game-pid> --swap-chain <main-chain-from-csv>
```

Do not filter dropped rows or disable display tracking. If the tool does not
isolate the actual main game surface, the trace is not valid for acceptance.
Use separate captures for warm and cold tests. Keep raw traces in private
evidence. Check that the chosen PID and chain are the actual game, and validate
trace coverage and captures for the real route, GPU, settings and frame-generation
controls outside the CSV. Nearest-rank p99 and the reciprocal of the mean
duration of the slowest 1% are calculated separately. Exit code 0 only means
that the **CSV timing numbers** met the provisional gate (three outputs are
evaluated individually); 1 is a valid trace below target, 2 is unusable
evidence. A software-GL frame time, movie capture or analysis of synthetic
CSV input cannot qualify.
