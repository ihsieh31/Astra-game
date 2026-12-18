extends Node3D
## Harbor wind instrument. A local mechanical demonstration, not a weather sensor.
## Route-owned audio, recording dwell, save and checkpoint remain untouched.
const Builder = preload("res://story/press_mesh.gd")
const TIMBER = preload("res://story/wind_timber.gdshader")
const SIGNAL := Vector3(.264,1.017,.122)
const MOUTH_LENGTHS := [.443,.582,.367,.514,.286]
const TUBE_RADII := [.026,.033,.024,.029,.021]
const ANCHORS := [-.296,-.148,-.002,.143,.288]
const DROPS := [.116,.128,.103,.120,.092]
const THICKNESS := .0032
const FRAME_X := .394
const HANGER_Y := 1.848
const HANGER_Z := .015
const STEP := 1./120.
const LIMIT := Vector2(.135,.071)
var chimes:Array[Node3D]=[]
var vanes:Node3D
var damper:Node3D
var angles:Array[Vector2]=[]
var rates:Array[Vector2]=[]
var state := 0
var capture := 0.
var release_left := 0.
var phase := 0.
var _accum := 0.
var _far_poll := 0.
var _visible := false
var vane_angle := 0.
var vane_rate := 0.

func _ready()->void:
	name="WS03_SuspendedWindBank"
	_build()
	_set_poses()

func _at(label:String,p:Vector3)->Node3D:
	var n:=Node3D.new();n.name=label;n.position=p;add_child(n);return n

func _board(m:Builder,left:float,right:float,low:float,high:float,z0:float,z1:float,r:float,k:int)->void:
	m.face(PackedVector2Array([Vector2(left+r,low),Vector2(right-r,low),Vector2(right,low+r),Vector2(right,high-r),
		Vector2(right-r,high),Vector2(left+r,high),Vector2(left,high-r),Vector2(left,low+r)]),z0,z1,k)

func _wood(m:Builder,label:String,horizontal:bool)->void:
	var node:=m.done(self,label)
	var finish:=ShaderMaterial.new();finish.shader=TIMBER
	finish.set_shader_parameter("crossgrain",horizontal)
	node.material_override=finish

# True open-ended wall. Rim surfaces are annular, so no hidden cap or dark decal.
func _pipe(m:Builder,y0:float,y1:float,r:float,sides:int,metal:int,inner_metal:int)->void:
	var inner:=r-THICKNESS
	for i in sides:
		var r0:=TAU*i/sides;var r1:=TAU*(i+1)/sides
		var u:=Vector3(cos(r0),0,sin(r0));var v:=Vector3(cos(r1),0,sin(r1))
		var lo:=Vector3.UP*y0;var hi:=Vector3.UP*y1
		var n:=u+v
		m.quad(lo+u*r,lo+v*r,hi+v*r,hi+u*r,n,metal)
		m.quad(lo+u*inner,hi+u*inner,hi+v*inner,lo+v*inner,-n,inner_metal)
		m.quad(lo+u*r,lo+u*inner,lo+v*inner,lo+v*r,Vector3.DOWN,3)
		m.quad(hi+u*r,hi+v*r,hi+v*inner,hi+u*inner,Vector3.UP,3)

