extends Node3D
## Original battery dock porter: cab and boxes are deliberately different silhouettes.
## Static pieces bake into one mesh per material; moving assemblies remain independent.
var mats: Dictionary={}
var batches: Dictionary={}
var shop: Node3D
var wheels: Array[Node3D]=[]
var pivots: Array[Node3D]=[]
var brake_mat: StandardMaterial3D
var signal_mat: StandardMaterial3D
var wiper: Node3D

func _ready() -> void:
	name = "PorterArt"
	_mat("patina","#557f77",0.66,0.32)
	_mat("deep","#203e40",0.64,0.24)
	_mat("cream","#d9ca9f",0.54,0.15)
	_mat("edge","#86938f",0.54,0.65)
	_mat("chassis","#343a3c",0.76,0.4)
	_mat("tire","#242a2c",0.94)
	_mat("hub","#82837a",0.46,0.62)
	_mat("leather","#6b503e",0.93)
	_mat("box","#b7ada0",0.85)
	_mat("stripe","#c47c44",0.55)
	_mat("strap","#586a53",0.94)
	_mat("cloth","#344b52",0.98)
	_mat("skin","#ad806a",0.86)
	_mat("umber","#735c45",0.9)
	_mat("bulb","#ffe8af",0.30,0.20,Color("#ffda8f"),0.95)
	_mat("red","#be3225",0.35,0.26,Color("#ff503b"),0.75)
	_mat("blinker","#db8735",0.40,0.18,Color("#ff9d34"),0.30)
	_mat("glass","#70a29e",0.15,0.18)
	var glass: StandardMaterial3D = mats.glass
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(0.30,0.43,0.44,0.24)
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var enamel:=ShaderMaterial.new()
	enamel.shader=preload("res://life/faded_enamel.gdshader")
	mats.patina=enamel
	brake_mat=mats.red
	signal_mat=mats.blinker
	shop=self
	_chassis()
	_cab()
	_operator()
	_cargo()
	_marks()
	_flush()
	_build_wheels()
	# Single mid-range lamp intentionally unshadowed, vehicles use emissive twins.
	var lamp := SpotLight3D.new()
	lamp.name="TwinBeamPool"
	lamp.position=Vector3(0,0.62,-0.96)
	lamp.rotation.x=-0.26
	lamp.light_color=Color("#ffe3ac")
	lamp.light_energy=1.25
	lamp.spot_range=9.2
	lamp.spot_angle=34.0
	lamp.spot_attenuation=1.2
	lamp.shadow_enabled=false
	add_child(lamp)

func _mat(id:String,hex:String,rough:float,metal:=0.0,emit:=Color.BLACK,power:=0.0) -> void:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex);m.roughness=rough;m.metallic=metal
	if power>0:
		m.emission_enabled=true;m.emission=emit;m.emission_energy_multiplier=power
	mats[id]=m

func _box(at:Vector3,size:Vector3,mat:String, rot:=Vector3.ZERO) -> void:
	var geom:=BoxMesh.new()
	geom.size=size
	_piece(geom,Transform3D(Basis.from_euler(rot),at),mat)

func _ell(at:Vector3,size:Vector3,mat:String, angle:=Vector3.ZERO) -> void:
	var geom:=SphereMesh.new()
	geom.radius=0.5;geom.height=1.0;geom.radial_segments=12;geom.rings=7
	_piece(geom,Transform3D(Basis.from_euler(angle).scaled_local(size),at),mat)

func _bar(a:Vector3,b:Vector3,r:float,mat:String) -> void:
	var geom:=CylinderMesh.new()
	geom.top_radius=r;geom.bottom_radius=r;geom.height=a.distance_to(b);geom.radial_segments=8;geom.rings=0
	var rot:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_piece(geom,Transform3D(rot,(a+b)*0.5),mat)

func _piece(mesh:Mesh,xf:Transform3D,id:String) -> void:
	if not batches.has(id):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(mats[id])
		batches[id]=tool
	(batches[id] as SurfaceTool).append_from(mesh,0,xf)

