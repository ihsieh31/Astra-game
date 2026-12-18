extends SceneTree
## Integration smoke against the configured shipping main scene, not a test replica.
## Run with tests/run.sh. Never call the story's internal progression methods.
var actor: CharacterBody3D
var story: Node
var held := {}
var recordings: Array[int] = []
var completion_count := 0
var failures: Array[String] = []
var count := 0
var proof := {}
var gait := {}
var session := "route"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--check-saved"): session = "saved"
	elif args.has("--check-menu"): session = "menu"
	elif args.has("--check-title-quit"): session = "title_quit"
	elif args.has("--check-retail-saved"): session = "retail_saved"
	var entry := str(ProjectSettings.get_setting("application/run/main_scene",""))
	var err := change_scene_to_file(entry)
	if not _test(err == OK, "loads configured main scene", entry): return _end()
	await scene_changed
	await _frames(5)
	if session == "title_quit":
		await _quit_from_title()
		return _end()
	if session == "menu":
		await _menu()
		return _end()
	if session == "retail_saved":
		if not _test(paused and get_nodes_in_group("player").is_empty(),
			"saved retail launch still starts with title only",str(paused)): return _end()
		_key(KEY_ENTER,true)
		await process_frame
		_key(KEY_ENTER,false)
		for i in 120:
			if not paused: break
			await process_frame
	var candidates := get_nodes_in_group("player")
	if not _test(candidates.size() == 1 and candidates[0] is CharacterBody3D, "one physical player", str(candidates.size())): return _end()
	actor = candidates[0] as CharacterBody3D
	for child in current_scene.get_children():
		if child.has_signal("station_recorded") and child.has_signal("voyage_complete"):
			story = child
	if not _test(story != null, "story mounted below real game scene", String(current_scene.name)): return _end()
	if not _test(not paused, "launch enters the running scene", str(paused)): return _end()
	if session == "saved" or session == "retail_saved":
		_test(int(story.get("stage")) == 4, "new process restores completed route", str(story.get("stage")))
		return _end()
	if not _test(int(story.get("stage")) == 0, "fresh profile starts at first station", str(story.get("stage"))): return _end()
	story.connect("station_recorded", _on_station)
	story.connect("voyage_complete", _on_complete)
	await _frames(36)
	var spawn := actor.global_position
	var cam := root.get_camera_3d()
	if not _test(cam != null and actor.is_ancestor_of(cam), "active third-person camera follows player",str(cam)): return _end()
	var ray := PhysicsRayQueryParameters3D.create(spawn + Vector3.UP, spawn - Vector3.UP * 1.0, 1, [actor.get_rid()])
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if not _test(actor.is_on_floor() and not hit.is_empty() and hit.normal.y > 0.8, "spawn supported by district collision", str(spawn)): return _end()
	_key(KEY_E,true)
	await _frames(100)
	_key(KEY_E,false)
	await _frames(4)
	if not _test(recordings.is_empty(), "remote interaction cannot collect first station", str(recordings)): return _end()
	var cam0 := cam.global_position
	_key(KEY_W,true)
	await _frames(60)
	var walk := _planar_velocity()
	var walk_distance := spawn.z-actor.global_position.z
	if not _test(walk > 1.3 and walk < 3.2 and walk_distance > 1.2 and walk_distance < 3.2,"W moves forward at walking pace","speed=%.3f, distance=%.3f" % [walk,walk_distance]): return _end()
	if not _test((cam.global_position-cam0).length() > 1.0, "camera travels with player", str(cam.global_position-cam0)): return _end()
	if not await _steady_gait("walk"): return _end()
	_key(KEY_SHIFT,true)
	await _frames(4)
	var onset := _planar_velocity()
	await _frames(50)
	var run := _planar_velocity()
	if not _test(onset >= walk and onset < run - 0.3 and run > walk * 1.5 and run < 8.0, "Shift accelerates from walk to sprint", "walk=%.2f, onset=%.2f, peak=%.2f" % [walk,onset,run]): return _end()
	if not await _steady_gait("sprint"): return _end()
	var before_brake := actor.global_position
	_key(KEY_SHIFT,false)
	_key(KEY_W,false)
	await _frames(45)
	var brake := actor.global_position.distance_to(before_brake)
	if not _test(_planar_velocity() < 0.12 and brake > 0.04 and brake < 2.0, "release decelerates to rest", "distance=%.3f speed=%.3f" % [brake,_planar_velocity()]): return _end()
	var floor_y := actor.global_position.y
	_key(KEY_SPACE,true)
	await _frames(5)
	_key(KEY_SPACE,false)
	var apex := actor.global_position.y
	for _i in 75:
		await _frames(1)
		apex = maxf(apex, actor.global_position.y)
	if not _test(apex-floor_y>0.26 and actor.is_on_floor() and absf(actor.global_position.y-floor_y)<0.15,"jump arcs and lands on pavement","rise=%.3f landing_y=%.3f" % [apex-floor_y,actor.global_position.y]): return _end()
	# Only this negative-path check relocates the body. Every objective below is
	# reached by held/released physical keys on the actual street.
	actor.global_position = Vector3(spawn.x, -12.0, spawn.z)
	await _frames(45)
	if not _test(actor.global_position.distance_to(spawn)<0.25 and actor.is_on_floor(), "shell recovers a fall to spawn", str(actor.global_position)): return _end()
	await _street_collision()
	if not failures.is_empty(): return _end()
	for i in 4:
		var units: Array = story.get("instruments")
		if not _test(units.size() == 4 and units[i] is Node3D, "route fixture %s present"%i,str(units.size())): return _end()
		var goal: Vector3 = units[i].global_position
		# Approach the shoulder on its street side; don't push inside the fixture.
		var approach_x := goal.x - signf(goal.x)*1.65
		if not await _walk_axis(goal.z, false): return _end()
		if not await _walk_axis(approach_x, true): return _end()
		await _frames(12)
		if not _test(bool(story.get("near_station")), "station %d reachable on foot" % (i+1), "actor=%s, target=%s" % [actor.global_position,goal]): return _end()
		if i == 0:
			_key(KEY_E,true)
			await _frames(8)
			_key(KEY_E,false)
			await _frames(5)
			if not _test(recordings.is_empty() and is_zero_approx(float(story.get("holding"))), "short hold cancels without credit", str(recordings)): return _end()
		_key(KEY_E,true)
		var guard := 140
		while recordings.size() == i and guard>0:
			await _frames(1)
			guard -= 1
		await _frames(10)
		_key(KEY_E,false)
		await _frames(4)
		if not _test(recordings.size() == i+1 and recordings[i] == i, "station %d records once after holding E"%(i+1),str(recordings)): return _end()
	_test(completion_count == 1 and int(story.get("stage"))==4, "one voyage completion after four distinct stations",str(completion_count))
	proof = {"walk_mps":walk,"run_mps":run,"brake_m":brake,"jump_rise_m":apex-floor_y,"stations":recordings,"end":str(actor.global_position),"gait":gait}
	_end()

