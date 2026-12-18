extends Node3D
## The fourth field-log signal controller beside the lane. Separate from both
## the distant harbour tower and the ferry crossing optics. The route controls
## when its original spotlight becomes live; the mechanism is presentation.
const Builder = preload("res://story/press_mesh.gd")
const WINDOW = preload("res://story/station_optic.gdshader")
const LOD = preload("res://story/signal_terminal_lod.gd")
const SIGNAL := Vector3(.209,1.028,.231)
const AXLE := Vector3(0,1.88,0)
const SWEEP := .90
const INPUT_ANGLE := 1.81
const GEAR_RATIO := 20./12.
const DRIVEN_R := .045
const SHUTTER_STOP := 1.38
const BACKER_FACE := .030
const REFLECTOR_LIP := -.116
var rotor: Node3D
var enabled_bridge: Node3D
var beacon: SpotLight3D
var input_pinion: Node3D
var follower: Node3D
var needle_rack: Node3D
var state:=0
var drive:=0.
var target:=0.
var _previous:=-1.

func _ready()->void:
	name="LS04_SignalDirector"
	_build()
	LOD.mount(self)
	_pose(0.)
	set_process(false)

func _joint(label:String,at:Vector3,parent:Node3D)->Node3D:
	var n:=Node3D.new();n.name=label;n.position=at;parent.add_child(n);return n

func _plate(m:Builder,l:float,r:float,b:float,t:float,z0:float,z1:float,c:float,k:int)->void:
	m.face(PackedVector2Array([Vector2(l+c,b),Vector2(r-c,b),Vector2(r,b+c),Vector2(r,t-c),
		Vector2(r-c,t),Vector2(l+c,t),Vector2(l,t-c),Vector2(l,b+c)]),z0,z1,k)

# Closed ring cross section around the optic's +Z/−Z centreline, with the
# outward face chamfered into the glass lip. No opaque cylinder over the lens.
func _rim(m:Builder,a:float,b:float,r0:float,r1:float,inner:float,k:int,steps:=44)->void:
	for i in steps:
		var angle0:=TAU*float(i)/steps;var angle1:=TAU*float(i+1)/steps
		var u:=Vector3(cos(angle0),sin(angle0),0.);var v:=Vector3(cos(angle1),sin(angle1),0.)
		var z0:=Vector3.BACK*a;var z1:=Vector3.BACK*b
		var n:=u+v
		m.quad(z0+u*r0,z0+v*r0,z1+v*r1,z1+u*r1,n,k)
		m.quad(z0+u*inner,z1+u*inner,z1+v*inner,z0+v*inner,-n,k)
		m.quad(z0+u*r0,z0+u*inner,z0+v*inner,z0+v*r0,Vector3.FORWARD,k)
		m.quad(z1+u*r1,z1+v*r1,z1+v*inner,z1+u*inner,Vector3.BACK,k)

func _wheel(m:Builder,radius:float,count:int,offset:float)->void:
	var shape:=PackedVector2Array()
	for i in count:
		var beta:=TAU*(float(i)+offset)/count
		for u:float in [-.47,-.27,-.18,.18,.27,.47]:
			var a:=beta+u*TAU/count
			var rad:=radius+(.0056 if absf(u)<.20 else -.0035)
			shape.append(Vector2(cos(a),sin(a))*rad)
	m.face(shape,-.009,.005,2)
	m.disk(0.,0.,.005,radius*.81,.003,3,36)
	m.disk(0.,0.,.008,radius*.67,.002,1,32)
	for i in 3:
		var a:=TAU*float(i)/3.
		var d:=Vector2(cos(a),sin(a))
		m.bar_xy(d*(radius*.26),d*(radius*.68),radius*.075,.010,.014,2)
	m.disk(0.,0.,.014,radius*.25,.011,7,26)

