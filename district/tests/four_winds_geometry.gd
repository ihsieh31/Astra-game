extends SceneTree
## Exercise the mounted cabinet, pane, shaft, roller gap and feeding sheet.
## Its opaque budget and lower LOD are intentional, not photo-only decor.
var errs:Array[String]=[]
func _initialize()->void:call_deferred("_run")
func _ok(v:bool,msg:String)->void:
	if not v:errs.append(msg)
func _run()->void:
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	await physics_frame
	var unit:=current_scene.find_child("FourWindsPrep",true,false) as Node3D
	if unit==null:printerr("Four Winds is not mounted");quit(1);return
	var solid:=unit.get_node("BenchAndDryingFixtures") as MeshInstance3D
	var panes:=unit.get_node("SeatedFrontGlass") as MeshInstance3D
	_ok(unit.get_child_count()==2 and solid.mesh.get_surface_count()==1 and panes.mesh.get_surface_count()==1,"two surfaces; no additional Light3D, blockers, or interactions")
	var box:=solid.mesh.get_aabb().merge(panes.mesh.get_aabb())
	_ok(unit.position.distance_to(Vector3(8.23,0,-52.4))<.0001 and absf(absf(unit.rotation.y)-PI)<.0001 and box.position.x> -1.07 and box.end.x<.18 and box.position.y>=.435 and box.end.y<2.50 and absf(box.position.z)<3.74 and absf(box.end.z)<3.74,"right-bank orientation and storefront box remains bounded")
	var families:Dictionary={};var tri:Array[int]=[];var invalid:=0
	for piece in [solid,panes]:
		var arr:Array=piece.mesh.surface_get_arrays(0)
		var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		var m:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
		tri.append(ids.size()/3)
		for i in range(0,ids.size(),3):
			var a:=ids[i];var b:=ids[i+1];var c:=ids[i+2]
			families[roundi(m[a].x)]=true
			if not v[a].is_finite() or not n[a].is_finite() or absf(n[a].length_squared()-1.)>.02 or (v[b]-v[a]).cross(v[c]-v[a]).dot(n[a]+n[b]+n[c])>.000000001:
				invalid+=1
	var lod:Array=solid.mesh.get("_surfaces")[0].get("lods",[])
	var coarse:int=lod[1].size()/6 if lod.size()==2 else 0
	_ok(invalid==0 and families.size()==12 and tri[0]<6900 and tri[1]==72 and coarse>650 and coarse<1650 and coarse<tri[0]*.42,"six physical panes, twelve finishes, modest solid budget and substantial far LOD")
	var c:=Vector3(-.536,1.261,-.9272+.021)
	var window_front:=Vector3(.17,2.237,c.z)
	var window_end:=Vector3(-1.057,2.237,c.z)
	var depth:=_rays(panes.mesh,window_front,window_end)
	var back:=_rays(solid.mesh,window_front,window_end)
	_ok(depth.size()==2 and absf(depth[0].x-depth[1].x-.004)<.0002,"four millimeter glass, two actual boundaries")
	_ok(not back.is_empty() and not depth.is_empty() and depth[0].x-back[0].x>.845,"at least 0.845 m of real occupied space behind glazing")
	var roll_z:=c.z+.056
	var low:=_rays(solid.mesh,Vector3(.22,c.y-.007,roll_z),Vector3(-.81,c.y-.007,roll_z),3)
	var high:=_rays(solid.mesh,Vector3(.22,c.y+.092,roll_z),Vector3(-.81,c.y+.092,roll_z),3)
	var gap:=_rays(solid.mesh,Vector3(.22,c.y+.040,roll_z),Vector3(-.81,c.y+.040,roll_z),3)
	var web:=_rays(solid.mesh,Vector3(-.460,1.313,roll_z),Vector3(-.460,1.284,roll_z),5)
	_ok(low.size()==2 and high.size()==2 and gap.is_empty() and web.size()>0,"separate real opposing rollers with a feed gap and guided dough sheet")
	var axis:=c+Vector3(.051,-.007,-.343)
	var shaft:=_rays(solid.mesh,axis+Vector3.FORWARD*.110,axis+Vector3.BACK*.053,4)
	_ok(not shaft.is_empty(),"front wheel is seated on a visible coaxial metal shaft")
	print("FOUR_WINDS_GEOMETRY bounds=",box," near=",tri," far_opaque=",coarse," front=",depth," back=",back," roll_gap=",gap.size()," feed=",web.size()," failures=",errs)
	quit(0 if errs.is_empty() else 1)
func _rays(mesh:Mesh,from:Vector3,to:Vector3,family:int=-1)->Array[Vector3]:
	var arr:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var i:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	var families:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
	var out:Array[Vector3]=[]
	for k in range(0,i.size(),3):
		var t:=i[k]
		if family>=0 and roundi(families[t].x)!=family:continue
		var hit=Geometry3D.segment_intersects_triangle(from*100.,to*100.,v[t]*100.,v[i[k+1]]*100.,v[i[k+2]]*100.)
		if hit==null:continue
		var point:=Vector3(hit)*.01
		var same:=false
		for ref in out:
			if ref.distance_squared_to(point)<.0000000002:same=true
		if not same:out.append(point)
	out.sort_custom(func(a:Vector3,b:Vector3)->bool:return a.distance_squared_to(from)<b.distance_squared_to(from))
	return out
