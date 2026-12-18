extends Node3D
## Four custom-built service instruments. Visible fasteners, chamfered casings,
## hose glands and instrument faces are batched as instanced low-poly hardware.
const Press = preload("res://story/punch_press.gd")
var press: Press
const F = preload("res://story/type/HarborLog.otf")
static var library: Dictionary = {}
static var materials: Dictionary = {}
var parts: Dictionary = {}
var model_id := 0
var state := 0
var capture := 0.0
var lens: MeshInstance3D
var lens_mat: StandardMaterial3D
var signal_y := 1.2
var assembly: Node3D
var arm: Node3D
const SignalTerminal = preload("res://story/signal_terminal.gd")
var beacon: SpotLight3D
var signal_terminal: SignalTerminal
var oscillator := 0.0
const WindRack = preload("res://story/wind_rack.gd")
var wind_rack: WindRack
var hands := PackedFloat32Array()
const TideGauge = preload("res://story/tide_gauge.gd")
var tide_gauge: TideGauge

func setup(id: int) -> void: model_id = id

func _ready() -> void:
	_cache()
	assembly = Node3D.new()
	add_child(assembly)
	match model_id:
		0: _punch()
		1: _tide()
		2: _wind()
		3: _light()
	_bake(assembly)
	# Signal is small and physical; silhouettes remain distinct without floating
	# map icons or large billboards. Shiny faces point toward the lane.
	lens = MeshInstance3D.new()
	lens.mesh = library["sphere"]
	lens.scale = Vector3(0.095,0.095,0.068)
	lens.position = Vector3(0,signal_y,0.29 if model_id != 3 else 0.45)
	if model_id==0:
		lens.scale=Vector3(.040,.040,.018)
		lens.position=Vector3(-.180,signal_y,.206)
	if model_id==1:
		lens.scale=Vector3(.041,.041,.020)
		lens.position=TideGauge.SIGNAL
	if model_id==2:
		lens.scale=Vector3(.043,.043,.021)
		lens.position=WindRack.SIGNAL
	if model_id==3:
		lens.scale=Vector3(.039,.039,.019)
		lens.position=SignalTerminal.SIGNAL
	lens_mat = StandardMaterial3D.new()
	lens_mat.roughness=0.21
	lens_mat.emission_enabled=true
	lens.material_override=lens_mat
	assembly.add_child(lens)
	set_state(state)

func _cache() -> void:
	if library.is_empty():
		var box := BoxMesh.new()
		var cyl := CylinderMesh.new()
		cyl.radial_segments=20
		cyl.rings=0
		cyl.top_radius=0.5
		cyl.bottom_radius=0.5
		cyl.height=1
		var ball:=SphereMesh.new()
		ball.radial_segments=16
		ball.rings=7
		library={"box":box,"cyl":cyl,"sphere":ball}
	if materials.is_empty():
		for spec in [
			["steel","#344441",0.63,0.36],["brass","#9f8554",0.72,0.36],
			["zinc","#89968d",0.66,0.36],["enamel","#1f5956",0.29,0.29],
			["rust","#a65338",0.24,0.69],["paper","#ddd7b9",0.06,0.60],
			["ink","#20292b",0.24,0.40],["ivory","#b9b5a7",0.30,0.49],
			["glass","#327c82",0.35,0.18],["rubber","#252727",0.03,0.82],
			["mint","#95c9b3",0.16,0.29]]:
			var m:=StandardMaterial3D.new()
			m.albedo_color=Color(spec[1])
			m.metallic=spec[2]
			m.roughness=spec[3]
			materials[spec[0]]=m

func _add(shape: String, pos: Vector3, sz: Vector3, mat: String, angles:=Vector3.ZERO) -> void:
	var k:=shape+":"+mat
	if not parts.has(k):parts[k]=[]
	parts[k].append(Transform3D(Basis.from_euler(angles)*Basis.from_scale(sz),pos))

func _box(x:float,y:float,z:float,w:float,h:float,d:float,mat:String,rz:=0.0) -> void:
	_add("box",Vector3(x,y,z),Vector3(w,h,d),mat,Vector3(0,0,rz))
