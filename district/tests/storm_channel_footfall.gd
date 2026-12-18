extends SceneTree
## Actual sole vertices and undersole face centers against the opaque upward cast-iron surface.
## Positive clearance means floating. Exclude already elevated curb from the road-only summaries.
var actor:CharacterBody3D
var held:={}
var feet:Array=[]
var grid:Dictionary={}
var still:Array[float]=[]
var walking:Array[float]=[]
var every:Array[float]=[]
var failures:=PackedStringArray()
var ticks:=0
func _initialize()->void:call_deferred("run")
func _ticks(n:int)->void:
	for i in n:
		await physics_frame;await process_frame;ticks+=1
		if feet.size()!=0:measure()
func _key(k:Key,down:bool)->void:
	if held.get(k,false)==down:return
	held[k]=down;var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func walk(goal:float,x:bool)->void:
	var lo:=KEY_A if x else KEY_W;var hi:=KEY_D if x else KEY_S
	for i in 900:
		var gap:=goal-(actor.position.x if x else actor.position.z)
		if absf(gap)<.045:break
		_key(lo,gap<0.);_key(hi,gap>0.);_key(KEY_SHIFT,absf(gap)>3.);await _ticks(1)
	_key(lo,false);_key(hi,false);_key(KEY_SHIFT,false);await _ticks(18)
	if absf(goal-(actor.position.x if x else actor.position.z))>.72:failures.append("route blocked")
func run()->void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke"):quit(2);return
	change_scene_to_file("res://shell/main.tscn");await scene_changed
	actor=get_first_node_in_group("player");var rig:Node=actor.get("avatar")
	var inlet:MeshInstance3D=current_scene.find_child("GutterWest00",true,false)
	if not inlet:push_error("missing inlet");quit(1);return
	index_iron(inlet)
	for side in ["BootL","BootR"]:
		var boot:Node3D=rig.find_child(side,true,false);var sole:MeshInstance3D=boot.get_child(0)
		var verts:=sole.mesh.get_faces();var pts:Dictionary={}
		for i in range(0,verts.size(),3):
			if minf(verts[i].y,minf(verts[i+1].y,verts[i+2].y))>-.085:continue
			for j in 3:pts[verts[i+j]]=true
			pts[(verts[i]+verts[i+1]+verts[i+2])/3.]=true
		feet.append([boot,sole,PackedVector3Array(pts.keys())])
	await _ticks(30);await walk(-5.12,true);await walk(16.35,false);await walk(20.1,false)
	await walk(-5.28,true);await walk(18.,false);await _ticks(75)
	await walk(17.03,false);await walk(19.,false);await walk(18.,false);await walk(-5.77,true);await walk(-4.8,true)
	still.sort();walking.sort();every.sort()
	if still.size()<60 or walking.size()<16:failures.append("not enough supported shoe samples")
	if not still.is_empty() and (absf(q(still,.5))>6. or q(still,.95)>10. or q(still,.05)<-10.):failures.append("foot floats or sinks while planted")
	print("STORM_FOOT route_ticks=",ticks," stable=",still.size()," stable_p05_p50_p95_mm=",[q(still,.05),q(still,.5),q(still,.95)]," moving_road=",walking.size()," moving_road_p05_p50_p95_mm=",[q(walking,.05),q(walking,.5),q(walking,.95)]," all=",every.size()," all_min_max_mm=",[q(every,0.),q(every,1.)]," failures=",failures)
	quit(0 if failures.is_empty() else 1)
func q(a:Array[float],v:float)->float:
	return snappedf(a[clampi(roundi((a.size()-1)*v),0,a.size()-1)],.01) if not a.is_empty() else NAN
func cell(v:Vector2)->Vector2i:return Vector2i(floori(v.x*33.),floori(v.y*33.))
func index_iron(n:MeshInstance3D)->void:
	var buf:=n.mesh.surface_get_arrays(0);var vs:PackedVector3Array=n.global_transform*(buf[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ns:PackedVector3Array=buf[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=buf[Mesh.ARRAY_TEX_UV];var ix:PackedInt32Array=buf[Mesh.ARRAY_INDEX]
	for i in range(0,ix.size(),3):
		var k:=ix[i]
		if ns[k].y<.995 or absf(uv[k].x-1.)>.001:continue
		var p:=PackedVector2Array()
		for j in 3:
			var v:=vs[ix[i+j]];p.append(Vector2(v.x,v.z))
		var start:=cell(p[0].min(p[1]).min(p[2]));var end:=cell(p[0].max(p[1]).max(p[2]))
		for x in range(start.x,end.x+1):
			for z in range(start.y,end.y+1):
				var key:=Vector2i(x,z)
				if not grid.has(key):grid[key]=[]
				grid[key].append([p,vs[k].y])
func height(v:Vector3)->float:
	var p:=Vector2(v.x,v.z);var key:=cell(p)
	if grid.has(key):
		for rec:Array in grid[key]:
			var tri:PackedVector2Array=rec[0]
			if Geometry2D.point_is_inside_triangle(p,tri[0],tri[1],tri[2]):return rec[1]
	return -INF
func measure()->void:
	if not actor.is_on_floor() or absf(actor.position.x)<4.8 or absf(18.-actor.position.z)>.9:return
	var pair:Array=[]
	for f:Array in feet:
		var vs:PackedVector3Array=f[1].global_transform*f[2]
		var all:=INF;var on:=INF;var on_world:=INF;var hits:=0
		for v in vs:
			all=minf(all,v.y);var h:=height(v)
			if not is_finite(h):continue
			on=minf(on,v.y-h);on_world=minf(on_world,v.y);hits+=1
		pair.append([all,on,hits,f[0],on_world])
	for i in 2:
		var d:Array=pair[i]
		if d[2]<2 or d[0]>pair[1-i][0]+.010 or absf(d[0]-d[4])>.008 or absf(d[3].rotation.x)>.18:continue
		var gap:float=1000.*float(d[1]);every.append(gap)
		if actor.position.y<.035:
			if actor.get_real_velocity().length()<.02:still.append(gap)
			else:walking.append(gap)
