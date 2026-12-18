extends Node3D
## Rigid mesh partitions follow two-bone legs and arms. Small fittings, face and
## textiles are batched per joint using vertex colours. Negative Z faces forward.
const L := preload("res://neighbors/loom.gd")
const SKINS := ["c79477","b98a72","c89c83"]
const JACKETS := ["bf6049","426e68","ba924f"]
const YOKES := ["8d4a44","385956","81643d"]
const PANTS := ["364651","393f43","44515a"]
const UNDER := ["ad9278","8a9395","796754"]
var style_id:int
var torso:=Node3D.new()
var head:=Node3D.new()
var shoulder:Array[Node3D]=[]
var hips:Array[Node3D]=[]
var calves:Array[Node3D]=[]
var feet:Array[Node3D]=[]
var extent:=1.
var step_phase:=0.
var last_contact:=[true,false]
const A:float=.415
const B:float=.414

func prepare(id:int)->void:
	style_id=id
	extent=[.97,1.0,1.035][id]
	scale=Vector3.ONE*extent
	add_child(torso);torso.name="Coat"
	torso.add_child(head);head.name="Face"
	var jacket:=Color(JACKETS[id]);var yoke:=Color(YOKES[id]);var inner:=Color(UNDER[id])
	var skin:=Color(SKINS[id]);var trousers:=Color(PANTS[id])
	var stitch:=jacket.lightened(.20)
	var cloth=L.new()
	var coat_end:float=[-.18,-.08,-.12][id]
	cloth.loft(Vector3.ZERO,[Vector4(coat_end,.209,.154,.014),Vector4(.10,.176,.126,.015),Vector4(.31,.212,.149,.01),Vector4(.43,.232,.125,.008),Vector4(.485,.123,.092,0)],jacket,18,true)
	cloth.loft(Vector3.ZERO,[Vector4(.315,.217,.152,.010),Vector4(.414,.235,.128,.007),Vector4(.487,.12,.094,0)],yoke,18)
	cloth.loft(Vector3.ZERO,[Vector4(.46,.107,.101,.003),Vector4(.531,.098,.098,.004)],inner,14)
	# Back storm flap, underarm creases and a bound hem follow the textile profile.
	cloth.loft(Vector3(0,0,.009),[Vector4(.301,.213,.148,0),Vector4(.319,.217,.152,0)],yoke.darkened(.14),18)
	cloth.loft(Vector3.ZERO,[Vector4(coat_end+.002,.209,.154,.014),Vector4(coat_end+.020,.207,.152,.014)],yoke,18)
	var zip := [Vector3(0,coat_end+.019,-.145),Vector3(0,.095,-.117),Vector3(0,.30,-.148),Vector3(0,.417,-.125),Vector3(0,.46,-.108)]
	for j in range(zip.size()-1):
		cloth.rod(zip[j],zip[j+1],.006,Color("53504a"))
	cloth.box(Vector3(0,.361,-.145),Vector3(.01,.023,.013),Color("a19270"))
	for s:float in [-1.,1.]:
		cloth.rod(Vector3(.065*s,.01,-.132),Vector3(.145*s,.055,-.093),.009,stitch)
		cloth.rod(Vector3(.034*s,.44,-.117),Vector3(.153*s,.36,-.106),.005,stitch)
		cloth.rod(Vector3(.177*s,coat_end+.022,-.074),Vector3(.205*s,coat_end+.022,.044),.004,stitch)
	if id==1:
		# Waxed net-mending apron with bound edge and pencil pocket.
		cloth.box(Vector3(0,.059,-.143),Vector3(.276,.48,.022),Color("665643"))
		cloth.rod(Vector3(-.115,.30,-.134),Vector3(-.064,.47,-.10),.012,Color("b8a17d"))
		cloth.rod(Vector3(.115,.30,-.134),Vector3(.064,.47,-.10),.012,Color("b8a17d"))
		cloth.box(Vector3(.07,.139,-.160),Vector3(.082,.078,.009),Color("7a684e"))
		cloth.rod(Vector3(.065,.15,-.166),Vector3(.067,.22,-.162),.006,Color("ceb56e"))
	elif id==2:
		# Messenger satchel, right hip; strap sweeps across chest.
		var strap := [Vector3(-.154,.444,-.111),Vector3(-.087,.347,-.150),Vector3(0,.247,-.153),Vector3(.103,.133,-.114),Vector3(.172,.024,-.076),Vector3(.202,-.022,-.042)]
		for j in range(strap.size()-1):
			cloth.rod(strap[j],strap[j+1],.016,Color("555b4f"),8)
		cloth.box(Vector3(.107,.129,-.121),Vector3(.03,.024,.010),Color("a79364"),Basis(Vector3.FORWARD,-.57))
		cloth.box(Vector3(.191,-.058,.013),Vector3(.079,.194,.213),Color("485a55"))
		cloth.box(Vector3(.235,-.021,.012),Vector3(.013,.098,.205),Color("64786f"))
	cloth.build(torso,"Raincoat")
	# Heads are sculpted ovoid profiles, not a featureless ball.
	var face=L.new()
	face.loft(Vector3.ZERO,[Vector4(-.124,.050,.063,-.021),Vector4(-.092,.078,.092,-.020),Vector4(-.032,.107,.099,-.012),Vector4(.045,.111,.102,.005),Vector4(.106,.092,.091,.014),Vector4(.137,.060,.057,.015)],skin,16)
	face.oval(Vector3(0,-.012,-.112),Vector3(.022,.027,.025),skin.darkened(.04))
	for s:float in [-1.,1.]:
		face.oval(Vector3(s*.104,-.014,.003),Vector3(.018,.032,.023),skin.darkened(.055))
		face.box(Vector3(s*.047,.023,-.105),Vector3(.032,.009,.009),Color("433831"))
		face.rod(Vector3(s*.032,.044,-.104),Vector3(s*.066,.046,-.09),.006,Color("59463c"))
	face.rod(Vector3(-.026,-.062,-.111),Vector3(.023,-.063,-.111),.0045,Color("825851"))
	for s:float in [-1.,1.]:
		face.oval(Vector3(s*.044,.020,-.104),Vector3(.015,.006,.003),Color("513b32"))
		face.rod(Vector3(.013*s,-.039,-.114),Vector3(.021*s,-.036,-.112),.0028,Color("985f50"))
	if id==1:
		face.loft(Vector3(0,0,.003),[Vector4(-.118,.048,.065,-.024),Vector4(-.090,.081,.095,-.017)],skin.darkened(.15),16)
	if id==0:
		face.loft(Vector3.ZERO,[Vector4(.051,.113,.104,.011),Vector4(.11,.105,.09,.016),Vector4(.155,.055,.052,.010)],Color("443b39"),16)
		face.oval(Vector3(0,.03,.109),Vector3(.074,.068,.058),Color("483d3d"))
	elif id==1:
		face.loft(Vector3(0,0,.011),[Vector4(.058,.112,.100,.002),Vector4(.102,.111,.106,.005),Vector4(.166,.080,.073,.014),Vector4(.183,.042,.050,.008)],Color("a07853"),18,true)
		face.loft(Vector3(0,0,.011),[Vector4(.052,.115,.109,.002),Vector4(.097,.115,.11,.007)],Color("7c624c"),18,true)
	else:
		face.loft(Vector3.ZERO,[Vector4(.057,.109,.114,.008),Vector4(.101,.116,.110,.022),Vector4(.150,.085,.078,.016)],Color("3e5555"),18)
		face.oval(Vector3(0,.069,-.106),Vector3(.106,.016,.074),Color("344749"))
	face.build(head,"Features")
	for s:float in [-1.,1.]:
		var arm:=Node3D.new();arm.name="ShoulderL" if s<0 else "ShoulderR";torso.add_child(arm);shoulder.append(arm)
		arm.position=Vector3(s*.202,.40,0)
		var sleeve=L.new()
		var holding:bool=(id==0 and s>0)
		var elbow:=Vector3(.034*s,-.228,.018)
		var wrist:=Vector3(.023*s,-.437,-.06)
		if holding:wrist=Vector3(-.011,-.10,-.20)
		if (id==1 and s<0):wrist=Vector3(.006,-.32,-.15)
		sleeve.rod(Vector3.ZERO,elbow,.068,jacket,10);sleeve.oval(elbow,Vector3(.065,.071,.068),jacket)
		sleeve.rod(elbow,wrist,.052,yoke,10)
		sleeve.rod(wrist.lerp(elbow,.08),wrist,.053,inner,10)
		sleeve.oval(wrist+Vector3(0,-.022,-.007),Vector3(.039,.056,.042),skin)
		if id==1 and s<0:
			sleeve.box(wrist+Vector3(-.039,-.092,0),Vector3(.031,.24,.168),Color("866c4c"),Basis(Vector3.RIGHT,.16))
			sleeve.box(wrist+Vector3(-.057,-.093,0),Vector3(.013,.186,.123),Color("c3be9f"),Basis(Vector3.RIGHT,.16))
		if id==0 and s<0:_basket(sleeve,wrist)
		sleeve.build(arm,"SleeveAndHand")
		var thigh:=Node3D.new();add_child(thigh);hips.append(thigh)
		var thigh_shape=L.new()
		thigh_shape.loft(Vector3.ZERO,[Vector4(-A-.016,.069,.071,0),Vector4(-A+.065,.071,.079,-.009),Vector4(-.13,.097,.101,.004),Vector4(.022,.091,.094,.012)],trousers,12,true)
		thigh_shape.rod(Vector3(s*.083,-.13,-.056),Vector3(s*.066,-.278,-.039),.0045,trousers.lightened(.13))
		thigh_shape.build(thigh,"Trousers")
		var shin:=Node3D.new();add_child(shin);calves.append(shin)
		var leg=L.new()
		leg.loft(Vector3.ZERO,[Vector4(-B+.014,.065,.072,.005),Vector4(-B+.083,.066,.073,-.002),Vector4(-.135,.076,.083,.014),Vector4(.02,.068,.070,0)],trousers.lightened(.035),12,true)
		leg.loft(Vector3.ZERO,[Vector4(-B+.019,.065,.072,.006),Vector4(-B+.045,.066,.074,.005)],trousers.darkened(.13),12)
		leg.build(shin,"Cuff")
		var foot:=Node3D.new();add_child(foot);feet.append(foot);foot.name="PlantedSoleL" if s<0 else "PlantedSoleR"
		var boot=L.new()
		boot.loft(Vector3.ZERO,[Vector4(.009,.068,.128,-.012),Vector4(.035,.069,.133,-.015),Vector4(.068,.064,.124,-.011),Vector4(.107,.060,.072,.012),Vector4(.158,.062,.066,.007)],Color("434442"),14)
		boot.loft(Vector3.ZERO,[Vector4(.008,.069,.129,-.014),Vector4(.030,.071,.133,-.013)],Color("2d3434"),14)
		boot.rod(Vector3(-.037,.085,-.075),Vector3(.037,.085,-.075),.005,Color("8c8a75"))
		boot.build(foot,"LeatherBoot")
	if id==0:_umbrella()
	pose(0,0,0,0,0)

