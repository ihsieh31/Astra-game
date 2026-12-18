extends SceneTree
## Numerical regression on rigid joints and the punched card mesh, in metres.
const Instrument=preload("res://story/instrument.gd")
const Press=preload("res://story/punch_press.gd")
var failures:=PackedStringArray()
func _initialize()->void:call_deferred("run")
func ck(ok:bool,msg:String)->void:
	if not ok and not failures.has(msg):failures.append(msg)
func run()->void:
	var machine:=Instrument.new();machine.setup(0);root.add_child(machine)
	var press:=machine.press
	var boxes:=machine.find_children("*","CollisionShape3D",true,false)
	ck(boxes.size()==1,"one collision box")
	if boxes.size()==1:
		ck(boxes[0].shape.size.is_equal_approx(Vector3(.56,1.49,.44)) and boxes[0].position.is_equal_approx(Vector3(0,.745,0)),"unchanged collider")
	machine.set_state(1)
	var rest:Vector3=press.lever.to_global(Vector3(.167,.154,.085))
	var rest_die:float=press.slide.position.y
	var rest_paper:float=press.card.position.z
	var gap:=INF
	for i in 101:
		machine.set_capture(i/100.)
		var pin0:=press.rod.to_global(Vector3.ZERO)
		var pin1:=press.rod.to_global(Vector3(0,Press.LINK,0))
		var crank:=press.lever.to_global(Vector3(Press.THROW,0,.016))
		ck(absf(pin0.distance_to(pin1)-Press.LINK)<.00001 and pin1.distance_to(crank)<.00001,"rigid rod reaches rotating crank pin")
		ck(pin0.y>Press.GUIDE_TOP+.009,"moving wrist clears fixed sleeve")
		ck(pin0.distance_to(press.slide.global_position)<.00001,"rod meets constrained slide")
		var now:float=press.slide.position.y-Press.TIP-press.card.position.y
		ck(now>=-.00001 and now<=gap+.00001,"stroke approaches card without penetration")
		gap=now
		ck(press.plug.visible,"holding alone cannot cut an uncommitted event")
	var bottom:=press.lever.to_global(Vector3(.167,.154,.085))
	ck(rest.distance_to(bottom)>.28 and rest_die-press.slide.position.y>.05,"operative lever and die stroke")
	ck(absf(gap)<.00001 and absf(rest_paper-press.card.position.z-Press.TRAVEL)<.00001,"paper registers under seated die")
	ck(is_equal_approx(press.slide.position.z,press.card.position.z),"die is concentric with hole at full insertion")
	machine.set_capture(0)
	for i in 13:press._process(1./60.)
	ck(is_zero_approx(press.drive) and press.plug.visible,"aborted stroke retracts without punching")
	machine.set_state(2)
	ck(press.punched and not press.plug.visible and is_equal_approx(press.drive,1.),"commit cuts material with die down")
	press._process(.11)
	var untouched:=press.return_clock;machine.set_state(2)
	ck(is_equal_approx(untouched,press.return_clock),"later station events cannot replay strike")
	for i in 16:press._process(1./60.)
	ck(is_zero_approx(press.drive) and not press.plug.visible,"spring releases while cut endures")
	var all:=press.find_children("*","MeshInstance3D",true,false);var tris:=0
	for item:MeshInstance3D in all:
		ck(item.mesh.get_surface_count()==1,"one draw surface per rigid part")
		for n in item.mesh.get_surface_count():tris+=item.mesh.surface_get_array_index_len(n)/3
	ck(all.size()<=6 and tris<17500,"modest fixed mesh budget")
	# The stable card surface must actually be empty under the pin; a dark decal isn't a hole.
	var mesh:Mesh=press.card.get_node("PrintedShiftCard").mesh
	var arr:=mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	for i in range(0,ids.size(),3):
		var a:=pos[ids[i]];var b:=pos[ids[i+1]];var c:=pos[ids[i+2]]
		var point:=Vector2(Press.RAM_X,0)
		if absf((b-a).cross(c-a).y)<1.e-10:continue
		ck(not Geometry2D.is_point_in_polygon(point,PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])),"paper genuinely pierced")
	machine.set_state(1)
	ck(press.plug.visible and not press.punched,"new shift has a blank card")
	print("PRESS_MECHANISM_RESULT frames=101 meshes=",all.size()," triangles=",tris," travel_m=",rest.distance_to(bottom)," die_m=",rest_die-Press.TIP-press.card_y," failures=",failures)
	machine.free()
	quit(0 if failures.is_empty() else 1)
