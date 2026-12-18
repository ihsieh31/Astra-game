extends SceneTree
## Check the installed trolley, not an art-source stand-in. Metre dimensions
## below are local to its unchanged harbour registration point. Partial rays
## test wheels in isolation, ignoring the body legitimately behind them.
var v:PackedVector3Array
var idx:PackedInt32Array
var tag:PackedVector2Array
var errors:Array[String]=[]
func _initialize()->void:call_deferred("_run")
func _expect(ok:bool,msg:String)->void:
	if not ok:errors.append(msg)
func _run()->void:
	if change_scene_to_file("res://district/district.tscn")!=OK:quit(2);return
	await scene_changed;await physics_frame
	var trolley:=current_scene.get_node_or_null("SeaboardNoodleTrolley") as MeshInstance3D
	if not trolley or not trolley.mesh:printerr("Trolley is absent from its district");quit(1);return
	var mesh:=trolley.mesh as ArrayMesh
	_expect(mesh.get_surface_count()==1 and trolley.material_override is ShaderMaterial,"one opaque workshop surface")
	_expect(trolley.position.distance_to(Vector3(-6.87,.087,19.48))<.0001,"same cart station")
	var ar:=mesh.surface_get_arrays(0)
	v=ar[Mesh.ARRAY_VERTEX];idx=ar[Mesh.ARRAY_INDEX];tag=ar[Mesh.ARRAY_TEX_UV2]
	var ns:PackedVector3Array=ar[Mesh.ARRAY_NORMAL]
	var seen:Dictionary={};var bad:=0;var inv:=0;var touches:={}
	for i in v.size():
		if not v[i].is_finite() or not ns[i].is_finite() or absf(ns[i].length_squared()-1.)>.02:bad+=1
		var k:=roundi(tag[i].x);seen[k]=true
		if k==5:
			var wheel:=Vector2i(signi(roundi(20*v[i].x)),signi(roundi(20*v[i].z)))
			if not touches.has(wheel) or v[i].y<Vector3(touches[wheel]).y:touches[wheel]=v[i]
	for i in range(0,idx.size(),3):
		var a:=idx[i];var b:=idx[i+1];var c:=idx[i+2]
		if (v[b]-v[a]).cross(v[c]-v[a]).dot(ns[a]+ns[b]+ns[c])>.000001:inv+=1
	_expect(bad==0 and inv==0 and seen.size()==11,"finite normals, clockwise faces, eleven material families")
	var contact_ok:=touches.size()==4
	for local:Vector3 in touches.values():
		var world:=trolley.to_global(local)
		var ray:=PhysicsRayQueryParameters3D.create(world+Vector3.UP*.050,world-Vector3.UP*.050)
		var hit:=trolley.get_world_3d().direct_space_state.intersect_ray(ray)
		contact_ok=contact_ok and hit.has("position") and world.distance_to(Vector3(hit.get("position",Vector3.INF)))<.0005
	_expect(contact_ok,"all four tyres contact the actual sidewalk collider within half a millimetre")
	var lods:Array=mesh.get("_surfaces")[0].get("lods",[])
	var tri:Array[int]=[idx.size()/3]
	for j in range(1,lods.size(),2):tri.append(lods[j].size()/6)
	_expect(tri.size()==3 and tri[0]<=18000 and tri[0]>tri[1] and tri[1]>tri[2] and tri[2]<tri[0]*.64,"three decreasing geometry levels")
	var box:=mesh.get_aabb()
	_expect(box.position.y>=-.0045 and box.end.y<2.10 and box.end.y>2.02 and box.size.z<=1.58 and box.size.x<=1.16,"same visual envelope and grounded")
	var missing:=0;var rubber:=0
	for j in 27:
		var a:=TAU*(j+.37)/27.
		if not _hit(Vector3(.53,.272+.157*cos(a),.422+.157*sin(a)),Vector3(.404,.272+.157*cos(a),.422+.157*sin(a))):missing+=1
		if _hit(Vector3(.53,.272+.264*cos(a),.422+.264*sin(a)),Vector3(.404,.272+.264*cos(a),.422+.264*sin(a)),5):rubber+=1
	_expect(missing>=17 and rubber==27,"wheel is a real open annulus with separate spokes")
	var steam:=Vector3(-.036,1.015,-.345)
	_expect(not _hit(steam,steam-Vector3.UP*.090,3) and _hit(steam,steam-Vector3.UP*.18,10),"true counter opening with recessed broth")
	_expect(_hit(Vector3(0,1.28,.345),Vector3(0,1.12,.345),0),"formed lid over rear stock station")
	var match_count:=0
	for col in current_scene.get_node("StreetCollision").get_children():
		if col is CollisionShape3D and col.shape is BoxShape3D and col.position.distance_to(trolley.position+Vector3(0,.54,0))<.0001 and col.shape.size.distance_to(Vector3(.77,.66,1.33))<.0001:match_count+=1
	_expect(match_count==1,"original collider size and transform")
	print("NOODLE_CART_GEOMETRY triangles=",tri," vertices=",v.size()," wheel_apertures=",missing," rubber=",rubber," contacts=",touches.size()," bad_normals=",bad," inverted=",inv," bounds=",box," failures=",errors)
	quit(0 if errors.is_empty() else 1)
func _hit(start:Vector3,end:Vector3,kind:int=-1)->bool:
	for j in range(0,idx.size(),3):
		var ii:=idx[j]
		if kind>=0 and roundi(tag[ii].x)!=kind:continue
		var a:=v[ii];var b:=v[idx[j+1]];var c:=v[idx[j+2]]
		if Geometry3D.segment_intersects_triangle(start,end,a,b,c)!=null:return true
	return false
