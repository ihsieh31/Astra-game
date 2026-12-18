extends Node3D
## Procedural courier rig. The same IK solver handles walking, sprinting and aerial poses.
## No external asset dependencies. All meshes/materials authored here.
const LEG_UP := 0.435
const LEG_LO := 0.421
const ARM_UP := 0.306
const ARM_LO := 0.273
const REST_HIP := 0.926
const TAU_F := 6.283185307179586

var torso: Node3D
var shoulder: Node3D
var head: Node3D
# Suspended mass is presentation-only. Integrating the shoulder anchor's actual
# world acceleration works on a turn, a stop and the ferry, without entering IK.
var dispatch_bag: Node3D
const STRAP_ENDS := [Vector3(-.159,.124,.165), Vector3(-.095,.205,.157)]
var bag_rest: Transform3D
var bag_angle := Vector2.ZERO
var bag_angular_velocity := Vector2.ZERO
var last_mount := Vector3.ZERO
var last_mount_velocity := Vector3.ZERO
var mount_samples := 0
const SUSPEND := Vector3(-.022,.091,-.006) # midpoint near both strap lugs (bag-local)

var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var uppers: Array[Node3D] = []
var forearms: Array[Node3D] = []
var hands: Array[Node3D] = []
var phase := 0.16
var movement_blend := 0.0
var stride_speed := 0.0
var idle_time := 0.0
var breath := 0.0
var turn_lean := 0.0
var drive_lean := 0.0
var air_blend := 0.0
var gather := 0.0
var impact_flex := 0.0
var rest_lead := 0
var jump_lead := 0
var was_grounded := true
var planted: Array[bool] = [false, false]
var anchors: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var departure_anchors: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var push_off_age := 1.0
var ground_offsets := Vector2.ZERO
var contact_angles := Vector2.ZERO
var contact_roll := Vector2.ZERO
const Tailoring := preload("res://player/tailoring.gd")
var tar: StandardMaterial3D
var shell: StandardMaterial3D
var yoke: StandardMaterial3D
var rubber: StandardMaterial3D
var trousers: StandardMaterial3D
var binding: StandardMaterial3D
var metal: StandardMaterial3D
var retro: StandardMaterial3D
var leather: StandardMaterial3D
var skin: StandardMaterial3D
var label: StandardMaterial3D

func _ready() -> void:
	tar = _cloth("#28353a", 0.83)
	shell = _cloth("#a37d45", 0.73)
	yoke = _cloth("#394c49", 0.72)
	for treated: StandardMaterial3D in [shell,yoke]:
		treated.roughness_texture = preload("res://player/textiles/wax-saturation.png")
		treated.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		treated.roughness = .91
		treated.normal_scale = .42
		treated.uv1_scale = Vector3(2.2,2.2,1.)
	rubber = _mat(Color("#282b28"), 0.88)
	trousers = _cloth("#343e45", 0.89)
	binding = _cloth("#615d4c", 0.78)
	metal = _mat(Color("#9b9784"), 0.43, 0.62)
	retro = _mat(Color("#d7caaa"), 0.61, 0.15)
	leather = _cloth("#635044", 0.66)
	skin = _mat(Color("#aa7964"), 0.78)
	label = _mat(Color.WHITE, 0.80)
	label.albedo_texture = load("res://player/textiles/dispatch-mark.svg") as Texture2D
	label.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	label.cull_mode = BaseMaterial3D.CULL_DISABLED
	_build_body()
	for side in [-1.0, 1.0]:
		_build_limbs(side)
	animate_motion(0.016, 0.0, 0.0, 0.0, true, 0.0, 0.0, Callable())

