extends Node3D
## Port datum gauge. Mechanical presentation of a predetermined recorded
## observation; it doesn't claim a connection to the rendering water surface.
const Builder = preload("res://story/press_mesh.gd")
const WINDOW = preload("res://story/tide_glass.gdshader")
const AXLE := Vector3(.065,1.466,.239)
const SIGNAL := Vector3(-.176,1.269,.206)
const SPAN_M := 6.
const ARCHIVED_M := 3.4
const MIN_ANGLE := -2.35619449019
const MAX_ANGLE := 2.35619449019
const COLUMN_X := -.143
const RACK_FLOOR := .443
const RACK_RUN := .697
var needle: Node3D
var rack: Node3D
var state := 0
var reading_m := 0.
var sample_fraction := 0.
var target_m := 0.
var housing: MeshInstance3D
var glazing: MeshInstance3D

func _ready() -> void:
	name="HP02_HarbourDatum"
	_build()
	_set_reading(0.)
	set_process(false)

func _dir(angle:float) -> Vector2:return Vector2(sin(angle),cos(angle))
func _point(center:Vector2,angle:float,radius:float) -> Vector2:return center+_dir(angle)*radius
func angle_at(metres:float)->float:
	return lerpf(MIN_ANGLE,MAX_ANGLE, clampf(metres/SPAN_M,0.,1.))
func _holder(label:String,at:Vector3)->Node3D:
	var n:=Node3D.new();n.name=label;n.position=at;add_child(n);return n

# Front-facing turned flange. Radial sides and annular caps are genuine faces.
func _ring(m:Builder,center:Vector2,z0:float,z1:float,outer:float,inner:float,k:int, sides:=56)->void:
	for i in sides:
		var a:=TAU*float(i)/sides;var b:=TAU*float(i+1)/sides
		var u:=_dir(a);var v:=_dir(b)
		var p:=center+u*outer;var q:=center+v*outer
		var rp:=center+u*inner;var rq:=center+v*inner
		var p0:=Vector3(p.x,p.y,z0);var p1:=Vector3(p.x,p.y,z1)
		var q0:=Vector3(q.x,q.y,z0);var q1:=Vector3(q.x,q.y,z1)
		var r0:=Vector3(rp.x,rp.y,z0);var r1:=Vector3(rp.x,rp.y,z1)
		var w0:=Vector3(rq.x,rq.y,z0);var w1:=Vector3(rq.x,rq.y,z1)
		var n:=Vector3(u.x+v.x,u.y+v.y,0.)
		m.quad(p0,q0,q1,p1,n,k);m.quad(r0,r1,w1,w0,-n,k)
		m.quad(p0,r0,w0,q0,Vector3.FORWARD,k);m.quad(p1,q1,w1,r1,Vector3.BACK,k)

# Tangent-connected, smoothly radiused pressure line; no overlapping primitive joints.
func _line(m:Builder,points:PackedVector3Array,radius:float,palette:int)->void:
	const SIDES:=12
	var last:=PackedVector3Array()
	for i in points.size():
		var p:=points[i]
		var tangent:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var u:=tangent.cross(Vector3.BACK).normalized();var v:=tangent.cross(u)
		var ring:=PackedVector3Array()
		for j in SIDES:
			var a:=TAU*float(j)/SIDES
			ring.append(p+(u*cos(a)+v*sin(a))*radius)
		if i>0:
			for j in SIDES:
				var k:=(j+1)%SIDES
				m.quad(last[j],last[k],ring[k],ring[j],ring[j]+ring[k]-p*2.,palette)
		last=ring

