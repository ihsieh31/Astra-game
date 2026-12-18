extends SceneTree
## Optical and geometry contract for the far port shore, not a substitute for
## a playthrough or native frame comparison. Batch bounds are local metres.
var checks:=0
var failures:Array[String]=[]
func _initialize()->void:call_deferred("_run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures.append(what);push_error("BANK "+what)
func _run()->void:
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed;await process_frame
	var pier:=get_first_node_in_group(&"east_tally") as Node3D
	var bank:=pier.get_node("WorkingBank") as Node3D
	var children:=bank.get_children()
	var shader:Material
	var bounds:Array[AABB]=[]
	var styles:={}
	var tris:=0
	var all_wound:=true;var opaque_single:=true
	for node:MeshInstance3D in children:
		opaque_single=opaque_single and node.mesh.get_surface_count()==1
		var mat:=node.mesh.surface_get_material(0)
		if not shader:shader=mat
		opaque_single=opaque_single and mat==shader
		bounds.append(node.global_transform*node.mesh.get_aabb())
		var arr:=node.mesh.surface_get_arrays(0)
		var p:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		for uv:Vector2 in arr[Mesh.ARRAY_TEX_UV2]:styles[roundi(uv.x)]=true
		for i in range(0,idx.size(),3):
			var a:=idx[i];var b:=idx[i+1];var c:=idx[i+2]
			all_wound=all_wound and (p[b]-p[a]).cross(p[c]-p[a]).dot(n[a])<-.00001
			tris+=1
	check(children.size()==3 and opaque_single,"three contiguous frontage batches reuse one opaque shader")
	check(shader is ShaderMaterial and styles.size()==10,"all ten authored finish tags reach the actual mesh")
	check(all_wound,"every indexed face has outward normal and clockwise nondegenerate winding")
	var offshore:=bounds.size()==3
	for box:AABB in bounds:offshore=offshore and box.position.x>96.0 and box.position.y< -1.13
	check(offshore,"all geometry east of rain atlas and all three seawalls extend through water")
	check(bounds.size()==3 and bounds[0].end.y>9.0 and bounds[1].end.y>7.0 and bounds[2].end.y>13.0,"distinct gable, works roof and stack skyline survive batching")
	check(tris<6000,"whole bank stays under six thousand authored triangles")
	check(bank.find_children("*","Light3D",true,false).is_empty() and bank.find_children("*","CollisionObject3D",true,false).is_empty(),"no new per-pixel lights or physics on the non-navigable bank")
	print("BANK_STRUCTURE checks=%d failures=%s triangles=%d finishes=%d"%[checks,JSON.stringify(failures),tris,styles.size()])
	quit(0 if failures.is_empty() else 1)
