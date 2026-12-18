extends Node3D
## Maritime recording clock, real crank-slider and die. +Z faces the operator.
## Route data is authoritative. The animation never changes game state or delays saving.
const Builder = preload("res://story/press_mesh.gd")
const PUNCH_STATION_GROUP := &"courier_punch_station"
const GRIP_START := Vector3(.167,.154,-.014)
const GRIP_CONTACT := GRIP_START + Vector3(0,0,.052)
const PIVOT := Vector3(.155,1.292,.286)
const THROW := .044
const LINK := .138
const RAM_X := .126
const CARD_Z := .302
const TRAVEL := .083
const TIP := .102
const GUIDE_TOP := 1.099
const RETURN := .27
var lever: Node3D
var rod: Node3D
var slide: Node3D
var card: Node3D
var plug: MeshInstance3D
var drive := 0.
var target := 0.
var return_clock := 0.
var station_state := 0
var punched := false
var rod_pin := Vector2.ZERO
var shoe_pin := Vector2.ZERO
var card_y := 0.
var _last := -1.
func _ready()->void:
	name="TideDutyPress"
	add_to_group(PUNCH_STATION_GROUP)
	card_y=_ram_y(1.)-TIP
	_build()
	_pose(0.)
	set_process(false)

func _root(label:String)->Node3D:
	var body:=Node3D.new();body.name=label;add_child(body);return body
