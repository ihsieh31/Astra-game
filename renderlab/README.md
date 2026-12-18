# Harbor render lab
Use the shipping map and actual third-person camera to qualify rendering changes. The display, renderer and adapter are recorded at runtime. An engine fallback to the wrong renderer **fails**, even if a frame looks fine. No display is opened or exposed by this script.

## What the optional Harbor look changes
`look.gd` provides a bounded Forward+ look: contact-scale SSAO for ledges and coat folds, soft HDR glow above a threshold for fixtures, and 32-step screen-space wet reflections. It duplicates the scene's authored Environment, keeping the ordinary GL look untouched. Reflections can only follow on-screen geometry; the sky still provides the fallback. This is not global ray tracing. Applying twice does not stack effects.

## Repeat
Use an authorized local display, the official Godot 4.8 binary and a completely imported project checkout. Set `XDG_DATA_HOME` to a temporary directory, never the player's save directory. E.g. in Bash (output filenames must reside outside the project, or under ignored artifacts):
```bash
export XDG_DATA_HOME="$(mktemp -d)"
export WUGANG_PROJECT="$PWD"
export WUGANG_RESOLUTION=640x360 WUGANG_LAB_FRAMES=60
./renderlab/measure.sh gl "$PWD/artifacts/lab/gl"
./renderlab/measure.sh forward "$PWD/artifacts/lab/forward"
./renderlab/measure.sh harbor "$PWD/artifacts/lab/harbor"
```
Set `WUGANG_IMPORT_FIRST=1` for a disposable checkout requiring a clean import. Run the same commit/working tree for all three in sequence. `gl` is compatibility OpenGL; `forward` is standard Forward+ with authored lighting; `harbor` uses the same camera and Forward+ with the optional look. Use at least 60 frames, larger/longer and on representative physical hardware before tuning defaults or recommending a frame budget. The root project may remain GL by default.

The script operates on two *staged* views in the actual running entry scene, street and ferry landing. It waits through eight rendered frames per view. It then records one monotonic wall-clock interval per post-draw signal. The median and nearest-rank p95 describe complete application/render-loop pacing, **not isolated GPU timing nor monitor-presentation latency**. Frame readback, image save, importer, title screen and warmup are excluded from the interval samples. Character and weather continue as they do in a running scene, so the semi-stochastic details are not pixel identical between runs. Last-frame draw calls and primitives are diagnostic counters, not benchmarks. `--fixed-fps` and Movie Maker are intentionally incompatible. Timing output should be judged in context; it includes platform load, vsync/composition and possible shader compilation behavior.

On a Linux system with hardware Vulkan, use the native driver. For our private CPU check, we used Debian trixie's signed `InRelease`, verified with the system Debian archive keyring via `sqv --cleartext`, verified the SHA-256 of the amd64 repository index against it and verified the Mesa package against the index. Extracted only into a private toolchain tree; pointed `VK_DRIVER_FILES` at the lavapipe JSON whose library path resolves to that private binary. No boot/system graphics settings changed. Debian `mesa-vulkan-drivers` build 25.0.7-2+deb13u1 SHA-256: `caf2f7d296b7522efe74e40a74bce762a3ce84c33b53b5e54e1248ac2e0a13a5`. Software Vulkan is useful to check compatibility but it doesn't stand in for a discrete/Apple GPU or measure target frame rate. For the cloud fixture we reused a local-only Xvfb, per-run random Xauthority, checked listener addresses, and a required failed connection without its cookie.

References: [Godot 4.8 renderer feature matrix](https://docs.godotengine.org/en/4.8/tutorials/rendering/renderers.html) and [Debian's Mesa Vulkan driver package](https://packages.debian.org/trixie/mesa-vulkan-drivers).

For a three-way comparison on the same backend device, run `python3 renderlab/compare.py /absolute/output-parent`. Each run hashes authored Godot scripts, scenes, imports and common game assets before/after the measurement and refuses a changed tree. The comparison checks source fingerprints, view extents, runtime method, native logs, and quantiles against raw intervals. It refuses missing, stale, mismatched, or fallback runs rather than silently normalizing them. Software GL and Vulkan may report different *names* for the same physical device; investigate a mismatch rather than hand-editing identity fields.

The first measured comparison and its limits are recorded in [BASELINE.md](BASELINE.md).

For exported-game legacy hardware acceptance, use the separate
[quality and presentation gate](QUALITY-GATE.md). The lab's software adapter
and internal post-draw intervals cannot validate the native 4K/120 target.
Run the offline analyzer tests with
`python3 -m unittest discover -s renderlab -p 'test_*.py'`.