func _build()->void:
	var m:=Builder.new()
	# Bolted shoe and cast cabinet; the lower access hatch is separate from
	# the optical hub and contains the manually charged gear pair.
	m.cast([Vector4(.008,.416,-.332,.320),Vector4(.023,.426,-.339,.329),Vector4(.055,.420,-.335,.324),Vector4(.084,.391,-.302,.299)],1,.077)
	for x:float in [-.342,.342]:
		for z:float in [-.240,.219]:
			m.tube(Vector3(x,.061,z),Vector3(x,.092,z),.020,7,14)
			m.tube(Vector3(x,.087,z),Vector3(x,.109,z),.012,2,6)
	m.cast([Vector4(.084,.248,-.217,.218),Vector4(.101,.260,-.222,.231),Vector4(.189,.263,-.215,.236),Vector4(.272,.230,-.179,.209),
		Vector4(.586,.251,-.163,.210),Vector4(.959,.240,-.163,.214),Vector4(1.040,.216,-.149,.197),Vector4(1.102,.183,-.132,.174)],0,.047)
	_plate(m,-.216,.212,.318,.706,.208,.233,.020,1)
	_plate(m,-.188,.184,.345,.685,.232,.240,.014,2)
	_plate(m,-.174,.167,.370,.662,.238,.249,.014,0)
	for row in 5:
		var y:=.400+row*.050
		m.bar_xy(Vector2(-.120,y),Vector2(.111,y),.007,.247,.250,5)
		m.bar_xy(Vector2(-.116,y+.008),Vector2(.107,y+.008),.003,.250,.255,10)
	for x:float in [-.192,.190]:
		for y:float in [.349,.675]:
			m.disk(x,y,.235,.012,.010,7,12)
			m.bar_xy(Vector2(x-.006,y+.002),Vector2(x+.006,y-.002),.0013,.245,.247,5)
	# Drive cradle and fork behind the exposed low-energy training crank.
	_plate(m,-.198,.150,.740,.959,.195,.253,.028,1)
	_plate(m,-.193,.147,.750,.947,.250,.259,.016,5)
	m.disk(-.096,.842,.255,.066,.028,7,36)
	m.disk(.024,.842,.255,.041,.026,7,32)
	# Fixed guides and rack witness engraved on the housing. No calibrated
	# navigation value is implied by this mechanical travel witness.
	_plate(m,.069,.139,.956,1.304,.165,.179,.013,1)
	for y:float in [.975,1.266]:
		m.bar_xy(Vector2(.068,y),Vector2(.139,y),.007,.176,.197,3)
	for i in range(7):
		var y:=.984+i*.040
		m.bar_xy(Vector2(.123,y),Vector2(.140,y),.0018,.181,.184,3)
	# Tapered tubular mast, gland and the stationary bearing cage.
	m.cast([Vector4(1.033,.163,-.142,.153),Vector4(1.061,.145,-.133,.133),Vector4(1.101,.119,-.111,.121),
		Vector4(1.487,.108,-.098,.095),Vector4(1.535,.132,-.115,.114),Vector4(1.576,.175,-.139,.170)],0,.058)
	m.tube(Vector3(-.017,1.142,.018),Vector3(-.017,1.507,.018),.090,1,30,.075)
	m.tube(Vector3(-.017,1.187,.018),Vector3(-.017,1.204,.018),.098,2,30)
	m.tube(Vector3(-.017,1.469,.018),Vector3(-.017,1.492,.018),.094,2,30)
	m.tube(Vector3(0,1.541,0),Vector3(0,1.578,0),.178,1,44,.231)
	m.tube(Vector3(0,1.576,0),Vector3(0,1.616,0),.230,0,44,.247)
	m.tube(Vector3(0,1.615,0),Vector3(0,1.645,0),.243,2,48)
	for i in 8:
		var a:=TAU*float(i)/8.
		var p:=Vector3(cos(a)*.207,1.642,sin(a)*.207)
		m.tube(p,p+Vector3.UP*.017,.011,7,6)
	m.disk(SIGNAL.x,SIGNAL.y,.175,.034,.057,1,24)
	m.disk(SIGNAL.x,SIGNAL.y,.219,.030,.015,2,24)
	_plate(m,-.126,.127,.262,.316,.213,.232,.010,1)
	m.done(self,"CastIronCabinetAndBearing")
	_build_drive(m)
	_build_optic(m)

func _build_drive(m:Builder)->void:
	input_pinion=_joint("HandChargeSpur20",Vector3(-.096,.842,.289),self)
	_wheel(m,.074,20,0.)
	m.bar_xy(Vector2.ZERO,Vector2(-.005,.139),.011,.025,.044,2)
	m.disk(-.005,.139,.045,.023,.020,8,20)
	m.disk(-.005,.139,.056,.016,.025,1,18)
	m.done(input_pinion,"RatchetHandCrankAndGrip")
	follower=_joint("ReverseSpur12",Vector3(.024,.842,.289),self)
	_wheel(m,.045,12,.5)
	m.done(follower,"ReturnPinion")
	needle_rack=_joint("LinkedWitnessRack",Vector3(.103,.972,.184),self)
	m.bar_xy(Vector2(0,-.019),Vector2(0,.120),.009,-.004,.005,2)
	m.face(PackedVector2Array([Vector2(-.011,-.004),Vector2(.028,.010),Vector2(-.010,.025)]),.004,.009,6)
	m.done(needle_rack,"ContactPositionFlag")

