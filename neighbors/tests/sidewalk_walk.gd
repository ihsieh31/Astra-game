extends SceneTree
const POPULATION := preload("res://neighbors/neighbors.tscn")
var failures:=PackedStringArray()
var checks:=0
var player:CharacterBody3D
var figures:Array[Node]=[]

func _initialize()->void:call_deferred("_run")

func _run()->void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke"):
		printerr("Use -- --wugang-smoke");quit(2);return
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	if get_nodes_in_group("night_neighbors").is_empty():current_scene.add_child(POPULATION.instantiate())
	await _frames(16)
	figures=get_nodes_in_group("night_neighbors")
	player=get_first_node_in_group("player") as CharacterBody3D
	_check(figures.size()==3 and player!=null,"retail neighborhood instantiates three residents")
	if figures.size()!=3 or not player:_end();return
	var distance:=[0.,0.,0.];var ground:=[0,0,0]
	var left_still:=[0,0,0];var right_still:=[0,0,0];var left_best:=[0,0,0];var right_best:=[0,0,0]
	var lift:=[0.,0.,0.];var clearance:=[100.,100.,100.];var old_feet:Array=[]
	for p in figures:
		old_feet.append([p.coat.feet[0].global_position,p.coat.feet[1].global_position])
		var parts:Array=p.coat.find_children("*","MeshInstance3D",true,false)
		var carriers:=0
		for part:MeshInstance3D in parts:
			if part.name=="ContinuousCloth" and part.skin and part.skin.get_bind_count()==7 and part.mesh.get_surface_count()==1:
				carriers+=1
		_check(parts.size()<=14 and parts.size()>=7 and carriers==1,"%s mesh batching: %d opaque parts, one skinned trouser carrier"%[p.name,parts.size()])
		var wrong_winding:=0
		var triangles:=0
		for part:MeshInstance3D in parts:
			var data:=part.mesh.surface_get_arrays(0)
			var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var norms:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var indexed= data[Mesh.ARRAY_INDEX]
			var has_index:bool=indexed is PackedInt32Array and not indexed.is_empty()
			var elements:int=indexed.size() if has_index else verts.size()
			for v in range(0,elements,3):
				var a:int=indexed[v] if has_index else v
				var b:int=indexed[v+1] if has_index else v+1
				var c:int=indexed[v+2] if has_index else v+2
				var geometric:Vector3=(verts[b]-verts[a]).cross(verts[c]-verts[a])
				var paint:Vector3=norms[a]+norms[b]+norms[c]
				if geometric.dot(paint)>1e-7:wrong_winding+=1
				triangles+=1
		_check(triangles>1100 and wrong_winding==0,"%s clockwound front faces: %d triangles"%[p.name,triangles])
	for i in 2800:
		await physics_frame
		for j in 3:
			var person=figures[j]
			if person.is_on_floor():ground[j]+=1
			distance[j]=person.traveled
			clearance[j]=minf(clearance[j],absf(person.global_position.x))
			var actual:=Vector2(person.get_real_velocity().x,person.get_real_velocity().z).length()
			for f in 2:
				var foot:Vector3=person.coat.feet[f].global_position
				var slide:float=Vector2(foot.x-old_feet[j][f].x,foot.z-old_feet[j][f].z).length()*60.
				if actual>.75:
					lift[j]=maxf(lift[j],foot.y-person.global_position.y)
				# Grounded geometry within 1.3cm, planar slip < 8cm/s while actually walking.
				var planted:bool=actual>.75 and foot.y-person.global_position.y<.013 and slide<.08
				if f==0:
					left_still[j]=left_still[j]+1 if planted else 0;left_best[j]=maxi(left_best[j],left_still[j])
				else:
					right_still[j]=right_still[j]+1 if planted else 0;right_best[j]=maxi(right_best[j],right_still[j])
				old_feet[j][f]=foot
	for j in 3:
		var fig=figures[j]
		_check(fig.visited>=4 and distance[j]>14., "%s traverses purposeful round: %d stops %.2fm"%[fig.name,fig.visited,distance[j]])
		_check(ground[j]>2770 and clearance[j]>6.0,"%s grounded outside traffic/mission lanes"%fig.name)
		_check(left_best[j]>=6 and right_best[j]>=6 and lift[j]>.055,"%s real boot contacts L%d/R%d and swing %.3fm"%[fig.name,left_best[j],right_best[j],lift[j]])
	var actor=figures[0]
	if not await _walking_window(actor):_end();return
	var ahead:Vector3=-actor.global_basis.z
	var location:Vector3=actor.global_position
	# Stage a head-on approach once. The approach itself is normal W/S movement,
	# not direct position interpolation; stop the human short of the resident.
	player.global_position=location+ahead*3.85+Vector3.UP*.06
	player.velocity=Vector3.ZERO
	var staged:=player.global_position
	var key:=KEY_S if ahead.z<0. else KEY_W
	_key(key,true)
	for tick in 115:
		await physics_frame
		if Vector2(actor.global_position.x,actor.global_position.z).distance_to(Vector2(player.global_position.x,player.global_position.z))<1.52:break
	_key(key,false)
	await _frames(55)
	_check(player.global_position.distance_to(staged)>.9 and player.is_on_floor(),"actual W/S approach reaches resident on foot")
	_check(actor.yielding and actor.gait_speed<.025,"courteous stop for player approaching its path")
	var near:float=Vector2(actor.global_position.x-player.global_position.x,actor.global_position.z-player.global_position.z).length()
	_check(near>.66 and near<1.56,"player stopped distance %.3fm"%near)
	var stopped:Vector3=actor.global_position
	await _frames(30)
	_check(Vector2(stopped.x,stopped.z).distance_to(Vector2(actor.global_position.x,actor.global_position.z))<.018,"no creeping against a waiting player")
	player.global_position=Vector3(0,.15,20)
	player.velocity=Vector3.ZERO
	await _frames(86)
	_check(not actor.yielding and actor.traveled>distance[0] and actor.global_position.distance_to(stopped)>.24,"walk resumes after player clears")
	if not await _walking_window(actor):_end();return
	var aim:Vector3=-actor.global_basis.z;var origin:Vector3=actor.global_position
	var blocker:=StaticBody3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(1.0,.98,.17)
	var collision:=CollisionShape3D.new();collision.shape=shape;blocker.add_child(collision)
	current_scene.add_child(blocker)
	blocker.global_position=origin+aim*1.35+Vector3.UP*.48
	blocker.rotation.y=actor.rotation.y
	var nearest:=200.;var saw_block:=false;var reversed:=false
	for tick in 470:
		await physics_frame
		nearest=minf(nearest,absf((blocker.global_position-actor.global_position).dot(aim)))
		saw_block=saw_block or actor.blocked_static
		reversed=reversed or (tick>180 and actor.get_real_velocity().dot(aim)<-.4)
	_check(saw_block and nearest>.28,"solid obstacle detected with clearance %.3fm"%nearest)
	_check(reversed,"resident takes return route when original segment is blocked")
	blocker.queue_free()
	print("NEIGHBORS_RESULT checks=",checks," failures=",JSON.stringify(failures)," distance=",distance," grounded=",ground," left_plant=",left_best," right_plant=",right_best," lifted=",lift)
	_end()

func _walking_window(actor)->bool:
	for tick in 2100:
		await physics_frame
		var p=actor.stops[actor.target]
		if actor.gait_speed>.87 and Vector2(actor.global_position.x,actor.global_position.z).distance_to(p)>3.:return true
	_check(false,"resident enters stable walking window")
	return false

func _key(code:Key,pressed:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code;event.physical_keycode=code;event.pressed=pressed
	Input.parse_input_event(event);Input.flush_buffered_events()

func _frames(amount:int)->void:
	for i in amount:await physics_frame

func _check(ok:bool,what:String)->void:
	checks+=1
	print("NEIGHBOR ","PASS" if ok else "FAIL"," ",what)
	if not ok:failures.append(what)

func _end()->void:
	current_scene.queue_free();await process_frame;await process_frame
	OS.delay_msec(240)
	quit(0 if failures.is_empty() else 1)
