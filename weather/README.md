# 霧港 / Weather

`weather.tscn` is an instanced world scene, not an autoload. Instantiate it once
near the origin, outside the player or UI scene. The environment includes an
original overcast sky, fog, a diffuse overcast key, GPU-driven precipitation and
an original seamless stereo ambience file.

- **Light:** Cool overcast key and restrained ambient fill leave room for warm
  market bulbs and utility fixtures to do the scene's local lighting. The sky
  is static so it does not need to rebake reflections while the player moves.
- **Rain:** A deterministic instanced field draws streaks facing the current
  camera and visually stable in world space. Particle origins move down and
  downwind, with distance fades. Streaks are not collision simulations. Their
  world-space positions are masked against a height atlas of the actual static
  architecture. Rain continues outside windows and under the open sky at the
  docks, through the channel and on Saltflower. A broad, slow-moving rain band
  changes the exposed streak density gently (by modulating their opacity).
- **Basin surface:** The shared world-space water material combines filtered wind-wave slopes, reflected overcast fill and near-camera droplet rings. The weather scene publishes the same rain intensity used by the precipitation field; this does not change the water height or simulate force.
- **Street impact:** The lower field adds short expanding specular-looking
  rings. It does not alter surface roughness, physics, collision, or movement.
  The field presently follows the district's straight central street, X ≈ ±4 m
  and Z −69 to +46 m. Exposed side streets or non-planar roads will need
  world-space regions or a collision-derived rain mask.
- **Audio:** `harbor_rain.ogg` is a 16-second stereo loop at 32 kHz. The
  source uses periodic seeded frequency-domain noise plus circular drip events
  and low ferry engine tones. It's original; no third-party recordings.
  Rebuild with Python, NumPy and ffmpeg using `python3 synthesize_ambience.py`.
  The game itself has no Python or ffmpeg dependency.

`set_rain_intensity(amount)` changes opacity/audio gain, clamped from 0 to 1.
Zero disables both transparent fields and basin droplet rings, leaving wind swell and a low harbor ambience.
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