func _p(x:float,y:float,z0:float)->Vector3:return Vector3(x,y,z0)
func _build() -> void:
	var m:=Builder.new()
	# Broad bolted foot, concave column and spreading shoulder, not stacked boxes.
	m.cast([Vector4(.009,.294,-.248,.246),Vector4(.024,.305,-.255,.254),Vector4(.056,.302,-.254,.252),Vector4(.079,.274,-.232,.227)],1,.067)
	m.cast([Vector4(.077,.254,-.202,.206),Vector4(.094,.247,-.194,.198),Vector4(.114,.229,-.180,.185),Vector4(.150,.183,-.157,.157),Vector4(.207,.145,-.134,.131),Vector4(.76,.124,-.130,.105),Vector4(.824,.139,-.141,.122),Vector4(.896,.206,-.181,.167),Vector4(.931,.226,-.190,.176)],0,.067)
	for x in [-.242,.242]:
		for z in [-.179,.179]:
			m.tube(_p(x,.061,z),_p(x,.086,z),.022,7,6)
	for x:float in [-.083,-.041,0.,.041,.083]:
		m.bar_xy(Vector2(x,.215),Vector2(x*.86,.735),.006,.111,.133,1)
	m.cast([Vector4(.908,.219,-.174,.155),Vector4(.929,.247,-.188,.174),Vector4(.952,.254,-.193,.177),Vector4(1.23,.244,-.186,.150),Vector4(1.336,.230,-.181,.145)],1,.052)
	# One broad swan-neck relief with a separate press deck and open guide jaws.
	m.cast([Vector4(.964,.228,-.144,.287),Vector4(.974,.242,-.151,.335),Vector4(.993,.237,-.142,.347),Vector4(1.002,.226,-.138,.343)],0,.033)
	m.cast([Vector4(1.001,.195,.158,.339),Vector4(1.008,.191,.159,.339)],7,.018)
	m.tube(_p(RAM_X,1.006,CARD_Z),_p(RAM_X,card_y-.004,CARD_Z),.017,2,24)
	# Main arched crown. Its outline and fore/aft lip are visible in silhouette.
	var shell:=PackedVector2Array([Vector2(-.253,1.125),Vector2(-.255,1.347),Vector2(-.249,1.409),Vector2(-.227,1.469),Vector2(-.183,1.521),Vector2(-.117,1.566),Vector2(-.050,1.579),Vector2(.024,1.577),Vector2(.091,1.554),Vector2(.148,1.510),Vector2(.189,1.452),Vector2(.215,1.378),Vector2(.234,1.274),Vector2(.235,1.170),Vector2(.206,1.137),Vector2(.142,1.121),Vector2(.075,1.122),Vector2(.054,1.141),Vector2(-.201,1.141)])
	m.face(shell,-.166,.176,0)
	# Cast bead following the actual curved lid, split at the service seam.
	for j in range(1,13):
		var a:=shell[j];var b:=shell[j+1]
		m.tube(_p(a.x,a.y,.158),_p(b.x,b.y,.158),.010,1,9)
	# Turned bronze counterbore, ivory face and fine minute index with major ticks.
	var cx:=-.035;var cy:=1.377
	m.disk(cx,cy,.169,.173,.027,1,56)
	m.tube(_p(cx,cy,.194),_p(cx,cy,.210),.169,2,56,.161)
	m.disk(cx,cy,.208,.158,.010,3,56)
	m.disk(cx,cy,.217,.147,.003,5,56)
	m.disk(cx,cy,.220,.144,.003,4,56)
	for i in 60:
		var a:=TAU*float(i)/60.
		var d:=Vector2(sin(a),cos(a));var cent:=Vector2(cx,cy)
		var major:=i%5==0
		m.bar_xy(cent+d*(.117 if major else .129),cent+d*.138,.0025 if major else .00085,.2234,.225,5)
	# Black lancet hour and russet minute, backed counterbalances.
	var c:=Vector2(cx,cy)
	m.bar_xy(c-Vector2(-.83,.55)*.018,c+Vector2(-.83,.55)*.078,.0056,.226,.231,5)
	m.bar_xy(c-Vector2(.71,.71)*.025,c+Vector2(.71,.71)*.111,.0038,.232,.236,6)
	m.disk(cx,cy,.236,.009,.006,3,18)
	# External operator shaft and die guide, both anchored to cast body.
	m.disk(PIVOT.x,PIVOT.y,.169,.064,.033,0,32)
	m.tube(_p(PIVOT.x,PIVOT.y,.202),_p(PIVOT.x,PIVOT.y,.235),.060,1,36,.048)
	m.disk(PIVOT.x,PIVOT.y,.234,.043,.024,2,32)
	var guide:=_p(RAM_X,0,CARD_Z)
	m.tube(_p(RAM_X,1.081,.159),_p(RAM_X,1.081,CARD_Z-.024),.023,1,18)
	m.sleeve(guide,1.067,1.095,.028,.0115,0)
	m.sleeve(guide,1.063,1.068,.0285,.0112,2)
	m.sleeve(guide,1.094,GUIDE_TOP,.029,.012,3)
	# Engraved inventory badge, recessed head slots and a shallow polished edge.
	m.face(PackedVector2Array([Vector2(-.185,1.157),Vector2(-.159,1.138),Vector2(-.064,1.138),Vector2(-.040,1.157),Vector2(-.064,1.177),Vector2(-.159,1.177)]),.175,.181,2)
	for x:float in [-.170,-.055]:
		m.disk(x,1.157,.181,.004,.0025,3,12)
	# Horizontal throat lips, separate enough for a real card to travel between.
	for x:float in [-.123,.195]:
		m.bar_xy(Vector2(x,1.012),Vector2(x,1.026),.008,.166,.345,2)
	# Bed tag and cast lamp bezel. The signal lens itself stays route-owned.
	m.disk(-.180,1.078,.171,.039,.024,1)
	m.disk(-.180,1.078,.193,.031,.012,2)
	for xy:Vector2 in [Vector2(-.219,1.18),Vector2(.197,1.32),Vector2(-.18,.931),Vector2(.18,.931)]:
		m.disk(xy.x,xy.y,.174,.012,.009,7,10)
		m.bar_xy(xy-Vector2(.006,.0018),xy+Vector2(.006,.0018),.0013,.1831,.1842,5)
	m.done(self,"FlutedCastHousing")
	# Each joint is a single-batch mesh in its own rigid frame.
	lever=_root("HandCrank");lever.position=PIVOT
	m.disk(0,0,-.031,.036,.018,3,32)
	m.bar_xy(Vector2.ZERO,Vector2(.170,.157),.014,-.012,.0035,2)
	m.bar_xy(Vector2(.052,.046),Vector2(.146,.133),.0023,.0036,.005,3)
	var h:=GRIP_START
	m.tube(h,h+Vector3(0,0,.103),.011,7)
	for row in [[.005,.012,.020,.019],[.012,.024,.019,.023],[.024,.080,.023,.024],[.080,.094,.024,.019],[.094,.101,.019,.010]]:
		m.tube(h+Vector3(0,0,row[0]),h+Vector3(0,0,row[1]),row[2],8,18,row[3])
	m.bar_xy(Vector2.ZERO,Vector2(THROW,0),.010,-.002,.011,7)
	m.disk(0,0,.002,.015,.006,5)
	m.done(lever,"OffsetCrankAndGrip")
	rod=_root("ConnectingLink")
	m.bar_xy(Vector2.ZERO,Vector2(0,LINK),.008,-.005,.005,3)
	m.disk(0,0,.005,.010,.006,7,14);m.disk(0,LINK,.005,.011,.006,7,14)
	m.done(rod,"DropForgedLink")
	slide=_root("GuidedDie")
	m.tube(_p(0,-TIP,0),_p(0,.002,0),.010,7,24)
	m.tube(_p(0,-.008,0),_p(0,.002,0),.014,2,20)
	m.done(slide,"RoundPunchShank")
	card=_root("AttendanceCard")
	_card_mesh(m)
	plug=m.done(card,"UncutPaperPlug") # only removed once the route commits
