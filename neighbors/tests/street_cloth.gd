extends SceneTree
## Real resident motion, measured against the same skin matrices the renderer
## consumes. A separate thigh/shin sleeve, or a collapsed soft hinge, fails.
const CUT = preload("res://neighbors/street_trousers.gd")
var failures:=PackedStringArray()
func _initialize()->void:call_deferred("_run")
func _run()->void:
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
		quit(2);return
	await scene_changed
	var residents:=get_nodes_in_group("night_neighbors")
	if residents.size()!=3:
		quit(2);return
	var min_width:=[1.,1.,1.]
	var min_depth:=[1.,1.,1.]
	var max_bend:=[0.,0.,0.]
	var max_fork:=[0.,0.,0.]
	var max_cuff:=[0.,0.,0.]
	for actor in residents:
		var rig:Node3D=actor.coat
		if not rig.has_node("TailoredRainTrousers") or rig.hips[0].get_child_count()>0 or rig.calves[0].get_child_count()>0:
			failures.append("no continuous trousers on "+str(actor.name))
	if not failures.is_empty():
		print("STREET_CLOTH_RESULT failures=",failures);quit(1);return
	for t in 850:
		await physics_frame
		if t%3!=0:continue
		for i in 3:
			var rig:Node3D=residents[i].coat
			var trousers:Skeleton3D=rig.trouser_rig
			var width:=CUT.SECTORS+1
			var rows:=CUT.HEIGHTS.size()
			var knee:=CUT.HEIGHTS.find(CUT.KNEE)
			for l in 2:
				var base:=l*width*rows
				var row:=base+knee*width
				var across:=_v(trousers,row).distance_to(_v(trousers,row+CUT.SECTORS/2))
				var depth:=_v(trousers,row+CUT.SECTORS/4).distance_to(_v(trousers,row+3*CUT.SECTORS/4))
				min_width[i]=minf(min_width[i],across)
				min_depth[i]=minf(min_depth[i],depth)
				var thigh:Basis=trousers.get_bone_global_pose(1+2*l).basis
				var shin:Basis=trousers.get_bone_global_pose(2+2*l).basis
				max_bend[i]=maxf(max_bend[i],thigh.y.angle_to(shin.y))
				var cuff_center:=.5*(_v(trousers,base)+_v(trousers,base+CUT.SECTORS/2))
				var boot:Vector3=rig.feet[l].transform*Vector3(0,.145,.01)
				max_cuff[i]=maxf(max_cuff[i],cuff_center.distance_to(boot))
			for c:int in [0,2,4,6,18,20,22,24]:
				var top:=(rows-1)*width+c
				max_fork[i]=maxf(max_fork[i],_v(trousers,top).distance_to(_v(trousers,rows*width+top)))
	for i in 3:
		if min_width[i]<.125:failures.append("lateral knee collapse")
		if min_depth[i]<.111:failures.append("flexed knee plate collapse")
		if max_bend[i]<.85:failures.append("no substantial knee flex measured")
		if max_fork[i]>.0002:failures.append("seat split")
		if max_cuff[i]>.032:failures.append("shoe cuff disengaged")
	print("STREET_CLOTH_RESULT failures=",failures," knee_width_m=",min_width," knee_depth_m=",min_depth,
		" peak_radians=",max_bend," fork_gap_m=",max_fork," cuff_to_shoe_m=",max_cuff)
	quit(0 if failures.is_empty() else 1)
func _v(rig:Skeleton3D,index:int)->Vector3:
	var p:Vector3=rig.positions[index]
	var output:=Vector3.ZERO
	for n in 4:
		var offset:=4*index+n
		var bone:int=rig.palette[offset]
		var w:float=rig.influence[offset]
		output+=w*(rig.get_bone_global_pose(bone)*(rig.garment.skin.get_bind_pose(bone)*p))
	return output