func _build() -> void:
	var m:=Builder.new()
	# Two shoe castings, bolt bosses and an elongated flanged casting.
	m.cast([Vector4(.009,.296,-.266,.252),Vector4(.025,.313,-.275,.268),Vector4(.064,.309,-.271,.263),Vector4(.094,.286,-.247,.234)],1,.065)
	m.cast([Vector4(.093,.257,-.219,.205),Vector4(.110,.255,-.215,.198),Vector4(.150,.212,-.179,.161),Vector4(.198,.198,-.157,.127),Vector4(.264,.181,-.133,.099),Vector4(1.088,.177,-.119,.086),Vector4(1.202,.195,-.133,.115),Vector4(1.268,.215,-.149,.128)],0,.049)
	for x:float in [-.245,.245]:
		for z:float in [-.190,.178]:
			m.tube(Vector3(x,.067,z),Vector3(x,.088,z),.023,7,16)
			m.tube(Vector3(x,.087,z),Vector3(x,.108,z),.014,1,6)
	# Survey-rod housing, distinct glass trough, readable side witness marks.
	m.face(PackedVector2Array([Vector2(-.184,.368),Vector2(-.198,1.159),Vector2(-.177,1.206),Vector2(-.042,1.206),Vector2(-.023,1.171),Vector2(-.026,.389),Vector2(-.047,.368)]),.083,.140,1)
	m.bar_xy(Vector2(COLUMN_X,.426),Vector2(COLUMN_X,1.150),.029,.139,.153,5)
	for x:float in [COLUMN_X-.031,COLUMN_X+.033]:
		m.bar_xy(Vector2(x,.433),Vector2(x,1.143),.006,.146,.172,2)
	for row:int in range(25):
		var mark_y:=RACK_FLOOR+RACK_RUN*float(row)/24.
		var wide:=.048 if row%4==0 else (.035 if row%2==0 else .024)
		_etched(m,Vector2(-.097,mark_y),Vector2(-.097+wide,mark_y),.0014,.145,3)
		if row%8==0:_figure(m,row/4,Vector2(-.035,mark_y),.146,.018,3)
	for y:float in [RACK_FLOOR-.032,RACK_FLOOR+RACK_RUN+.034]:
		m.tube(Vector3(COLUMN_X,y-.018,.160),Vector3(COLUMN_X,y+.016,.160),.032,2,20)
		m.tube(Vector3(COLUMN_X,y-.020,.160),Vector3(COLUMN_X,y-.012,.160),.035,7,20)
	# Visible manifold from bottom stilling well, with a real bent riser and unions.
	m.cast([Vector4(.298,.118,-.069,.165),Vector4(.316,.129,-.073,.185),Vector4(.382,.129,-.073,.187),Vector4(.403,.112,-.068,.165)],1,.029)
	for x:float in [-.061,.058]:
		m.disk(x,.351,.182,.017,.012,7,10)
	var p:=[Vector3(.063,.398,.135),Vector3(.063,.462,.145),Vector3(.066,.521,.151),Vector3(.080,.557,.154),Vector3(.109,.582,.155),Vector3(.144,.609,.155),Vector3(.166,.648,.154),Vector3(.172,.690,.151),Vector3(.172,1.275,.149)]
	_line(m,PackedVector3Array(p),.023,2)
	for y:float in [.708,.739,.937,1.200,1.244]:
		var x:=.172;var above:=.022 if y!=.937 else .041
		m.tube(Vector3(x,y,.151),Vector3(x,y+above,.151),.032 if y!=.937 else .027,7,12)
		m.tube(Vector3(x,y+.006,.151),Vector3(x,y+above-.003,.151),.035 if y!=.937 else .033,2,6)
	# Bleed screw faces into the lane; a gauge guard takes impacts off the glass.
	m.tube(Vector3(.171,.928,.150),Vector3(.171,.928,.183),.025,2,16)
	m.disk(.171,.928,.181,.017,.030,1,6)
	m.bar_xy(Vector2(.162,.926),Vector2(.180,.931),.002,.212,.214,3)
	m.bar_xy(Vector2(.085,1.203),Vector2(.150,1.350),.043,-.063,.132,0)
	var origin:=Vector2(AXLE.x,AXLE.y)
	m.tube(Vector3(AXLE.x,AXLE.y,-.104),Vector3(AXLE.x,AXLE.y,-.063),.153,1,44,.202)
	m.tube(Vector3(AXLE.x,AXLE.y,-.063),Vector3(AXLE.x,AXLE.y,.167),.202,0,56,.220)
	_ring(m,origin,.167,.235,.225,.184,1)
	_ring(m,origin,.226,.242,.217,.183,2)
	_ring(m,origin,.234,.249,.201,.182,3)
	m.disk(AXLE.x,AXLE.y,.208,.177,.007,5,72)
	m.disk(AXLE.x,AXLE.y,.214,.173,.005,4,72)
	# Equal-pressure graduations. Long red interval is an inspection band,
	# not a disconnected water forecast; the pointer never covers the bezel.
	for j in range(61):
		var a:=angle_at(j*.1)
		var tick_big:=j%10==0
		var tick_mid:=j%5==0
		var inner:=.137 if tick_big else (.149 if tick_mid else .158)
		var outer:=.167
		var color:=6 if j>=53 else 5
		if tick_big:
			m.bar_xy(_point(origin,a,inner),_point(origin,a,outer),.0021,.2195,.221,color)
		else:
			_etched(m,_point(origin,a,inner),_point(origin,a,outer),.001 if tick_mid else .00075,.220,color)
	for mark in 7:
		_figure(m,mark,_point(origin,angle_at(mark),.112),.221,.022)
	for turn:int in [-1,1]:
		var a:=float(turn)*.83
		var q:=_point(origin,a+PI,.204)
		m.disk(q.x,q.y,.241,.008,.006,7,12)
		m.bar_xy(q-Vector2(.004,.001),q+Vector2(.004,.001),.0012,.2472,.2485,5)
	m.bar_xy(Vector2(-.033,.346),Vector2(.064,.346),.024,.186,.189,2)
	m.disk(SIGNAL.x,SIGNAL.y,.140,.038,.044,1,24)
	_ring(m,Vector2(SIGNAL.x,SIGNAL.y),.179,.209,.034,.025,2,24)
	housing=m.done(self,"CastShoeRiserAndIndexedBezel")
	_make_text()
	needle=_holder("CounterweightedPointer",AXLE)
	m.face(PackedVector2Array([Vector2(-.004,-.041),Vector2(.004,-.041),Vector2(.0044,.091),Vector2(.0018,.132),Vector2(0.,.158),Vector2(-.0018,.132),Vector2(-.0044,.091)]),-.014,-.009,6)
	m.bar_xy(Vector2(0,-.032),Vector2(0,-.019),.010,-.009,-.004,1)
	m.disk(0,0,-.010,.012,.008,2,28)
	m.disk(0,0,-.001,.008,.003,3,28)
	m.done(needle,"ForgedHairlineAndHub")
	rack=_holder("VisibleRackFollower",Vector3(COLUMN_X,RACK_FLOOR,.167))
	m.tube(Vector3(0,-.014,0),Vector3(0,.014,0),.021,3,16)
	m.face(PackedVector2Array([Vector2(.014,-.011),Vector2(.056,0),Vector2(.014,.011)]),.007,.010,6)
	m.done(rack,"DatumFollower")
	_make_glazing(m)

