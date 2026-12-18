extends SceneTree
## Uses the shipped model and game scene. Baking reads the same four imported
## morphs the renderer receives. No vertex edits, masks, or stand-in eyes.
var failed:Array[String]=[]
const EYE_DIRS := [Vector3(0,0,-1),Vector3(.42,.06,-.904),Vector3(-.42,.06,-.904)]
func _initialize()->void:call_deferred("_run")
func expect(ok:bool,key:String)->void:
	if not ok:failed.append(key)
func _run()->void:
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	for i in 28:await physics_frame
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	var face:=actor.find_child("Duty07_Face",true,false) as MeshInstance3D
	var driver:=actor.find_child("CourierBlink",true,false)
	if not face or not driver:printerr("Missing launched portrait");quit(1);return
	driver.set_process(false)
	driver.apply_closure(Vector2.ZERO)
	expect(face.get_blend_shape_count()==4 and face.mesh.get_surface_count()==2,"four lid morphs on two surfaces")
	var surfaces:Array=face.mesh.get("_surfaces")
	expect(surfaces[0].get("lods",[]).size()>=4 and surfaces[1].get("lods",[]).size()>=4,"both imported LOD chains survive")
	var baked:=face.bake_mesh_from_current_blend_shape_mix()
	var ocular:PackedVector3Array=baked.get_faces() # index concatenation is not used for ray tests
	var eye_faces:=_faces(baked,1)
	var origin_eye:PackedVector3Array=baked.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var shots:Array[Array]=_study_rays(eye_faces)
	var open_counts:=_visible(_faces(baked,0),shots)
	var open_skin:PackedVector3Array=baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	expect(ocular.size()/3==39108,"base geometry budget held")
	var stages:Array=[]
	for target:Vector2 in [Vector2(.22,.22),Vector2(.50,.50),Vector2(.77,.77),Vector2(1,0),Vector2(0,1),Vector2.ONE]:
		driver.apply_closure(target)
		baked=face.bake_mesh_from_current_blend_shape_mix()
		expect(origin_eye==baked.surface_get_arrays(1)[Mesh.ARRAY_VERTEX],"iris and all eye vertices stay fixed "+str(target))
		var counts:=_visible(_faces(baked,0),shots)
		stages.append(counts)
		if target==Vector2.ONE:
			expect(counts[0]+counts[1]==0,"no cornea pokes through fully closed lids in three angles")
		if target==Vector2(1,0):
			expect(counts[0]==0 and counts[1]==open_counts[1],"left can close without moving right")
		if target==Vector2(0,1):
			expect(counts[1]==0 and counts[0]==open_counts[0],"right can close without moving left")
		expect(not baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].is_empty(),"nonempty physically covered face")
	expect(stages[0][0]>stages[1][0] and stages[1][0]>stages[2][0] and stages[0][1]>stages[1][1] and stages[1][1]>stages[2][1],"continuous stages progressively cover fixed eyes")
	driver.apply_closure(Vector2.ZERO)
	expect(open_skin==face.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"unweighted pose returns exactly")
	var start:=actor.global_position
	driver.set_process(true)
	_key(KEY_W,true)
	var reached_close:=false
	var observed_phase_skew:=false
	var grounded:=true
	for tick in 190:
		if tick==103:_key(KEY_SHIFT,true)
		if tick==150:_key(KEY_SHIFT,false)
		await physics_frame
		var weights:Vector4=driver.get("_last")
		reached_close = reached_close or (weights.y>.95 and weights.w>.95)
		observed_phase_skew=observed_phase_skew or absf(weights.x-weights.z)>.08 or absf(weights.y-weights.w)>.08
		grounded=grounded and actor.is_on_floor()
	_key(KEY_W,false)
	expect(reached_close and observed_phase_skew and grounded and actor.global_position.distance_to(start)>4.,"natural staggered blink completes during actual walking/sprint")
	var cam:=Camera3D.new();current_scene.add_child(cam);cam.global_position=face.global_position+Vector3(0,2,-12);cam.current=true
	for i in 6:await physics_frame
	expect(not driver.get("_near") and driver.get("_last")==Vector4.ZERO,"distance hysteresis clears both lids without extra geometry")
	print("WUGANG_BLINK open=",open_counts," steps=",stages," near_automatic=",reached_close," skew=",observed_phase_skew," distance=",actor.global_position.distance_to(start)," failures=",failed)
	quit(0 if failed.is_empty() else 1)
func _key(key:Key,on:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=key;event.pressed=on
	Input.parse_input_event(event);Input.flush_buffered_events()
## Restrict to triangles in the front half of the orbit. Retain culling and
## normal semantics by intersecting the exact baked clockwise triangles.
func _faces(m:ArrayMesh,s:int)->Array[PackedVector3Array]:
	var arrays:=m.surface_get_arrays(s)
	var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ix:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var f:Array[PackedVector3Array]=[]
	for i in range(0,ix.size(),3):
		var a:=v[ix[i]]
		var b:=v[ix[i+1]]
		var c:=v[ix[i+2]]
		var mid:=(a+b+c)/3.
		if absf(mid.x-.035)>.023 and absf(mid.x+.035)>.023:continue
		if mid.y<.155 or mid.y>.176 or mid.z>-.055:continue
		f.append(PackedVector3Array([a*100.,b*100.,c*100.]))
	return f
func _study_rays(eyes:Array[PackedVector3Array])->Array[Array]:
	var result:Array[Array]=[[],[]]
	for j in 2:
		var side:float=-1. if j==0 else 1.
		for rx in 21:
			var x:=side*.0345+lerpf(-.013,.013,rx/20.)
			for ry in 11:
				var y:=lerpf(.1621,.1692,ry/10.)
				var start:=Vector3(x,y,-.145)*100.
				var end:=Vector3(x,y,-.052)*100.
				var point=_closest(start,end,eyes)
				if point==null:continue
				for d:Vector3 in EYE_DIRS:
					result[j].append([Vector3(point)+d*7.,Vector3(point)+d*.002])
	return result
func _visible(skin:Array[PackedVector3Array],shots:Array[Array])->Vector2i:
	var value:=Vector2i.ZERO
	for j in 2:
		for pair:Array in shots[j]:
			if _closest(pair[0],pair[1],skin)!=null:continue
			value[j]+=1
	return value
func _closest(from:Vector3,to:Vector3, faces:Array[PackedVector3Array]):
	var best=null
	var distance:=INF
	var lo:=from.min(to);var hi:=from.max(to)
	for f:PackedVector3Array in faces:
		if lo.x>maxf(f[0].x,maxf(f[1].x,f[2].x)) or hi.x<minf(f[0].x,minf(f[1].x,f[2].x)):continue
		if lo.y>maxf(f[0].y,maxf(f[1].y,f[2].y)) or hi.y<minf(f[0].y,minf(f[1].y,f[2].y)):continue
		var hit=Geometry3D.segment_intersects_triangle(from,to,f[0],f[1],f[2])
		if hit!=null and from.distance_squared_to(hit)<distance:
			distance=from.distance_squared_to(hit)
			best=hit
	return best