func _basket(g,hand:Vector3)->void:
	var tan:=Color("b59166"); var dark:=Color("796347")
	var mid:=hand+Vector3(-.024,-.226,.015)
	g.loft(mid,[Vector4(-.109,.091,.151,0),Vector4(.039,.110,.164,0)],tan,12)
	for i in 5:
		var y:float=lerpf(-.089,.034,float(i)/4.)
		g.loft(mid,[Vector4(y,.106,.159,0),Vector4(y+.008,.107,.16,0)],dark,12)
	for end in [-1.,1.]:
		g.rod(mid+Vector3(0,.036,.124*end),hand,.009,tan,6)
	g.oval(mid+Vector3(.01,.055,.025),Vector3(.072,.05,.083),Color("65805c"))

func _umbrella()->void:
	var g=L.new();var tip:=Vector3(.13,1.956,-.005)
	var shaft:=Color("656964");var trim:=Color("b88a78")
	g.rod(Vector3(.177,1.163,-.195),tip,.011,shaft,8)
	const PANELS:=10
	for i in PANELS:
		var angle:=TAU*i/PANELS
		var next:=TAU*(i+1)/PANELS
		var mid:float=(angle+next)*.5
		var rib:=Vector3(sin(angle),0,cos(angle))
		var crown:=tip+Vector3.UP*.014
		var edge:=tip+rib*.548+Vector3.DOWN*.146
		var mid_edge:=tip+Vector3(sin(mid)*.531,-.164,cos(mid)*.531)
		var next_rib:=Vector3(sin(next),0,cos(next))
		var edge2:=tip+next_rib*.548+Vector3.DOWN*.146
		var color:=Color("638486").lightened(.095 if i%3==0 else (.032 if i%2==0 else 0.))
		var inner:Vector3=tip+rib*.27-Vector3.UP*.037
		var inner2:Vector3=tip+next_rib*.27-Vector3.UP*.037
		g.emit(crown,inner,inner2,Vector3.UP,(Vector3.UP+rib*.26).normalized(),(Vector3.UP+next_rib*.26).normalized(),color)
		g.emit(inner,edge,mid_edge,Vector3.UP,Vector3.UP+rib*.46,Vector3.UP+rib*.43,color)
		g.emit(inner,mid_edge,inner2,Vector3.UP,Vector3.UP+rib*.43,Vector3.UP,color)
		g.emit(inner2,mid_edge,edge2,Vector3.UP,Vector3.UP+next_rib*.43,Vector3.UP+next_rib*.46,color)
		# Dark metal understructure is visible beneath the translucent-looking canopy.
		g.rod(tip-Vector3.UP*.007,inner-Vector3.UP*.011,.005,shaft)
		g.rod(inner-Vector3.UP*.011,edge,.005,shaft)
		g.rod(edge,mid_edge,.005,trim);g.rod(mid_edge,edge2,.005,trim)
		# Inner canopy, reversed winding (hollow canopy visible from below).
		g.emit(crown,inner2,inner,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,color.darkened(.18))
		g.emit(inner,mid_edge,edge,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,color.darkened(.18))
		g.emit(inner,inner2,mid_edge,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,color.darkened(.18))
		g.emit(inner2,edge2,mid_edge,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,color.darkened(.18))
	g.oval(tip+Vector3.UP*.022,Vector3(.014,.021,.014),shaft)
	g.build(self,"TenPanelOiledUmbrella")