func _mat(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	return result

func _cloth(tint: String, roughness: float) -> StandardMaterial3D:
	var result := _mat(Color(tint), roughness)
	result.albedo_texture = load("res://player/textiles/wax-weave-value.png") as Texture2D
	result.normal_enabled = true
	result.normal_texture = load("res://player/textiles/wax-weave-normal.png") as Texture2D
	result.normal_scale = 0.33
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return result

func _node(parent: Node3D, position: Vector3, label: String) -> Node3D:
	var object := Node3D.new()
	object.name = label
	object.position = position
	parent.add_child(object)
	return object

func _instance(parent: Node3D, primitive: Mesh, material: Material, at: Vector3, size: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = primitive
	instance.material_override = material
	instance.position = at
	instance.scale = size
	parent.add_child(instance)
	return instance

func _ell(parent: Node3D, at: Vector3, size: Vector3, material: Material, segments := 16) -> MeshInstance3D:
	var primitive := SphereMesh.new()
	primitive.radial_segments = segments
	primitive.rings = 10
	return _instance(parent, primitive, material, at, size)

func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var primitive := BoxMesh.new()
	return _instance(parent, primitive, material, at, size)

# Abbreviates the Y / width / depth / fore-aft centre of a cut fabric pattern.
func _r(h: float, w: float, d: float, z := 0.0) -> Vector4:
	return Vector4(h,w,d,z)

func _sewn(parent: Node3D, at: Vector3, rings: Array[Vector4], material: Material, exponent := 0.9, crush := 0.02, segments := 28) -> MeshInstance3D:
	var cut := 0
	if material==shell and at==Vector3.ZERO:
		if parent==shoulder: cut=1
		elif str(parent.name).begins_with("Sleeve") or str(parent.name).begins_with("Forearm"): cut=2
	var mesh:=Tailoring.bias_form(rings,exponent,crush,segments,cut) if cut else Tailoring.form(rings,exponent,crush,segments)
	return _instance(parent,mesh,material,at,Vector3.ONE)

func _cord(parent: Node3D, points: PackedVector3Array, width: float, material: Material) -> MeshInstance3D:
	return _instance(parent,Tailoring.cord(points,width),material,Vector3.ZERO,Vector3.ONE)

func _woven_mark(parent: Node3D, at: Vector3, size: Vector2, angle := 0.0) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	_instance(parent,quad,label,at,Vector3.ONE).rotation.z = angle

func _build_body() -> void:
	torso = _node(self, Vector3.ZERO, "Pelvis")
	_sewn(torso,Vector3.ZERO,[_r(-.10,.11,.076),_r(-.067,.169,.11),_r(.015,.178,.115),_r(.09,.159,.095)],trousers)
	shoulder = _node(torso,Vector3(0,.035,0),"Jacket")
	# Longer storm parka than a tight body shell: dropped fishtail, wrinkled hem, boxed torso.
	var shell_rows:Array[Vector4]=[
		_r(-.063,.167,.121,.005),_r(-.048,.195,.137,.006),_r(-.029,.194,.138,.007),
		_r(-.010,.183,.129,.007),_r(.013,.188,.132),_r(.044,.176,.128,.002),
		_r(.082,.181,.134,.003),_r(.135,.174,.126,.002),_r(.192,.177,.128,-.003),
		_r(.286,.194,.134,-.005),_r(.378,.218,.132,-.003),_r(.438,.213,.125,-.002),
		_r(.476,.187,.112),_r(.51,.11,.083),_r(.523,.078,.069)]
	_sewn(shoulder,Vector3.ZERO,shell_rows,shell,.87,.035,32)
	# Raglan storm yoke and offset double row at its lower edge.
	var yoke_rows:Array[Vector4]=[
		_r(.320,.211,.143,-.001),_r(.331,.209,.142),_r(.38,.224,.143),_r(.443,.217,.134),
		_r(.480,.193,.119),_r(.513,.118,.091),_r(.528,.075,.067)]
	_sewn(shoulder,Vector3.ZERO,yoke_rows,yoke,.86,.021,32)
	_cord(shoulder,[Vector3(-.198,.325,.064),Vector3(-.158,.327,.109),Vector3(-.070,.328,.141),Vector3(.026,.328,.145),Vector3(.119,.329,.129),Vector3(.192,.327,.078)],.005,retro)
	_cord(shoulder,[Vector3(-.171,-.033,.077),Vector3(-.123,-.036,.12),Vector3(-.056,-.038,.140),Vector3(.025,-.039,.145),Vector3(.13,-.035,.111),Vector3(.177,-.030,.070)],.0037,binding)
	# Structured funnel neck with a raised rear edge; the hood hangs in a folded crescent.
	_sewn(shoulder,Vector3.ZERO,[_r(.455,.139,.102),_r(.51,.129,.103),_r(.553,.093,.081),_r(.557,.078,.065)],tar,.86)
	var hood_rows:Array[Vector4]=[
		_r(.311,.039,.027,.035),_r(.336,.104,.048,.052),_r(.371,.137,.066,.053),
		_r(.401,.148,.061,.052),_r(.422,.137,.054,.051),_r(.435,.141,.059,.04),
		_r(.459,.138,.052,.028),_r(.480,.122,.042,.013),_r(.492,.097,.030,.002)]
	var hood:=_node(shoulder,Vector3(0,0,.076),"FoldedHood")
	_sewn(hood,Vector3.ZERO,hood_rows,shell,.92,.059,32)
	_cord(hood,Tailoring.hood_welt(hood_rows,.454,.047,.20,PI-.20),.0027,binding)
	_cord(hood,Tailoring.hood_welt(hood_rows,.397,.034,.54,PI-.48),.0015,shell)
	# Protected front zip, draw cords, storm pockets.
	_cord(shoulder,[Vector3(.012,-.034,-.138),Vector3(.014,.08,-.136),Vector3(.009,.18,-.137),Vector3(0,.32,-.149),Vector3(-.006,.44,-.139),Vector3(-.009,.519,-.099)],.007,tar)
	_box(shoulder,Vector3(-.004,.457,-.14),Vector3(.013,.028,.008),metal)
	for side: float in [-1.0,1.0]:
		_instance(shoulder,Tailoring.bellow(shell_rows,side,false),yoke,Vector3.ZERO,Vector3.ONE)
		_instance(shoulder,Tailoring.bellow(shell_rows,side,true),binding,Vector3.ZERO,Vector3.ONE)
	_placket_and_bag(shell_rows,yoke_rows)
	head = _node(shoulder,Vector3(0,.515,-.011),"Head")
	var portrait := preload("res://player/sculpt/courier_head.glb").instantiate()
	head.add_child(portrait)
	# glTF colours are linear. Compatibility shades in sRGB; without this
	# correction the face reads much darker/redder than hands in this renderer.
	var visage := portrait.find_child("Duty07_Face",true,false) as MeshInstance3D
	if visage and RenderingServer.get_current_rendering_method()=="gl_compatibility":
		for surface in visage.mesh.get_surface_count():
			var tint := ShaderMaterial.new()
			tint.shader = preload("res://player/sculpt/paint_compat.gdshader")
			tint.set_shader_parameter("roughness",.69 if surface==0 else .32)
			visage.set_surface_override_material(surface,tint)
	# Soft six-panel field cap, adjusting tab and reflective reverse tab at back.
	_sewn(head,Vector3(0,0,-.010),[_r(.193,.092,.094,.004),_r(.202,.094,.098,.003),
		_r(.219,.096,.095,.006),_r(.248,.087,.085,.009),_r(.269,.059,.068,.006),
		_r(.279,.029,.034,.005),_r(.28,.002,.002)],yoke,.90,.014)
	_ell(head,Vector3(0,.203,-.100),Vector3(.171,.018,.114),tar,24)
	_ell(head,Vector3(0,.281,-.006),Vector3(.014,.008,.014),binding)
	_box(head,Vector3(0,.213,.092),Vector3(.066,.012,.006),leather)
	_box(head,Vector3(.019,.214,.095),Vector3(.012,.015,.007),metal)
	for side: float in [-1.0,1.0]:
		_cord(head,[Vector3(0,.28,-.007),Vector3(side*.031,.267,.055),Vector3(side*.042,.244,.077),Vector3(side*.05,.214,.082)],.002,binding)

func _placket_and_bag(shell_rows:Array[Vector4],yoke_rows:Array[Vector4]) -> void:
	# One sewn loop, rather than two disconnected front/back strips. The shoulder
	# span bends around the outer funnel, then hugs the folded hood to the bag.
	var knots := PackedVector3Array([
		STRAP_ENDS[0], Vector3(-.184,.136,.094), Vector3(-.187,.150,.012),
		Vector3(-.169,.174,-.067), Vector3(-.120,.209,-.108), Vector3(-.073,.252,-.130),
		Vector3(.004,.328,-.151), Vector3(.087,.407,-.140), Vector3(.130,.459,-.111),
		Vector3(.141,.489,-.074), Vector3(.140,.503,-.015), Vector3(.137,.491,.056),
		Vector3(.132,.466,.091), Vector3(.111,.432,.128), Vector3(.063,.376,.154),
		Vector3(.016,.322,.177), Vector3(-.055,.248,.151), STRAP_ENDS[1]])
	var outward := PackedVector3Array([
		Vector3.BACK, Vector3(-1,0,.5), Vector3.LEFT, Vector3(-.7,0,-.7),
		Vector3(-.35,0,-1), Vector3.FORWARD, Vector3.FORWARD, Vector3(.16,0,-1),
		Vector3(.28,.22,-1), Vector3(.22,.78,-.54), Vector3(.16,1,0), Vector3(.24,.75,.55),
		Vector3(.35,.26,1), Vector3(.22,0,1), Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var fit_front:=func(p:Vector3)->Vector3:
		if p.z>=-.04 or p.y>=.487: return p
		var z:=Tailoring.front_z(shell_rows,p,.87,.035,1)
		if p.y>=.320: z=minf(z,Tailoring.front_z(yoke_rows,p,.86,.021,0))
		var seam:=.003+.006*(1.-smoothstep(.009,.027,absf(p.x)))
		p.z=minf(p.z,z-seam)
		return p
	_instance(shoulder,Tailoring.sling(knots,outward,.030,.0037,fit_front),tar,Vector3.ZERO,Vector3.ONE)
	var adjuster := _box(shoulder,Vector3(-.029,.273,.166),Vector3(.039,.010,.005),metal)
	adjuster.rotation.z=-.74
	var bag := _node(shoulder,Vector3(-.058,.115,.157),"DispatchBag")
	bag.rotation.z = -.11
	bag.rotation.y = -.08
	dispatch_bag = bag
	bag_rest = bag.transform
	_sewn(bag,Vector3.ZERO,[_r(-.124,.001,.001),_r(-.123,.11,.043),_r(-.122,.129,.047),_r(-.108,.155,.061),_r(-.083,.161,.064),
		_r(.012,.165,.058),_r(.068,.163,.054),_r(.100,.143,.044),_r(.112,.12,.039),_r(.115,.083,.027),_r(.117,.001,.001)],
		yoke,.32,.026,32)
	# Wide waxed roll flap over an envelope gusset, unlike a circular backpack.
	_sewn(bag,Vector3(0,0,.039),[_r(-.002,.128,.019),_r(.007,.148,.030),_r(.015,.155,.033),_r(.040,.158,.029),_r(.065,.158,.028),_r(.079,.16,.026),
		_r(.094,.155,.028),_r(.105,.141,.022),_r(.111,.12,.018),_r(.114,.075,.010),_r(.116,.001,.001)],tar,.34,.013)
	_cord(bag,[Vector3(-.143,.009,.062),Vector3(-.085,.003,.072),Vector3(.012,-.001,.073),Vector3(.083,.002,.071),Vector3(.145,.008,.061)],.0049,binding)
	for side: float in [-1.0,1.0]:
		_box(bag,Vector3(side*.106,-.021,.064),Vector3(.018,.103,.009),leather)
		var center:=Vector3(side*.106,-.028,.075)
		var eye:=PackedVector3Array()
		for k in 21:
			var v:=TAU*k/20.
			eye.append(center+Vector3(signf(cos(v))*pow(absf(cos(v)),.40)*.012,signf(sin(v))*pow(absf(sin(v)),.40)*.0087,0))
		_cord(bag,eye,.0018,metal)
	_woven_mark(bag,Vector3(-.014,.055,.071),Vector2(.094,.039))
	# Brass ID ferrule and asymmetrical length of tucked webbing.
	_cord(bag,[Vector3(.13,-.070,.058),Vector3(.145,-.092,.054),Vector3(.143,-.109,.036)],.004,leather)

func _follow_load(dt:float) -> void:
	var mount := bag_rest*SUSPEND
	var world := shoulder.to_global(mount)
	if dt<=.00001 or dt>.085 or mount_samples==0 or last_mount.distance_squared_to(world)>.09:
		bag_angle=Vector2.ZERO;bag_angular_velocity=Vector2.ZERO
		mount_samples=1;last_mount_velocity=Vector3.ZERO
	else:
		var motion := (world-last_mount)/dt
		if mount_samples>1:
			var acceleration := shoulder.global_basis.orthonormalized().inverse()*((motion-last_mount_velocity)/dt)
			# Leather strap arrests forward/dorsal travel earlier against the coat.
			var target:=Vector2(clampf(.020*acceleration.z-.004*acceleration.y,-.26,.085),
				clampf(-.016*acceleration.x,-.155,.155))
			# Substeps keep damping constant at unusually slow fixed physics rates.
			var ticks:=maxi(1,ceili(dt*120.))
			var step:=dt/ticks
			for i in ticks:
				bag_angular_velocity+=((target-bag_angle)*174.-bag_angular_velocity*15.2)*step
				bag_angle+=bag_angular_velocity*step
		last_mount_velocity=motion; mount_samples=2
	last_mount=world
	var rot:=Basis(Vector3.RIGHT,bag_angle.x)*Basis(Vector3.BACK,bag_angle.y)*bag_rest.basis
	dispatch_bag.transform=Transform3D(rot,mount-rot*SUSPEND)

func _build_limbs(side: float) -> void:
	var name_side := "L" if side < 0.0 else "R"
	var thigh := _node(self,Vector3.ZERO,"Thigh"+name_side)
	_sewn(thigh,Vector3.ZERO,[
		_r(-.238,.06,.062),_r(-.213,.073,.068),_r(-.176,.080,.074),_r(-.148,.073,.071),
		_r(-.110,.086,.077),_r(-.060,.081,.079),_r(.005,.090,.082),_r(.095,.102,.092),_r(.152,.101,.096),_r(.217,.081,.083),_r(.232,.070,.062)],trousers,.86,.033)
	var cargo := _box(thigh,Vector3(side*.078,.031,.002),Vector3(.043,.133,.091),tar)
	cargo.rotation.z = -side*.10
	_box(thigh,Vector3(side*.094,.08,.001),Vector3(.018,.029,.101),binding)
	_cord(thigh,[Vector3(side*.071,-.19,.043),Vector3(side*.082,-.120,.039),Vector3(side*.081,-.058,.053),Vector3(side*.082,-.035,.057)],.003,tar)
	var shin := _node(self,Vector3.ZERO,"Shin"+name_side)
	_sewn(shin,Vector3.ZERO,[
		_r(-.234,.057,.053),_r(-.204,.067,.062),_r(-.182,.061,.054),
		_r(-.158,.068,.064),_r(-.121,.059,.056),_r(-.078,.063,.066),
		_r(.018,.072,.080,.005),_r(.097,.077,.080),_r(.141,.073,.068),
		_r(.174,.077,.072),_r(.205,.068,.065),_r(.225,.054,.058)],trousers,.88,.050)
	# Short service boot uses an asymmetric last, articulated toe and visible piled sole.
	var boot := _node(self,Vector3.ZERO,"Boot"+name_side)
	_sewn(boot,Vector3.ZERO,[_r(-.096,.065,.133,-.069),_r(-.088,.078,.151,-.069),
		_r(-.071,.078,.149,-.069),_r(-.065,.071,.145,-.067)],rubber,.58,.0,32)
	_sewn(boot,Vector3.ZERO,[_r(-.070,.072,.145,-.066),_r(-.062,.076,.145,-.066),
		_r(-.047,.074,.143,-.066),_r(-.023,.073,.134,-.061),_r(.004,.067,.108,-.041),
		_r(.027,.060,.077,-.019),_r(.054,.059,.062,.001),_r(.112,.059,.054,.001)],leather,.71,.018,32)
	_cord(boot,[Vector3(-.071,-.056,-.110),Vector3(-.061,-.056,-.181),Vector3(0,-.057,-.209),Vector3(.059,-.056,-.182),Vector3(.073,-.056,-.116)],.003,binding)
	_box(boot,Vector3(0,.040,.057),Vector3(.022,.096,.009),tar)
	_box(boot,Vector3(0,.068,.062),Vector3(.013,.021,.006),retro)
	for i in range(3):
		_cord(boot,[Vector3(-.026,.031-i*.01,-.056-i*.02),Vector3(.024,.031-i*.01,-.067-i*.02)],.0035,binding)
	var upper := _node(self,Vector3.ZERO,"Sleeve"+name_side)
	_sewn(upper,Vector3.ZERO,[_r(-.182,.061,.057),_r(-.143,.069,.064),_r(-.108,.064,.061),
		_r(-.067,.074,.073),_r(-.028,.070,.070),_r(.042,.079,.078),
		_r(.105,.080,.077),_r(.149,.072,.071),_r(.171,.061,.060),_r(.184,.030,.032)],shell,.90,.047)
	_sewn(upper,Vector3.ZERO,[_r(.054,.084,.081),_r(.082,.09,.086),_r(.122,.09,.088),_r(.154,.08,.083),_r(.174,.068,.072),_r(.194,.026,.032)],yoke,.91,.022)
	_sewn(upper,Vector3.ZERO,[_r(.045,.083,.081),_r(.052,.085,.082)],retro,.91,.017)
	var forearm := _node(self,Vector3.ZERO,"Forearm"+name_side)
	_sewn(forearm,Vector3.ZERO,[_r(-.150,.052,.045),_r(-.136,.060,.049),_r(-.11,.055,.045),
		_r(-.08,.061,.055),_r(-.036,.057,.056),_r(.015,.065,.062),
		_r(.065,.061,.061),_r(.095,.069,.067),_r(.131,.065,.063),_r(.151,.058,.054)],shell,.90,.05)
	_sewn(forearm,Vector3.ZERO,[_r(-.161,.046,.043),_r(-.151,.055,.046),_r(-.133,.058,.048),_r(-.124,.052,.046)],tar,.80)
	var hand := _node(self,Vector3.ZERO,"Hand"+name_side)
	_ell(hand,Vector3(0,-.04,.001),Vector3(.067,.102,.046),skin)
	for i in range(4):
		_ell(hand,Vector3(-.021+i*.014,-.078+absf(i-1.5)*.006,-.005),Vector3(.017,.051,.021),skin,10)
	_ell(hand,Vector3(-side*.030,-.036,-.020),Vector3(.024,.050,.030),skin,12)
	thighs.append(thigh)
	shins.append(shin)
	boots.append(boot)
	uppers.append(upper)
	forearms.append(forearm)
	hands.append(hand)

## The pole indicates whichever side the elbow/knee should bend towards.
func _solve(start: Vector3, finish: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var travel := finish - start
	var distance := clampf(travel.length(), absf(upper-lower)+0.003, upper+lower-0.004)
	var axis := travel.normalized()
	if axis.length_squared() < 0.001:
		axis = Vector3.DOWN
	var bend := (pole - axis * pole.dot(axis)).normalized()
	var projection := (upper*upper - lower*lower + distance*distance) / (2.0*distance)
	var separation := sqrt(maxf(0.0,upper*upper - projection*projection))
	return start + axis*projection + bend*separation

func _segment(mesh: Node3D, top: Vector3, bottom: Vector3, rest: float) -> void:
	var axis := (top - bottom).normalized()
	var facing := Vector3.BACK
	if absf(axis.dot(facing)) > 0.98:
		facing = Vector3.RIGHT
	var right := axis.cross(facing).normalized()
	var depth := right.cross(axis).normalized()
	var length := top.distance_to(bottom)
	mesh.transform = Transform3D(Basis(right,axis*(length/rest),depth), (top+bottom)*0.5)

# An explicit teleport or carrier handoff invalidates pavement-space contacts.
func release_plants() -> void:
	mount_samples = 0
	planted.fill(false)
	contact_roll = Vector2.ZERO
	push_off_age = 1.0

func animate_motion(delta: float, speed: float, turn: float, landing: float, grounded: bool, airtime: float, vertical: float, surface_query: Callable) -> void:
	idle_time += delta
	var smooth_weight := 1.0-exp(-delta*14.0)
	# Speed lag measures load transfer, not input: pushing against a wall
	# never produces the same pitch as accelerating down a clear lane.
	var drive := clampf((speed - stride_speed) / 0.74, -1.0, 1.0)
	drive_lean = lerpf(drive_lean, drive if grounded else 0.0, 1.0-exp(-delta*11.0))
	if grounded and stride_speed > 1.0 and speed <= 1.0:
		rest_lead = 0 if boots[0].position.z < boots[1].position.z else 1
	if was_grounded and not grounded:
		jump_lead = 0 if boots[0].position.z <= boots[1].position.z else 1
	was_grounded = grounded
	if not grounded:
		gather = smoothstep(0.0, .105, airtime) * smoothstep(-4.3, 0.8, vertical)
	air_blend = lerpf(air_blend, 0.0 if grounded else 1.0, 1.0-exp(-delta*(13.0 if grounded else 9.0)))
	# The pelvis continues down briefly after contact; feet already carry the load.
	impact_flex = lerpf(impact_flex, landing, 1.0-exp(-delta*(12.0 if landing > impact_flex else 8.0)))
	stride_speed = lerpf(stride_speed, speed, smooth_weight)
	movement_blend = lerpf(movement_blend, smoothstep(0.08,1.4,stride_speed), 1.0-exp(-delta*10.0))
	var run := smoothstep(2.0, 5.25, stride_speed)
	# Each cycle is a full *left plus right* stride. Walking keeps double
	# support; running spends more of its longer stride recovering in air.
	var frequency := lerpf(1.20, 1.59, run)
	var stance := lerpf(.545, .298, run)
	phase = fposmod(phase + delta * frequency * movement_blend * (1.0 if grounded else 0.0), 1.0)
	breath = sin(idle_time * 2.8) * (0.009+run*0.006)
	turn_lean = lerpf(turn_lean, turn*(0.65+0.35*movement_blend), smooth_weight)
	var step_cycle := fposmod(phase*2.,1.)
	var idle := 1.0 - movement_blend
	var support := -cos((phase-stance*0.48)*TAU_F)
	var settled_side := -1.0 if rest_lead == 0 else 1.0
	var resting := grounded and surface_query.is_valid() and speed < .075 and movement_blend < .075
	if resting:
		push_off_age = 0.0
	elif grounded and surface_query.is_valid():
		push_off_age = minf(1.0, push_off_age + delta)
	else:
		push_off_age = 1.0
	# Walk vaults over a straightening support leg; running compresses
	# under load, then rises into suspension. Don't bob on the same sine
	# for two gaits whose force and height profiles are nearly opposite.
	var walk_vault := -.032*cos(step_cycle*TAU_F)
	var run_spring := -.042*cos((step_cycle-.27)*TAU_F)
	var height := REST_HIP + breath + (lerpf(walk_vault,run_spring,run)-lerpf(.022,.054,run))*movement_blend - impact_flex*.205
	height -= absf(drive_lean)*0.020 + air_blend*0.032
	torso.position = Vector3((support*.021*movement_blend + settled_side*.023*idle)*(1.0-air_blend) - turn_lean*.041, height, drive_lean*.018)
	torso.rotation.z = turn_lean*.115 - support*.026*movement_blend + settled_side*.018*idle
	# Leading hip gains reach while the opposite shoulder advances.
	var pelvis_yaw := -cos(phase*TAU_F)*lerpf(.105,.177,run)*movement_blend*(1.-air_blend)
	torso.rotation.y = pelvis_yaw
	var rib_twist := -1.63*pelvis_yaw+sin(phase*TAU_F)*.042*movement_blend
	shoulder.rotation = Vector3(-run*.23 - drive_lean*.18 - impact_flex*.19, rib_twist + turn*.18 + settled_side*.037*idle, turn_lean*.045)
	head.rotation = Vector3(run*.12 + drive_lean*.083 + impact_flex*.075, -rib_twist*.78 + turn*.26, -torso.rotation.z*.68)
	var reach := stride_speed*stance/maxf(frequency,0.1)*0.50
	reach = minf(reach,.498)
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var p := fposmod(phase + 0.5*float(i), 1.0)
		var foot_y := 0.099
		var lead := -1.0 if rest_lead == i else 1.0
		var foot_z := 0.011 + lead*.053*idle
		var foot_x := side*.124
		var foot_pitch := 0.0
		if p < stance:
			var progress := p / stance
			foot_z += lerpf(-reach,reach,progress)*movement_blend
			foot_pitch = (0.19*(1.0-smoothstep(0.0,0.34,progress)) - 0.49*smoothstep(0.62,1.0,progress))*movement_blend
		else:
			var swing := (p-stance)/(1.0-stance)
			# The heel folds behind the knee first, then the shin passes
			# beneath the loaded hip. The knee doesn't pull the whole shoe
			# forwards and upwards as a rigid pendulum.
			var fold_peak := lerpf(.40,.30,run)
			var lift := smoothstep(0.,fold_peak,swing)*(1.-smoothstep(fold_peak,1.,swing))
			var sweep := smoothstep(.015+run*.065,.93-run*.06,swing)
			var fold_back := lerpf(.026,.134,run)*sin(minf(swing/fold_peak,1.)*PI)
			foot_z += (lerpf(reach,-reach,sweep)+fold_back)*movement_blend
			foot_y += lift*lerpf(.121,.395,run)*movement_blend
			foot_pitch = lerpf(-.49,.19,smoothstep(fold_peak*.70,.95,swing))*movement_blend
			foot_pitch -= run*.26*lift*movement_blend
		# During central stance the shoe briefly owns a spot on the pavement.
		# Fade in/out before heel strike and toe-off, including during a pivot.
		var support_step := grounded and p < stance and movement_blend > .06 and surface_query.is_valid()
		if support_step:
			var nominal := Vector3(foot_x, 0.0, foot_z)
			if not planted[i]:
				anchors[i] = to_global(nominal)
			var offset: Vector3 = to_local(anchors[i]) - nominal
			offset.y = 0.0
			offset = offset.limit_length(.125)
			var portion := p / stance
			var hold := smoothstep(0.0,.17,portion)*(1.0-smoothstep(.67,1.0,portion))*smoothstep(.06,.49,movement_blend)
			foot_z += offset.z*hold
			foot_x += offset.x*hold
		planted[i] = support_step
		# Pivot around the loaded boot, then transfer onto the stepping foot.
		# Store each anchor while the foot is free, not after its support starts.
		if resting or (i != rest_lead and push_off_age < .115):
			departure_anchors[i] = to_global(Vector3(foot_x, 0.0, foot_z))
		if not resting and push_off_age < .32:
			var hold := 1.0 - smoothstep(.10,.24,push_off_age)
			if i != rest_lead:
				hold = smoothstep(.115,.15,push_off_age)*(1.0-smoothstep(.22,.32,push_off_age))
			var anchor := to_local(departure_anchors[i])
			var pull := Vector2(anchor.x-foot_x, anchor.z-foot_z).limit_length(.21)
			foot_x = side*maxf(.015,side*(foot_x + pull.x*hold))
			foot_z += pull.y*hold
			foot_y = lerpf(foot_y, .099, hold)
			foot_pitch *= 1.0-hold
			if i != rest_lead and push_off_age < .115:
				foot_y += .040*sin(push_off_age*PI/.115)*absf(turn)
		if grounded and surface_query.is_valid():
			var front: Vector2 = surface_query.call(Vector3(foot_x,0.0,foot_z-0.17))
			var rear: Vector2 = surface_query.call(Vector3(foot_x,0.0,foot_z+0.043))
			contact_angles[i] = lerpf(contact_angles[i], clampf(atan2(front.x-rear.x,0.213),-0.43,0.43), smooth_weight)
			# Use two agreeing contacts on a sloped surface, not an apparent plane
			# across a step edge, missed ray or vertical riser. No extra raycasts.
			var roll_target := 0.0
			if is_finite(front.y) and is_finite(rear.y) and absf(front.y-rear.y)<.12:
				roll_target = clampf((front.y+rear.y)*.5,-.32,.32)
			contact_roll[i] = lerpf(contact_roll[i],roll_target,smooth_weight)
			# Keep the ellipse-derived sole tangent to its selected slope while pivoting onto heel/toe.
			var surface_pitch := contact_angles[i]
			var relative_pitch := foot_pitch
			var support_y := rear.x*0.65 + front.x*0.35
			ground_offsets[i] = lerpf(ground_offsets[i],support_y,smooth_weight)
			foot_pitch += surface_pitch
			foot_y += ground_offsets[i] + _sole_clearance(relative_pitch) - 0.099
		else:
			contact_roll[i] *= exp(-delta * 13.0)
		# Release from the actual leading foot; gather on ascent, then open the
		# shins to meet the pavement. Both transitions retain the incoming pose.
		var is_lead := i == jump_lead
		var aerial_z := lerpf(-.132, -.226, gather) if is_lead else lerpf(.104, .127, gather)
		var aerial_y := lerpf(.118, .315, gather) if is_lead else lerpf(.127, .235, gather)
		foot_z = lerpf(foot_z, aerial_z, air_blend)
		foot_y = lerpf(foot_y, aerial_y, air_blend)
		foot_pitch = lerpf(foot_pitch, lerpf(.08 if is_lead else -.04, -.15 if is_lead else -.56, gather), air_blend)
		boots[i].position = Vector3(foot_x,foot_y,foot_z)
		boots[i].rotation = Vector3(foot_pitch,-side*0.069,side*-0.022+contact_roll[i]*(1.0-air_blend))
	# Place both feet before solving the pelvis: the old one-sided solve
	# silently stretched the second bone when either ankle was unreachable.
	# Keep its landing target; softly lower the hips into the joint envelope.
	var excess := -INF
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var offset := torso.transform*Vector3(side*.104,-.021,0.)-boots[i].position
		var max_height := sqrt(maxf(.0001,pow(LEG_UP+LEG_LO-.008,2.)-offset.x*offset.x-offset.z*offset.z))
		excess=maxf(excess,offset.y-max_height)
	const CUSHION := .015
	var correction := excess if excess>CUSHION else pow(maxf(0.,excess+CUSHION),2.)/(4.*CUSHION)
	torso.position.y-=correction
	_follow_load(delta)
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var p := fposmod(phase+.5*float(i),1.)
		var lead := -1.0 if rest_lead == i else 1.0
		var is_lead := i == jump_lead
		var hip := torso.transform * Vector3(side*.104,-.021,0.)
		var toe := boots[i].position
		var knee := _solve(hip,toe,LEG_UP,LEG_LO,Vector3(side*.11,0.,-1.))
		_segment(thighs[i],hip,knee,LEG_UP)
		_segment(shins[i],knee,toe,LEG_LO)
		var socket := torso.transform * (shoulder.transform * Vector3(side*0.193,0.437,0.003))
		# Opposite-arm drive: construct the wrist from two anatomical
		# lengths, with the elbow gathering on the forward recovery, rather
		# than tracing a horizontal line and asking IK to repair the pose.
		var pump := -cos(p*TAU_F-.12)
		var upper_angle := -.14+pump*lerpf(.42,.83,run)*movement_blend-run*.12
		var elbow_bend := .46+movement_blend*(.11+.70*run)+(.13+.15*run)*pump*movement_blend
		var reach_down := -.296*cos(upper_angle)-.258*cos(upper_angle+elbow_bend)
		var reach_sagittal := -.296*sin(upper_angle)-.258*sin(upper_angle+elbow_bend)
		var wrist := socket+Vector3(side*(.074+.020*run),reach_down,reach_sagittal)
		wrist += Vector3(side*.012, .016 if i == 0 else -.008, lead*.042)*idle
		wrist += Vector3(side*.058, .092 + gather*.037, .105 if is_lead else -.12)*air_blend
		var elbow := _solve(socket,wrist,ARM_UP,ARM_LO,Vector3(side*0.39,0.1,1.0))
		_segment(uppers[i],socket,elbow,ARM_UP)
		_segment(forearms[i],elbow,wrist,ARM_LO)
		hands[i].transform = Transform3D(forearms[i].basis.orthonormalized(), wrist)


## Lower support of the boot sole ellipse after pitching (ankle is the origin).
func _sole_clearance(pitch: float) -> float:
	var c := cos(pitch)
	var s := sin(pitch)
	var center := -0.076*c + 0.069*s
	var extent := sqrt(pow(0.023*c,2) + pow(0.1515*s,2))
	return extent - center
