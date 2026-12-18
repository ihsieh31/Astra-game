# 夜班茶室 / Second Steep
A tiny night-shift tea shop in the south weigh yard. Walk into the yard south of spawn; look west for the teal and brick-red tea window. Its door faces east around world (-17.4, 0, 31.8). Enter the open door and approach the counter. Press E / controller X to brew; wait for the kettle to tip, then press again to collect a tea slip. Three short original notes rotate across successive cups. Leaving mid-brew leaves the cup waiting. This is a free optional interaction independent of the ferry route; local tea count deliberately resets when restarting the whole session.

The scene owns the closed room collision, open door, explicitly tagged paving floor, timer, contextual local sign and the kettle animation. Stationary surfaces use batches; the kettle body, bowls, lamp shades and spout are original procedural turned profiles. The fluid stays between the moving spout and cup, while the wash of steam is a small pair of crossed translucent strips. The menu/prompt is a physical, readable sign, not a new global HUD.

Type: NightCounterTC is a renamed subset of Noto Sans CJK TC Bold (`type/OFL.txt`). All scene geometry and materials are authored here. No external models or raw game assets.

Validation in the mounted main scene:
```sh
godot --headless --fixed-fps 60 --script res://market/tests/walk.gd -- --wugang-smoke
```
The test walks from spawn, enters the real body-height opening using keys, verifies the tagged floor, brews with E, cannot double-collect while holding E, takes the note with controller X, hits the counter collider and walks back. The separate `market/tests/visual.gd` writes staged views through the gameplay camera with a native graphic display and absolute `WUGANG_CAPTURE_DIR`; it is not used to claim traversal.
