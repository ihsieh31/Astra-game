extends Node3D

## Hand-composed waterfront blocks; axis +Y up, dock to the north (-Z).
## Building collisions and scene art share transforms, but small trim has no collision.
const FONT = preload("res://district/HarborSignsTC.otf")
const ASPHALT = preload("res://district/asphalt.gdshader")
const RETURN_CORNER = preload("res://district/return_corner.gd")
const TILES = preload("res://district/tiles.gdshader")

const SHOP_NAMES := ["海棚食堂", "三更茶室", "港口修理", "晨潮冰室", "青浪雜貨", "南灣藥局", "漁燈咖啡", "順風五金", "泊舟文具", "霧港旅社", "白帆製冰", "四方麵館"]
const SHOP_EN := ["SEABOARD DINER", "NIGHT TEA", "HARBOR REPAIR", "TIDE ICE", "GREEN WAVE", "SOUTH BAY RX", "FISHERMAN'S LAMP", "TAILWIND TOOLS", "PIER STATIONERY", "WUGANG INN", "WHITE SAIL ICE", "FOUR WINDS"]
const ACCENTS := [Color("c0573d"),Color("62c4bd"),Color("c7a259"),Color("4f9bba"),Color("82ab61"),Color("ae515b")]
const FACING := PI * .5
const STATIC_BATCH_EXTENT := Vector2(21.0, 25.0)

var _solid := StaticBody3D.new()
var _rng := RandomNumberGenerator.new()
var _palette: Dictionary[String, StandardMaterial3D] = {}
var _tile_cache: Dictionary[String, ShaderMaterial] = {}
var _unit_box := BoxMesh.new()
var _round_meshes: Dictionary[String, CylinderMesh] = {}
var _batches: Dictionary[String, Dictionary] = {}
var _rain_shaft: StandardMaterial3D
var _lantern_shell: ArrayMesh
var _service_plate: ArrayMesh
var geometry_primitives: int = 0

func _ready() -> void:
	_rng.seed = 307808
	_solid.name = "StreetCollision"
	_solid.collision_layer = 1
	_solid.collision_mask = 0
	add_child(_solid)
	_rain_shaft = _material("lamp glass",Color("ffd3a0"),.33,0.,Color("ff9a55"),1.45)
	_ground()
	_blocks()
	_ferry_terminal()
	_harbor_backdrop()
	RETURN_CORNER.build(self)
	_flush_geometry()

func _material(key: String, color: Color, roughness: float=.76, metal: float=0., glow: Color=Color.BLACK, gain: float=0.) -> StandardMaterial3D:
	if _palette.has(key):
		return _palette[key]
	var surface := StandardMaterial3D.new()
	surface.resource_name = key
	surface.albedo_color = color
	surface.roughness = roughness
	surface.metallic = metal
	if gain > 0.:
		surface.emission_enabled = true
		surface.emission = glow
		surface.emission_energy_multiplier = gain
	_palette[key] = surface
	return surface