func _steady_gait(label: String) -> bool:
	# Test the visible boots, not the animation's phase variable or IK targets.
	# A grounded foot should cease moving across the pavement for part of
	# each stride. A swinging foot should also be visibly lifted.
	var left := actor.find_child("BootL",true,false) as Node3D
	var right := actor.find_child("BootR",true,false) as Node3D
	if not _test(is_instance_valid(left) and is_instance_valid(right),"two inspectable animated boots", label): return false
	var boots := [left,right]
	var previous := [left.global_position,right.global_position]
	var streak := [0,0]
	var longest := [0,0]
	var min_y := [INF,INF]
	var max_y := [-INF,-INF]
	var dt := 1.0 / Engine.physics_ticks_per_second
	for _i in 65:
		await _frames(1)
		for j in 2:
			var now: Vector3=boots[j].global_position
			var ankle_height := now.y-actor.global_position.y
			var change: Vector3=now-previous[j]
			var slip := Vector2(change.x,change.z).length()/dt
			min_y[j]=minf(min_y[j],ankle_height)
			max_y[j]=maxf(max_y[j],ankle_height)
			if ankle_height<0.155 and slip<0.55:
				streak[j]+=1
				longest[j]=maxi(longest[j],streak[j])
			else: streak[j]=0
			previous[j]=now
	var lift_l: float=max_y[0]-min_y[0]
	var lift_r: float=max_y[1]-min_y[1]
	gait[label]={"longest_planted_ticks":longest,"left_ankle_travel_y":lift_l,"right_ankle_travel_y":lift_r}
	return _test(longest[0]>=5 and longest[1]>=5 and lift_l>0.06 and lift_r>0.06, "%s gait alternates planting and lifting both boots" % label, JSON.stringify(gait[label]))

