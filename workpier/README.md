# 東棧理貨所 / East Tally

From the arrival street, follow the south weigh-yard's east gate onto the guarded trestle. The pier is open without finishing the ferry investigation. At the first scale, tap **E / controller X** to read the waybill. Match its destination to cold storage **A** or net gear **B**, walk to the corresponding dispatch pedestal and tap again. Readable text, matching freight shapes and the lit destination are independent of color.

The loaded trolley travels its track, lines up with the shutter and transfers the tray sideways onto the rollers. The ledger records it on arrival, then the empty trolley returns and presents the next order. The thermal chest and slatted basket, hatch covers, cork ring, receiving throats, wheelsets, inclined shed roof, quay hoist and moored ice carrier are original modeled geometry. Finishes reuse the recording house's locally authored aggregate and the district's harbor water. The apron and all its guard edges are physically walkable; the boat is scenery. A pair of spatial sources provides a short mechanical waybill stamp at the scale, a contact accent on delivery and a speed-dependent motor on the moving carriage. The mono PCM clips are synthesized offline from seeded filtered noise and partials, not recordings.

## Across the basin

Look east from the open apron. A green-gabled repair slip frames a steel cradle; a raised net loft shelters its loading apron. The ice house has three narrow gables and twin receiver tanks. Beyond it, the brick pump room, its banded exhaust stack and a stair tower end the row. The changing rooflines and the different occupied windows are visible across water in rain. The long sightline from Saltflower is deliberately softer in harbor haze.

`workshops.gd` builds the distant façades, working yard and tide-stained quay as three spatially culled static meshes. One opaque material reads the authored finish ID and variation from each vertex's UV2; the ten finishes share the existing aggregate map. Windows are geometry and emissive surfaces rather than extra lights. The bank is scenery beyond the walkable zone and uses no new physics or saved state.

## Integration and storage

- Mount `workpier.tscn` at its supplied transform exactly once. New visible node group: `east_tally`; overlay: `wugang_play_hud`; moving freight excluded from the static rain-occlusion bake.
- Yard gateway: world x=25.57, z=30..35. Service units sit at world x=41.75 (scale), 52.75 (A) and 61.75 (B). The clear foot route runs along z=32.5. The shed covers x=50,z=30.6; x=50,z=35.8 is open apron.
- Receipts live in `user://east_tally.cfg`, separate from story and ferry progression. A completed receipt increments once at full unload; restarting earlier reissues the uncompleted job. Signals: `inspected(destination)`, `consigned(destination, total)`. Destination 0 is A, 1 is B.
- The Noto Sans CJK TC glyph subset carries its upstream notice in `type/OFL.txt`. From a checkout with Debian's TTC and Python fontTools, run `python3 workpier/source/make_font.py` after changing a sign or the HUD copy. `python3 workpier/source/make_sounds.py` rebuilds the 22.05 kHz, 16-bit mono sources with NumPy.

## Checks

In a disposable XDG data directory, after Godot import:

    godot --path . --headless --fixed-fps 60 --script res://workpier/tests/roundtrip.gd -- --wugang-smoke
    godot --path . --headless --fixed-fps 60 --script res://workpier/tests/roundtrip.gd -- --wugang-smoke --workpier-reload

Both load the real game entry. The first uses only keyboard events through the player controller, from spawn to scale, both wrong/correct bays, guardrail and back. It checks physical carriage travel, sideways unload, rehoming, sound lifecycle and exactly two receipts. The second is a fresh process using the same disposable store.

For the separate acoustics fixture, use `WUGANG_MIX_SCRIPT=res://workpier/tests/spatial.gd bash foley/tests/mix.sh --wugang-smoke`. This stages listener positions in the real entry and taps E. The project runner creates an authenticated loopback-only PulseAudio null sink. The script samples just the two pier sources on an isolated stereo inspection bus. This can verify engine output, not speaker, headphone or target-device mix balance.

Native art views from the main entry (updated cameras stage a moving tray; they do not substitute for traversal):

    WUGANG_CAPTURE_DIR="$PWD/artifacts/workpier" ../toolchain/wugang-x11/display-run.sh \
      godot --path . --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility \
      --resolution 960x540 --fixed-fps 60 --script res://workpier/tests/capture.gd -- --wugang-smoke

The guarded access, working shed, traveling freight, moored carrier and ordinary in-game prompt are separate views. Software GL is not hardware performance evidence.

For the opposite shore, run `godot --headless --path . --script res://workpier/tests/bank_structure.gd -- --wugang-smoke` to validate batching, finish IDs, geometry, bounds and the geometry budget. The native `workpier/tests/bank_views.gd` uses the same display and capture invocation as above (replace the script path). It samples the mounted camera, two eye-level angles on the apron, and Saltflower landing, and prints observed per-frame draws and primitives. Compare identical cameras, renderer, weather and resolution.

## Optional overnight mail

The seaward night-mail box at local (22.25, 0, 3.92) is separate from the freight weighbridge. A courier who has restored the lens on Saltflower can collect the report on an additional tap, ride the tender back and press E/X at the blue box. The brass semaphore folds, the little receipt changes, and the next shift learns that the morning approach is lit. The paper and this receipt survive a restart, even if the return trip was interrupted. Freight remains playable without boarding the ferry; delivering the letter does not add a freight receipt.

The connected check `workpier/tests/night_mail.gd` is run in four processes against a disposable player profile by the main test runner: `--dispatch-empty` before the original route, then `--dispatch-carry`, `--dispatch-file`, and `--dispatch-reload` after the optic is legitimately restored. It walks the entire ferry-island-pier itinerary without moving the actor from the test. The separate `night_mail_visual.gd` inspects matched native-render views with an already earned checkpoint; a staged camera is not a traversal test.

Mail and freight use separate spatial voices. The mail fixture sends an actual crate, walks to the letter box, then files while the cargo unload stamp is still active: both sources must continue playing with their own position and pitch. Omitting or repeating the letter adds no freight to the ledger.
