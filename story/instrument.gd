extends Node3D
## Four custom-built service instruments. Visible fasteners, chamfered casings,
## hose glands and instrument faces are batched as instanced low-poly hardware.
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
var beacon: SpotLight3D
var oscillator := 0.0
var wind_pipes: Array[Node3D] = []
var hands := PackedFloat32Array()
var gauge_pointer: Node3D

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
	signal_y=1.20
	_common_base(.61,.51)
	_box(0,.60,0,.34,.90,.30,"enamel")
	_box(0,.58,.165,.21,.59,.023,"steel")
	for i in range(5):_box(0,.44+i*.050,.184,.15,.012,.018,"ink")
	_box(0,1.20,0,.57,.58,.43,"steel")
	_box(0,1.23,.13,.53,.48,.18,"enamel")
	_box(0,1.51,0,.62,.042,.48,"zinc")
	# Cream clock face and hands – local face points +Z.
	_disc(0,1.335,.232,.115,.033,"brass")
	_disc(0,1.335,.252,.099,.010,"paper")
	for i in range(12):
		var a:=i*TAU/12
		_box(sin(a)*.082,1.335+cos(a)*.082,.262,.008,.020,.005,"ink",-a)
	_box(.020,1.37,.269,.009,.076,.005,"ink",-.51)
	_box(-.010,1.310,.271,.010,.060,.005,"rust",-.39)
	_disc(0,1.335,.276,.010,.008,"brass")
	_box(0,1.08,.243,.36,.066,.042,"brass")
	_box(0,1.082,.267,.29,.020,.007,"ink")
	_box(-.067,1.079,.313,.113,.008,.091,"paper")
	for x in [-.228,.228]:
		for y in [1.03,1.426]:_disc(x,y,.233,.012,.008,"zinc")
	_plate("TIDE  /  01",0,.881,.158,.27)
	_collision(Vector3(.56,1.49,.44),Vector3(0,.745,0))

func _tide() -> void:
	signal_y=1.34
	_common_base(.64,.56)
	_post(-.14,.92,-.09,.075,1.68,"steel")
	_post(.17,.84,-.09,.045,1.55,"zinc")
	_box(0,.88,.012,.435,1.46,.145,"enamel")
	_box(-.073,.89,.102,.19,1.31,.036,"paper")
	for i in range(22):
		var wide:=.13 if i%5==0 else (.090 if i%2==0 else .057)
		_box(-.155+wide/2,.285+i*.056,.126,wide,.012,.01,"rust" if i>=17 else "ink")
	_box(.093,.86,.109,.037,1.10,.043,"zinc")
	_box(.093,.70,.138,.075,.036,.036,"brass")
	# Round pressure capsule with two response bands.
	_disc(0,1.59,.075,.172,.17,"steel")
	_disc(0,1.59,.171,.153,.032,"brass")
	_disc(0,1.59,.192,.135,.010,"paper")
	for i in range(9):
		var a:=lerpf(-2.05,2.05,i/8.0)
		_box(sin(a)*.103,1.59+cos(a)*.103,.205,.01,.023,.006,("rust" if i>6 else "ink"),-a)
	_bake(assembly)
	gauge_pointer=Node3D.new()
	gauge_pointer.position=Vector3(0,1.59,.209)
	assembly.add_child(gauge_pointer)
	_box(0,.047,0,.009,.10,.008,"rust")
	_disc(0,0,.007,.012,.007,"brass")
	_bake(gauge_pointer)
	_plate("WATER",.027,.18,.105,.28)
	_collision(Vector3(.50,1.72,.35),Vector3(0,.86,-.015))

func _wind() -> void:
	signal_y=1.16
	_common_base(.89,.52)
	for x in [-.34,.34]:
		_post(x,1.06,-.045,.044,1.83,"enamel")
		_post(x,.25,-.045,.065,.14,"brass")
	_box(0,1.997,-.045,.84,.072,.102,"enamel")
	_box(0,2.049,-.045,.90,.034,.17,"zinc")
	_box(0,.99,-.067,.69,.07,.054,"steel")
	_box(0,1.13,.012,.33,.14,.10,"enamel")
	_plate("風  /  WIND",0,1.13,.067,.29)
	_bake(assembly)
	for i in range(5):
		var hook:=Node3D.new()
		hook.position=Vector3(-.246+.122*i,1.940,-.025)
		assembly.add_child(hook)
		var length:float=[.41,.49,.365,.455,.32][i]
		var drop:=.15+(i%2)*.040
		_box(0,-drop*.5,0,.009,drop,.010,"rubber")
		_post(0,-drop-length*.5,0,.027,length,"brass" if i%2==0 else "zinc")
		_post(0,-drop-length+.006,0,.021,.008,"ink")
		_bake(hook)
		wind_pipes.append(hook)
	_collision(Vector3(.80,2,.24),Vector3(0,1,-.050))

