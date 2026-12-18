extends Node3D
## Residents stay on three authored sidewalk segments, leaving story/traffic lanes clear.
const RESIDENT := preload("res://neighbors/resident.gd")
const ROUNDS := [
	{"name":"Lin_MarketClosing","style":0,"pace":1.06,"length":1.18,"points":[Vector2(6.57,14.60),Vector2(6.58,7.4),Vector2(6.68,4.70)],"wait":[4.7,.32,3.1]},
	{"name":"Chen_NetMender","style":1,"pace":.89,"length":1.04,"points":[Vector2(-6.62,-31.8),Vector2(-6.76,-36.),Vector2(-6.65,-45.2)],"wait":[3.2,1.6,5.4]},
	{"name":"Su_FerryPassenger","style":2,"pace":1.23,"length":1.24,"points":[Vector2(8.75,-64.2),Vector2(9.55,-67.1),Vector2(9.15,-70.8)],"wait":[6.4,.5,4.1]},
]
func _ready()->void:
	for spec in ROUNDS:
		var figure := RESIDENT.new()
		figure.name=spec.name
		figure.configure(spec)
		add_child(figure)
