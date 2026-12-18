# 鹽花線 / Saltflower line

After the four original harbor instruments are stamped, walk east along the quay. The short wooden finger at **(20.34, −69.10)** leads directly to the walkable center of the No. 07 mail tender. Standing on the deck is safe before the stamps are complete. There is no invisible travel trigger: press **E / controller X** aboard to depart. Look around during the 18-second crossing. After a soft parallel approach, walk off on the right to reach Saltflower Islet. Board the same ship for the return trip; exit on the left in Wugang. The existing passport replay lives at a separate location.

On the island, navigate to the small instrument in front of the beacon. Hold **E/X** to rotate its arm, then release when the indicated reading is within ±9° of the target. The three bearings are 048°, 216°, and 307°. An early release preserves the current arm angle for another try. Each correct bearing restores an approach lamp; all three restore the Fresnel optic. You may return without finishing. The reward is a change in the world, not a fabricated currency.

## Isolation and ownership
* `passage.gd` holds the stop state and moves the actual tender on a cubic path with eased dock tangents. It keeps the player's original local foothold, suspending steering through the player controller's narrow `set_carried(bool)` interface; the normal camera stays live. The previous harbor story is read-only.
* `tender.gd` and `saltflower.gd` construct independent original meshes, details and colliders. `naval_art.gd` batches repeated castings per material; the watertight hull shell is separately lofted. `finish.gdshader` gives selected close surfaces scale-aware finishes that move with the geometry.
* Only the completed optical restoration persists, in `user://saltflower_optic.cfg`. Sleep, unfinished readings and interrupted crossings intentionally restart at the harbor, without altering the old passport. A lost footing next to the island/landing recovers at the near public apron.
* The close-range machinery loop and bronze bell are deterministic original sound assets; regenerate with `python crossing/audio/synthesize.py`. The Traditional Chinese typeface is a renamed OFL subset of Noto Sans CJK TC; license and reproducible subset recipe are in `type/`. No external 3D assets.

## Checks
From the project root, `bash tests/run.sh` copies the project into a disposable data home, imports it and runs the original and crossing suites. The crossing fixtures instantiate the actual shipping scene and walk it with input events and physics. No player-position override or save editing is used by the round-trip test. It covers pre-unlock denial; a genuine passport awarded by the older harbor-route fixture; two voyages; camera response and passenger restraint; lens miss/recovery and three successful settings; separate-process reload. Generated input is not a physical controller or GPU measurement.

`crossing/tests/visual.gd` is a **separate** optional visual inspection fixture. Use an isolated home with the two legitimately completed saves, an absolute existing `WUGANG_CAPTURE_DIR`, and a real rendering display; run with `--resolution 900x520 --fixed-fps 30 --script res://crossing/tests/visual.gd -- --wugang-smoke`. It stages camera positions for comparison and samples an actual passage. The snapshots are not proof that the walking route passed.

## The last boat's report

Restoring the three bearings does not automatically accept another job. Tap E/X again at the finished dial if you want to carry the signed lamp report. Its carbon copy disappears from the brass clip. Walk back to the No. 07 tender, ride to Wugang and leave it on the left. Follow the street south through the weigh yard and cross the blue East Tally gate; the blue night-mail box is on the seaward side of the apron.

The crossing owns the report in the existing optical checkpoint. A legacy restored optic with no dispatch field offers a copy; carrying and filing replace the checkpoint only after a successful temporary write and rename. A restart returns the player to Wugang with the right status. The optional pier observes the public status/signal, and requests filing after a local interaction. It never edits the optical file or changes the old four-instrument passport.
