extends SceneTree
const Instrument=preload("res://story/instrument.gd")
const Gauge=preload("res://story/tide_gauge.gd")
var failures:=PackedStringArray()
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok and not failures.has(msg):failures.append(msg)
func run()->void:
	var unit:=Instrument.new();unit.setup(1);root.add_child(unit)
	var tide:=unit.tide_gauge
	var shape:=unit.find_children("*","CollisionShape3D",true,false)
	check(shape.size()==1,"original collider shape count")
	if shape.size()==1:
		check(shape[0].shape.size.is_equal_approx(Vector3(.50,1.72,.35)) and shape[0].position.is_equal_approx(Vector3(0,.86,-.015)),"collider size and offset")
	unit.set_state(1)
	var prev:=0.
	for i in 101:
		unit.set_capture(i/100.)
		var amount:float=tide.reading_m
		check(amount>=prev and amount<=Gauge.ARCHIVED_M,"monotonic calibrated sweep")
		check(absf(tide.needle.rotation.z+tide.angle_at(amount))<.00001,"needle agrees with 0–6 m dial")
		check(absf((tide.rack.position.y-Gauge.RACK_FLOOR)*Gauge.SPAN_M/Gauge.RACK_RUN-amount)<.00002,"witness scale agrees with dial")
		prev=amount
	check(is_equal_approx(prev,3.4) and not tide.is_processing(),"full preview settles")
	unit.set_capture(0.)
	for i in 21:tide._process(1./60.)
	check(tide.reading_m==0. and not tide.is_processing(),"aborted sweep returns in 350 ms")
	unit.set_state(2)
	check(is_equal_approx(tide.reading_m,3.4) and not tide.is_processing(),"authored scenario reading latched")
	unit.set_state(2);unit.set_capture(.14)
	check(is_equal_approx(tide.reading_m,3.4),"completed reading stable")
	unit.set_state(0);unit.set_state(1)
	check(tide.reading_m==0.,"new shift unloaded")
	var children:=tide.find_children("*","MeshInstance3D",true,false)
	var tris:=0
	for child:MeshInstance3D in children:
		check(child.mesh.get_surface_count()==1,"one draw surface per body")
		tris+=child.mesh.surface_get_array_index_len(0)/3
	check(children.size()<=4 and tris<8500,"opaque + transparent geometry budget")
	print("TIDE_MECHANICS_RESULT samples=101 surfaces=",children.size()," tris=",tris," labels=",tide.find_children("*","Label3D",true,false).size()," range_m=",Gauge.SPAN_M," archived_m=",Gauge.ARCHIVED_M," failures=",failures)
	unit.free()
	quit(0 if failures.is_empty() else 1)