func _make_glazing(m:Builder) -> void:
	# Slightly domed cover set into the annular bronze lip. The witness
	# tube is drawn separately from its solid follower, with no opaque fill.
	const STEPS:=52
	var center:=Vector3(AXLE.x,AXLE.y,.257)
	for j in STEPS:
		var a:=TAU*j/STEPS;var b:=TAU*(j+1)/STEPS
		var u:=_dir(a);var v:=_dir(b)
		var x:=Vector3(u.x,u.y,0.);var y:=Vector3(v.x,v.y,0.)
		var p:=center+x*.127;var q:=center+y*.127
		var rp:=center+x*.182+Vector3(0,0,-.010)
		var rq:=center+y*.182+Vector3(0,0,-.010)
		m.tri(center,p,q,Vector3.BACK,3)
		m.quad(p,q,rq,rp,Vector3.BACK,3)
	m.tube(Vector3(COLUMN_X,.426,.160),Vector3(COLUMN_X,1.158,.160),.027,10,30)
	glazing=m.done(self,"LaminatedDialAndStillingColumnGlazing")
	var finish:=ShaderMaterial.new()
	finish.shader=WINDOW
	glazing.material_override=finish
	glazing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _etched(m:Builder,a:Vector2,b:Vector2,r:float,z:float,k:int)->void:
	var along:=(b-a).normalized()
	var side:=Vector2(-along.y,along.x)*r
	var p:=a+side;var q:=b+side;var u:=b-side;var v:=a-side
	m.quad(Vector3(p.x,p.y,z),Vector3(q.x,q.y,z),Vector3(u.x,u.y,z),Vector3(v.x,v.y,z),Vector3.BACK,k)

func _figure(m:Builder,which:int,p:Vector2,z:float,height:float,k:=5)->void:
	const ENC:=["abcdef","bc","abged","abgcd","fgbc","afgcd","afgecd"]
	var x:=height*.25;var y:=height*.44
	var segments:=[Vector4(-x,y,x,y),Vector4(x,y,x,0.),Vector4(x,0.,x,-y),Vector4(-x,-y,x,-y),Vector4(-x,0.,-x,-y),Vector4(-x,y,-x,0.),Vector4(-x,0.,x,0.)]
	for i in 7:
		if not ENC[which].contains("abcdefg"[i]):continue
		var s:Vector4=segments[i]
		_etched(m,p+Vector2(s.x,s.y),p+Vector2(s.z,s.w),height*.066,z,k)

func _label(copy:String,at:Vector3,width:float,color:Color)->void:
	var l:=Label3D.new()
	l.font=preload("res://story/type/HarborLog.otf")
	l.font_size=34
	l.pixel_size=width/l.font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x
	l.outline_size=0
	l.modulate=color
	l.position=at
	l.double_sided=false
	l.text=copy
	add_child(l)

func _make_text()->void:
	_label("m ABOVE DATUM",Vector3(AXLE.x,1.394,.222),.117,Color("#28312b"))
	_label("SIMULATED",Vector3(AXLE.x,1.362,.222),.104,Color("#8b4539"))
	_label("HP  /  02",Vector3(.016,.346,.190),.079,Color("#d6c29a"))

func _set_reading(value:float)->void:
	reading_m=clampf(value,0.,SPAN_M)
	needle.rotation.z=-angle_at(reading_m)
	rack.position.y=RACK_FLOOR+RACK_RUN*reading_m/SPAN_M

func set_station_state(value:int)->void:
	if value==state:return
	state=value
	sample_fraction=0.
	target_m=ARCHIVED_M if state==2 else 0.
	_set_reading(target_m)
	set_process(false)

func set_capture(value:float)->void:
	if state!=1:return
	sample_fraction=clampf(value,0.,1.)
	target_m=ARCHIVED_M*smoothstep(.035,1.,sample_fraction)
	if target_m>=reading_m:
		_set_reading(target_m)
		set_process(false)
	elif not is_equal_approx(reading_m,target_m):
		set_process(true)

func _process(delta:float)->void:
	_set_reading(move_toward(reading_m,target_m,delta*11.0))
	if is_equal_approx(reading_m,target_m):set_process(false)