func pose(dt:float, travel:float, pace:float, elapsed:float, stride:float)->void:
	if stride<=0:stride=1.12
	step_phase=fposmod(step_phase+travel/stride,1.)
	var blend:=smoothstep(.03,.53,pace)
	var breathing:=sin(elapsed*2.14+style_id)*.005
	var hip_y:float=.878+breathing+sin(step_phase*TAU*2.-.82)*.019*blend
	torso.position=Vector3(sin(step_phase*TAU)*.013*blend,hip_y,0)
	torso.rotation=Vector3(.043*blend,sin(step_phase*TAU)*.055*blend,-sin(step_phase*TAU)*.025*blend)
	head.position=Vector3(0,.646,-.012)
	head.rotation.y=sin(elapsed*.91+style_id*2.2)*lerpf(.21,.058,blend)
	for i in 2:
		var s:float=-1. if i==0 else 1.
		var q:=fposmod(step_phase+.5*i,1.)
		const DUTY:=.55
		var z:=0.;var h:=0.
		if q<DUTY:
			z=(q-DUTY*.5)*stride/extent
		else:
			var u:float=(q-DUTY)/(1.-DUTY)
			z=lerpf(DUTY*.5*stride/extent,-DUTY*.5*stride/extent,smoothstep(0,1,u))
			h=.093*pow(sin(u*PI),1.1)
		var foot:=Vector3(s*.102,h*blend,z*blend)
		var ankle:=foot+Vector3(0,.104,.013)
		var hip:=Vector3(s*.106,hip_y,0)
		var chord:=ankle-hip
		var distance:=maxf(.0001,chord.length())
		var axis:=chord/distance
		var bend:=(Vector3.FORWARD-axis*Vector3.FORWARD.dot(axis)).normalized()
		var half:=minf(distance*.5,A-.0001)
		var knee:=hip+axis*half+bend*sqrt(maxf(.0001,A*A-half*half))
		hips[i].position=hip; hips[i].quaternion=Quaternion(Vector3.DOWN,(knee-hip).normalized())
		calves[i].position=knee;calves[i].quaternion=Quaternion(Vector3.DOWN,(ankle-knee).normalized())
		feet[i].position=foot
		last_contact[i]=q<DUTY and blend>.98
		var swing:=cos(q*TAU)*.41*blend
		if style_id==0 and i==1: swing*=.055
		shoulder[i].rotation.x=swing-.04
