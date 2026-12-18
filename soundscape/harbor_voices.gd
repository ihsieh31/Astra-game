extends Node3D
## Short, positional sources. No second rain bed, engine or departure bell.
signal sounded(cue: StringName, source: AudioStreamPlayer3D)
const WASH := [preload("res://soundscape/audio/wash_0.wav"), preload("res://soundscape/audio/wash_1.wav"), preload("res://soundscape/audio/wash_2.wav")]
const CLICK := [preload("res://soundscape/audio/escapement_0.wav"), preload("res://soundscape/audio/escapement_1.wav"), preload("res://soundscape/audio/escapement_2.wav")]
const POUR := preload("res://soundscape/audio/tea_ribbon.wav")
const CUP := preload("res://soundscape/audio/cup_foot.wav")
const WASH_GAPS := [4.73, 7.16, 5.38, 8.35, 5.82, 6.47, 4.92]
var actor: CharacterBody3D
var hall: Node3D
var escapement: AudioStreamPlayer3D
var porcelain: AudioStreamPlayer3D
var stream_sound: AudioStreamPlayer3D
var water: Array[AudioStreamPlayer3D] = []
var wash_wait := [1.05, 2.78]
var wash_count := [0, 4]
var tick_wait := .43
var tick_count := 0
var real_mixer := false

func _ready() -> void:
	real_mixer = AudioServer.get_driver_name() != "Dummy"
	process_physics_priority = 20
	call_deferred("_bind")

func _bind() -> void:
	actor = get_tree().get_first_node_in_group("player") as CharacterBody3D
	hall = get_tree().get_first_node_in_group("tide_recording_house") as Node3D
	if hall:
		escapement = _voice(&"ClockTrain", hall.to_global(Vector3(3.97,1.30,-1.22)), 12., -12.)
	var quay := get_tree().get_first_node_in_group("saltflower_crossing") as Node3D
	if quay:
		water.append(_voice(&"QuayPile", quay.to_global(Vector3(20.65,-.54,-69.88)), 16., -10.))
		water.append(_voice(&"IslandPile", quay.to_global(Vector3(66.32,-.54,-132.22)), 16., -10.))
	var shop := get_tree().get_first_node_in_group("night_tea") as Node3D
	if shop:
		var cup := shop.to_global(Vector3(-.24,1.31,-1.29))
		stream_sound = _voice(&"CupPour", cup, 9., -7.)
		porcelain = _voice(&"CupFoot", cup, 8., -13.)
		shop.connect("pour_started", _pour)
		shop.connect("cup_collected", _collect)

func _voice(label: StringName, p: Vector3, radius: float, gain: float) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.name = label
	v.max_distance = radius
	v.unit_size = 2.7
	v.volume_db = gain
	v.max_db = gain+2.
	v.attenuation_filter_cutoff_hz = 5700.
	add_child(v)
	v.global_position = p
	return v

func _physics_process(dt: float) -> void:
	if not is_instance_valid(actor): return
	var head := actor.global_position + Vector3.UP * 1.32
	for i in water.size():
		var voice := water[i]
		if head.distance_squared_to(voice.global_position) > 225.:
			wash_wait[i] = 1.05 if i==0 else 2.78
			continue
		wash_wait[i] -= dt
		if wash_wait[i] <= 0.:
			var n := int(wash_count[i])
			_strike(&"pile_wash", voice, WASH[n % WASH.size()])
			wash_wait[i] = WASH_GAPS[n % WASH_GAPS.size()]
			wash_count[i] = n+1
	if is_instance_valid(escapement):
		var p := hall.to_local(head)
		# Glazing cuts the tiny escapement sharply outside; soften the seam.
		var margin := minf(minf(p.x+5.34, 5.94-p.x), minf(p.z+4.62, 3.05-p.z))
		margin = minf(margin, minf(p.y,3.75-p.y))
		escapement.volume_db = -12. - 25.*(1.-smoothstep(-.38,.37,margin))
		if margin >= -.38 and head.distance_squared_to(escapement.global_position)<100.:
			tick_wait -= dt
			if tick_wait <= 0.:
				_strike(&"clock_train", escapement, CLICK[tick_count % CLICK.size()])
				tick_wait += 1.68
				tick_count += 1
		else:
			tick_wait = .43

func _pour(world_position: Vector3) -> void:
	stream_sound.global_position = world_position
	_strike(&"tea_pour", stream_sound, POUR)

func _collect(_number:int) -> void:
	_strike(&"cup_lift", porcelain, CUP)

func _strike(cue: StringName, v: AudioStreamPlayer3D, clip: AudioStream) -> void:
	v.stream = clip
	if real_mixer: v.play()
	sounded.emit(cue, v)
