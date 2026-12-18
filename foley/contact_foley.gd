extends Node3D
## Trigger on a moving boot's return to its real supporting surface, not on a timer.
## The collision owner/body can supply foley_surface for new surfaces. Old road
## assets share one unnamed physics body, so they have a bounded district map.
signal boot_contact(foot: StringName, surface: StringName, kind: StringName, at: Vector3, strength: float, clip: String)
const BANK = preload("res://foley/bank.gd")
const SURFACES := [&"asphalt", &"paving", &"timber", &"concrete"]

var _body: CharacterBody3D
var _boots: Array[Node3D] = []
var _armed := [false, false]
var _cooldowns := [0.0, 0.0]
var _last_body_position := Vector3.ZERO
var _was_grounded := false
var _min_fall_speed := 0.0
var _airtime := 0.0
var _settle := 0.0
var _voices: Array[AudioStreamPlayer3D] = []
var _voice_index := 0
var _rng := RandomNumberGenerator.new()
var _last_clip: Dictionary = {}
var _previous_gap := [0.0,0.0]

func _ready() -> void:
	# The body updates movement and both boots before we inspect contacts.
	process_physics_priority = 15
	_rng.seed = 0x70696572
	if AudioServer.get_driver_name() != "Dummy":
		for i in 4:
			var p := AudioStreamPlayer3D.new()
			p.name = "SoleVoice%d" % i
			p.max_distance = 22.0
			p.unit_size = 4.0 # third-person camera sits about 3.6m away
			p.max_db = -0.5
			add_child(p)
			_voices.append(p)
	_bind()

func _bind() -> void:
	_body = get_tree().get_first_node_in_group("player") as CharacterBody3D
	_boots.clear()
	if not is_instance_valid(_body): return
	for n in ["BootL","BootR"]:
		var boot := _body.find_child(n,true,false) as Node3D
		if boot == null:
			_body = null
			_boots.clear()
			return
		_boots.append(boot)
	_reset()

func _reset() -> void:
	_armed = [false, false]
	_cooldowns = [0.0, 0.0]
	_previous_gap = [0.0, 0.0]
	_was_grounded = _body.is_on_floor()
	_min_fall_speed = 0.0
	_airtime = 0.0
	_settle = 0.12
	_last_body_position = _body.global_position

func _physics_process(dt: float) -> void:
	if not is_instance_valid(_body):
		_bind()
		return
	if _body.has_method("is_carried") and _body.call("is_carried"):
		_reset()
		return
	var pos := _body.global_position
	if pos.distance_squared_to(_last_body_position) > 2.25:
		# Manual recovery/scene relocation is not an impact.
		_reset()
		return
	_last_body_position = pos
	var grounded := _body.is_on_floor()
	if _settle > 0.0:
		_settle -= dt
		_was_grounded = grounded
		return
	if not grounded:
		_airtime += dt
		_min_fall_speed = minf(_min_fall_speed, _body.get_real_velocity().y)
		_armed = [false,false]
		_was_grounded = false
		return
	var velocity := _body.get_real_velocity()
	var speed := Vector2(velocity.x,velocity.z).length()
	if not _was_grounded and _airtime > 0.08 and _min_fall_speed < -1.7:
		# One load-bearing landing, not two steps or two simultaneous thumps.
		var lower := 0 if _boots[0].global_position.y < _boots[1].global_position.y else 1
		var hit := _ground(_boots[lower].global_position)
		if not hit.is_empty():
			_emit(lower, hit, &"land", clampf(-_min_fall_speed/7.5,0.28,1.0))
		_cooldowns = [0.125,0.125]
		_armed = [false,false]
	_was_grounded = true
	_airtime = 0.0
	_min_fall_speed = 0.0
	for j in 2:
		_cooldowns[j] = maxf(0.0,_cooldowns[j]-dt)
		if speed < 0.32:
			_armed[j] = false
			continue
		var point := _boots[j].global_position
		var hit := _ground(point)
		if hit.is_empty():
			_armed[j] = false
			continue
		var floor_pt: Vector3 = hit.position
		# Ellipsoidal sole under the actual posed ankle; mirrors its authored
		# contact shape. A 2–3 cm body-to-floor clearance is normal in the rig.
		var pitch := _boots[j].rotation.x
		var cs := cos(pitch)
		var sn := sin(pitch)
		var support := sqrt(pow(0.023*cs,2)+pow(0.1515*sn,2)) +0.076*cs-0.069*sn
		var gap := point.y - floor_pt.y - support
		if gap >= 0.072: _armed[j] = true
		elif bool(_armed[j]) and gap <= 0.038 and gap <= float(_previous_gap[j])+0.002 and float(_cooldowns[j])<=0.0:
			_emit(j,hit,&"step",clampf((speed-0.3)/5.0,0.08,1.0))
			_armed[j] = false
			_cooldowns[j] = 0.14
		_previous_gap[j] = gap

func _ground(point: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP*0.08, point - Vector3.UP*0.61,1,[_body.get_rid()])
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and (hit.normal as Vector3).y < 0.58: return {}
	return hit

func _surface(hit: Dictionary) -> StringName:
	var obj := hit.collider as CollisionObject3D
	if obj:
		var owner := obj.shape_owner_get_owner(obj.shape_find_owner(int(hit.shape)))
		for source in [owner,obj]:
			if is_instance_valid(source) and source.has_meta(&"foley_surface"):
				var tag := StringName(str(source.get_meta(&"foley_surface")))
				if tag in SURFACES: return tag
	var at: Vector3 = hit.position
	if absf(at.x) <= 6.51 and at.z <= -68.12 and at.z >= -72.28: return &"timber"
	if at.z < -68.19: return &"concrete"
	if at.z >= -69.0 and at.z <= 27.0 and absf(at.x)<5.53: return &"asphalt"
	return &"paving"

func _emit(j: int, hit: Dictionary, kind: StringName, strength: float) -> void:
	var material := _surface(hit)
	var group := "%s_%s" % [material,kind]
	var count := 2 if kind == &"land" else 3
	var take := _rng.randi_range(0,count-1)
	if _last_clip.get(group,-1) == take: take = (take+1)%count
	_last_clip[group] = take
	var key := "%s_%d" % [group,take]
	var at: Vector3 = hit.position
	boot_contact.emit(&"L" if j==0 else &"R",material,kind,at,strength,key)
	if _voices.is_empty(): return
	var p := _voices[_voice_index]
	_voice_index=(_voice_index+1)%_voices.size()
	p.stop()
	p.stream = BANK.CLIPS[key]
	p.global_position = at + Vector3.UP*0.035
	p.pitch_scale = _rng.randf_range(0.947,1.045) * (0.94 if kind == &"land" else lerpf(1.025,0.97,strength))
	p.volume_db = lerpf(-9.2,-3.8,strength) if kind == &"step" else lerpf(-7.4,-2.3,strength)
	p.play()
