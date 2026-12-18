extends Node
## The same physical terminal with simpler rings past inspection distance.
## A single mesh per body is shared by colour and all shadow passes. Godot
## render-pass visibility ranges can submit both versions to shadows, so a
## local camera-distance selector changes resources only on a level crossing.
const Builder = preload("res://story/press_mesh.gd")
const LEAVE_NEAR_M := 3.27
const ENTER_NEAR_M := 3.15
const RING_STEPS := 16
var source:Node3D
var targets:Array[MeshInstance3D]=[]
var detailed:Array[ArrayMesh]=[]
var silhouettes:Array[ArrayMesh]=[]
var low:=false

static func mount(terminal:Node3D) -> void:
	var selector:=new()
	selector.name="SignalDistanceSelector"
	selector.source=terminal
	selector.process_mode=Node.PROCESS_MODE_ALWAYS
	var rotor := terminal.get("rotor") as Node3D
	var m:=Builder.new()
	_cabinet(m)
	selector._pair(terminal.get_node("CastIronCabinetAndBearing"),_finish(m,"CabinetDistanceSilhouette"))
	_head(m)
	selector._pair(rotor.get_node("CastLensBarrelYokeAndDriveDeck"),_finish(m,"BarrelDistanceSilhouette"))
	_window(m,.142,-.253,-1.)
	_window(m,.109,.247,1.)
	selector._pair(rotor.get_node("CutProjectionPrismAndGroundObservationGlass"),_finish(m,"OpticDistanceGlazing"))
	terminal.add_child(selector)

func _pair(item:MeshInstance3D,silhouette:ArrayMesh)->void:
	var hi:=item.mesh as ArrayMesh
	item.custom_aabb=hi.get_aabb()
	targets.append(item);detailed.append(hi);silhouettes.append(silhouette)

func _process(_delta:float)->void:
	var camera:=source.get_viewport().get_camera_3d()
	if camera==null:return
	# Same switching reference for the cabinet and the rotating optic. No
	# fades or extra nodes are drawn. Both meshes cast their own silhouette
	# with the unchanged node, transform, light and material overrides.
	_select(camera.global_position.distance_squared_to(source.to_global(Vector3(0,1.1,0))))

func _select(distance_squared:float)->void:
	var threshold:=ENTER_NEAR_M if low else LEAVE_NEAR_M
	var want:=distance_squared>threshold*threshold
	if want==low:return
	low=want
	for i in targets.size():
		targets[i].mesh=silhouettes[i] if low else detailed[i]

static func _finish(m:Builder,label:String)->ArrayMesh:
	var a:=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=m.p;a[Mesh.ARRAY_NORMAL]=m.n;a[Mesh.ARRAY_COLOR]=m.colors
	a[Mesh.ARRAY_TEX_UV]=m.finish;a[Mesh.ARRAY_INDEX]=m.idx
	var mesh:=ArrayMesh.new();mesh.resource_name=label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,Builder.material)
	m.p=PackedVector3Array();m.n=PackedVector3Array();m.colors=PackedColorArray()
	m.finish=PackedVector2Array();m.idx=PackedInt32Array()
	return mesh

static func _cabinet(m:Builder)->void:
	m.cast([Vector4(.008,.416,-.332,.320),Vector4(.032,.426,-.339,.329),Vector4(.084,.391,-.302,.299)],1,.077)
	for x:float in [-.342,.342]:
		for z:float in [-.240,.219]:
			m.tube(Vector3(x,.065,z),Vector3(x,.094,z),.018,7,6)
	m.cast([Vector4(.084,.248,-.217,.218),Vector4(.150,.263,-.217,.233),Vector4(.272,.230,-.179,.209),
		Vector4(.586,.251,-.163,.210),Vector4(.959,.240,-.163,.214),Vector4(1.102,.183,-.132,.174)],0,.047)
	_plate(m,-.216,.212,.318,.706,.208,.233,.019,1)
	_plate(m,-.188,.184,.345,.685,.232,.240,.014,2)
	_plate(m,-.174,.167,.370,.662,.239,.249,.013,0)
	for row in 5:
		var y:=.400+row*.050
		_plate(m,-.119,.109,y-.004,y+.004,.249,.253,.002,5)
	_plate(m,-.198,.150,.740,.959,.195,.253,.027,1)
	_plate(m,-.193,.147,.750,.947,.250,.259,.016,5)
	m.disk(-.096,.842,.255,.066,.028,7,12)
	m.disk(.024,.842,.255,.041,.026,7,10)
	_plate(m,.069,.139,.956,1.304,.165,.179,.013,1)
	for y:float in [.975,1.266]:_plate(m,.065,.143,y-.006,y+.006,.176,.197,.003,3)
	m.cast([Vector4(1.033,.163,-.142,.153),Vector4(1.101,.119,-.111,.121),
		Vector4(1.487,.108,-.098,.095),Vector4(1.576,.175,-.139,.170)],0,.058)
	m.tube(Vector3(-.017,1.187,.018),Vector3(-.017,1.204,.018),.098,2,12)
	m.tube(Vector3(-.017,1.469,.018),Vector3(-.017,1.492,.018),.094,2,12)
	m.tube(Vector3(0,1.541,0),Vector3(0,1.580,0),.178,1,20,.231)
	m.tube(Vector3(0,1.580,0),Vector3(0,1.618,0),.231,0,20,.247)
	m.tube(Vector3(0,1.618,0),Vector3(0,1.645,0),.243,2,20)
	m.disk(.209,1.028,.175,.034,.057,1,14)
	m.disk(.209,1.028,.219,.030,.015,2,14)
	_plate(m,-.126,.127,.262,.316,.213,.232,.010,1)

