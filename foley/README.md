# Boot contact foley

Mount `foley.tscn` once after the player. There is no step timer: the observer
looks at the boots *after* movement and pose evaluation, raycasts beneath each
ankle, compensates for the pitched sole, and detects its transition from swing
to supported stance with a hysteresis gap. Jumping generates one impact from
the body's measured fall speed, not one click per foot. Stationary feet,
teleports, initial placement and missing support stay silent. Low-speed or very
small scuffs deliberately do not sound like full-load foot contacts.

The twenty original 24 kHz mono PCM one-shots layer a struck heel, delayed
forefoot, damped surface resonators, grit and sparse seeded water droplets.
Walking on wet road, slate paving, timber loading apron and exposed pier
concrete produces different spectra, not the same clip at different pitches.
Three takes per normal step and two per landing are selected without immediate
repeats. Four short spatial voices preserve stereo position from the active
game camera. Master rain ambience and story sounds stay independent. No samples
are downloaded. Rebuild exactly with `python3 foley/source/forge.py`.
No Python is needed by the running game.

**Extending the sound map:** set StringName metadata `foley_surface` to
`asphalt`, `paving`, `timber` or `concrete` on the exact CollisionShape3D
(or body). A ray resolves the collider's shape owner first. The older route has
one combined collision body with no tags; a bounded map in `_surface` covers
only its known materials, otherwise defaults to paving. Preserve that fallback
when splitting/changing the street, or tag the new shapes. Only collision
layer 1 is walkable. There are no per-frame audio resources or timer nodes.

**Verification from imported project:**

```sh
godot --headless --fixed-fps 60 --path . --script res://foley/tests/contact_trace.gd -- --wugang-smoke
bash foley/tests/mix.sh
```

Trace loads the real game, matches physically posed ankles to collisions on
four surfaces, uses keyboard events for walking/sprinting/jumping and inspects
the actual selected waveforms. Relocation selects independent starting cases
and is explicitly required to be silent. Dummy audio never starts a playback
voice (there is still a contact trace). On Linux the optional second command
starts an ephemeral authenticated loopback-only PulseAudio null sink; it
exercises *actual stereo Godot 3D-mixer output* without a sound card. Rendering
numbers demonstrate a working spatial audio path, not subjective listening
quality, real speaker acoustics or headphone mastering. It requires a fresh
editable checkout already imported by Godot 4.8, PulseAudio/pactl and Python.
