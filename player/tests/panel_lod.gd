extends SceneTree
## Checks the index buffers of the mounted hero, rather than regenerating a test mesh.
var failures:Array[String]=[]
var checks:=0
func _initialize()->void: call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok: failures.append(label)
	print("PANEL ", "PASS " if ok else "FAIL ", label)

func _run()->void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var panels:Array[MeshInstance3D]=[]
	for inst:MeshInstance3D in get_first_node_in_group("player").get("avatar").find_children("*","MeshInstance3D",true,false):
		if inst.mesh.resource_name.begins_with("Bias-cut "): panels.append(inst)
	var connected:=0
	for panel in panels:
		if panel.skin and panel.skin.get_bind_count()==4: connected+=1
	check(panels.size()==3 and connected==2,"one coat body and two continuous skinned raglan sleeves")
	var triangles:=[0,0,0]
	var worst:=[0.,0.]
	var structure:=true; var coverage:=true; var anchored:=true; var rings_valid:=true; var seam:=true
	for inst in panels:
		var mesh:=inst.mesh as ArrayMesh
		var arrays:=mesh.surface_get_arrays(0)
		var full:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var width:=full[2]-full[0]
		var segments:=width-1
		var cap_indices:=segments*6 # cap triangle fans at both ends
		triangles[0]+=full.size()/3
		# Godot 4.8 serializes each level as (error, packed unsigned indices).
		# This test-only read inspects exactly what the native renderer received.
		var lods:Array=mesh.get("_surfaces")[0].get("lods",[])
		if lods.size()!=4 or width<4 or points.size()>=65536:
			structure=false;continue
		var prev:=full.size()
		for level in 2:
			var bytes:PackedByteArray=lods[2*level+1]
			var n:=bytes.size()/2
			triangles[level+1]+=n/3
			if n>=prev or n%6!=0 or n<=cap_indices or lods[level*2]<=0: structure=false;continue
			prev=n
			# Adjacent rings retain every angular sample, UV seam, winding and both closed caps.
			var low:=0;var high:=0;var j:=0
			for ix in range(0,n-cap_indices,6):
				var a:=bytes.decode_u16(2*ix)
				var b:=bytes.decode_u16(2*(ix+2))
				if j==0:
					high=b/width
					# The 0 and 2π vertices sit at the same point but have
					# different U coordinates; accidentally welding them breaks twill.
					if b+segments>=points.size() or points[b].distance_to(points[b+segments])>.00001 or absf(uv[b].x-uv[b+segments].x)<.9:
						seam=false
				if a!=low*width+j or b!=high*width+j or high<=low or b+1>=points.size():
					coverage=false;break
				if bytes.decode_u16((ix+1)*2)!=b+1 or bytes.decode_u16((ix+3)*2)!=a or bytes.decode_u16((ix+4)*2)!=a+1 or bytes.decode_u16((ix+5)*2)!=b+1: coverage=false;break
				var v0:=points[a]; var v1:=points[b]
				for skipped in range(low+1,high):
					var p:=points[skipped*width+j]
					if v1.y<=v0.y: rings_valid=false;continue
					var fraction:=inverse_lerp(v0.y,v1.y,p.y)
					worst[level]=maxf(worst[level],p.distance_to(v0.lerp(v1,fraction)))
				j+=1
				if j==segments: j=0;low=high
			var expected:=(full.size()-cap_indices)/(segments*6)
			if j!=0 or low!=expected: coverage=false
			for k in cap_indices:
				if bytes.decode_u16((n-cap_indices+k)*2)!=full[full.size()-cap_indices+k]: anchored=false
	check(structure,"progressively smaller native LOD index buffers")
	check(coverage and rings_valid and seam,"contiguous angular columns, closed UV seam, same winding")
	check(anchored,"every cap and cuff fan index unchanged")
	check(triangles[1]<triangles[0]*.60 and triangles[2]<triangles[0]*.38,"substantial reductions on the sewn panels")
	check(worst[0]<.0035 and worst[1]<.008,"bounded chord deviations at removed cloth samples")
	print("WUGANG_PANEL_LOD checks=",checks," failures=",failures," triangles=",triangles," max_chord_m=",worst)
	quit(0 if failures.is_empty() else 1)
