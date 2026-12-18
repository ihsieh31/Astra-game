extends SceneTree
## Read the mounted room, not a proportions-only fixture. The same thickness,
## angle and open volume must survive the game import.
var bad:Array[String]=[]
func _initialize()->void:call_deferred("_run")
func _check(ok:bool,label:String)->void:
	if not ok:bad.append(label)
func _run()->void:
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	await physics_frame
	var room:=current_scene.find_child("SeaShedJoinery",true,false) as Node3D
	if not room:printerr("Diner entry missing from real world");quit(1);return
	var wood:=room.get_node("OiledTimberAndPortFittings") as MeshInstance3D
	var glass:=room.get_node("SeatedFourMillimetreGlazing") as MeshInstance3D
	_check(room.get_child_count()==2 and wood.mesh.get_surface_count()==1 and glass.mesh.get_surface_count()==1,"two render surfaces and nothing with collision, light or gameplay")
	var frm:=wood.mesh.get_aabb().merge(glass.mesh.get_aabb())
	_check(room.global_position.distance_to(Vector3(-8.08,0,15.90725))<.0001 and frm.position.x> -1.68 and frm.end.x<-.90 and frm.position.y>.12 and frm.end.y<2.46 and frm.position.z>-.91 and frm.end.z<.91,"no extension beyond existing alcove")
	var tri:Array[int]=[]
	var invalid:=0
	for part:MeshInstance3D in [wood,glass]:
		var arr:=part.mesh.surface_get_arrays(0)
		var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var ii:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		tri.append(ii.size()/3)
		for j in range(0,ii.size(),3):
			var a:=ii[j];var b:=ii[j+1];var c:=ii[j+2]
			if not n[a].is_finite() or not v[a].is_finite() or absf(n[a].length_squared()-1.)>.01 or (v[b]-v[a]).cross(v[c]-v[a]).dot(n[a]+n[b]+n[c])>.00000001:
				invalid+=1
	_check(invalid==0 and tri[0]<=5680 and tri[1]==60,"bounded solids with five complete finite glass panes")
	var levels:Array=wood.mesh.get("_surfaces")[0].get("lods",[])
	var far_faces:=0
	if levels.size()==2:far_faces=levels[1].size()/6
	_check(far_faces>600 and far_faces<tri[0]/3,"coarser native LOD keeps frames and transparent aperture")
	var glass_front:=_hits(glass.mesh,1.689,.42)
	var beyond:=_hits(wood.mesh,1.689,.42)
	var leaf1:=_hits(wood.mesh,.66,-.54)
	var leaf2:=_hits(wood.mesh,.66,-.27)
	_check(glass_front.size()==2 and absf((glass_front[0]-glass_front[1])-.004)<.0002,"physical 4 mm pane")
	_check(not beyond.is_empty() and not glass_front.is_empty() and glass_front[0]-beyond[0]>.45,"open sightline to occupied room beyond glazing")
	_check(not leaf1.is_empty() and not leaf2.is_empty() and leaf1[0]-leaf2[0]>.071,"solid door is ajar, not a slanted pane texture")
	print("DINER_CASEMENT checks=",bad," bounds=",frm," triangles=",tri," far_opaque=",far_faces," glass=",glass_front," back=",beyond," door=",leaf1,"→",leaf2)
	quit(0 if bad.is_empty() else 1)
func _hits(m:Mesh,y:float,z:float)->Array[float]:
	var a:=Vector3(-.68,y,z)*100.;var b:=Vector3(-1.68,y,z)*100.
	var positions:Array[float]=[]
	var f:=m.get_faces()
	for i in range(0,f.size(),3):
		var p=Geometry3D.segment_intersects_triangle(a,b,f[i]*100.,f[i+1]*100.,f[i+2]*100.)
		if p==null:continue
		var x:float=Vector3(p).x*.01
		var duplicate:=false
		for old in positions:
			if absf(x-old)<.00001:duplicate=true
		if not duplicate:positions.append(x)
	positions.sort()
	positions.reverse()
	return positions