func _street_collision() -> void:
	# Real town geometry: find a shipping-scene wall at shoulder height rather
	# than introduce a fake test collider. Approach it with physical strafe.
	if not await _walk_axis(15.0, false): return
	var space := actor.get_world_3d().direct_space_state
	var from := actor.global_position + Vector3.UP*0.94
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from+Vector3.RIGHT*21.0,1,[actor.get_rid()]))
	if not _test(not hit.is_empty(), "authored streetside collider exists", "origin=%s"%from): return
	var wall_x: float = hit.position.x
	var start_x := actor.global_position.x
	_key(KEY_D,true)
	_key(KEY_SHIFT,true)
	var max_x := start_x
	var last := actor.global_position
	var still := 0
	var collision_seen := false
	for _i in 250:
		await _frames(1)
		max_x = maxf(max_x, actor.global_position.x)
		if absf(actor.global_position.x-last.x) < 0.01:
			still += 1
		else:
			still=0
		for j in actor.get_slide_collision_count():
			if absf(actor.get_slide_collision(j).get_normal().x)>0.66: collision_seen = true
		if still>18 and actor.global_position.x-start_x>0.5: break
		last = actor.global_position
	_key(KEY_D,false)
	_key(KEY_SHIFT,false)
	await _frames(20)
	if not _test(collision_seen and max_x <= wall_x+0.3 and still>18, "physical player cannot pass streetside geometry", "max_x=%.2f, ray_wall=%.2f, collision=%s" % [max_x,wall_x,collision_seen]): return
	await _walk_axis(0.0, true)

func _walk_axis(target: float, is_x: bool) -> bool:
	var key_negative := KEY_A if is_x else KEY_W
	var key_positive := KEY_D if is_x else KEY_S
	for _i in 900:
		var here := actor.global_position.x if is_x else actor.global_position.z
		var gap := target-here
		if absf(gap)<0.42: break
		_key(key_negative,gap<0.0)
		_key(key_positive,gap>0.0)
		_key(KEY_SHIFT,absf(gap)>3.0)
		await _frames(1)
	_key(key_negative,false)
	_key(key_positive,false)
	_key(KEY_SHIFT,false)
	await _frames(18)
	var final := actor.global_position.x if is_x else actor.global_position.z
	return _test(absf(final-target)<0.72, "walk to %s %.1f" % ["x" if is_x else "z",target], "actual=%.2f"%final)

func _hud_layers_are(expected: bool) -> bool:
	var layers := get_nodes_in_group(&"wugang_play_hud")
	if layers.size() != 3: return false
	for layer in layers:
		if not layer is CanvasLayer or layer.visible != expected: return false
	return true