func _light() -> void:
	signal_y=1.02
	_common_base(.85,.69)
	_box(0,.55,0,.58,.82,.49,"enamel")
	_box(0,.58,.263,.46,.65,.044,"steel")
	_box(0,.57,.296,.37,.36,.029,"enamel")
	for i in range(8):
		_box(-.12+i*.034,.55,.318,.012,.19,.012,"ink")
	for x in [-.165,.165]:_disc(x,.705,.320,.010,.010,"brass")
	_box(0,.984,.015,.72,.082,.58,"brass")
	_box(0,1.038,.02,.64,.055,.54,"steel")
	_post(0,1.344,-.015,.139,.65,"enamel")
	for y in [1.11,1.40,1.56]:_post(0,y,-.015,.158,.032,"brass")
	_post(0,1.63,0,.29,.09,"steel")
	_post(0,1.70,0,.254,.052,"brass")
	_post(0,1.88,0,.189,.33,"glass")
	for i in range(8):
		var a:=i*TAU/8
		_post(cos(a)*.213,1.89,sin(a)*.213,.012,.36,"brass")
	for i in range(5):_post(0,1.74+i*.065,0,.197,.017,"zinc")
	_post(0,2.08,0,.267,.072,"brass")
	_post(0,2.145,0,.216,.066,"enamel")
	_post(0,2.20,0,.06,.078,"brass")
	_plate("L-04    霧港",0,.81,.297,.36)
	_bake(assembly)
	arm=Node3D.new()
	arm.position=Vector3(0,1.88,0)
	assembly.add_child(arm)
	var pearl:=MeshInstance3D.new()
	pearl.mesh=library["sphere"]
	pearl.scale=Vector3(.11,.12,.06)
	pearl.position=Vector3(0,0,-.208)
	arm.add_child(pearl)
	var pm:=StandardMaterial3D.new()
	pm.albedo_color=Color("#fff0c5")
	pm.emission_enabled=true
	pm.emission=Color("#ffe5a0")
	pm.emission_energy_multiplier=1.9
	pearl.material_override=pm
	beacon=SpotLight3D.new()
	beacon.light_color=Color("#ffe0a0")
	beacon.light_energy=3.2
	beacon.spot_range=17.0
	beacon.spot_angle=17.0
	beacon.rotation.x=-.12
	arm.add_child(beacon)
	arm.visible=false
	_collision(Vector3(.67,2.15,.60),Vector3(0,1.075,0))

func set_state(value:int) -> void:
	state=value
	if lens_mat==null:return
	var col:Color=[Color("#354847"),Color("#f4b86a"),Color("#89d4bb")][state]
	lens_mat.albedo_color=col
	lens_mat.emission=col
	lens_mat.emission_energy_multiplier=.1 if state==0 else 1.55
	if arm!=null:arm.visible=state==2
	capture=0

func set_capture(value:float) -> void:
	capture=clampf(value,0,1)

func _process(delta:float) -> void:
	oscillator+=delta
	if state==1 and lens_mat!=null:lens_mat.emission_energy_multiplier=1.52+.45*sin(oscillator*2.5)+capture
	if gauge_pointer!=null:gauge_pointer.rotation.z=-.31+sin(oscillator*.78)*(.060+capture*.18)
	for i in range(wind_pipes.size()):
		wind_pipes[i].rotation.z=sin(oscillator*(1.05+i*.093)+i)*(.028+capture*.09)
		wind_pipes[i].rotation.x=sin(oscillator*.73+i*.8)*.02
	if arm!=null and state==2:arm.rotation.y=fmod(arm.rotation.y+delta*.90,TAU)
