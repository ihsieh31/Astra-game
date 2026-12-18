extends SceneTree
const Instrument=preload("res://story/instrument.gd")
const Rack=preload("res://story/wind_rack.gd")
var failures:=PackedStringArray()
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok and not failures.has(msg):failures.append(msg)
func _clearance(rack:Node3D)->float:
	var out:=INF
	for i in 4:
		var j:=i+1
		var a:Node3D=rack.chimes[i];var b:Node3D=rack.chimes[j]
		var end_a:=a.to_global(Vector3.DOWN*(Rack.DROPS[i]+Rack.MOUTH_LENGTHS[i]))
		var end_b:=b.to_global(Vector3.DOWN*(Rack.DROPS[j]+Rack.MOUTH_LENGTHS[j]))
		var top_a:=a.to_global(Vector3.DOWN*Rack.DROPS[i])
		var top_b:=b.to_global(Vector3.DOWN*Rack.DROPS[j])
		var near:=Geometry3D.get_closest_points_between_segments(end_a,top_a,end_b,top_b)
		out=minf(out,near[0].distance_to(near[1])-Rack.TUBE_RADII[i]-Rack.TUBE_RADII[j]-.005)
	return out
func _energy(rack:Node3D)->float:
	var e:=0.
	for i in 5:e+=rack.angles[i].length_squared()+rack.rates[i].length_squared()*.028
	return e
func run()->void:
	var unit:=Instrument.new();unit.setup(2);root.add_child(unit)
	var rack:=unit.wind_rack
	rack.set_process(false)
	var collision:=unit.find_children("*","CollisionShape3D",true,false)
	check(collision.size()==1,"unchanged collider count")
	if collision.size()==1:
		check(collision[0].shape.size.is_equal_approx(Vector3(.8,2.,.24)) and collision[0].position.is_equal_approx(Vector3(0.,1.,-.05)),"unchanged collision shape and footprint")
	unit.set_state(1)
	var coords:Array[Vector3]=[]
	var distinct:=0.
	var far:=INF
	var timber_clear:=INF
	for j in 5:coords.append(rack.chimes[j].position)
	for i in 174:
		unit.set_capture(i/174.)
		rack._integrate(Rack.STEP)
		rack._set_poses()
		far=minf(far,_clearance(rack))
		distinct=maxf(distinct,rack.angles[1].distance_to(rack.angles[2]))
		for j in 5:
			var tip:Vector3=rack.chimes[j].to_global(Vector3.DOWN*(Rack.DROPS[j]+Rack.MOUTH_LENGTHS[j]))
			timber_clear=minf(timber_clear,Rack.FRAME_X-.045-absf(tip.x)-Rack.TUBE_RADII[j])
			check(coords[j].is_equal_approx(rack.chimes[j].position),"suspension moved away from its pin")
			check(rack.angles[j].abs().x<=Rack.LIMIT.x and rack.angles[j].abs().y<=Rack.LIMIT.y,"exceeded mechanical stops")
	var engaged_energy:=_energy(rack)
	unit.set_capture(0.)
	check(rack.release_left>0. and rack.state==1,"release aborts with real decay")
	for i in 85:
		rack._integrate(Rack.STEP)
		rack._set_poses()
		far=minf(far,_clearance(rack))
	var settled:=_energy(rack)
	check(settled<engaged_energy*.66,"weighted chimes should not perpetually swing at recording amplitude")
	check(distinct>.024,"separate tube phase response")
	check(far>.013,"adjacent tubes physically clear throughout sampling and release")
	check(timber_clear>.005,"pipe mouths must clear wood uprights")
	check(absf(rack.vane_angle)>.05,"small telltale responds to modelled direction")
	unit.set_capture(.73)
	unit.set_state(2)
	check(rack.release_left>0. and rack.capture==0.,"complete transitions to return")
	for i in 103:rack._integrate(Rack.STEP)
	check(rack.release_left==0. and rack.capture==0. and rack.state==2,"completed styling does not loop the record animation")
	var loaded:=Instrument.new();loaded.setup(2);root.add_child(loaded);loaded.set_state(2)
	check(loaded.wind_rack.release_left==0. and loaded.wind_rack.capture==0.,"load doesn't manufacture a new take")
	loaded.free()
	# An open mouth has true interior walls and no triangle over the bore.
	for i in 5:
		var mesh_item:MeshInstance3D=rack.chimes[i].get_node("BoredMetalToneTube")
		var a:=mesh_item.mesh.surface_get_arrays(0)
		var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var mouth:float=-Rack.MOUTH_LENGTHS[i]-Rack.DROPS[i]
		var ring_count:=0
		for j in range(0,ids.size(),3):
			var p:=vs[ids[j]];var q:=vs[ids[j+1]];var r:=vs[ids[j+2]]
			if absf(p.y-mouth)+absf(q.y-mouth)+absf(r.y-mouth)>.00003:continue
			ring_count+=1
			check(not Geometry2D.is_point_in_polygon(Vector2.ZERO,PackedVector2Array([Vector2(p.x,p.z),Vector2(q.x,q.z),Vector2(r.x,r.z)])),"mouth is incorrectly capped")
		check(ring_count>=48,"real annular cut edge")
	var meshes:=rack.find_children("*","MeshInstance3D",true,false)
	var tris:=0
	for m:MeshInstance3D in meshes:
		check(m.mesh.get_surface_count()==1,"one batch per rigid section")
		tris+=m.mesh.surface_get_array_index_len(0)/3
	check(meshes.size()<=10 and tris<12500,"visual mesh budget")
	print("WIND_MECHANICS_RESULT chimes=5 surfaces=",meshes.size()," tris=",tris," min_clear_m=",far," timber_clear_m=",timber_clear," phase_spread_rad=",distinct," energy=",engaged_energy," decay=",settled," failures=",failures)
	unit.free()
	quit(0 if failures.is_empty() else 1)