func _post(x:float,y:float,z:float,r:float,h:float,mat:String) -> void:
	_add("cyl",Vector3(x,y,z),Vector3(2*r,h,2*r),mat)
func _disc(x:float,y:float,z:float,r:float,th:float,mat:String) -> void:
	_add("cyl",Vector3(x,y,z),Vector3(2*r,th,2*r),mat,Vector3(PI/2.0,0,0))

func _bake(parent: Node3D) -> void:
	for key in parts:
		var km:String=key
		var bits:=km.split(":")
		var mesh=library[bits[0]]
		var poses:Array=parts[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=poses.size()
		for i in range(poses.size()):mm.set_instance_transform(i,poses[i])
		var item:=MultiMeshInstance3D.new()
		item.multimesh=mm
		item.material_override=materials[bits[1]]
		parent.add_child(item)
	parts.clear()

func _common_base(w:float,d:float) -> void:
	_box(0,.065,0,w,.13,d,"steel")
	_box(0,.143,0,w*.91,.032,d*.90,"rust")
	for x in [-1,1]:
		for z in [-1,1]:
			_post(x*(w*.5-.055),.156,z*(d*.5-.055),.026,.039,"zinc")
func _collision(size_box:Vector3,offset:Vector3) -> void:
	var body:=StaticBody3D.new()
	body.collision_layer=1
	body.collision_mask=0
	var node:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size_box
	node.shape=shape
	node.position=offset
	body.add_child(node)
	add_child(body)
func _plate(text:String, x:float,y:float,z:float, max_w:float) -> void:
	var label:=Label3D.new()
	label.font=F
	label.font_size=30
	label.outline_size=0
	label.pixel_size=minf(.0029,max_w/maxf(F.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x,.01))
	label.modulate=Color("#e1d9b8")
	label.position=Vector3(x,y,z)
	label.text=text
	label.double_sided=false
	assembly.add_child(label)

func _punch() -> void:
	press=Press.new()
	assembly.add_child(press)
	signal_y=1.078
	_plate("M  0 1",-.112,1.157,.183,.062)
	_plate("TIDE   /   01",-.036,1.330,.226,.104)
	_collision(Vector3(.56,1.49,.44),Vector3(0,.745,0))

func _tide() -> void:
	tide_gauge=TideGauge.new()
	assembly.add_child(tide_gauge)
	_collision(Vector3(.50,1.72,.35),Vector3(0,.86,-.015))

func _wind() -> void:
	wind_rack=WindRack.new()
	assembly.add_child(wind_rack)
	_plate("WIND   /   03",-.007,1.023,.060,.198)
	_plate("SIM",-.007,.994,.060,.043)
	_collision(Vector3(.80,2,.24),Vector3(0,1,-.050))

func _light() -> void:
	signal_terminal=SignalTerminal.new()
	assembly.add_child(signal_terminal)
	arm=signal_terminal.enabled_bridge
	beacon=signal_terminal.beacon
	_plate("L-04    霧港",0,.287,.237,.184)
	_collision(Vector3(.67,2.15,.60),Vector3(0,1.075,0))

func set_state(value:int) -> void:
	state=value
	if press!=null:press.set_station_state(value)
	if tide_gauge!=null:tide_gauge.set_station_state(value)
	if wind_rack!=null:wind_rack.set_station_state(value)
	if signal_terminal!=null:signal_terminal.set_station_state(value)
	if lens_mat==null:return
	var col:Color=[Color("#354847"),Color("#f4b86a"),Color("#89d4bb")][state]
	lens_mat.albedo_color=col
	lens_mat.emission=col
	lens_mat.emission_energy_multiplier=.1 if state==0 else 1.55
	if arm!=null:arm.visible=state==2
	capture=0

func set_capture(value:float) -> void:
	capture=clampf(value,0,1)
	if press!=null:press.set_capture(capture)
	if tide_gauge!=null:tide_gauge.set_capture(capture)
	if wind_rack!=null:wind_rack.set_capture(capture)
	if signal_terminal!=null:signal_terminal.set_capture(capture)

func _process(delta:float) -> void:
	oscillator+=delta
	if state==1 and lens_mat!=null:lens_mat.emission_energy_multiplier=1.52+.45*sin(oscillator*2.5)+capture