func _menu() -> void:
	if not _test(paused, "retail launch opens title", str(paused)): return
	if not _test(get_nodes_in_group("player").is_empty() and get_nodes_in_group(&"wugang_play_hud").is_empty()
			and current_scene.get_child_count() == 1, "only title exists before choosing Enter", str(current_scene.get_child_count())): return
	var first := root.gui_get_focus_owner()
	if not _test(first is Button, "title focuses start button", str(first)): return
	_key(KEY_ENTER,true)
	await _frames(2)
	_key(KEY_ENTER,false)
	var panel: Control = current_scene.get("title").find_child("LoadingPanel",true,false)
	if not _test(paused and panel.is_visible_in_tree(), "Enter exposes a real loading view", str(panel.visible)): return
	# Repeat input while loading must not restart or duplicate the world.
	_key(KEY_ENTER,true)
	await process_frame
	_key(KEY_ENTER,false)
	for i in 120:
		if not paused: break
		await process_frame
	if not _test(not paused, "Enter on focused button starts game", str(paused)): return
	var actors := get_nodes_in_group("player")
	if not _test(actors.size()==1 and actors[0] is CharacterBody3D and current_scene.get_child_count()==13,
		"complete world mounts once after Enter",str(current_scene.get_child_count())): return
	if not _test(not panel.is_visible_in_tree() and not root.disable_3d,
		"transition restores rendered gameplay",str(root.disable_3d)): return
	if not _test(_hud_layers_are(true), "HUD returns on entering harbor", str(paused)): return
	_key(KEY_ESCAPE,true)
	await _frames(2)
	_key(KEY_ESCAPE,false)
	await _frames(5)
	if not _test(paused, "Escape opens pause menu", str(paused)): return
	if not _test(_hud_layers_are(false), "gameplay overlays do not bleed into pause", str(paused)): return
	_key(KEY_ESCAPE,true)
	await _frames(2)
	_key(KEY_ESCAPE,false)
	await _frames(4)
	_test(not paused, "Escape resumes from pause", str(paused))
	_test(_hud_layers_are(true), "gameplay overlays return on resume", str(paused))

func _quit_from_title() -> void:
	var menu: Node = current_scene.get("title")
	var button: Control = menu.find_child("QuitButton",true,false)
	if not _test(paused and current_scene.get_child_count()==1,
		"cold title can leave before mounting any module",str(current_scene.get_child_count())): return
	menu.quit_requested.connect(func():
		_test(current_scene.get_child_count()==1 and get_nodes_in_group("player").is_empty(),
			"real quit button exits without loading the world",str(current_scene.get_child_count()))
		print("WUGANG_QA ",JSON.stringify({"session":session,"checks":count,
			"passed":failures.is_empty(),"failures":failures}))
		quit(0 if failures.is_empty() else 1))
	for i in 2:
		_key(KEY_DOWN,true)
		await _frames(1)
		_key(KEY_DOWN,false)
		await _frames(1)
	if not _test(root.gui_get_focus_owner()==button,"keyboard reaches quit from focused title",str(button)): return
	_key(KEY_ENTER,true)
	await _frames(1)
	_key(KEY_ENTER,false)
	await _frames(4)
	_test(false,"quit must exit on its actual signal","application still running")

func _frames(n: int) -> void:
	for _i in n: await physics_frame

func _key(key: Key, down: bool) -> void:
	if held.get(key,false) == down: return
	held[key] = down
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	e.echo = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _planar_velocity() -> float:
	var v := actor.get_real_velocity()
	return Vector2(v.x,v.z).length()

func _test(condition: bool, label: String, details: String) -> bool:
	if not condition: failures.append(label)
	count += 1
	print("QA %s | %s | %s"%["PASS" if condition else "FAIL",label,details])
	return condition

func _on_station(index: int) -> void: recordings.append(index)
func _on_complete() -> void: completion_count += 1

func _end() -> void:
	for key in held.keys(): _key(key,false)
	call_deferred("_shutdown")

func _shutdown() -> void:
	# --fixed-fps fast-forwards game time; the dummy mixer still works on
	# wall time. Free the scene and give its audio thread time to drain.
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	for _i in 25:
		await process_frame
		OS.delay_msec(8)
	print("WUGANG_QA ",JSON.stringify({"session":session,"passed":failures.is_empty(),"checks":count,"failures":failures,"metrics":proof}))
	quit(0 if failures.is_empty() else 1)
