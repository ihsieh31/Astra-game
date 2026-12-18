extends SceneTree
## Bake only static, built geometry. Store the highest substantial horizontal
## triangle covering each texel center; no physics raycasts or editor plugin.
const ORIGIN := Vector2(-48,-152)
const SIZE := Vector2i(576,816)
const CELL := 0.25
const LIMIT := 20.0
var heights := PackedByteArray()
var meshes := 0
var faces := 0
var cache := {}
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Rebake requires the native renderer to read instanced mesh transforms.")
		quit(2); return
	heights.resize(SIZE.x*SIZE.y)
	var host := Node3D.new()
	root.add_child(host)
	for path:String in ["res://district/district.tscn","res://market/market.tscn","res://landmark/landmark.tscn","res://crossing/crossing.tscn","res://workpier/workpier.tscn"]:
		var instance:Node=load(path).instantiate()
		host.add_child(instance)
		_visit(instance)
	var image := Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_L8,heights)
	var filename := OS.get_environment("WUGANG_ROOF_BAKE")
	if filename.is_empty(): filename = ProjectSettings.globalize_path("res://weather/roof_height.png")
	if meshes < 1000 or image.get_pixel(112,735).r*LIMIT < 3.0 or image.get_pixel(392,730).r*LIMIT < 3.0:
		printerr("Incomplete static geometry scan; refusing to replace roof map.")
		quit(2); return
	var err := image.save_png(filename)
	print("ROOF_BAKE meshes=%d faces=%d bytes=%d error=%s" % [meshes,faces,heights.size(),err])
	host.queue_free()
	await process_frame
	quit(0 if err == OK else 1)

func _visit(node:Node) -> void:
	# Moving boat and its wake must never leave a phantom roof at its mooring.
	if node is AnimatableBody3D or node is CanvasItem or node is Label3D or node.is_in_group(&"rain_bake_exclude"): return
	if node is MeshInstance3D and node.mesh and node.is_visible_in_tree():
		_raster_mesh(node.mesh,node.global_transform)
	elif node is MultiMeshInstance3D and node.multimesh and node.is_visible_in_tree():
		var mm:MultiMesh=node.multimesh
		for i:int in mm.instance_count:
			_raster_mesh(mm.mesh,node.global_transform*mm.get_instance_transform(i))
	for child in node.get_children(): _visit(child)

func _raster_mesh(mesh:Mesh, xf:Transform3D) -> void:
	var box:AABB=xf*mesh.get_aabb()
	if box.end.y < 1.7 or box.size.x*box.size.z < .06: return
	if not cache.has(mesh): cache[mesh]=mesh.get_faces()
	var vs:PackedVector3Array=cache[mesh]
	meshes+=1
	for i:int in range(0,vs.size(),3):
		var a := xf*vs[i]
		var b := xf*vs[i+1]
		var c := xf*vs[i+2]
		if maxf(a.y,maxf(b.y,c.y))<1.7: continue
		var u := Vector2(b.x-a.x,b.z-a.z)
		var v := Vector2(c.x-a.x,c.z-a.z)
		var area := u.cross(v)
		if absf(area)<.012: continue
		var p := Vector2(a.x,a.z)
		var mi := ((p+Vector2.ZERO.min(u).min(v)-ORIGIN)/CELL-Vector2(.5,.5)).ceil()
		var ma := ((p+Vector2.ZERO.max(u).max(v)-ORIGIN)/CELL-Vector2(.5,.5)).floor()
		faces+=1
		for z:int in range(maxi(0,int(mi.y)),mini(SIZE.y-1,int(ma.y))+1):
			for x:int in range(maxi(0,int(mi.x)),mini(SIZE.x-1,int(ma.x))+1):
				var pt := ORIGIN + (Vector2(x,z)+Vector2(.5,.5))*CELL-p
				var w1 := pt.cross(v)/area
				var w2 := u.cross(pt)/area
				if minf(w1,w2)<-.00001 or w1+w2>1.00001: continue
				var h := a.y+(b.y-a.y)*w1+(c.y-a.y)*w2
				if h>=1.7:
					var idx := x+z*SIZE.x
					heights[idx]=maxi(heights[idx],clampi(roundi(h*255/LIMIT),1,255))