func _card_mesh(m:Builder)->void:
	# The paper is pierced through its thickness. Its removable plug shares vertices in space.
	const R:=.011
	const LOX:=-.106
	const HIX:=.185
	const LOZ:=-.078
	const HIZ:=.110
	const TH:=.0024
	var rays:Array[float]=[]
	for i in 24:rays.append(TAU*i/24.)
	for x:float in [LOX,HIX]:
		for z:float in [LOZ,HIZ]:rays.append(fposmod(atan2(z,x-RAM_X),TAU))
	rays.sort()
	var inner:=PackedVector3Array();var outer:=PackedVector3Array()
	for a:float in rays:
		var v:=Vector3(cos(a),0,sin(a))
		var tx:=((HIX if v.x>0 else LOX)-RAM_X)/v.x if absf(v.x)>1.e-6 else INF
		var tz:=(HIZ if v.z>0 else LOZ)/v.z if absf(v.z)>1.e-6 else INF
		var c:=_p(RAM_X,0,0)
		inner.append(c+R*v);outer.append(c+minf(tx,tz)*v)
	var drop:=Vector3.DOWN*TH
	for j in rays.size():
		var k:=(j+1)%rays.size();var a:=inner[j];var b:=inner[k];var c:=outer[j];var e:=outer[k]
		m.quad(a,b,e,c,Vector3.UP,9);m.quad(a+drop,b+drop,e+drop,c+drop,Vector3.DOWN,4)
		m.quad(a,a+drop,b+drop,b,_p(RAM_X,0,0)-(a+b)*.5,11)
		m.quad(c,c+drop,e+drop,e,(c+e)*.5-_p(RAM_X,0,0),4)
	for z:float in [-.054,-.027,0.,.027,.055,.082]:
		m.quad(_p(-.093,.0004,z),_p(.082,.0004,z),_p(.082,.0004,z+.0018),_p(-.093,.0004,z+.0018),Vector3.UP,10)
	for x:float in [-.079,.068,.087]:
		m.quad(_p(x,.0005,-.057),_p(x+.0016,.0005,-.057),_p(x+.0016,.0005,.084),_p(x,.0005,.084),Vector3.UP,6)
	m.done(card,"PrintedShiftCard")
	for j in inner.size():
		var k:=(j+1)%inner.size()
		m.tri(_p(RAM_X,0,0),inner[j],inner[k],Vector3.UP,9)
		m.tri(_p(RAM_X,-TH,0),inner[j]+drop,inner[k]+drop,Vector3.DOWN,4)

func _angle(value:float)->float:return lerpf(.15,-1.26,smoothstep(.25,1.,value))
func _ram_y(value:float)->float:
	var a:=_angle(value)
	var dx:=PIVOT.x+THROW*cos(a)-RAM_X
	return PIVOT.y+THROW*sin(a)-sqrt(LINK*LINK-dx*dx)
func _pose(value:float)->void:
	if is_equal_approx(_last,value):return
	_last=value
	var a:=_angle(value)
	rod_pin=Vector2(PIVOT.x+THROW*cos(a),PIVOT.y+THROW*sin(a))
	shoe_pin=Vector2(RAM_X,_ram_y(value))
	lever.rotation.z=a
	rod.position=_p(shoe_pin.x,shoe_pin.y,PIVOT.z+.016)
	var v:=rod_pin-shoe_pin
	rod.rotation.z=atan2(-v.x,v.y)
	slide.position=_p(RAM_X,shoe_pin.y,CARD_Z)
	card.position=_p(0,card_y,CARD_Z+TRAVEL*(1.-smoothstep(0.,.28,value)))

func set_station_state(value:int)->void:
	if station_state==value:return
	var was:=station_state
	station_state=value
	punched=value==2
	plug.visible=not punched
	target=0.
	if value==2 and was==1:
		drive=1.;return_clock=RETURN;_pose(drive);set_process(true)
	else:
		drive=0.;return_clock=0.;_pose(drive);set_process(false)

func set_capture(value:float)->void:
	if station_state!=1:return
	target=clampf(value,0,1)
	if target>=drive:
		drive=target;_pose(drive);set_process(false)
	elif drive>0.:set_process(true)

func _process(delta:float)->void:
	if return_clock>0.:
		return_clock=maxf(0.,return_clock-delta)
		drive=1.-smoothstep(.035,RETURN,RETURN-return_clock)
	else:drive=move_toward(drive,target,delta*9.)
	_pose(drive)
	if return_clock<=0. and is_equal_approx(drive,target):set_process(false)

# Operator-space grip centre, with the handle's axis along +Z. Optional stroke
# samples are for testing reach before an arm commits, not moving the mechanism.
func grip_frame(sample:float=-1.) -> Transform3D:
	if sample < 0.:return lever.global_transform * Transform3D(Basis.IDENTITY,GRIP_CONTACT)
	var twist := Basis(Vector3.BACK,_angle(sample))
	return global_transform * Transform3D(twist,PIVOT+twist*GRIP_CONTACT)