func _flush() -> void:
	for id:String in batches:
		var part:=MeshInstance3D.new()
		part.name="Batch_"+id
		part.mesh=(batches[id] as SurfaceTool).commit()
		if id=="glass":
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shop.add_child(part)
	batches.clear()

func _chassis() -> void:
	_box(Vector3(0,0.285,0.00),Vector3(0.75,0.135,1.90),"chassis")
	_box(Vector3(0,0.44,0.02),Vector3(1.00,0.19,1.84),"deep")
	_box(Vector3(0,0.648,-0.657),Vector3(0.93,0.30,0.54),"patina")
	# Crown, service hatch and thin chrome bead follow the nose instead of a flat slab.
	_box(Vector3(0,0.795,-0.655),Vector3(0.892,0.056,0.494),"patina")
	_box(Vector3(0,0.828,-0.676),Vector3(0.688,0.020,0.332),"deep")
	_box(Vector3(0,0.840,-0.676),Vector3(0.670,0.008,0.316),"patina")
	_box(Vector3(0,0.634,-0.936),Vector3(0.88,0.018,0.026),"edge")
	_box(Vector3(0,0.714,-0.955),Vector3(0.91,0.09,0.016),"cream")
	_box(Vector3(0,0.536,-0.956),Vector3(0.53,0.104,0.018),"chassis")
	for i in 7:
		_box(Vector3(-0.198+0.067*i,0.535,-0.970),Vector3(0.021,0.065,0.011),"edge")
	_box(Vector3(0,0.38,-1.00),Vector3(1.04,0.09,0.088),"chassis")
	_box(Vector3(0,0.385,0.978),Vector3(1.03,0.095,0.085),"chassis")
	for sx:float in [-1.0,1.0]:
		_box(Vector3(0.346*sx,0.708,-0.976),Vector3(0.177,0.116,0.036),"chassis")
		_box(Vector3(0.346*sx,0.708,-0.999),Vector3(0.144,0.079,0.012),"bulb")
		for rib in 3:
			_box(Vector3(0.346*sx-0.045+0.045*rib,0.707,-1.007),Vector3(0.003,0.070,0.003),"edge")
		# Stainless protection bow, foot rail and door ownership plate.
		_bar(Vector3(0.438*sx,0.598,-0.991),Vector3(0.448*sx,0.811,-0.973),0.014,"edge")
		_box(Vector3(0.475*sx,0.675,-0.687),Vector3(0.009,0.102,0.154),"cream")
		for k in 3:
			_box(Vector3(0.481*sx,0.686-k*0.017,-0.686),Vector3(0.005,0.006,0.093-0.015*k),"deep")
		_box(Vector3(0.461*sx,0.629,-0.957),Vector3(0.036,0.047,0.012),"blinker")
		_box(Vector3(0.414*sx,0.51,0.97),Vector3(0.144,0.089,0.022),"chassis")
		_box(Vector3(0.424*sx,0.512,0.984),Vector3(0.093,0.053,0.011),"red")
		_box(Vector3(0.468*sx,0.368,-0.10),Vector3(0.185,0.052,0.34),"edge")
		for n in 4:
			_box(Vector3(0.506*sx,0.399,-0.20+0.068*n),Vector3(0.071,0.009,0.02),"tire")
		for z in [-0.63,0.62]:
			_box(Vector3(0.468*sx,0.49,z),Vector3(0.15,0.042,0.47),"patina")
			_box(Vector3(0.478*sx,0.33,z+0.22),Vector3(0.14,0.24,0.025),"tire")

