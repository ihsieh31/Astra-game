extends SceneTree
## Walk/sprint/jump through the shipping controls. Validate the same seven
## bone palettes and bind indices/weights as the renderer on both sides of
## the crotch; this is not a substitute for the real-pixel reel.
var failed:Array[String]=[]
var count:=0
var rig:Skeleton3D
var garment:MeshInstance3D
var meshdata:Array
var player:CharacterBody3D
var max_gap:=0.
var min_knee:=10.
var max_knee:=0.
var min_depth:=10.
var max_depth:=0.
var min_side_dot:=1.
var thigh_turn:=0.
var samples:=0
var number_leg:int
var ncol:int
var nrow:int
func _initialize()->void:call_deferred("_run")
func _check(ok:bool,label:String)->void:
	count+=1
	if not ok:failed.append(label)

func _vertex(idx:int)->Vector3:
	var p:Vector3=meshdata[Mesh.ARRAY_VERTEX][idx]
	var value:=Vector3.ZERO
	for slot in 4:
		var j:int=meshdata[Mesh.ARRAY_BONES][idx*4+slot]
		var w:float=meshdata[Mesh.ARRAY_WEIGHTS][idx*4+slot]
		if w>.0:
			value+=w*(rig.get_bone_global_pose(j)*(garment.skin.get_bind_pose(j)*p))
	return value

func _measure()->void:
	# Shared back, inner fork, and front. All must agree during split strides.
	for j in [0,3,9,36,42,48]:
		var k:=nrow*(ncol+1)+int(j)
		max_gap=maxf(max_gap,_vertex(k).distance_to(_vertex(number_leg+k)))
	# Width at the knee must not turn into a pinched hinge on a deep swing.
	for leg in 2:
		var k:=leg*number_leg+17*(ncol+1)
		var width:=_vertex(k).distance_to(_vertex(k+ncol/2))
		min_knee=minf(min_knee,width);max_knee=maxf(max_knee,width)
		var depth:=_vertex(k+ncol/4).distance_to(_vertex(k+ncol*3/4))
		min_depth=minf(min_depth,depth);max_depth=maxf(max_depth,depth)
		var thigh:=rig.get_bone_global_pose(1+leg*2).basis.x.normalized()
		var shin:=rig.get_bone_global_pose(2+leg*2).basis.x.normalized()
		min_side_dot=minf(min_side_dot,thigh.dot(shin))
	thigh_turn=maxf(thigh_turn,rig.get_bone_global_pose(1).basis.get_rotation_quaternion().angle_to(rig.get_bone_global_pose(2).basis.get_rotation_quaternion()))
	samples+=1

func _key(code:Key,on:bool)->void:
	var e:=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()

func _run()->void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(2);return
	await scene_changed;await physics_frame
	player=get_first_node_in_group("player")
	var avatar:Node3D=player.get("avatar")
	rig=avatar.get_node_or_null("TrouserRig")
	_check(rig!=null,"retail courier has a connected trouser rig")
	if not rig:
		print("WORKWEAR checks=",count," failures=",failed)
		quit(1);return
	garment=rig.get_node("ContinuousWorkTrousers")
	meshdata=garment.mesh.surface_get_arrays(0)
	number_leg=meshdata[Mesh.ARRAY_VERTEX].size()/2
	ncol=rig.SECTORS;nrow=rig.RINGS
	_check(garment.skin.get_bind_count()==7 and rig.get_bone_count()==7 and garment.mesh.get_surface_count()==1,"skin uses one continuous draw surface and seven bind/pose transforms")
	var max_w:=0.;var blend:=0;var finite:=true
	var normals:PackedVector3Array=meshdata[Mesh.ARRAY_NORMAL]
	for v in meshdata[Mesh.ARRAY_VERTEX].size():
		var total:=0.;var max_share:=0.
		for k in 4:
			var w:float=meshdata[Mesh.ARRAY_WEIGHTS][v*4+k]
			total+=w;max_share=maxf(max_share,w)
		max_w=maxf(max_w,absf(1.-total))
		if max_share<.97:blend+=1
		finite=finite and normals[v].is_finite() and normals[v].length_squared()>.90
	_check(max_w<.0001 and blend>1000 and finite,"normalized smooth weight bands and finite normals")
	_check(avatar.get_node("ThighL").get_child_count()==0 and avatar.get_node("ShinR").get_child_count()==0,"disconnected sleeve meshes removed")
	var start:=player.position
	for t in 169:
		if t==12:_key(KEY_W,true)
		if t==41:_key(KEY_SHIFT,true)
		if t==97:_key(KEY_SPACE,true)
		if t==99:_key(KEY_SPACE,false)
		if t==137:_key(KEY_W,false);_key(KEY_SHIFT,false)
		await physics_frame
		_measure()
	_check(samples==169 and start.distance_to(player.position)>6.5,"actual keys move retail avatar and exercise sampled poses")
	_check(thigh_turn>.70,"swing and flexion pose change the cloth palette")
	_check(max_gap<.0005,"shared weighted crotch stays closed on stride and jump")
	_check(min_knee>.128 and max_knee<.195,"thigh/shin blend retains anatomical knee width")
	_check(min_depth>.097 and min_side_dot>.70,"flexed knee keeps depth and local cloth axes do not reverse")
	print("WORKWEAR checks=",count," failures=",failed," samples=",samples," seam_gap_m=",max_gap," width_m=",[min_knee,max_knee]," max_bend_rad=",thigh_turn," blended_vertices=",blend," depth_m=",[min_depth,max_depth]," min_axis_dot=",min_side_dot)
	quit(1 if not failed.is_empty() else 0)
