extends SceneTree
## Gate real mounted geometry, its wheel apertures and the preserved collider.
## The normal-camera and close render audit is separate (scooter_views.gd).
var checks:=0
var failed:Array[String]=[]
var verts:PackedVector3Array
var ndx:PackedInt32Array

func _initialize()->void:call_deferred("_run")
func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed.append(label)
func _run()->void:
	if change_scene_to_file("res://district/district.tscn")!=OK:quit(2);return
	await scene_changed;await physics_frame;await physics_frame
	var bikes:Array[MeshInstance3D]=[]
	for n in current_scene.get_children():
		if n is MeshInstance3D and n.mesh and n.mesh.resource_name=="Original Harbor Step-Through":bikes.append(n)
	_check(bikes.size()==2,"both parked locations use the authored mesh")
	if bikes.size()!=2:
		print("SCOOTER_GEOMETRY checks=",checks," failures=",failed);quit(1);return
	var bike:=bikes[0] if bikes[0].position.x>0. else bikes[1]
	var other:=bikes[1] if bike==bikes[0] else bikes[0]
	_check(bike.mesh==other.mesh and bike.mesh.get_surface_count()==1,"shared opaque one-surface asset")
	_check(bike.position.distance_to(Vector3(4.83,.029,11.8))<.0001 and absf(bike.rotation.y+.16)<.0001 and other.position.distance_to(Vector3(-4.91,.029,4.85))<.0001 and absf(other.rotation.y-.22)<.0001,"both curbside registration points unchanged")
	_check(bike.material_override is ShaderMaterial and other.material_override is ShaderMaterial and bike.material_override!=other.material_override and bike.material_override.get_shader_parameter("lacquer")!=other.material_override.get_shader_parameter("lacquer"),"independent paint, shared finish shader")
	var arr:=bike.mesh.surface_get_arrays(0)
	verts=arr[Mesh.ARRAY_VERTEX];ndx=arr[Mesh.ARRAY_INDEX]
	var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var tags:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
	var seen:Dictionary={};var bad:=0;var invert:=0;var nose_y:=INF;var tail_y:=INF
	for i in verts.size():
		seen[roundi(tags[i].x)]=true
		if tags[i].y>.5:
			if verts[i].z<0.:nose_y=minf(nose_y,verts[i].y+bike.position.y)
			else:tail_y=minf(tail_y,verts[i].y+bike.position.y)
		if not verts[i].is_finite() or not normals[i].is_finite() or normals[i].length_squared()<.97:bad+=1
	for at in range(0,ndx.size(),3):
		var a:=ndx[at];var b:=ndx[at+1];var c:=ndx[at+2]
		var cross:=(verts[b]-verts[a]).cross(verts[c]-verts[a])
		if cross.dot(normals[a]+normals[b]+normals[c])>.000001: invert+=1
	_check(seen.size()==10 and bad==0 and invert==0,"ten finishes, valid normals and outward face orientation")
	_check(ndx.size()/3<=18000 and ndx.size()/3>=3000,"bounded fine geometry")
	_check(absf(nose_y)<.001 and absf(tail_y)<.001,"both tires planted on asphalt")
	var lods:Array=bike.mesh.get("_surfaces")[0].get("lods",[])
	var lod_triangles:Array[int]=[ndx.size()/3]
	for i in range(1,lods.size(),2):lod_triangles.append(lods[i].size()/6)
	_check(lod_triangles.size()==3 and lod_triangles[0]>lod_triangles[1] and lod_triangles[1]>lod_triangles[2] and lod_triangles[2]>1500,"native distance LOD retains complete shells")
	var bounds:=bike.mesh.get_aabb()
	_check(absf(bounds.position.y+bike.position.y)<.004 and bounds.end.y<1.40 and bounds.end.y>1.20 and bounds.size.x>.68 and bounds.size.x<.80 and bounds.size.z>1.75 and bounds.size.z<2.1,"metre scale, ground registration and handlebar span")
	_check(not _side_hit(.64,-.215) and _side_hit(.36,-.215),"open leg-through above a formed footboard")
	var apertures:=0;var tyre:=0
	for j in 25:
		var a:=TAU*float(j)/25.+.09
		if not _side_hit(.236+.13*cos(a),-.67+.13*sin(a)):apertures+=1
		if _side_hit(.236+.231*cos(a),-.67+.231*sin(a)):tyre+=1
	_check(apertures>=12 and tyre==25,"tire annulus and visible cast-spoke apertures")
	var sizes_ok:=true
	for m:MeshInstance3D in bikes:
		var found:=0
		for n in current_scene.get_node("StreetCollision").get_children():
			if n is CollisionShape3D and n.shape is BoxShape3D and n.position.distance_to(m.to_global(Vector3(0,.47,.04)))<.001 and n.shape.size.distance_to(Vector3(.50,.16,1.39))<.001 and absf(n.rotation.y-m.rotation.y)<.001:found+=1
		sizes_ok=sizes_ok and found==1
	_check(sizes_ok,"both existing collision box transforms and extents")
	print("SCOOTER_GEOMETRY checks=",checks," failures=",failed," triangles=",ndx.size()/3," open_angles=",apertures," tyre_angles=",tyre," bad_normals=",bad," backfaces=",invert," bounds=",bounds," lod_triangles=",lod_triangles," tread_contacts=",Vector2(nose_y,tail_y))
	quit(0 if failed.is_empty() else 1)
func _side_hit(y:float,z:float)->bool:
	var o:=Vector3(.55,y,z)
	for k in range(0,ndx.size(),3):
		var a:=verts[ndx[k]];var b:=verts[ndx[k+1]];var c:=verts[ndx[k+2]]
		if y>maxf(a.y,maxf(b.y,c.y))+.000001 or y<minf(a.y,minf(b.y,c.y))-.000001 or z>maxf(a.z,maxf(b.z,c.z))+.000001 or z<minf(a.z,minf(b.z,c.z))-.000001:continue
		if Geometry3D.ray_intersects_triangle(o,Vector3.LEFT,a,b,c)!=null:return true
	return false
