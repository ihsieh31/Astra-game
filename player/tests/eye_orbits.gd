extends SceneTree
## Mount the exported eyes from the actual game. A glued-on white patch could
## pass the old winding test but must fail the depth-ray and seam topology here.
var fails:Array[String]=[]
func _initialize()->void: call_deferred("_run")
func _need(ok:bool,message:String)->void:
	if not ok:fails.append(message)
func _run()->void:
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	for i in 28:await physics_frame
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	var head:=actor.find_child("Head",true,false) as Node3D
	var face:=head.find_child("Duty07_Face",true,false) as MeshInstance3D
	var mesh:=face.mesh as ArrayMesh
	var skin:=mesh.surface_get_arrays(0)
	var eyes:=mesh.surface_get_arrays(1)
	var sv:PackedVector3Array=skin[Mesh.ARRAY_VERTEX]
	var ev:PackedVector3Array=eyes[Mesh.ARRAY_VERTEX]
	var si:PackedInt32Array=skin[Mesh.ARRAY_INDEX]
	var ei:PackedInt32Array=eyes[Mesh.ARRAY_INDEX]
	var uv:PackedVector2Array=skin[Mesh.ARRAY_TEX_UV]
	var z:PackedVector2Array=eyes[Mesh.ARRAY_TEX_UV]
	var edge_counts:Dictionary={}
	var used_skin:Dictionary={}
	for i in si:used_skin[i]=true
	for i in range(0,ei.size(),3):
		for j in 3:
			var a:=ei[i+j]
			var b:=ei[i+(j+1)%3]
			var pair:=Vector2i(mini(a,b),maxi(a,b))
			edge_counts[pair]=edge_counts.get(pair,0)+1
	var border:Dictionary={}
	for pair:Vector2i in edge_counts:
		if edge_counts[pair]==1:border[pair.x]=true;border[pair.y]=true
	_need(border.size()==124,"two 62-vertex corneal perimeters")
	var max_gap:=0.
	for i in border.keys():
		var e:=ev[i]
		var best:=1.
		for j in used_skin:
			var p:=sv[j]
			if absf(p.x-e.x)>0.00013 or absf(p.y-e.y)>0.00013:continue
			best=minf(best,e.distance_to(p))
		max_gap=maxf(max_gap,best)
	_need(max_gap<.00005,"both lid seams meet skin within 0.05 mm")
	for side:float in [-1.,1.]:
		for dx:float in [-.008,0.,.008]:
			var x:=(.0345+dx)*side
			var origin:=Vector3(x,.1658,-.13)
			var a:=origin+Vector3.BACK*.082
			_need(_hit(origin,a,ev,ei),"cornea is visible in socket "+str(side)+"/"+str(dx))
			_need(not _hit(origin,a,sv,si),"no skin slab underneath eye aperture "+str(side)+"/"+str(dx))
	var low:=1.;var high:=0.
	for p in uv:
		low=minf(low,p.x)
		high=maxf(high,p.x)
	_need(low<.61 and high>.66 and z[0].x<.31,"skin and eyes vary surface roughness independently")
	var sm:=mesh.surface_get_material(0) as StandardMaterial3D
	var em:=mesh.surface_get_material(1) as StandardMaterial3D
	_need(sm.roughness_texture!=null and em.roughness_texture!=null,"both embedded Forward+ roughness lookups imported")
	print("WUGANG_EYE_ORBITS rim_vertices=",border.size()," seam_gap_mm=",max_gap*1000.," skin_roughness_min_max=",Vector2(low,high)," failures=",fails)
	quit(0 if fails.is_empty() else 1)
func _hit(a:Vector3,b:Vector3,v:PackedVector3Array,t:PackedInt32Array)->bool:
	for i in range(0,t.size(),3):
		var p:=v[t[i]];var q:=v[t[i+1]];var r:=v[t[i+2]]
		if a.x<minf(p.x,minf(q.x,r.x)) or a.x>maxf(p.x,maxf(q.x,r.x)):continue
		if a.y<minf(p.y,minf(q.y,r.y)) or a.y>maxf(p.y,maxf(q.y,r.y)):continue
		if Geometry3D.segment_intersects_triangle(a*100.,b*100.,p*100.,q*100.,r*100.)!=null:return true
	return false