static func _plate(m:Builder,l:float,r:float,b:float,t:float,z0:float,z1:float,c:float,k:int)->void:
	m.face(PackedVector2Array([Vector2(l+c,b),Vector2(r-c,b),Vector2(r,b+c),Vector2(r,t-c),
		Vector2(r-c,t),Vector2(l+c,t),Vector2(l,t-c),Vector2(l,b+c)]),z0,z1,k)

static func _rim(m:Builder,z0:float,z1:float,r0:float,r1:float,inside:float,k:int,throat:=true)->void:
	for i in RING_STEPS:
		var a:=TAU*float(i)/RING_STEPS;var b:=TAU*float(i+1)/RING_STEPS
		var u:=Vector3(cos(a),sin(a),0.);var v:=Vector3(cos(b),sin(b),0.)
		var p:=Vector3.BACK*z0;var q:=Vector3.BACK*z1
		m.quad(p+u*r0,p+v*r0,q+v*r1,q+u*r1,u+v,k)
		m.quad(p+u*r0,p+u*inside,p+v*inside,p+v*r0,Vector3.FORWARD,k)
		m.quad(q+u*r1,q+v*r1,q+v*inside,q+u*inside,Vector3.BACK,k)
		# Fanned collars that grip the OUTSIDE of an opaque barrel cannot
		# expose their buried inner wall. Main lens rims keep true apertures.
		if throat:m.quad(p+u*inside,q+u*inside,q+v*inside,p+v*inside,-u-v,k)

static func _head(m:Builder)->void:
	_rim(m,-.211,.203,.174,.178,.139,0)
	_rim(m,-.241,-.204,.195,.201,.136,1)
	_rim(m,-.263,-.238,.178,.193,.147,2)
	_rim(m,.180,.233,.182,.194,.112,1)
	_rim(m,.229,.259,.188,.160,.110,3)
	for z:float in [-.142,-.095,.106,.142]:
		_rim(m,z-.004,z+.004,.185,.187,.171,7,false)
	for sign:float in [-1.,1.]:
		var x:=.206*sign
		m.bar_xy(Vector2(x*.57,-.228),Vector2(x,-.025),.023,-.093,.073,1)
		m.tube(Vector3(x*.86,-.028,-.008),Vector3(x*1.07,-.028,-.008),.031,2,10)
	m.tube(Vector3(0,-.242,0),Vector3(0,-.224,0),.219,1,20)
	m.tube(Vector3(0,-.225,0),Vector3(0,-.202,0),.203,2,20)
	m.bar_xy(Vector2(-.085,.169),Vector2(-.085,.224),.011,-.064,.064,1)
	m.bar_xy(Vector2(.085,.169),Vector2(.085,.224),.011,-.064,.064,1)
	m.tube(Vector3(-.088,.228,0),Vector3(.088,.228,0),.013,2,8)
	m.tube(Vector3(-.061,.228,0),Vector3(.061,.228,0),.017,8,8)
	# Same thick dark seal overlaps the low tube's complete 16-sided bore;
	# the lens stays visibly enclosed even while the housing is swept.
	m.disk(0.,0.,.008,.142,.022,5,RING_STEPS)
	m.disk(0.,0.,.030,.094,.013,1,RING_STEPS)
	_rim(m,-.116,-.057,.133,.066,.058,1)

static func _window(m:Builder,r:float,z:float,side:float)->void:
	var c:=Vector3(0.,0.,z+side*.018)
	var n:=Vector3.BACK*side
	for i in RING_STEPS:
		var a:=TAU*float(i)/RING_STEPS;var b:=TAU*float(i+1)/RING_STEPS
		var u:=Vector3(cos(a),sin(a),0.);var v:=Vector3(cos(b),sin(b),0.)
		var bevel:=Vector3.BACK*(-.018*side)
		m.tri(c,c+u*r*.72,c+v*r*.72,n,10)
		m.quad(c+u*r*.72,c+v*r*.72,c+v*r+bevel,c+u*r+bevel,n,10)
