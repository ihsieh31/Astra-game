# 港務 03 / Quay porter

A battery-powered dock porter carries strapped fish boxes to two loading stops.
All bodywork, driver, materials and animation are built locally; no network or
downloaded vehicle, character, sound or trademark is needed.

Mount `res://life/life.tscn` below the world root. It discovers the actual
`player` group. Pausing the tree pauses traffic. The electric tug is a solid
AnimatableBody3D on the same world layer as the curb; its movement never
applies engine impulses to the player. Both twin central lanes leave room for
the pedestrian shoulders as well as a narrow central passage on straight
segments. At either U-turn the carriageway crosses the median, so it predicts
and yields to walkers, decelerates, and delays restart. A player can still walk
into a *stationary* vehicle. The actor is not made ghostlike to make QA pass.

- 1.34 m turning radius, 2.20 m/s cruise, 1.12 m/s bend speed; wheel roll
  derives from distance, turn indication and brake lamps follow motion state.
- Cream rail, weathered teal enamel, glass, moving screen wiper, short mirrors,
  a locally-batched driver, strapping, cool boxes and original digits.
- Wipers, wheels and tail lamps animate without per-frame mesh construction.

Checks (Godot 4.8, from project root):
```sh
godot --headless --fixed-fps 60 --path . --script res://life/tests/traffic_smoke.gd
bash tests/run.sh
```
For the internal graphical inspection set `WUGANG_PORTER_PNG` to an absolute
PNG pathname and run `life/tests/vehicle_capture.gd` with a real display and
`-- --wugang-smoke`. It stages a three-quarter camera in the actual shipping
district, not an image generator or an FPS benchmark.
