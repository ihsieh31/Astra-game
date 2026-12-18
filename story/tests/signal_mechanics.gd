extends SceneTree
const Instrument=preload("res://story/instrument.gd")
const Terminal=preload("res://story/signal_terminal.gd")
var failures:=PackedStringArray()
func _initialize()->void:call_deferred("run")
func check(on:bool,msg:String)->void:
	if not on and not failures.has(msg):failures.append(msg)
func run()->void:
	var unit:=Instrument.new();unit.setup(3);root.add_child(unit)
	var lens:=unit.signal_terminal
	var collision:=unit.find_children("*","CollisionShape3D",true,false)
	check(collision.size()==1,"original collider count")
	if collision.size()==1:
		check(collision[0].shape.size.is_equal_approx(Vector3(.67,2.15,.60)) and collision[0].position.is_equal_approx(Vector3(0.,1.075,0.)),"original collider size and offset")
	var lights:=unit.find_children("*","Light3D",true,false)
	check(lights.size()==1 and lights[0]==unit.beacon,"exactly one original illumination role")
	var beam:=unit.beacon
	check(is_equal_approx(beam.light_energy,3.2) and beam.spot_range==17. and beam.spot_angle==17. and absf(beam.rotation.x+.12)<.00001 and beam.light_color.is_equal_approx(Color("#ffe0a0")),"original beam settings")
	check(beam.global_position.is_equal_approx(Terminal.AXLE),"unchanged light origin")
	unit.set_state(1)
	var old:=0.
	for i in 101:
		unit.set_capture(i*.01)
		check(not beam.is_visible_in_tree() and lens.rotor.rotation.y==0.,"preview cannot cast or sweep")
		var d:float=lens.drive
		var crank:float=lens.input_pinion.rotation.z
		var back:float=lens.follower.rotation.z
		check(d>=old and absf(d*Terminal.INPUT_ANGLE+crank)<.00001 and absf(back+crank*Terminal.GEAR_RATIO)<.00001,"real proportional inverse gears")
		check(absf(lens.needle_rack.position.y-(.972+Terminal.DRIVEN_R*back))<.00001,"rack follows pitch radius")
		check(is_equal_approx(lens.shutter_material.get_shader_parameter("openness"),smoothstep(.14,.89,d)),"shutters follow transmission")
		old=d
	var arr:=lens.shutter_batch.mesh.surface_get_arrays(0)
	var pivots:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
	var hinges:={}
	for v in pivots:hinges[v]=true
	check(hinges.size()==8,"eight distinct physical pivots, one batch")
	var percent:=100.*(.056*cos(Terminal.SHUTTER_STOP)+.006*sin(Terminal.SHUTTER_STOP))/.056
	check(percent<32.,"live shutters leave an open projection aperture")
	unit.set_capture(0.)
	for i in 19:lens._process(1./60.)
	check(lens.drive==0. and not beam.is_visible_in_tree(),"abort springs home without false signal")
	unit.set_state(2)
	check(beam.is_visible_in_tree() and is_equal_approx(lens.drive,1.),"committed route opens and powers optic")
	var start:=lens.rotor.rotation.y
	for i in 60:lens._process(1./60.)
	check(absf(angle_difference(start,lens.rotor.rotation.y)-.90)<.0001 and beam.global_position.is_equal_approx(Terminal.AXLE),"same sweep speed and world-space origin")
	unit.set_state(0)
	check(not beam.is_visible_in_tree() and lens.drive==0.,"new shift relocks mechanism")
	# The guard lip remains inside the optical train while the fixed backing
	# fills the bore even off-axis. A patch of shader tint cannot pass this.
	check(Terminal.REFLECTOR_LIP>-.135 and Terminal.BACKER_FACE<.14,"clearance from hinged shutters")
	var barrel:MeshInstance3D=lens.rotor.get_node("CastLensBarrelYokeAndDriveDeck")
	var selector=lens.get_node("SignalDistanceSelector")
	_check_backer(barrel.mesh)
	_check_backer(selector.silhouettes[1])
	var replacement_tris:=0
	var high_tris:=0
	check(selector.targets.size()==3,"exactly three local LOD-part resources")
	for i in selector.targets.size():
		var part:MeshInstance3D=selector.targets[i]
		check(part.mesh==selector.detailed[i] and part.custom_aabb==selector.detailed[i].get_aabb() and part.visibility_range_begin==0. and part.visibility_range_end==0.,"near resources and shared stable bounds")
		check(part.cast_shadow==(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if i==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON),"original near and far cast-shadow behavior")
		high_tris+=selector.detailed[i].surface_get_array_index_len(0)/3
		replacement_tris+=selector.silhouettes[i].surface_get_array_index_len(0)/3
	var meshes:=lens.find_children("*","MeshInstance3D",true,false)
	var triangles:=0
	for item:MeshInstance3D in meshes:
		check(item.mesh.get_surface_count()==1,"one surface per moving body")
		triangles+=item.mesh.surface_get_array_index_len(0)/3
	selector._select(16.)
	check(selector.low and barrel.mesh==selector.silhouettes[1],"one low mesh feeds all passes")
	selector._select(3.20*3.20)
	check(selector.low,"small hysteresis avoids boundary flicker")
	selector._select(1.)
	check(not selector.low and barrel.mesh==selector.detailed[1],"back at inspection restores original mesh object")
	var lod_triangles:=triangles-high_tris+replacement_tris
	check(meshes.size()==8 and triangles==13992 and lod_triangles<9200,"exact near detail plus lower-distance budget")
	print("SIGNAL_MECHANICS_RESULT samples=101 lights=",lights.size()," surfaces=8 triangles=",triangles," lod_triangles=",lod_triangles," shutters=",hinges.size()," swept_rad_per_sec=",Terminal.SWEEP," failures=",failures)
	unit.free()
	quit(0 if failures.is_empty() else 1)


func _check_backer(mesh:Mesh)->void:
	var housing:=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=housing[Mesh.ARRAY_VERTEX]
	var order:PackedInt32Array=housing[Mesh.ARRAY_INDEX]
	var blockers:Array[PackedVector2Array]=[]
	for i in range(0,order.size(),3):
		var x:=positions[order[i]];var y:=positions[order[i+1]];var z:=positions[order[i+2]]
		if absf(x.z-Terminal.BACKER_FACE)+absf(y.z-Terminal.BACKER_FACE)+absf(z.z-Terminal.BACKER_FACE)>.00001:continue
		blockers.append(PackedVector2Array([Vector2(x.x,x.y),Vector2(y.x,y.y),Vector2(z.x,z.y)]))
	for i in 17:
		var circle:=Vector2.UP.rotated(TAU*float(i)/17.+.069)*(.135 if i>0 else .033)
		var covered:=false
		for tri in blockers:covered=covered or Geometry2D.is_point_in_polygon(circle,tri)
		check(covered,"rear closure must physically seal the sightline at both levels")