func _tile(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if _tile_cache.has(key):
		return _tile_cache[key]
	var material := ShaderMaterial.new()
	material.shader = TILES
	material.set_shader_parameter("tint",color)
	_tile_cache[key] = material
	return material

func _box(p: Vector3, size: Vector3, surface: Material, solid: bool=false, yaw: float=0., pitch: float=0., roll: float=0.) -> void:
	var euler := Vector3(pitch,yaw,roll)
	var basis := Basis.from_euler(euler).scaled_local(size)
	_batch(_unit_box,surface,Transform3D(basis,p))
	if solid:
		_collide_box(p,size,euler)

func _collide_box(p: Vector3,size: Vector3,euler: Vector3=Vector3.ZERO) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = p
	collision.rotation = euler
	_solid.add_child(collision)

func _pipe(from: Vector3, to: Vector3, radius: float, surface: Material, taper: float=1., sides: int=8) -> void:
	var key := "%s_%d" % [str(taper),sides]
	if not _round_meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = taper
		mesh.bottom_radius = 1.
		mesh.radial_segments = sides
		mesh.rings = 0
		mesh.height = 1.
		_round_meshes[key] = mesh
	var basis := Basis(Quaternion(Vector3.UP,(to-from).normalized())).scaled_local(Vector3(radius,from.distance_to(to),radius))
	_batch(_round_meshes[key],surface,Transform3D(basis,(from+to)*.5))

func _batch(mesh: Mesh, material: Material, trans: Transform3D) -> void:
	# Static material/mesh chunks preserve the original geometry. On our staged
	# dense street view this bin size removes repeated submissions; the quay
	# tradeoff is recorded in renderlab/BATCHING.md.
	var key := "%d:%d:%d:%d" % [mesh.get_instance_id(),material.get_instance_id(),floori(trans.origin.x/STATIC_BATCH_EXTENT.x),floori(trans.origin.z/STATIC_BATCH_EXTENT.y)]
	if not _batches.has(key):
		_batches[key] = {"mesh":mesh,"material":material,"transforms":[]}
	(_batches[key]["transforms"] as Array).append(trans)
	geometry_primitives += 1

func _flush_geometry() -> void:
	for key in _batches:
		var batch := _batches[key]
		var entries: Array = batch["transforms"]
		if entries.size() == 1:
			var instance := MeshInstance3D.new()
			instance.mesh = batch["mesh"]
			instance.material_override = batch["material"]
			instance.transform = entries[0]
			add_child(instance)
			continue
		var instancing := MultiMesh.new()
		instancing.transform_format = MultiMesh.TRANSFORM_3D
		instancing.mesh = batch["mesh"]
		instancing.instance_count = entries.size()
		for k: int in range(entries.size()):
			instancing.set_instance_transform(k,entries[k])
		var group := MultiMeshInstance3D.new()
		group.multimesh = instancing
		group.material_override = batch["material"]
		add_child(group)
	_batches.clear()

func _label(value: String, p: Vector3, width: float, tint: Color, yaw: float=0., size: int=52) -> void:
	var label := Label3D.new()
	label.text = value
	label.font = FONT
	label.font_size = size
	label.outline_size = 0
	label.pixel_size = width / maxf(float(value.length()) * float(size) * .66,1.)
	label.modulate = tint
	label.no_depth_test = false
	label.shaded = false
	label.position = p
	label.rotation.y = yaw
	add_child(label)

func _local_light(p: Vector3, tint: Color, power: float, reach: float, shadow: bool=false) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = tint
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.24
	light.shadow_enabled = shadow
	add_child(light)

func _ground() -> void:
	var asphalt := ShaderMaterial.new()
	asphalt.shader = ASPHALT
	var stone := _material("slate sidewalk",Color("4b5557"),.71)
	var trim := _material("weathered curb",Color("788184"),.78)
	var expansion := _material("sidewalk joints",Color("292e36"),.88)
	var drain := _material("drain casting",Color("252c32"),.43,.71)
	var well := _material("storm drain void",Color("080f13"),.92)
	_box(Vector3(0,-.24,-21),Vector3(11.3,.48,96),asphalt,true)
	# Gentle street-level edges to step onto curb. Broad floor behind both sets.
	for side: float in [-1.,1.]:
		_box(Vector3(side*6.85,-.107,-21),Vector3(2.4,.38,96),stone,true)
		_box(Vector3(side*5.64,.031,-21),Vector3(.22,.103,96),trim,true)
		_box(Vector3(side*17.,-.21,-21),Vector3(18.,.54,96),stone,true)
		for i: int in range(39):
			var z := 25. - float(i)*2.45
			_box(Vector3(side*6.85,.085,z),Vector3(2.3,.008,.013),expansion)
		for i: int in range(8):
			var z := 18. - float(i)*11.8
			_box(Vector3(side*5.37,.011,z),Vector3(.41,.02,1.02),well)
			for slat: int in range(7):
				_box(Vector3(side*5.37,.022,z+(float(slat)-3.)*.126),Vector3(.38,.015,.046),drain)
	# Side parapets continue into the southern weigh yard, open behind spawn.
	var wall := _material("seawall mottled concrete",Color("414950"),.93)
	for side: float in [-1.,1.]:
		_box(Vector3(side*25.57,.74,-20.63),Vector3(.68,1.48,96.13),wall,true)
		_box(Vector3(side*22.6,.73,-68.1),Vector3(6.25,1.46,.69),wall,true)

func _blocks() -> void:
	for side: float in [-1.,1.]:
		for n: int in range(6):
			var index := n + (0 if side < 0. else 6)
			var z := 15. - float(n)*13.0 + (0. if side < 0. else -2.4)
			_shop(side,z,index)
		for i: int in range(6):
			_lamp(side,21.5-float(i)*15.4)
	for i: int in range(4):
		_crates(Vector3(-6.76,.09,-9.+float(i)*2.33),(i+1)%3+1)
		_crates(Vector3(6.84,.09,-37.+float(i)*2.4),(i+2)%3+1)
	_street_exterior()
	_cables()
	_scooter(Vector3(4.83,.029,11.8),-.16,Color("36898f"))
	_scooter(Vector3(-4.91,.029,4.85),.22,Color("ac6b4a"))
	_noodle_cart(Vector3(-6.87,.087,19.48))

func _shop(side: float,z: float,index: int) -> void:
	var rye := float(index%4)
	var front_step: float = [0.,.79,-.22,.46,.11,.31,.44,-.15,.57,.23,.67,.15][index]
	var face := side * (8.08 + front_step)
	var yaw := -side * FACING
	var height := 5.35 + rye*1.39 + _rng.randf_range(-.45,.46)
	var width: float = [9.55,7.89,10.72,9.72,9.93,10.19,11.24,8.64,10.51,10.93,8.93,9.76][index]
	var depth := 7.2 + _rng.randf_range(-.4,1.1)
	var accent: Color = ACCENTS[(index + (2 if side > 0. else 0)) % ACCENTS.size()]
	var tile_tint := [Color("64665b"),Color("877972"),Color("716e62"),Color("586b73")][index%4] as Color
	var shell: Material = _tile(tile_tint)
	if index in [1,6,9]:
		var plaster := [Color("70645a"),Color("596e6b"),Color("676c79")][[1,6,9].find(index)] as Color
		shell = _material("brushed stucco %d"%index,plaster,.94)
	var edge := _material("painted façade edge",Color("343e41"),.71)
	var brass := _material("oxidized frame",Color("785d49"),.48,.46)
	var tar := _material("awning seam",Color("24272b"),.91)
	var metal := _material("weathered roof",Color("30494e"),.56,.39)
	var glass_dark := _material("dark grey rain glass",Color("28333d"),.21,.37)
	var glass_live := _material("amber curtain",Color("b08048"),.54,.08,Color("b36e39"),.52)
	var glow := _material("shop treatment %d"%index,accent.darkened(.38),.44,.08,accent,.5)
	var blade := _material("shop fabric %d"%index,accent.darkened(.35),.82)
	var clear_width := width*.76
	var entry_bay := 2 if index == 0 else (1 if index == 6 else (-1 if index != 1 else 3))
	var entry_z := z - clear_width*.5 + (float(entry_bay)+.5)*clear_width*.25
	if entry_bay < 0:
		_box(Vector3(face+side*depth*.5,height*.5,z),Vector3(depth,height,width),shell,true)
	else:
		_recessed_shop_shell(face,side,z,width,depth,height,entry_z,clear_width*.25,shell,brass,index)
	_box(Vector3(face+side*.02,2.97,z),Vector3(.31,.18,width+.13),edge)
	_box(Vector3(face+side*.01,height-.26,z),Vector3(.42,.35,width+.2),edge)
	for k: int in [-1,1]:
		_box(Vector3(face-side*.081,1.57,z+float(k)*(width*.5-.31)),Vector3(.28,3.08,.47),shell)
	for k: int in range(5):
		var p := z - clear_width*.5 + float(k)*clear_width*.25
		_box(Vector3(face-side*.09,1.57,p),Vector3(.18,2.71,.11),brass)
		if k < 4 and k != entry_bay:
			var p_mid := p+clear_width*.125
			var shutter := (index in [1,4,7,10] and k == ((index+1)%4))
			var surface := glass_live if (k+index)%4!=0 else glass_dark
			if shutter:
				_shop_shutter(face,side,p_mid,clear_width*.25-.106,index%2==0)
				continue
			if index == 0 and k == 3:
				# Match the legacy decorative stream so the rest of the district
				# keeps its seeded dimensions and props.
				for unused: int in range(8):
					_rng.randf()
				continue
			_box(Vector3(face-side*.047,1.56,p_mid),Vector3(.073,2.67,clear_width*.25-.105),surface)
			if (k+index)%4!=0:
				# Interior silhouettes printed as shallow extrusions, edge stays weatherproof.
				for shelf: int in range(3):
					if (index+shelf)%4==0:
						continue
					_box(Vector3(face-side*.096,.53+float(shelf)*.55,p_mid),Vector3(.046,.058,clear_width*.242),edge)
					for cup: int in range(4):
						var h := .079 + .19*_rng.randf()
						_box(Vector3(face-side*.113,.56+float(shelf)*.55+h*.5,p_mid+float(cup)*.26-.48),Vector3(.06,h,.13),blade)
	if entry_bay < 0:
		_box(Vector3(face-side*.16,.34,z),Vector3(.26,.27,clear_width+.04),edge)
	else:
		for lower_bay: int in range(4):
			if lower_bay != entry_bay:
				var v := z-clear_width*.5+(float(lower_bay)+.5)*clear_width*.25
				_box(Vector3(face-side*.16,.34,v),Vector3(.26,.27,clear_width*.26),edge)
	_box(Vector3(face-side*.17,2.47,z),Vector3(.23,.09,clear_width+.04),brass)
	# Each bay has its own canopy pitch, drop and rib span.
	var span: float = [2.58,1.54,1.91,1.38,1.66,1.71,2.12,1.48,1.77,1.81,1.84,1.54][index]
	var awning_y: float = [2.77,2.53,2.97,2.56,2.85,2.75,2.64,2.85,2.71,2.78,2.89,2.6][index]
	var awning_width := width*(.76 if index in [1,6,8] else .94)
	var awning_z := z + (.54 if index in [1,6] else 0.)
	_box(Vector3(face-side*span*.5,awning_y,awning_z),Vector3(span,.14,awning_width),blade,false,0.,0.,side*.16)
	_box(Vector3(face-side*span,awning_y-span*.08-.105,awning_z),Vector3(.092,.245,awning_width),blade)
	for rib: int in range(7):
		var at_z := awning_z+(float(rib)-3.)*awning_width*.151
		_pipe(Vector3(face-side*.14,awning_y+span*.079,at_z),Vector3(face-side*span,awning_y-span*.08,at_z),.023,tar)
	if index in [0,6]:
		_feature_front(face,side,z,index,span,awning_y,blade,brass)
	_box(Vector3(face-side*.286,3.48,z),Vector3(.33,.73,width*.81),edge)
	_box(Vector3(face-side*.47,3.49,z),Vector3(.08,.59,width*.77),glow)
	_label(SHOP_NAMES[index],Vector3(face-side*.523,3.55,z),1.32,Color("fff7da"),yaw)
	_label(SHOP_EN[index],Vector3(face-side*.525,3.29,z),1.37,Color("fff7da"),yaw,28)
	if index%2==0:
		var blade_z := z + width*.35
		_box(Vector3(face-side*1.14,4.28,blade_z),Vector3(.87,.15,.12),brass)
		_box(Vector3(face-side*1.62,4.04,blade_z),Vector3(.39,1.28,.14),glow)
		_label("\n".join(SHOP_NAMES[index].split("")),Vector3(face-side*1.62,4.04,blade_z+.083),.65,Color("fff8dd"),0.,30)
	# Staggered balconies, grilles and roof shapes break up the strip silhouette.
	var storeys := int((height-3.7)/2.)
	for t: int in range(storeys):
		var y := 4.48 + float(t)*1.93
		for k: int in range(3):
			var q := z+(float(k)-1.)*width*.277
			_window(face,side,y,q,1.48,brass,glass_live if (k+t+index)%5==0 else glass_dark)
			if (t+k+index)%3==0:
				_box(Vector3(face-side*.39,y-.73,q),Vector3(.68,.13,1.77),edge)
				for f: int in range(5):
					_box(Vector3(face-side*.68,y-.44,q+(float(f)-2.)*.32),Vector3(.044,.49,.043),brass)
				_box(Vector3(face-side*.68,y-.19,q),Vector3(.05,.074,1.53),brass)
			if (k+index)%4==1 and t==0:
				_box(Vector3(face-side*.24,y-.31,q+.97),Vector3(.49,.43,.81),_material("aged condenser",Color("636e6c"),.78))
				for f: int in range(4):
					_box(Vector3(face-side*.496,y-.441+float(f)*.08,q+.97),Vector3(.023,.026,.59),edge)
	_pipe(Vector3(face-side*.18,.22,z-width*.445),Vector3(face-side*.18,height+.13,z-width*.445),.054,metal)
	_pipe(Vector3(face-side*.18,height+.13,z-width*.445),Vector3(face-side*.18,height+.13,z+width*.47),.048,metal)
	if index%3==0:
		_gable(Vector3(face+side*depth*.5,height+.14,z),Vector2(depth+.52,width+.44),1.26,metal,edge)
	else:
		_box(Vector3(face+side*depth*.49,height+.11,z),Vector3(depth+.5,.25,width+.27),metal)
		if index%2==1:
			var tank := Vector3(face+side*depth*.33,height+.23,z+2.1)
			_pipe(tank,tank+Vector3(0,1.2,0),.69,metal,1.,20)
			for wrap: int in range(3):
				var collar := tank+Vector3(0,.15+float(wrap)*.4,0)
				_pipe(collar,collar+Vector3(0,.041,0),.708,brass,1.,20)
	if index in [0,2,4,6,7,9,11]:
		_local_light(Vector3(face-side*1.78,2.53,z),accent.lightened(.19),1.28,6.9,index in [0,9])

func _window(face: float,side: float,y: float,z: float,width: float,frame: Material,glass: Material) -> void:
	_box(Vector3(face-side*.086,y,z),Vector3(.19,1.23,width),frame)
	_box(Vector3(face-side*.189,y,z),Vector3(.058,1.01,width-.23),glass)
	_box(Vector3(face-side*.226,y,z),Vector3(.049,1.01,.071),frame)
	_box(Vector3(face-side*.223,y+.12,z),Vector3(.049,.064,width-.22),frame)
	_box(Vector3(face-side*.213,y-.64,z),Vector3(.41,.09,width+.1),frame)

func _gable(p: Vector3,span: Vector2,rise: float,roof: Material,edge: Material) -> void:
	var run := span.x*.5
	var angle := atan2(rise,run)
	var hyp := sqrt(run*run+rise*rise)
	for side: float in [-1.,1.]:
		_box(p+Vector3(side*run*.5,rise*.5,0),Vector3(hyp,.19,span.y),roof,false,0.,0.,-side*angle)
		_box(p+Vector3(side*run,.046,0),Vector3(.16,.18,span.y+.12),edge)
		for rib: int in range(9):
			var z := (float(rib)-4.)*span.y*.11
			_pipe(p+Vector3(0,rise+.11,z),p+Vector3(side*run,.10,z),.038,edge)
	_pipe(p+Vector3(0,rise+.12,-span.y*.51),p+Vector3(0,rise+.12,span.y*.51),.086,edge)
	var end_mesh := SurfaceTool.new()
	end_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var z_face := side*span.y*.495
		var lo := Vector3(-run,.014,z_face)
		var tip := Vector3(0.,rise+.031,z_face)
		var hi := Vector3(run,.014,z_face)
		end_mesh.add_vertex(lo if side > 0. else hi)
		end_mesh.add_vertex(tip)
		end_mesh.add_vertex(hi if side > 0. else lo)
	end_mesh.generate_normals()
	var gable_end := MeshInstance3D.new()
	gable_end.mesh = end_mesh.commit()
	gable_end.position = p
	gable_end.material_override = edge
	add_child(gable_end)
	geometry_primitives += 1

func _lamp(side: float,z: float) -> void:
	var iron := _material("salt-dark iron",Color("323f47"),.43,.55)
	var base := Vector3(side*5.91,.092,z)
	_box(base+Vector3(0,.18,0),Vector3(.19,.36,.19),iron,true)
	_pipe(base,base+Vector3(0,5.4,0),.087,iron,.63)
	_pipe(base+Vector3(0,5.39,0),base+Vector3(-side*1.12,5.79,0),.055,iron)
	_box(base+Vector3(-side*1.12,5.71,0),Vector3(.27,.13,.47),iron)
	_box(base+Vector3(-side*1.12,5.625,0),Vector3(.205,.036,.36),_rain_shaft)
	if (side < 0. and z > -33.) or (side > 0. and z < -16.):
		_local_light(base+Vector3(-side*1.12,5.49,0),Color("ffd09c"),2.5,12.8,false)

func _crates(p: Vector3,count: int) -> void:
	var light := _material("wet cupped pine",Color("715944"),.78)
	var dark := _material("crate joints",Color("392e2a"),.93)
	for row: int in range(count):
		var q := p + Vector3(0,.242+float(row)*.49,0)
		var turn := .11*(float(row%3)-1.)
		_box(q,Vector3(.69,.48,.67),light,true,turn)
		for cut: int in range(2):
			_box(q+Vector3(0,-.089+float(cut)*.16,.338),Vector3(.68,.021,.019),dark)
			_box(q+Vector3(.354,-.089+float(cut)*.16,0),Vector3(.017,.018,.645),dark)
		for edge: float in [-1.,1.]:
			_box(q+Vector3(edge*.27,0.,.359),Vector3(.068,.478,.039),dark)

func _street_exterior() -> void:
	var trim := _material("patinated red cream",Color("9d503a"),.62,.25)
	var ash := _material("aged timber bench",Color("7f6752"),.85)
	var iron := _material("drain casting",Color("252c32"),.43,.71)
	var bollard := _material("dirty tide blue",Color("446a71"),.55,.38)
	var blossom := _material("rust harbor orange",Color("aa6b32"),.86)
	var planter := _material("cast stone planter",Color("51565a"),.88)
	var inside := _material("damp soil",Color("242625"),.97)
	var leaf := _material("hardy coastal foliage",Color("3c604d"),.83)
	for z: float in [18.06,-4.9,-26.9,-56.0]:
		var side := 1. if z in [18.06,-26.9] else -1.
		var p := Vector3(side*7.27,.087,z)
		_box(p+Vector3(0,.17,0),Vector3(.87,.34,1.46),planter,true)
		_box(p+Vector3(0,.348,0),Vector3(.72,.055,1.31),inside)
		for sprig: int in range(20):
			var q := p + Vector3(_rng.randf_range(-.30,.30),.36,_rng.randf_range(-.59,.59))
			var direction := Vector3(_rng.randf_range(-.28,.28),_rng.randf_range(.16,.59),_rng.randf_range(-.21,.21))
			_pipe(q,q+direction,.055,leaf,.19,4)
		# Parallel to curb, never blocks the path end.
		var bench := p+Vector3(-side*.94,0,2.59)
		for s: float in [-1.,1.]:
			_pipe(bench+Vector3(0,0,s*.63),bench+Vector3(0,.46,s*.63),.071,iron)
		for k: int in range(4):
			_box(bench+Vector3((float(k)-1.5)*.12,.47,0),Vector3(.105,.07,1.62),ash,k==1)
			_box(bench+Vector3(side*.24,.58+float(k)*.086,0),Vector3(.062,.065,1.64),ash)
	for side: float in [-1.,1.]:
		for z: float in [-61.6,-57.2,24.4]:
			var p := Vector3(side*5.67,.092,z)
			_pipe(p,p+Vector3(0,.73,0),.101,bollard,.93,12)
			_pipe(p+Vector3(0,.51,0),p+Vector3(0,.58,0),.104,trim,1.,12)
	# Paint on raised delivery cages under both opposing awnings.
	for side: float in [-1.,1.]:
		var z := -21.5 if side<0. else 2.17
		for n: int in range(3):
			var b := Vector3(side*(6.76+float(n%2)*.54),.09,z+float(n)*.56)
			_pipe(b,b+Vector3(0,.53,0),.247,iron,.95,12)
			_pipe(b+Vector3(0,.25,0),b+Vector3(0,.305,0),.249,blossom,1.,12)

func _ferry_terminal() -> void:
	var deck := _material("pier concrete",Color("5d6d72"),.73)
	var cast := _material("black wharf steel",Color("243a46"),.48,.36)
	var jade := _material("terminal enamel",Color("426c69"),.32,.23)
	var warm := _material("terminal glass lit",Color("a28a63"),.36,.18,Color("ffd0a3"),.62)
	var cold := _material("terminal navigation sign",Color("295b72"),.47,.12,Color("36a6bc"),.54)
	var rib := _material("terminal brushed bronze",Color("9a7556"),.46,.39)
	var aged_wood := _material("fogged teak deck",Color("6c6152"),.77)
	_box(Vector3(0,-.293,-76.4),Vector3(39.,.61,16.4),deck,true)
	_box(Vector3(0,.031,-70.2),Vector3(13.,.048,4.14),aged_wood,true)
	for n: int in range(13):
		_box(Vector3(0,.059,-68.26-float(n)*.31),Vector3(12.85,.011,.016),cast)
	# Coffered steel portal, leads to a passage through the centrally open ferry hall.
	for side: float in [-1.,1.]:
		for k: float in [-74.3,-80.3]:
			var p := Vector3(side*5.95,2.8,k)
			_box(p,Vector3(.57,5.6,.66),cast,true)
			_box(p+Vector3(0,-2.64,0),Vector3(.81,.35,.88),rib)
		_box(Vector3(side*6.0,5.43,-77.35),Vector3(1.8,.49,7.9),jade,true)
		_box(Vector3(side*6.22,1.7,-77.3),Vector3(1.10,3.39,6.08),warm,true)
		for col: int in range(5):
			_box(Vector3(side*5.64,1.79,-79.84+float(col)*1.27),Vector3(.145,3.59,.108),cast)
		var wait := Vector3(side*7.85,.52,-75.7)
		_box(wait,Vector3(1.11,.18,3.13),aged_wood,true)
		_box(wait+Vector3(side*.58,.38,0),Vector3(.123,.65,3.13),aged_wood)
		_local_light(Vector3(side*4.94,3.65,-73.45),Color("ffd1a5"),2.8,9.3,true)
	_box(Vector3(0,4.86,-74.2),Vector3(11.3,1.63,.41),jade,true)
	_box(Vector3(0,4.9,-73.978),Vector3(8.36,.97,.055),cold)
	_label("霧港渡船所",Vector3(0,5.055,-73.942),3.6,Color("effffe"))
	_label("WUGANG FERRY  /  PIER 02",Vector3(0,4.592,-73.94),4.0,Color("e1f8ff"),0.,36)
	_gable(Vector3(0,5.72,-77.5),Vector2(14.9,8.17),1.95,jade,cast)
	for z: float in [-75.2,-78.18,-80.42]:
		for side: float in [-1.,1.]:
			_box(Vector3(side*3.12,5.73,z),Vector3(1.57,.126,.22),cast)
			_box(Vector3(side*3.12,5.655,z),Vector3(1.49,.034,.16),_rain_shaft)
	# Separate dock rails at the actual seawall. Keep passage clear until the view.
	for row: int in range(13):
		var x := float(row-6)*1.41
		_box(Vector3(x,.60,-84.43),Vector3(.102,1.2,.102),cast,true)
	for y: float in [.42,.76,1.12]:
		_box(Vector3(0,y,-84.43),Vector3(17.7,.091,.11),cast)
	_collide_box(Vector3(0,.57,-84.43),Vector3(17.7,1.22,.11))
	_box(Vector3(-14,.53,-84.4),Vector3(10.65,1.08,.16),cast,true)
	_box(Vector3(14,.53,-84.4),Vector3(10.65,1.08,.16),cast,true)
	_box(Vector3(-19.45,.52,-77.4),Vector3(.17,1.10,14.1),cast,true)
	_box(Vector3(19.45,.52,-77.4),Vector3(.17,1.10,14.1),cast,true)

func _harbor_backdrop() -> void:
	var deep := ShaderMaterial.new()
	deep.shader = preload("res://district/water.gdshader")
	var pale := _material("ferry ivory",Color("a49884"),.59,.12)
	var blue := _material("ferry marine hull",Color("273d50"),.54,.28)
	var chevron := _material("ferry safety scarlet",Color("8b463c"),.61)
	var smoke := _material("ferry bridge room",Color("a69c71"),.24,.22,Color("e5bc85"),.49)
	var crane := _material("harbor silhouette",Color("344852"),.64,.31)
	var safety := _material("navigation beacon",Color("93262e"),.43,.22,Color("ff4355"),1.3)
	_box(Vector3(0,-.83,-110.),Vector3(165.,.25,51.2),deep)
	var center := Vector3(-16.,-.40,-97.6)
	_box(center,Vector3(21.2,1.5,4.34),blue)
	_box(center+Vector3(10.3,.05,0),Vector3(1.45,1.44,3.55),blue,false,.16)
	_box(center+Vector3(0,.72,0),Vector3(21.14,.27,4.43),chevron)
	_box(center+Vector3(-.9,1.42,0),Vector3(16.1,1.33,3.32),pale)
	_box(center+Vector3(3.4,2.62,0),Vector3(6.79,1.21,2.83),smoke)
	_box(center+Vector3(3.4,3.31,0),Vector3(7.27,.29,3.03),blue)
	for k: int in range(12):
		_box(center+Vector3(-7.75+float(k)*1.33,1.55,1.69),Vector3(1.02,.54,.076),smoke)
	for k: int in range(6):
		_box(center+Vector3(.57+float(k)*1.13,2.63,1.457),Vector3(.098,1.17,.079),blue)
	_pipe(center+Vector3(2,3.25,0),center+Vector3(2,6.1,0),.083,blue)
	_box(center+Vector3(2,5.74,0),Vector3(1.96,.083,.091),blue)
	_box(center+Vector3(2,6.10,0),Vector3(.18,.22,.19),safety)
	_label("白帆 02",center+Vector3(5.8,.46,2.19),1.4,Color("f3e6d2"),0.,44)
	for x: float in [-48.,30.,48.]:
		var origin := Vector3(x,-.70,-122.4+fposmod(x,5.5))
		for offset: float in [-2.2,2.2]:
			var foot := origin+Vector3(offset,0,0)
			_box(foot+Vector3(0,8.3,0),Vector3(.92,16.6,.91),crane)
			_box(foot+Vector3(0,16.83,0),Vector3(.86,1.19,.88),safety)
		_box(origin+Vector3(0,14.90,2.2),Vector3(5.5,1.02,14.3),crane)
		for y: float in [3.2,7.3,10.9]:
			_pipe(origin+Vector3(-2.2,y,0),origin+Vector3(2.2,y+3.2,0),.14,crane)
		_pipe(origin+Vector3(-.47,14.54,7.31),origin+Vector3(-.47,7.4,7.31),.038,crane)

func _cables() -> void:
	var iron := _material("sleeved telecom cable",Color("172029"),.92)
	var ceramic := _material("brown ceramic insulator",Color("6c4d42"),.62)
	for z: float in [11.8,-11.2,-36.8,-58.3]:
		for side: float in [-1.,1.]:
			var p := Vector3(side*7.39,.086,z)
			_pipe(p,p+Vector3(0,7.56,0),.12,iron,.48)
			_box(p+Vector3(0,6.99,0),Vector3(1.69,.11,.11),iron)
			for i: int in [-1,0,1]:
				var cap := p+Vector3(float(i)*.714,7.04,0)
				_pipe(cap,cap+Vector3(0,.19,0),.083,ceramic,.87)
		for cable: int in range(3):
			var from := Vector3(-8.11+float(cable)*.715,7.19,z)
			var to := Vector3(6.675+float(cable)*.715,7.19,z+.03*float(cable))
			var last := from
			for segment: int in range(1,11):
				var t := float(segment)*.1
				var at := from.lerp(to,t)
				at.y -= (1.02+float(cable)*.12)*4.*t*(1.-t)
				_pipe(last,at,.020,iron,1.,6)
				last = at

func _recessed_shop_shell(face: float,side: float,z: float,width: float,depth: float,height: float,entry_z: float,opening: float,shell: Material,frame: Material,index: int) -> void:
	const RECESS := 1.68
	const CLEAR := 2.82
	var inner_x := face+side*RECESS
	var lintel := (height+CLEAR)*.5
	_box(Vector3(face+side*depth*.5,lintel,z),Vector3(depth,height-CLEAR,width),shell,true)
	_box(Vector3(face+side*(depth+RECESS)*.5,CLEAR*.5,z),Vector3(depth-RECESS,CLEAR,width),shell,true)
	var left_len := entry_z-opening*.5-(z-width*.5)
	var right_len := z+width*.5-(entry_z+opening*.5)
	_box(Vector3(face+side*RECESS*.5,CLEAR*.5,z-width*.5+left_len*.5),Vector3(RECESS,CLEAR,left_len),shell,true)
	if index == 0:
		_diner_window(face,side,entry_z+opening,opening*.91,entry_z+opening*.5,z+width*.5,RECESS,CLEAR,shell,frame)
	else:
		_box(Vector3(face+side*RECESS*.5,CLEAR*.5,z+width*.5-right_len*.5),Vector3(RECESS,CLEAR,right_len),shell,true)
	var terracotta := _material("backlit entrance terracotta",Color("a96544"),.79)
	var warm_panel := _material("backroom cream enamel",Color("b68150"),.64,.03,Color("be7244"),.43)
	var dining := _material("recessed wet floor",Color("4b4038"),.65)
	_box(Vector3(face+side*.78,.092,entry_z),Vector3(1.87,.061,opening-.027),dining,true)
	_box(Vector3(face+side*.79,2.70,entry_z),Vector3(1.76,.082,opening+.019),terracotta)
	_box(Vector3(inner_x-side*.045,1.45,entry_z),Vector3(.10,2.46,opening-.051),warm_panel)
	_box(Vector3(inner_x-side*.34,.88,entry_z+opening*.17),Vector3(.57,.15,opening*.62),frame)
	for x: float in [.37,.77,1.17]:
		_box(Vector3(face+side*x,.127,entry_z),Vector3(.023,.013,opening-.038),terracotta)
	for shelf_num: int in range(2):
		var py := 1.12+float(shelf_num)*.53
		_box(Vector3(inner_x-side*.21,py,entry_z),Vector3(.34,.058,opening*.88),frame)
		for bowl: int in range(5):
			var p := Vector3(inner_x-side*.25,py+.038,entry_z+(float(bowl)-2.)*opening*.16)
			_pipe(p,p+Vector3(0,.107,0),.078,terracotta,1.32,12)
	for latch: float in [-1.,1.]:
		_box(Vector3(face+side*.07,1.39,entry_z+opening*.49*latch),Vector3(.139,2.59,.077),frame)
	_local_light(Vector3(face+side*.68,2.37,entry_z),Color("ffc385"),1.3,3.3,index==0)
	if index == 0:
		var kitchen := _material("blue-green painted kitchen",Color("5c8480"),.75)
		_box(Vector3(inner_x-side*.43,.51,entry_z+opening*.24),Vector3(.54,.88,.61),kitchen,true)
		_box(Vector3(inner_x-side*.42,.98,entry_z+opening*.24),Vector3(.59,.085,.66),frame)

# The counter opening belongs to the same physical sill as the facade:
# nested jambs and shelves are genuinely recessed, not silhouettes stuck on
# a glowing plane. The solid sill preserves navigation and NPC street usage.
func _diner_window(face: float,side: float,bay: float,span: float,begin: float,end: float,recess: float,clear_height: float,shell: Material,frame: Material) -> void:
	const SILL := .96
	const HEAD := 2.38
	var left := bay-span*.5
	var right := bay+span*.5
	var centre := face+side*recess*.5
	_box(Vector3(centre,clear_height*.5,(begin+left)*.5),Vector3(recess,clear_height,left-begin),shell,true)
	_box(Vector3(centre,clear_height*.5,(end+right)*.5),Vector3(recess,clear_height,end-right),shell,true)
	_box(Vector3(centre,SILL*.5,bay),Vector3(recess,SILL,span),shell,true)
	_box(Vector3(centre,(HEAD+clear_height)*.5,bay),Vector3(recess,clear_height-HEAD,span),shell,true)
	# Invisible stop inside the real opening, behind the counter hardware.
	_collide_box(Vector3(face+side*.35,(SILL+HEAD)*.5,bay),Vector3(.06,HEAD-SILL,span))
	var chalk := _tile(Color("c4b597"))
	var enamel := _material("diner worn smoke-green enamel",Color("506855"),.51,.16)
	var stainless := _material("diner brushed metal",Color("7d8581"),.42,.54)
	var plate := _material("diner bone white porcelain",Color("dbd0b1"),.35,0.)
	var iron := _material("diner blackened cast iron",Color("292822"),.68,.25)
	var base := ShaderMaterial.new()
	base.shader = preload("res://district/service_wood.gdshader")
	base.resource_name = "diner oiled end grain"
	if _service_plate == null:
		_service_plate = _lathe_plate()
	_box(Vector3(face+side*(recess-.13),1.66,bay),Vector3(.10,1.50,span),chalk)
	_box(Vector3(face+side*.33,SILL+.022,bay),Vector3(.98,.061,span+.14),base)
	_box(Vector3(face-side*.17,SILL+.044,bay),Vector3(.055,.066,span+.14),frame)
	for z: float in [left+.042,right-.042]:
		_box(Vector3(face+side*.065,1.68,z),Vector3(.19,1.46,.089),enamel)
		_box(Vector3(face+side*1.37,1.67,z),Vector3(.19,1.43,.051),chalk)
	_box(Vector3(face+side*.06,HEAD-.014,bay),Vector3(.19,.112,span),enamel)
	_box(Vector3(face+side*1.15,1.86,bay),Vector3(.67,.058,span-.18),base)
	_box(Vector3(face+side*.83,1.82,bay),Vector3(.05,.08,span-.18),stainless)
	_box(Vector3(face+side*.66,1.025,bay-span*.235),Vector3(.47,.09,.53),iron)
	var pot := Vector3(face+side*.66,1.071,bay-span*.23)
	_pipe(pot,pot+Vector3(0,.245,0),.177,stainless,1.12,32)
	_pipe(pot+Vector3(0,.24,0),pot+Vector3(0,.270,0),.206,stainless,.80,32)
	_pipe(pot+Vector3(0,.273,0),pot+Vector3(0,.306,0),.042,iron,.83,12)
	for sg: float in [-1.,1.]:
		var a := pot+Vector3(0,.207,sg*.175)
		_pipe(a,a+Vector3(0.,-.027,sg*.075),.025,iron,1.,12)
	for row: int in range(3):
		for stack: int in range(2+row):
			var q := Vector3(face+side*(1.16 if row<2 else .42),(1.892 if row<2 else 1.02)+float(stack)*.032,bay+span*(.12+.20*float(row%2)))
			var scale := 1. + float(row%2)*.17
			_batch(_service_plate,plate,Transform3D(Basis.from_scale(Vector3(scale,1.,scale)),q))
	for utensil: int in range(3):
		var q := Vector3(face+side*1.40,1.803,bay+span*(float(utensil)*.16-.26))
		_pipe(q,q-Vector3(.013,.244+float(utensil)*.015,0),.012,stainless,1.,10)
		_pipe(q-Vector3(.013,.244+float(utensil)*.015,0),q-Vector3(.016,.313+float(utensil)*.015,0),.046,stainless,.79,12)
	# One controllable light lives inside the room rather than painting the
	# window plane itself emissive. Existing canopy still shelters the lane.
	_box(Vector3(face+side*.96,2.305,bay),Vector3(.153,.048,.67),_rain_shaft)
	_local_light(Vector3(face+side*.92,2.23,bay),Color("ffcd98"),1.21,2.45)

func _shop_shutter(face: float,side: float,z: float,span: float,green: bool) -> void:
	var metal := _material("roll-down shutter enamel %s"%green,Color("536e66") if green else Color("4e606d"),.6,.22)
	var groove := _material("shutter stroke",Color("30393b"),.58,.28)
	_box(Vector3(face-side*.081,1.52,z),Vector3(.16,2.53,span),metal)
	for row: int in range(19):
		_box(Vector3(face-side*.168,.35+float(row)*.13,z),Vector3(.018,.018,span*.965),groove)
	_box(Vector3(face-side*.177,1.02,z),Vector3(.04,.10,.26),groove)

func _feature_front(face: float,side: float,z: float,index: int,span: float,awning_y: float,skin: Material,metal: Material) -> void:
	var cream := _material("harbor ivory kilned",Color("dad3bb"),.64)
	var handpainted := _material("shop's wooden placards",Color("563933"),.82)
	var under := face-side*(span-.23)
	if index==0:
		# Three offset, warm paper pendant lanterns; wrought hook arms don't float.
		var lantern := ShaderMaterial.new()
		lantern.shader = preload("res://district/lantern.gdshader")
		lantern.resource_name = "pleated oiled-paper shade"
		if _lantern_shell == null:
			_lantern_shell = _lathe_lantern()
		for t: float in [-3.56,-.43,2.5]:
			var top := Vector3(under,awning_y-.22,z+t)
			_pipe(top,top-Vector3(0,.22,0),.021,metal)
			_batch(_lantern_shell,lantern,Transform3D(Basis(Vector3.UP,t),top))
			_pipe(top-Vector3(0,.194,0),top-Vector3(0,.226,0),.085,metal,1.13,18)
			_pipe(top-Vector3(0,.226,0),top-Vector3(0,.248,0),.106,handpainted,.95,24)
			_pipe(top-Vector3(0,.566,0),top-Vector3(0,.59,0),.096,handpainted,1.02,24)
			_pipe(top-Vector3(0,.59,0),top-Vector3(0,.615,0),.065,metal,1.14,18)
		# A staggered timber screen continues to the edge, where staff post the menu.
		_box(Vector3(face-side*1.17,1.61,z-3.78),Vector3(.18,1.05,.77),handpainted)
		_box(Vector3(face-side*1.272,1.61,z-3.78),Vector3(.035,.92,.67),cream)
		_label("海棚食堂",Vector3(face-side*1.294,1.88,z-3.78),.48,Color("482b24"),-side*FACING,36)
		for r: int in range(4):
			_box(Vector3(face-side*1.294,1.61-float(r)*.102,z-3.78),Vector3(.017,.022,.48-_rng.randf()*.12),handpainted)
		# Family room above the kitchen: a broad projecting enclosed terrace.
		var vent := _material("greenhouse green zinc",Color("566765"),.62,.42)
		_box(Vector3(face-side*.66,3.99,z+1.42),Vector3(1.37,.22,4.23),vent)
		_box(Vector3(face-side*1.32,4.52,z+1.42),Vector3(.13,.82,4.17),skin)
		for n: int in range(8):
			_box(Vector3(face-side*1.39,4.51,z-0.38+float(n)*.52),Vector3(.09,.85,.07),vent)
		_box(Vector3(face-side*.67,5.02,z+1.42),Vector3(1.50,.21,4.39),vent,false,0.,0.,side*.10)
	else:
		# Painted wood louvres beneath café bay, kept on the sidewalk side.
		for k: int in range(5):
			_box(Vector3(under,awning_y-.327,z-2.6+float(k)*.48),Vector3(.067,.46,.445),skin)
		for side_bar: float in [-1.,1.]:
			_box(Vector3(face-side*.44,1.45,z+side_bar*4.7),Vector3(.18,2.23,.72),handpainted)
			for q: int in range(9):
				_box(Vector3(face-side*.548, .62+float(q)*.19,z+side_bar*4.7),Vector3(.059,.065,.67),metal)
		# Dark notice lettering readable against the glowing open entrance.
		_box(Vector3(face-side*.86,1.32,z+2.6),Vector3(.094,.67,.51),handpainted)
		_label("漁燈咖啡",Vector3(face-side*.918,1.52,z+2.6),.40,Color("e8dcbf"),-side*FACING,36)
		var wicker := _material("market woven cane",Color("92755b"),.77)
		for basket: int in range(3):
			var q := Vector3(face-side*(1.25+float(basket%2)*.52),.11,z+2.3+float(basket)*.49)
			_pipe(q,q+Vector3(0,.35,0),.21,wicker,1.15,14)
			for run: int in range(3):
				var a := q+Vector3(0,.26-float(run)*.087,0)
				_pipe(a,a+Vector3(0,.024,0),.25-float(run)*.013,handpainted,1.,14)

# Real silhouette, folded ribs and shaped ferrules for the three diner
# pendants. One reusable mesh, seamless UVs, no extra light sources.
func _lathe_lantern() -> ArrayMesh:
	const SECTIONS := 48
	const ROWS := 14
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: int in range(ROWS+1):
		var v := float(y)/ROWS
		var belly := pow(maxf(sin(v*PI),0.),.71)
		for i: int in range(SECTIONS+1):
			var u := float(i)/SECTIONS
			var a := u*TAU
			var pleat := .012*pow(.5+.5*cos(a*12.),3.)*belly
			var r := lerpf(.095,.089,v)+.111*belly+pleat
			mesh.set_uv(Vector2(u,v))
			mesh.add_vertex(Vector3(cos(a)*r,-lerpf(.243,.569,v),sin(a)*r))
	for y: int in range(ROWS):
		for i: int in range(SECTIONS):
			var j := y*(SECTIONS+1)+i
			var k := j+SECTIONS+1
			for idx: int in [j,k,j+1,j+1,k,k+1]:
				mesh.add_index(idx)
	mesh.generate_normals()
	return mesh.commit()

# One profile from foot ring to rolled lip and down to the glazed well.
# Eighteen sections suffice behind a counter; the open top has real depth.
func _lathe_plate() -> ArrayMesh:
	const PROFILE := [Vector2(.00001,.005),Vector2(.053,.005),Vector2(.054,0.),
		Vector2(.069,0.),Vector2(.071,.005),Vector2(.090,.007),Vector2(.111,.025),
		Vector2(.111,.029),Vector2(.107,.031),Vector2(.102,.029),Vector2(.077,.016),
		Vector2(.066,.012),Vector2(.00001,.012)]
	const SECTIONS := 18
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in PROFILE:
		for i: int in range(SECTIONS+1):
			var a := float(i)/SECTIONS*TAU
			mesh.add_vertex(Vector3(cos(a)*q.x,q.y,sin(a)*q.x))
	for y: int in range(PROFILE.size()-1):
		for i: int in range(SECTIONS):
			var j := y*(SECTIONS+1)+i
			var k := j+SECTIONS+1
			for idx: int in [j,j+1,k,j+1,k+1,k]:
				mesh.add_index(idx)
	mesh.generate_normals()
	return mesh.commit()

func _scooter(p: Vector3,yaw: float,paint: Color) -> void:
	var turn := Basis(Vector3.UP,yaw)
	var rubber := _material("scooter road rubber",Color("23292d"),.94)
	var seat := _material("scooter saddle leather",Color("2c3132"),.72)
	var steel := _material("scooter brushed steel",Color("777c83"),.39,.53)
	var body := _material("scooter shell "+paint.to_html(),paint,.39,.37)
	var head := _material("scooter cut glass",Color("dad0aa"),.26,.17,Color("ffce84"),.19)
	var tail := _material("scooter tail reflector",Color("b35441"),.33,.24,Color("ff584a"),.15)
	var fascia := _material("scooter black frame",Color("374342"),.51,.41)
	for wheel: float in [-.67,.60]:
		var axle := p+turn*Vector3(0,.267,wheel)
		_pipe(axle-turn*Vector3(.077,0.,0.),axle+turn*Vector3(.078,0.,0.),.265,rubber,1.,28)
		for hub: float in [-1.,1.]:
			var u := axle+turn*Vector3(.079*hub,0,0)
			_pipe(u,u+turn*Vector3(.014*hub,0,0),.167,steel,1.,22)
			var h := u+turn*Vector3(.017*hub,0,0)
			_pipe(h,h+turn*Vector3(.022*hub,0,0),.073,fascia,1.,14)
	_box(p+turn*Vector3(0,.47,.04),Vector3(.50,.16,1.39),fascia,true,yaw)
	_box(p+turn*Vector3(0,.56,.15),Vector3(.46,.055,.80),steel,false,yaw)
	_box(p+turn*Vector3(0,.674,.45),Vector3(.49,.33,.76),body,false,yaw,.09)
	_box(p+turn*Vector3(0,.788,.30),Vector3(.478,.172,.81),body,false,yaw,.09)
	_box(p+turn*Vector3(0,.887,.37),Vector3(.46,.112,.76),seat,false,yaw,.10)
	_box(p+turn*Vector3(0,.68,.846),Vector3(.37,.10,.04),tail,false,yaw)
	_box(p+turn*Vector3(0,.46,.795),Vector3(.29,.19,.062),rubber,false,yaw)
	_pipe(p+turn*Vector3(.015,.254,-.66),p+turn*Vector3(.015,1.065,-.43),.054,steel)
	_box(p+turn*Vector3(0,.69,-.505),Vector3(.37,.53,.205),body,false,yaw,.25)
	_box(p+turn*Vector3(0,.514,-.667),Vector3(.25,.12,.49),body,false,yaw,.18)
	_box(p+turn*Vector3(0,.96,-.525),Vector3(.424,.136,.205),body,false,yaw,.15)
	_box(p+turn*Vector3(0,.974,-.636),Vector3(.299,.091,.037),head,false,yaw,.15)
	for bar: float in [-1.,1.]:
		var center := p+turn*Vector3(bar*.20,.99,-.45)
		var grip := p+turn*Vector3(bar*.34,1.02,-.35)
		_pipe(center,grip,.033,seat)
		_pipe(grip,grip+turn*Vector3(bar*.059,.233,-.057),.015,steel)
		_box(grip+turn*Vector3(bar*.057,.231,-.066),Vector3(.14,.086,.04),steel,false,yaw)
	_pipe(p+turn*Vector3(.17,.42,.21),p+turn*Vector3(.35,.017,.29),.023,steel)

func _noodle_cart(p: Vector3) -> void:
	var rich := _material("diner pushcart stained wood",Color("744935"),.82)
	var patina := _material("diner pushcart copper edge",Color("9b6548"),.52,.38)
	var upper := _material("trolley frame painted linen",Color("674338"),.84)
	var steel := _material("salt-dark iron",Color("323f47"),.43,.55)
	var lantern := _material("diner pushcart side light",Color("b4834d"),.66,0.,Color("f2a260"),.75)
	_box(p+Vector3(0,.54,0),Vector3(.77,.66,1.33),rich,true)
	_box(p+Vector3(0,.918,0),Vector3(.89,.10,1.42),patina)
	for x: float in [-.44,.44]:
		for z: float in [-.62,.62]:
			var q := p+Vector3(x,.18,z)
			_pipe(q,q+Vector3(signf(x)*.075,0.,0.),.182,steel,1.,16)
			_pipe(Vector3(q.x,p.y+.912,q.z),Vector3(q.x,p.y+1.86,q.z),.037,patina)
	_box(p+Vector3(0,1.92,.0),Vector3(1.16,.11,1.58),upper,false,0.,0.,.10)
	_box(p+Vector3(.55,1.82,.0),Vector3(.044,.25,1.53),rich)
	_box(p+Vector3(.46,1.35,0),Vector3(.067,.31,.84),lantern)
	_label("海棚食堂",p+Vector3(.499,1.35,0.),.57,Color("4b2d27"),FACING,40)