func _build()->void:
	var m:=Builder.new()
	m.cast([Vector4(.009,.426,-.248,.236),Vector4(.024,.444,-.258,.251),Vector4(.052,.444,-.258,.251),Vector4(.077,.424,-.236,.233)],1,.039)
	for x:float in [-FRAME_X,FRAME_X]:
		_board(m,x-.049,x+.049,.063,.262,-.146,.036,.014,1)
		_board(m,x-.050,x+.050,.073,.100,-.154,.045,.012,7)
		for y:float in [.134,.218]:
			m.disk(x,y,.038,.011,.008,7,10)
		for z:float in [-.175,.145]:
			m.tube(Vector3(x,.065,z),Vector3(x,.087,z),.012,2,6)
	# Three rail welds and braces tie the wood into the ground shoe.
	m.bar_xy(Vector2(-.360,.924),Vector2(.360,.924),.019,-.127,-.086,1)
	for i in [-1.,1.]:
		m.bar_xy(Vector2(.390*i,1.620),Vector2(.247*i,1.889),.016,-.105,-.076,1)
		m.bar_xy(Vector2(.308*i,.091),Vector2(.394*i,.259),.014,-.098,-.070,7)
		m.disk(.394*i,1.607,.035,.014,.007,7,8)
		m.disk(.25*i,1.875,.012,.014,.008,7,8)
	# A steel keeper and copper eyes actually terminate at each tube's pin.
	_board(m,-.407,.407,1.870,1.926,-.113,.064,.014,1)
	for i in 5:
		var x:float=ANCHORS[i]
		_board(m,x-.025,x+.025,1.847,1.894,-.027,.051,.007,2)
		m.tube(Vector3(x,1.849,-.011),Vector3(x,1.849,.044),.008,7,14)
		m.disk(x,1.849,.046,.011,.006,3,12)
	# Signal and ordinal plate are well below the open bank, not behind a tube.
	_board(m,-.162,.151,.973,1.062,-.046,.047,.013,1)
	_board(m,-.151,.141,.982,1.055,.046,.052,.011,2)
	for x:float in [-.134,.124]:m.disk(x,1.020,.053,.005,.004,7,10)
	m.tube(Vector3(.149,1.015,-.045),Vector3(SIGNAL.x,1.015,.063),.019,1,12)
	m.disk(SIGNAL.x,SIGNAL.y,.063,.041,.047,1,24)
	m.disk(SIGNAL.x,SIGNAL.y,.105,.032,.018,2,24)
	# Outboard mast carries the mechanical telltale above the head board.
	m.tube(Vector3(.309,1.971,-.050),Vector3(.309,2.068,-.050),.013,1,18)
	m.tube(Vector3(.309,2.003,-.050),Vector3(.309,2.029,-.050),.022,3,18)
	m.done(self,"ForgedShoesSuspendersAndKeeper")
	for x:float in [-FRAME_X,FRAME_X]:
		_board(m,x-.045,x+.045,.151,1.985,-.137,.036,.013,11)
		_board(m,x-.033,x+.033,.280,1.848,.034,.039,.008,11)
	_wood(m,"OiledTimberUprights",false)
	_board(m,-.430,.430,1.929,2.030,-.148,.050,.020,11)
	_board(m,-.401,.401,1.951,1.976,.047,.058,.010,8)
	_wood(m,"LoadBearingElmCap",true)
	for i in 5:_build_chime(m,i)
	# A leather-weighted damper hangs just in front of the independent pipes.
	damper=_at("CounterweightAndSoftStop",Vector3(-.073,1.864,.123))
	m.tube(Vector3.ZERO,Vector3(0,-.505,0),.0034,5,10)
	m.tube(Vector3(0,-.525,0),Vector3(0,-.499,0),.023,3,18,.018)
	m.tube(Vector3(0,-.555,0),Vector3(0,-.525,0),.022,8,20,.023)
	m.tube(Vector3(0,-.571,0),Vector3(0,-.555,0),.014,8,16,.022)
	m.done(damper,"OilLeatherDamper")
	vanes=_at("BearingAndWindTelltale",Vector3(.309,2.067,-.050))
	m.tube(Vector3(0,-.022,0),Vector3(0,.006,0),.011,2,18)
	m.tube(Vector3(0,.006,-.101),Vector3(0,.006,.119),.004,7,12)
	# Short wedge at the head and broad sheet-metal tail on the useful side.
	m.face(PackedVector2Array([Vector2(-.007,0),Vector2(.007,0),Vector2(.001,.018)]),.104,.121,3)
	m.face(PackedVector2Array([Vector2(-.027,.022),Vector2(.023,.022),Vector2(.016,-.021),Vector2(-.019,-.018)]),-.096,-.090,6)
	m.done(vanes,"PunchedCopperWindTelltale")
