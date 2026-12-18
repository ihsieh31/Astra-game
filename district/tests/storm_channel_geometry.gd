extends SceneTree
## Measure the visual geometry (not collision) and test that a thin counterfeit cover fails.
var chunks:Array=[]
var errors:=PackedStringArray()
func _initialize()->void:call_deferred("run")
func _fail(s:String)->void:
	if errors.size()<10:errors.append(s)
func _add(n:MeshInstance3D)->void:
	chunks.append([n.global_transform*n.mesh.get_aabb(),n.global_transform*n.mesh.get_faces()])
func _segment(p:Vector3,q:Vector3):
	var best:=INF;var result=null
	var rect:=AABB(p,Vector3.ZERO).expand(q).grow(.00004)
	for chunk:Array in chunks:
		var a:AABB=chunk[0]
		if not rect.intersects(a):continue
		var f:PackedVector3Array=chunk[1]
		for it in range(0,f.size(),3):
			var v=Geometry3D.segment_intersects_triangle(p,q,f[it],f[it+1],f[it+2])
			if v is Vector3 and p.distance_squared_to(v)<best:
				best=p.distance_squared_to(v);result=v
	return result
func _height(x:float,z:float)->float:
	var v=_segment(Vector3(x,1.,z),Vector3(x,-.4,z))
	return v.y if v!=null else -8.
func run()->void:
	change_scene_to_file("res://district/district.tscn");await scene_changed
	var cells:=0;var total:=0;var ribs:=0;var slots:=0;var throats:=0
	for n in current_scene.get_children():
		if not n is MeshInstance3D or not n.mesh:continue
		if str(n.name).begins_with("Gutter"):
			cells+=1;total+=n.mesh.get_faces().size()/3
			if n.mesh.get_surface_count()!=1 or n.material_override.get_shader_parameter("roof_heights")==null:_fail("surface or shelter input")
		elif not (n.material_override is ShaderMaterial and n.material_override.shader.resource_path=="res://district/asphalt.gdshader"):continue
		_add(n)
	if OS.get_cmdline_user_args().has("--cover-negative"):
		var cover:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(.3,.01,.95)
		cover.mesh=mesh;current_scene.add_child(cover);cover.position=Vector3(-5.345,.010,18.);_add(cover)
	if cells!=16 or total<1700 or total>6500:_fail("coverage or surface budget")
	var mn:=1.;var mx:=0.
	for side:float in [-1.,1.]:
		for i in 8:
			var cz:=18.-11.8*i
			for j in 11:
				for x:float in [5.258,5.443]:
					var lean:=.029*(x-5.218)/.122 if x<5.348 else .029*(5.478-x)/.122
					var z:=cz-.413+j*.073+lean
					var bar:=_height(side*x,z);var sump:=_height(side*x,z+.0365)
					ribs+=1;slots+=1
					if absf(bar-.0015)>.0005:_fail("unseated rib")
					if sump<-.159 or sump>-.122:_fail("slot blocked")
					mn=minf(mn,bar-sump);mx=maxf(mx,bar-sump)
			for sign_z:float in [-1.,1.]:
				for x:float in [5.282,5.406]:
					throats+=1
					if _segment(Vector3(side*x,-.012,cz+sign_z*.53),Vector3(side*x,-.012,cz+sign_z*.442))!=null:_fail("water blocked beneath header")
					var p:=Vector3(side*x,-.012,cz+sign_z*.471)
					var soffit=_segment(p,p+Vector3(0.,.022,0.))
					if soffit==null or absf(soffit.y+.0075)>.0002:_fail("missing real header")
			var low:=_height(side*5.34,cz+.52)
			if _height(side*5.163,cz+.52)-low<.012 or _height(side*5.34,cz+3.9)-low<.004:_fail("graded spoon")
			if absf(_height(side*5.145,cz+1.))>.0005:_fail("asphalt seam")
	var colliders:=current_scene.get_node("StreetCollision").get_child_count()
	if colliders!=125:_fail("collider count")
	print("STORM_CHANNEL cells=",cells," faces=",total," open_slots=",slots," ribs=",ribs," forebays=",throats," depth_m=",mn,"..",mx," colliders=",colliders," failures=",errors)
	quit(0 if errors.is_empty() else 1)