func _cab() -> void:
	# Open municipal cab. Visible posts lean toward a short rain brow.
	for sx:float in [-1.0,1.0]:
		_bar(Vector3(0.434*sx,0.82,-0.81),Vector3(0.403*sx,1.55,-0.64),0.029,"cream")
		_bar(Vector3(0.427*sx,0.57,0.023),Vector3(0.409*sx,1.55,0.01),0.025,"deep")
		_bar(Vector3(0.452*sx,1.19,-0.702),Vector3(0.578*sx,1.28,-0.68),0.012,"edge")
		_ell(Vector3(0.58*sx,1.28,-0.68),Vector3(0.089,0.12,0.039),"chassis")
		_box(Vector3(0.414*sx,0.578,-0.19),Vector3(0.073,0.132,0.31),"patina")
	_box(Vector3(0,1.57,-0.332),Vector3(1.03,0.063,0.92),"patina")
	_box(Vector3(0,1.541,-0.802),Vector3(0.99,0.029,0.044),"cream")
	_box(Vector3(0,1.185,-0.725),Vector3(0.802,0.702,0.011),"glass",Vector3(0.228,0,0))
	_box(Vector3(0,0.846,-0.795),Vector3(0.835,0.042,0.055),"deep")
	_box(Vector3(0,0.81,-0.681),Vector3(0.73,0.095,0.24),"chassis")
	_box(Vector3(0,0.713,-0.18),Vector3(0.45,0.11,0.43),"leather")
	_box(Vector3(0,0.845,0.008),Vector3(0.45,0.29,0.075),"leather",Vector3(-0.14,0,0))
	_bar(Vector3(0.0,0.68,-0.62),Vector3(0,0.958,-0.462),0.024,"chassis")
	for n in 12:
		var a:=TAU*n/12.0;var b:=TAU*(n+1)/12.0
		_bar(Vector3(0.138*cos(a),0.959+0.079*sin(a),-0.46+0.106*sin(a)),Vector3(0.138*cos(b),0.959+0.079*sin(b),-0.46+0.106*sin(b)),0.013,"chassis")
	wiper=Node3D.new();wiper.name="ScreenWiper";wiper.position=Vector3(0.12,0.907,-0.800);add_child(wiper)
	var arm:=MeshInstance3D.new();var blade:=BoxMesh.new();blade.size=Vector3(0.008,0.392,0.009)
	arm.mesh=blade;arm.material_override=mats.chassis;arm.position.y=0.196
	wiper.add_child(arm)

func _operator() -> void:
	_ell(Vector3(0,0.984,-0.167),Vector3(0.357,0.424,0.26),"cloth",Vector3(-0.08,0,0))
	_ell(Vector3(0,1.228,-0.180),Vector3(0.20,0.252,0.19),"skin")
	_ell(Vector3(0,1.326,-0.165),Vector3(0.213,0.107,0.205),"umber")
	_box(Vector3(0,1.30,-0.257),Vector3(0.164,0.021,0.145),"umber")
	_ell(Vector3(0,1.221,-0.273),Vector3(0.043,0.059,0.049),"skin")
	_box(Vector3(0,1.013,-0.303),Vector3(0.012,0.216,0.011),"edge")
	for sx:float in [-1.0,1.0]:
		_bar(Vector3(0.021*sx,1.128,-0.279),Vector3(0.082*sx,1.095,-0.287),0.012,"deep")
		_ell(Vector3(0.100*sx,1.229,-0.168),Vector3(0.036,0.058,0.040),"skin")
		_ell(Vector3(0.042*sx,1.248,-0.266),Vector3(0.028,0.008,0.009),"umber")
		_bar(Vector3(0.134*sx,1.109,-0.19),Vector3(0.185*sx,0.961,-0.286),0.051,"cloth")
		_bar(Vector3(0.185*sx,0.961,-0.286),Vector3(0.114*sx,0.988,-0.457),0.040,"cloth")
		_ell(Vector3(0.113*sx,0.989,-0.457),Vector3(0.066,0.059,0.079),"skin")
		_bar(Vector3(0.092*sx,0.764,-0.169),Vector3(0.122*sx,0.71,-0.453),0.078,"deep")
		_bar(Vector3(0.122*sx,0.71,-0.453),Vector3(0.136*sx,0.501,-0.40),0.054,"deep")