func _build_chime(m:Builder,i:int)->void:
	var x:float=ANCHORS[i]
	var length:float=MOUTH_LENGTHS[i]
	var r:float=TUBE_RADII[i]
	var d:float=DROPS[i]
	var bell:=_at("TunedSleeve%02d"%(i+1),Vector3(x,HANGER_Y,HANGER_Z))
	chimes.append(bell);angles.append(Vector2.ZERO);rates.append(Vector2.ZERO)
	m.tube(Vector3(0,.004,0),Vector3(0,-d+.016,0),.0041,5,11)
	m.tube(Vector3(0,-.023,0),Vector3(0,-.011,0),.0072,3,12)
	m.tube(Vector3(0,-d+.014,0),Vector3(0,-d+.038,0),.0074,2,14)
	# Symmetric branches reach the shoulder pins rather than floating in the bore.
	for b:float in [-1.,1.]:
		m.tube(Vector3(0,-d+.021,0),Vector3(b*r*.87,-d-.032,0),.0027,5,9)
		m.tube(Vector3(b*(r-.007),-d-.032,0),Vector3(b*(r+.005),-d-.032,0),.0038,3,12)
	_pipe(m,-d-length,-d,r,24,[2,7,2,7,3][i],5)
	_pipe(m,-d-.018,-d-.006,r+.0024,24,3,5)
	# Dark capillary wear below the suspension collar and a narrow lip from the cutoff.
	_pipe(m,-d-.044,-d-.038,r+.0012,24,11,5)
	_pipe(m,-d-length+.005,-d-length+.010,r+.0009,24,2,5)
	# Small, asymmetric scuffs at the clamp/contact surfaces. Wrapped onto the
	# actual cylinder, never painted across a mouth or relied on for brightness.
	for j in range(6):
		var a:float=.67+float(j)*.38+float(i)*.159
		var sweep:=.036+float(j%3)*.043
		var top:float=-d-.058-float(j%3)*.009 if j<4 else -d-length+.018+float(j%2)*.009
		var inner:=r+.00038
		var u:=Vector3(cos(a),0.,sin(a));var v:=Vector3(cos(a+sweep),0.,sin(a+sweep))
		var q:=Vector3.UP*top
		m.quad(q+u*inner,q+v*inner,q+v*inner+Vector3.DOWN*.003,q+u*inner+Vector3.DOWN*.006,u+v,11 if j%3==0 else (3 if i%2==0 else 7))
	m.done(bell,"BoredMetalToneTube")

func set_station_state(value:int)->void:
	if state==value:return
	if state==1 and value==2:release_left=.72
	else:
		release_left=0.
		if value==1:
			for i in chimes.size():
				angles[i]=Vector2.ZERO;rates[i]=Vector2.ZERO
			vane_rate=0.
			_set_poses()
	capture=0.
	state=value

func set_capture(value:float)->void:
	if state!=1:return
	if capture>.02 and value<=0.:release_left=.66
	capture=clampf(value,0.,1.)
	if capture>.02:release_left=0.

func _process(delta:float)->void:
	_far_poll-=delta
	if _far_poll<=0.:
		var view:=get_viewport().get_camera_3d()
		_visible=view!=null and view.global_position.distance_squared_to(global_position)<28.*28.
		_far_poll=.21
	if not _visible and capture<=0. and release_left<=0.:return
	# Fixed substeps make the damped suspension stable at variable graphics rates.
	_accum=minf(_accum+delta,.10)
	while _accum>=STEP:
		_integrate(STEP)
		_accum-=STEP
	_set_poses()

func _integrate(dt:float)->void:
	phase=fposmod(phase+dt,240.)
	release_left=maxf(0.,release_left-dt)
	var quiet:=.24 if release_left>0. else 1.
	var active:=smoothstep(.025,.75,capture)
	var bearing:=.36+sin(phase*.89)*.43+sin(phase*1.74)*.081
	var swing:=.58+.32*sin(phase*2.00)+.09*cos(phase*3.71)
	var target_dir:=Vector2(cos(bearing),sin(bearing))
	var stiffness:=8.5
	vane_rate+=(stiffness*angle_difference(vane_angle,bearing)-3.8*vane_rate)*dt
	vane_angle=wrapf(vane_angle+vane_rate*dt,-PI,PI)
	for i in chimes.size():
		# Short tubes respond faster than heavy deep tubes. The driving wind
		# passes down the rail; individual hardware and cord losses differ.
		var a:=phase*2.23-float(i)*1.03
		var shed:=Vector2(sin(a),cos(a*.81+.48+float(i)*.21))
		var aim:=quiet*(target_dir*swing*(.027+active*.095)+shed*(.012+active*.048))
		var lever:float=DROPS[i]+MOUTH_LENGTHS[i]*.50
		var k:=9.81/lever
		var gamma:=1.72+.19*float(i)
		rates[i]+=(k*(aim-angles[i])-gamma*rates[i])*dt
		var q:=angles[i]+rates[i]*dt
		# Each outer stop gives the open metal lip clearance from the timber.
		var stop:=Vector2(LIMIT.x,.040 if i==0 else (.055 if i==1 else LIMIT.y))
		var clipped:=q.clamp(-stop,stop)
		if absf(q.x)>stop.x:rates[i].x*=-.22
		if absf(q.y)>stop.y:rates[i].y*=-.22
		angles[i]=clipped

func _set_poses()->void:
	for i in chimes.size():
		chimes[i].rotation=Vector3(angles[i].x,0.,angles[i].y)
	damper.rotation=Vector3(angles[3].x*.42,0.,angles[1].y*.38)
	vanes.rotation.y=vane_angle