func _build_optic(m:Builder)->void:
	rotor=_joint("DirectionBearing",AXLE,self)
	# Axial optics: rear ground glass for the operator, forward faceted
	# glass at the projection side along DEFINED -Z, both in metal collars.
	_rim(m,-.211,.203,.174,.178,.139,0)
	_rim(m,-.241,-.204,.195,.201,.136,1)
	_rim(m,-.253,-.234,.183,.192,.145,2)
	_rim(m,-.263,-.249,.176,.183,.147,3)
	_rim(m,.180,.233,.182,.194,.112,1)
	_rim(m,.225,.251,.186,.179,.110,2)
	_rim(m,.243,.259,.169,.160,.110,3)
	# Structural barrel rings and fins; the optical train can turn them as
	# one piece because they are attached to the vertical rotating cradle.
	for z:float in [-.158,-.107,.088,.139]:_rim(m,z-.006,z+.006,.182,.184,.140,7,36)
	for i in 8:
		var a:=TAU*float(i)/8.;var u:=Vector3(cos(a),sin(a),0.)
		m.tube(u*.183+Vector3(0,0,-.158),u*.188+Vector3(0,0,.145),.006,2,10)
		var p:=u*.159
		m.disk(p.x,p.y,.252,.009,.008,7,10)
		m.disk(p.x,p.y,-.262,.009,.006,7,10)
	# Yoke connects the canister to its rotating deck. The two metal cheeks
	# don't cross either glazed aperture or the spinning bearing.
	for x:float in [-.206,.206]:
		m.bar_xy(Vector2(x*.57,-.228),Vector2(x,-.025),.023,-.093,.073,1)
		m.tube(Vector3(x*.86,-.028,-.008),Vector3(x*1.07,-.028,-.008),.031,2,20)
		m.tube(Vector3(x*1.03,-.028,-.008),Vector3(x*1.13,-.028,-.008),.023,7,8)
	m.tube(Vector3(0,-.242,0),Vector3(0,-.224,0),.219,1,42)
	m.tube(Vector3(0,-.225,0),Vector3(0,-.202,0),.203,2,42)
	# Insulated service handle and bridge on top, with broad bead at the foot.
	m.bar_xy(Vector2(-.085,.169),Vector2(-.085,.224),.011,-.064,.064,1)
	m.bar_xy(Vector2(.085,.169),Vector2(.085,.224),.011,-.064,.064,1)
	m.tube(Vector3(-.088,.228,0),Vector3(.088,.228,0),.012,2,20)
	m.tube(Vector3(-.061,.228,0),Vector3(.061,.228,0),.017,8,16)
	_build_reflector(m)
	m.done(rotor,"CastLensBarrelYokeAndDriveDeck")
	_build_shutters()
	# Actual domed grooved glass. Normals and annular contours are authored,
	# not faked by covering the original old lamp with a ball.
	_glass(m,.142,-.253,-1.)
	_glass(m,.109,.247,1.)
	var glass:=m.done(rotor,"CutProjectionPrismAndGroundObservationGlass")
	var glass_finish:=ShaderMaterial.new()
	glass_finish.shader=WINDOW
	glass.material_override=glass_finish
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The original single emitting role and same beam geometry live here.
	enabled_bridge=_joint("OriginalSpotlightAndFilament",Vector3.ZERO,rotor)
	m.disk(0.,0.,-.079,.055,.002,3,40)
	var filament:=m.done(enabled_bridge,"RectifiedOpalFilament")
	var emission:=StandardMaterial3D.new()
	emission.albedo_color=Color("#fff0c5")
	emission.emission_enabled=true;emission.emission=Color("#ffe5a0")
	emission.emission_energy_multiplier=1.9
	filament.material_override=emission
	beacon=SpotLight3D.new()
	beacon.light_color=Color("#ffe0a0")
	beacon.light_energy=3.2
	beacon.spot_range=17.0
	beacon.spot_angle=17.0
	beacon.rotation.x=-.12
	enabled_bridge.add_child(beacon)
	enabled_bridge.visible=false

