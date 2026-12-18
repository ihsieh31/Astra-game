# 霧港 / Weather

`weather.tscn` is an instanced world scene, not an autoload. Instantiate it once
near the origin, outside the player or UI scene. The environment includes an
original overcast sky, fog, a diffuse overcast key, GPU-driven precipitation and
an original seamless stereo ambience file.

- **Light** — BlueHour uses the overcast sky for diffuse and reflected light.
  Its diffuse contribution blends with the authored cool fill. Local shadows
  come from the actual market, street and ferry fixtures. The default GL path
  uses direct specular and sky reflections. Forward+ with `--harbor-look`
  additionally samples on-screen geometry through the existing SSR pass.
- **Rain:** A deterministic instanced field draws streaks facing the current
  camera and visually stable in world space. Particle origins move down and
  downwind, with distance fades. Streaks are not collision simulations. Their
  world-space positions are masked against a height atlas of the actual static
  architecture. Rain continues outside windows and under the open sky at the
  docks, through the channel and on Saltflower. A broad, slow-moving rain band
  changes the exposed streak density gently (by modulating their opacity).
- **Basin surface:** The shared world-space water material combines filtered wind-wave slopes, reflected overcast fill and near-camera droplet rings. The weather scene publishes the same rain intensity used by the precipitation field; this does not change the water height or simulate force.
- **Street impact** — The asphalt and instanced impact shaders share
  `street_water.gdshaderinc`. Rain damps rough aggregate first. The low spots,
  wheel paths and gutters develop a smoother film with short moving facets.
  Drops use that same water level and the actual scene lights. The impact field
  follows the central street, X ≈ ±5 m and Z −69 to +46 m. The separate raised
  sidewalk shader samples the roof atlas to keep sheltered stone rough.
- **Audio:** `harbor_rain.ogg` is a 16-second stereo loop at 32 kHz. The
  source uses periodic seeded frequency-domain noise plus circular drip events
  and low ferry engine tones. It's original; no third-party recordings.
  Rebuild with Python, NumPy and ffmpeg using `python3 synthesize_ambience.py`.
  The game itself has no Python or ffmpeg dependency.

`set_rain_intensity(amount)` changes opacity/audio gain, clamped from 0 to 1.
Zero restores dry asphalt and disables both transparent fields and basin droplet rings, leaving wind swell and a low harbor ambience.
`ambient_audio_gain` at zero effectively mutes ambience; UI-level sound bus
owns the final volume if desired. A nine-point roof sample at the actor's ear,
refreshed at 10 Hz with a smooth fade, reduces the continuous rain bed by up to
7 dB under deep cover. Orbiting the camera does not alter that mix. Set `ripple_surface_height` in the scene
above the visual road plane before instantiation (default is Y +0.013 m).

The rain fields are visible meshes sized to a camera-local precipitation
envelope, so they work with a stationary or moving player camera without
per-drop nodes. Both weather shaders require a renderer, not just a
`--headless` launch, for visual acceptance.

### Smoke check

After the project has imported its resources, run from the project folder:

```sh
godot --headless --path . --script res://weather/tests/smoke.gd
```

On a display, omit `--headless` and optionally specify `--audio-driver Dummy`.
The displayed test toggles rain, verifies that it changes a nontrivial fraction
of actual framebuffer pixels without overwhelming the scene, then exits.

### Static rain shadow atlas

`roof_height.png` is linear 8-bit data, not a painted decal. Each 25 cm cell
stores the highest sufficiently broad static triangle overhead, up to 20 m.
The entire 144 × 204 m atlas compresses to a few kilobytes in source. One
nearest-sampled texture lookup per rain vertex replaces per-drop raycasts.
The raw height has ~8 cm vertical precision. Edges can deviate by one texel;
the exposed ground ripples still use the authored road strip. This is not wind
fluid simulation; no moving roofs (people, vehicles, or boats) are baked.

After changing district/market/landmark/island structures, run the versioned
builder **on a real native render backend** (the Dummy backend omits instance
transforms) and reimport the PNG. `WUGANG_ROOF_BAKE` selects a comparison
filename; without it the baker replaces the source atlas.

```sh
godot --path . --audio-driver Dummy --script res://weather/source/bake_roofs.gd
godot --headless --editor --import
godot --headless --path . --fixed-fps 60 --script res://weather/tests/shelter.gd -- --wugang-smoke
```

On the native display, the same shelter test additionally freezes world time,
then captures matched rain-off/off/on views in the actual level. It gates dry
interiors and precipitation on the exterior; screen output is optional via
`WUGANG_SHELTER_CAPTURES`. Neither gate certifies a hardware framerate.


### Opening lighting check

Use a private display, a fresh data home and a 1280×720 window. The test
presses Enter at the title and uses the actual camera and movement controls.
It visits the canopy, its edge, the open lane and the ferry. The original
nine-stop test turns back toward the overlook and remains a separate route.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
export WUGANG_EXPECT_RENDERER=gl_compatibility
export WUGANG_LIGHTING="$PWD/artifacts/lighting-gl"
godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 \
  --rendering-method "$WUGANG_EXPECT_RENDERER" --script res://weather/tests/opening_lighting.gd
export WUGANG_WALK_REEL="$PWD/artifacts/nine-gl"
godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 \
  --rendering-method "$WUGANG_EXPECT_RENDERER" --script res://district/tests/opening_walk_reel.gd -- --wugang-smoke
```

For the optional profile, set `WUGANG_EXPECT_RENDERER=forward_plus`, use new
output folders and add `--harbor-look` after the user-argument separator
(`--`) in each command. The lighting check rejects renderer fallback and
checks the production environment flags. Run the first command with
`-- --compare-only` and a copy of the same script on an older checkout to
capture the route without requiring the new fixtures.

The test reflects the counter bulb's position across the road plane and
projects it with the playing camera. It measures the proportion of samples
whose red channel changes by more than 8/255 when only that bulb's specular
component is removed. Wet and dry controls hide the unrelated precipitation
fields. A second comparison disables the diner lights, then just their
shadows, at a frozen physics tick. Inspect the PNGs and camera records in
`lighting.json` alongside these local checks. Fixed simulation ticks do
not measure hardware frame rates.
