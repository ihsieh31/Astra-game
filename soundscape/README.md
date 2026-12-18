# 霧港・近場聲音 / Listen near the work

The square is not another continuous ambient track. Walk into the west chart
gallery to hear the small double tooth of the register train. Outside the
glazing it recedes. At the east and Saltflower finger landings individual
swells slap and drain around the actual timber piles. At the night counter a
small thin pour begins **when the visible liquid ribbon starts**, not when the
player presses E; lifting the finished cup makes one short porcelain contact.
No extra fixed bell competes with the tender's own mooring cue. The stations
can be visited in any order and carry no new input, quest or persistent state.

- Five bounded mono 3D voices are panned/attenuated by the native listener.
  The two piers and gallery have independent clocks; when far away, the
  player does not wake ambient one-shots there. Three little variations are
  rotated per location. Entering the gallery fades from exterior attenuation;
  waves have a long gap after their tails. Scene pause suspends cadence and
  in-flight playback. Normal output follows the existing Master control.
- Positions use local transforms of the existing shop, chart house and pair
  of gangway timber piles. Integrators mount the scene once alongside those
  already instantiated modules and the player. Absent stations remain silent.
- Python + NumPy are needed only to regenerate: `python3 soundscape/source/forge.py`.
  Eight original 24 kHz mono PCM one-shots total 477,952 bytes. The forge uses
  seeded, shaped noise, damped partials, offsets and fitted transients; no
  recording or downloaded audio is used. Each file rebuilt with an identical
  SHA-256 on the reference environment. No synthesis during gameplay.

From a Godot-imported checkout, run:

    godot --headless --path . --fixed-fps 60 --script res://soundscape/tests/spatial.gd
    WUGANG_MIX_SCRIPT=res://soundscape/tests/spatial.gd bash foley/tests/mix.sh --retail-title

Both load the shipping main scene and operate its real title, tea interaction,
pause and resume. Independent **staged listener positions**, not a walking
route or a substitute for the separate walking tests, select each physical
location. The second command isolates just these voices on an inspection bus;
a temporary cookie-authenticated loopback PulseAudio sink tests stereo sides,
actual samples, settled silence, and suspension/resumption of an already
playing wave. In a quiet area an inactive inspection bus can return no frames;
the test also checks that no source was triggered. The bus-only measurement
does not certify headphone/speaker playback, psychoacoustic mix balance on a
target device, physical-controller input or runtime frame rate.
