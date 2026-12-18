extends SceneTree
## Full actor/boots/world/inputs. Region jumps here only select independent
## starting points for surface tests; contact actions must still arise on foot.
var actor: CharacterBody3D
var mixer: Node
var events: Array[Dictionary] = []
var failed: Array[String] = []
var checks := 0
var phase_label := ""
var walk_steps := 0
var sprint_steps := 0
var summary := {}

func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	if paused:
		print("Need '-- --wugang-smoke' to exercise actual gameplay")
		quit(2)
		return
	actor = get_first_node_in_group("player")
	mixer = get_first_node_in_group("boot_foley")
	if not mixer:
		mixer = load("res://foley/foley.tscn").instantiate()
		current_scene.add_child(mixer)
	mixer.boot_contact.connect(_on_sound)
	await _frames(40)
	_ok(events.is_empty(), "spawn / stationary emits no sounds")
	_ok(AudioServer.get_driver_name() != "Dummy" or mixer.get("_voices").is_empty(),"Dummy driver does not allocate playing voices")
	phase_label="walk"
	await _relocate(Vector3(0,.13,20))
	_key(KEY_W,true)
	await _frames(132)
	_key(KEY_W,false)
	await _frames(32)
	var walk := _where("walk","step")
	walk_steps=walk.size()
	_validate_steps(walk,"asphalt",4)
	phase_label="sprint"
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	await _frames(132)
	_key(KEY_W,false)
	_key(KEY_SHIFT,false)
	await _frames(42)
	var sprint := _where("sprint","step")
	sprint_steps=sprint.size()
	_validate_steps(sprint,"asphalt",6)
	_ok(sprint_steps>walk_steps,"higher sprint cadence")
	phase_label="jump"
	_key(KEY_SPACE,true)
	await _frames(4)
	_key(KEY_SPACE,false)
	await _frames(86)
	_ok(_where("jump","land").size()==1,"one weighted landing")
	_ok(_where("jump","step").is_empty(),"no extra airborne or landing foot taps")
	var landing := _where("jump","land")
	if not landing.is_empty():
		_ok(float(landing[0].strength)>0.5,"landing impulse responds to fall speed")
	for trial in [["paving",Vector3(6.2,.19,23.7),KEY_W,70],
				  ["timber",Vector3(-2.4,.2,-70.4),KEY_D,90],
				  ["concrete",Vector3(0,.2,-75.2),KEY_W,92]]:
		phase_label=str(trial[0])
		await _relocate(trial[1])
		_ok(_where(phase_label,"land").is_empty(), "teleport silent "+phase_label)
		_key(trial[2],true)
		await _frames(trial[3])
		_key(trial[2],false)
		await _frames(30)
		_validate_steps(_where(phase_label,"step"),phase_label,2)
	phase_label="idle"
	await _frames(120)
	_ok(_where("idle","step").is_empty() and _where("idle","land").is_empty(), "idling stays silent")
	var all_count := 0
	for key in mixer.BANK.CLIPS:
		var clip: AudioStreamWAV=mixer.BANK.CLIPS[key]
		if clip != null and clip.mix_rate == 24000 and not clip.stereo and clip.get_length()>0.2 and not clip.data.is_empty(): all_count+=1
	_ok(all_count==20,"all twenty original mono PCM clips loaded")
	print("WUGANG_FOLEY "+JSON.stringify({"checks":checks,"failures":failed,"walk_contacts":walk_steps,"sprint_contacts":sprint_steps,"surfaces":summary,"events":events.size()}))
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit(1 if not failed.is_empty() else 0)

func _on_sound(side: StringName, material: StringName, kind: StringName, at: Vector3, strength: float, clip: String) -> void:
	var boot := actor.find_child("Boot"+str(side),true,false) as Node3D
	events.append({"phase":phase_label,"side":side,"material":material,"kind":kind,"strength":strength,"clip":clip,"frame":Engine.get_physics_frames(),"vertical_gap":boot.global_position.y-at.y,"grounded":actor.is_on_floor()})

func _where(phase_name: String, kind: String) -> Array[Dictionary]:
	var subset: Array[Dictionary]=[]
	for e in events:
		if e.phase==phase_name and str(e.kind)==kind: subset.append(e)
	return subset

func _validate_steps(steps: Array[Dictionary],material: String,minimum: int) -> void:
	var matched:=true
	var separate:=true
	var previous:={}
	var variants:={}
	var side_counts:={}
	var low:=true
	for e in steps:
		matched = matched and str(e.material)==material and str(e.clip).begins_with(material+"_step_")
		low = low and e.grounded and float(e.vertical_gap)<0.20
		if previous.has(e.side): separate = separate and int(e.frame)-int(previous[e.side])>=13
		previous[e.side]=e.frame
		variants[e.clip]=true
		side_counts[e.side]=int(side_counts.get(e.side,0))+1
	_ok(steps.size()>=minimum and side_counts.size()==2,"alternating boots on "+phase_label+" count="+str(steps.size()))
	_ok(matched, "correct ground lineage "+phase_label)
	_ok(variations_ok(steps,variants) and separate and low,"nonrepeating, grounded, no contact chatter "+phase_label)
	summary[phase_label]={"steps":steps.size(),"clips":variants.keys(),"feet":side_counts}

func variations_ok(steps: Array[Dictionary],variants: Dictionary) -> bool:
	if variants.size()<2: return false
	for i in range(1,steps.size()):
		if steps[i].clip==steps[i-1].clip: return false
	return true

func _relocate(point: Vector3) -> void:
	actor.global_position=point
	actor.velocity=Vector3.ZERO
	await _frames(30)

func _frames(count: int) -> void:
	for _i in count: await physics_frame

func _key(keycode: Key,down: bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=keycode
	event.physical_keycode=keycode
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _ok(value: bool,msg: String) -> void:
	checks+=1
	if not value:
		failed.append(msg)
		printerr("FOLEY FAIL ",msg)