func _cargo() -> void:
	_box(Vector3(0,0.57,0.55),Vector3(0.96,0.09,0.85),"edge")
	for sx:float in [-1.0,1.0]:
		_box(Vector3(0.461*sx,0.72,0.53),Vector3(0.042,0.255,0.86),"patina")
		_box(Vector3(0.482*sx,0.768,0.53),Vector3(0.007,0.045,0.838),"cream")
		for n in 3:
			_box(Vector3(0.486*sx,0.679,0.27+0.26*n),Vector3(0.010,0.094,0.028),"edge")
	_box(Vector3(0,0.703,0.953),Vector3(0.91,0.226,0.041),"deep")
	for row in 2:
		var z:=0.33+0.389*row
		_box(Vector3(0,0.771,z),Vector3(0.79,0.30,0.33),"box")
		_box(Vector3(0,0.932,z),Vector3(0.81,0.040,0.344),"cream")
		for sx:float in [-1.0,1.0]:
			_box(Vector3(0.23*sx,0.955,z),Vector3(0.037,0.009,0.343),"strap")
			_box(Vector3(0.23*sx,0.815,z+0.166),Vector3(0.037,0.27,0.010),"strap")
	_box(Vector3(-0.105,1.057,0.63),Vector3(0.51,0.21,0.41),"umber",Vector3(0,-0.04,0))
	for n in 5:
		_box(Vector3(-0.326+0.106*n,1.064,0.837),Vector3(0.062,0.090,0.014),"chassis")
	_box(Vector3(-0.104,1.174,0.63),Vector3(0.52,0.027,0.415),"strap")
	var seed_rng:=RandomNumberGenerator.new();seed_rng.seed=83219
	for n in 30:
		var sx:=1.0 if n%2==0 else -1.0
		_box(Vector3(0.484*sx,seed_rng.randf_range(0.625,0.815),seed_rng.randf_range(0.16,0.90)),Vector3(0.005,seed_rng.randf_range(0.003,0.011),seed_rng.randf_range(0.01,0.048)),"umber")

func _marks() -> void:
	# Hand-cut digits on the tailgate, local asset (no runtime fonts or textures).
	var glyphs:=["111101101101111","111001111001111"]
	for digit in 2:
		for y in 5:
			for x in 3:
				if glyphs[digit][y*3+x]=="1":
					_box(Vector3(0.082-digit*0.096-x*0.021,0.759-y*0.020,0.977),Vector3(0.019,0.017,0.008),"cream")
	for i in 4:
		_box(Vector3(-0.394+i*0.035,0.385,1.023),Vector3(0.020,0.048,0.006),"stripe",Vector3(0,0,-0.24))

func _build_wheels() -> void:
	for z:float in [-0.65,0.63]:
		for sx:float in [-1.0,1.0]:
			var pivot:=Node3D.new();pivot.position=Vector3(0.448*sx,0.232,z);add_child(pivot);pivots.append(pivot)
			var wheel:=Node3D.new();pivot.add_child(wheel); wheels.append(wheel)
			shop=wheel
			for layer in 3:
				var cyl:=CylinderMesh.new()
				cyl.height=[0.147,0.159,0.167][layer]
				cyl.top_radius=[0.232,0.15,0.083][layer];cyl.bottom_radius=cyl.top_radius
				cyl.radial_segments=20;cyl.rings=0
				_piece(cyl,Transform3D(Basis(Vector3.BACK,PI/2),Vector3.ZERO),["tire","hub","deep"][layer])
			for i in 5:
				var a:=i*TAU/5
				_ell(Vector3(0.085*sx,0.058*sin(a),0.058*cos(a)),Vector3(0.018,0.018,0.018),"edge")
			_flush()
	shop = self

func animate(spin:float,corner:bool,braking:bool,t:float,metres_per_second:float) -> void:
	for i in wheels.size():
		wheels[i].rotation.x=-spin
		if i < 2:
			pivots[i].rotation.y=lerp_angle(pivots[i].rotation.y,-0.75 if corner else 0.0,0.10)
	brake_mat.emission_energy_multiplier=1.85 if braking else 0.55
	signal_mat.emission_energy_multiplier=1.9 if corner and fmod(t,0.92)<0.44 else 0.25
	# In slow rain, the wiper rests for 1.5 s between paired sweeps.
	var cycle:=fposmod(t,2.6)
	var arc:=sin(PI*clampf(cycle/1.13,0,1))
	wiper.rotation=Vector3(0.225,0,-0.62+1.20*arc)
	if metres_per_second < 0.002: return