func _build_reflector(m:Builder)->void:
	# A closed metal bulkhead behind the original filament. Its radius
	# overlaps the barrel's 139 mm bore, leaving only the intended projection
	# opening while the rear cover remains glazed and mechanically inspectable.
	m.disk(0.,0.,.008,.141,BACKER_FACE-.008,5,48)
	m.disk(0.,0.,BACKER_FACE,.094,.013,1,36)
	const STEPS:=28
	var radii:=PackedFloat32Array([.133,.114,.076,.033])
	var depths:=PackedFloat32Array([REFLECTOR_LIP,-.103,-.073,-.032])
	for row in range(3):
		for i in STEPS:
			var a:=TAU*float(i)/STEPS;var b:=TAU*float(i+1)/STEPS
			var u:=Vector3(cos(a),sin(a),0.);var v:=Vector3(cos(b),sin(b),0.)
			var z0:=Vector3.BACK*depths[row];var z1:=Vector3.BACK*depths[row+1]
			m.quad(u*radii[row]+z0,v*radii[row]+z0,v*radii[row+1]+z1,u*radii[row+1]+z1,Vector3.FORWARD,1 if row<2 else 5)

func _glass(m:Builder,r:float,z:float,outward:float)->void:
	var center:=Vector3(0,0,z+outward*.018)
	var normal:=Vector3(0,0,outward)
	const FACETS:=48
	for i in FACETS:
		var a:=TAU*float(i)/FACETS;var b:=TAU*float(i+1)/FACETS
		var u:=Vector3(cos(a),sin(a),0.);var v:=Vector3(cos(b),sin(b),0.)
		m.tri(center,center+u*r*.36,center+v*r*.36,normal,10)
		for j in range(1,6):
			var d:=.36+float(j-1)*.128;var e:=d+.128
			var h:=Vector3(0,0,-.018*outward*pow(d,2.))
			var k:=Vector3(0,0,-.018*outward*pow(e,2.))
			m.quad(center+u*r*d+h,center+v*r*d+h,center+v*r*e+k,center+u*r*e+k,normal,10)

var shutter_material:ShaderMaterial
var shutter_batch:MeshInstance3D
func _build_shutters()->void:
	var m:=Builder.new()
	var hinges:=PackedVector2Array()
	for view:float in [-1.,1.]:
		var spacing:=.056 if view<0 else .047
		var edge:=.130 if view<0 else .102
		var z:=view*.170
		for i in 4:
			var x:=(float(i)-1.5)*spacing
			var a:=x-spacing*.49;var b:=x+spacing*.49
			var h1:=sqrt(maxf(0.,edge*edge-a*a))-.002
			var h2:=sqrt(maxf(0.,edge*edge-b*b))-.002
			var prior:=m.p.size()
			m.face(PackedVector2Array([Vector2(a,-h1),Vector2(b,-h2),Vector2(b,h2),Vector2(a,h1)]),z-.003,z+.003,1 if i%2==0 else 7)
			m.bar_xy(Vector2(x,-h1*.80),Vector2(x,h1*.80),.002,z+view*.0035-.0004,z+view*.0035+.0004,2)
			for k in range(prior,m.p.size()):hinges.append(Vector2(x,z))
	var data:=[];data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.p;data[Mesh.ARRAY_NORMAL]=m.n;data[Mesh.ARRAY_COLOR]=m.colors
	data[Mesh.ARRAY_TEX_UV]=m.finish;data[Mesh.ARRAY_TEX_UV2]=hinges;data[Mesh.ARRAY_INDEX]=m.idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shutter_batch=MeshInstance3D.new();shutter_batch.name="EightHingedLouvres";shutter_batch.mesh=mesh
	shutter_batch.custom_aabb=AABB(Vector3(-.19,-.15,-.22),Vector3(.38,.30,.44))
	shutter_material=ShaderMaterial.new()
	shutter_material.shader=preload("res://story/station_shutters.gdshader")
	shutter_batch.material_override=shutter_material
	rotor.add_child(shutter_batch)

func _pose(v:float)->void:
	if is_equal_approx(v,_previous):return
	_previous=v
	input_pinion.rotation.z=-INPUT_ANGLE*v
	follower.rotation.z=INPUT_ANGLE*GEAR_RATIO*v
	needle_rack.position.y=.972+DRIVEN_R*follower.rotation.z
	shutter_material.set_shader_parameter("openness",smoothstep(.14,.89,v))

func set_station_state(value:int)->void:
	if value==state:return
	state=value
	enabled_bridge.visible=state==2
	target=1. if state==2 else 0.
	drive=target;_pose(drive)
	set_process(state==2)

func set_capture(value:float)->void:
	if state!=1:return
	target=smoothstep(0.,1.,clampf(value,0.,1.))
	if target>=drive:
		drive=target;_pose(drive);set_process(false)
	elif not is_equal_approx(target,drive):
		set_process(true)

func _process(delta:float)->void:
	if state==2:
		rotor.rotation.y=fmod(rotor.rotation.y+delta*SWEEP,TAU)
	else:
		drive=move_toward(drive,target,delta*3.45)
		_pose(drive)
		if is_equal_approx(drive,target):set_process(false)
