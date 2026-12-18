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
var step_phase:=.27
var last_contact:=[true,false]
const DUTY:=.56
# World anchors are the floor points under the boots, not IK goals carried by
# the pelvis. A planted sole keeps its own heading on a curved sidewalk.
var plant:=[Vector3.ZERO,Vector3.ZERO]
var plant_yaw:=[0.,0.]
var anchored:=[false,false]
var release:=[Vector3.ZERO,Vector3.ZERO]
var raincoat:MeshInstance3D
var parasol:MeshInstance3D
const PARASOL_GRIP:=Vector3(.177,1.163,-.195)
const HAND_RIGHT:=Vector3(-.011,-.10,-.20)
var last_heading:=0.
var heading_set:=false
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
	cloth.loft(Vector3.ZERO,[Vector4(coat_end,.223,.178,.006),Vector4(coat_end+.07,.215,.153,.009),Vector4(.08,.181,.130,.018),Vector4(.16,.177,.129,.016),Vector4(.31,.212,.149,.01),Vector4(.43,.232,.125,.008),Vector4(.485,.123,.092,0)],jacket,20,false,true)
	_storm_yoke(cloth,yoke)
	cloth.loft(Vector3.ZERO,[Vector4(.46,.107,.101,.003),Vector4(.531,.098,.098,.004)],inner,14)
	# Back storm flap, underarm creases and a bound hem follow the textile profile.
	if id==0:
		# The broad desaturated teal scarf is legible across the road. Ends
		# drape across the chest instead of sticking sideways out of the neck.
		var wool:=Color("799798")
		cloth.loft(Vector3(0,0,-.014),[Vector4(.448,.111,.096,.004),Vector4(.477,.124,.102,.007),Vector4(.519,.11,.098,.009),Vector4(.544,.097,.08,.012)],wool,18)
		cloth.sweep([Vector3(-.018,.479,-.093),Vector3(-.045,.441,-.125),Vector3(-.067,.381,-.143),Vector3(-.06,.291,-.154),Vector3(-.086,.221,-.144)],
			[Vector2(.047,.013),Vector2(.053,.015),Vector2(.047,.013),Vector2(.037,.010),Vector2(.038,.008)],
			[wool.darkened(.09),wool,wool,wool.lightened(.06)])
		for j in 5:
			var x:float=-.114+j*.014
			cloth.rod(Vector3(x,.226,-.145),Vector3(x-.004,.203+.004*(j%2),-.145),.0028,wool,6)
	cloth.loft(Vector3.ZERO,[Vector4(coat_end+.002,.224,.179,.006),Vector4(coat_end+.014,.222,.176,.006)],yoke,18)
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
	raincoat=cloth.build(torso,"Raincoat",id==0)
	# Heads are sculpted ovoid profiles, not a featureless ball.
	var face=L.new()
	face.loft(Vector3.ZERO,[Vector4(-.124,.050,.063,-.021),Vector4(-.092,.078,.092,-.020),Vector4(-.032,.107,.099,-.012),Vector4(.045,.111,.102,.005),Vector4(.106,.092,.091,.014),Vector4(.137,.060,.057,.015)],skin,22,false,true)
	face.oval(Vector3(0,-.012,-.112),Vector3(.022,.027,.025),skin.darkened(.04))
	for s:float in [-1.,1.]:
		face.oval(Vector3(s*.104,-.014,.003),Vector3(.018,.032,.023),skin.darkened(.055))
		face.oval(Vector3(s*.043,.021,-.103),Vector3(.017,.006,.007),Color("453633"))
		face.rod(Vector3(s*.030,.042,-.104),Vector3(s*.060,.044,-.094),.0038,Color("59463c"))
	face.rod(Vector3(-.026,-.062,-.111),Vector3(.023,-.063,-.111),.0045,Color("825851"))
	for s:float in [-1.,1.]:
		face.rod(Vector3(s*.030,.017,-.107),Vector3(s*.061,.019,-.096),.0024,skin.darkened(.17))
		face.rod(Vector3(.013*s,-.039,-.114),Vector3(.021*s,-.036,-.112),.0028,Color("985f50"))
	if id==1:
		face.loft(Vector3(0,0,.003),[Vector4(-.118,.048,.065,-.024),Vector4(-.090,.081,.095,-.017)],skin.darkened(.15),16)
	if id==0:
		face.loft(Vector3.ZERO,[Vector4(.056,.111,.104,.011),Vector4(.094,.110,.104,.014),Vector4(.129,.093,.088,.014),Vector4(.153,.062,.057,.014),Vector4(.164,.015,.021,.014)],Color("443b39"),22,false,true)
		# A soft off-centre fringe follows the temple rather than ending in
		# the perfectly horizontal band of a helmet.
		face.sweep([Vector3(-.082,.099,-.054),Vector3(-.043,.105,-.081),Vector3(.005,.093,-.095),Vector3(.052,.073,-.088),Vector3(.086,.043,-.065),Vector3(.100,.013,-.034)],
			[Vector2(.019,.023),Vector2(.023,.027),Vector2(.027,.017),Vector2(.025,.013),Vector2(.019,.011),Vector2(.007,.005)],
			[Color("443b39"),Color("483d3b"),Color("4b403d"),Color("483d3b"),Color("453c3a")],14)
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
		var elbow:=Vector3(.044*s,-.220,.025)
		var wrist:=Vector3(.023*s,-.437,-.06)
		if holding:wrist=HAND_RIGHT
		if (id==1 and s<0):wrist=Vector3(.006,-.32,-.15)
		# Joined shoulder cap, bent elbow and wrist. The wet shell hangs
		# outside the elbow; the inner bend compresses into a smaller radius.
		var cap:=Vector3(-s*.027,.024,.004)
		var fore:=wrist-elbow
		var line:=[cap,cap.lerp(elbow,.18),cap.lerp(elbow,.43),cap.lerp(elbow,.77),elbow,elbow+fore*.19,elbow+fore*.53,elbow+fore*.82,elbow+fore*.85,wrist]
		var sizes:=[Vector2(.055,.070),Vector2(.080,.087),Vector2(.083,.087),Vector2(.070,.075),Vector2(.066,.068),Vector2(.061,.061),Vector2(.060,.064),Vector2(.050,.053),Vector2(.052,.055),Vector2(.049,.05)]
		sleeve.sweep(line,sizes,[yoke,yoke,jacket,jacket,jacket,jacket,jacket,jacket.darkened(.09),yoke],16)
		sleeve.oval(wrist+Vector3(0,-.023,-.008),Vector3(.037,.053,.039),skin)
		sleeve.oval(wrist+Vector3(-s*.023,-.020,-.031),Vector3(.014,.029,.016),skin.darkened(.055))
		if id==1 and s<0:
			sleeve.box(wrist+Vector3(-.039,-.092,0),Vector3(.031,.24,.168),Color("866c4c"),Basis(Vector3.RIGHT,.16))
			sleeve.box(wrist+Vector3(-.057,-.093,0),Vector3(.013,.186,.123),Color("c3be9f"),Basis(Vector3.RIGHT,.16))
		if id==0 and s<0:_basket(sleeve,wrist)
		sleeve.build(arm,"SleeveAndHand")
		var thigh:=Node3D.new();add_child(thigh);hips.append(thigh)
		var thigh_shape=L.new()
		thigh_shape.loft(Vector3.ZERO,[Vector4(-A-.016,.069,.071,0),Vector4(-A+.065,.071,.079,-.009),Vector4(-.13,.097,.101,.004),Vector4(.022,.091,.094,.012)],trousers,14,false,true)
		thigh_shape.rod(Vector3(s*.083,-.13,-.056),Vector3(s*.066,-.278,-.039),.0045,trousers.lightened(.13))
		thigh_shape.build(thigh,"Trousers")
		var shin:=Node3D.new();add_child(shin);calves.append(shin)
		var leg=L.new()
		leg.loft(Vector3.ZERO,[Vector4(-B+.047,.060,.064,.006),Vector4(-B+.084,.066,.071,-.002),Vector4(-.135,.076,.083,.014),Vector4(.02,.068,.070,0)],trousers.lightened(.035),14,false,true)
		leg.loft(Vector3.ZERO,[Vector4(-B+.048,.061,.065,.006),Vector4(-B+.064,.065,.069,.003)],trousers.darkened(.13),12)
		leg.build(shin,"Cuff")
		var foot:=Node3D.new();add_child(foot);feet.append(foot);foot.name="PlantedSoleL" if s<0 else "PlantedSoleR"
		var boot=L.new()
		boot.loft(Vector3.ZERO,[Vector4(.028,.065,.125,-.011),Vector4(.04,.068,.129,-.013),Vector4(.068,.064,.124,-.011),Vector4(.107,.060,.072,.012),Vector4(.158,.062,.066,.007)],Color("434442"),16,false,true)
		boot.loft(Vector3.ZERO,[Vector4(.008,.069,.129,-.014),Vector4(.030,.071,.133,-.013)],Color("2d3434"),16)
		boot.rod(Vector3(-.037,.085,-.075),Vector3(.037,.085,-.075),.005,Color("8c8a75"))
		boot.build(foot,"LeatherBoot")
	if id==0:_umbrella()
	pose(0,0,0,0,0)

## A cut shoulder cape: high at the throat, dipping around the back and
## scalloping up at the two shoulders. Not a horizontal cylinder or a decal.
func _storm_yoke(g,tone:Color)->void:
	var rings:Array=[]
	var norms:Array=[]
	const COUNT:=24
	for j in 4:
		var ring:=PackedVector3Array();var nring:=PackedVector3Array()
		for n in COUNT:
			var phi:=TAU*n/COUNT
			var front:=maxf(0.,-cos(phi))
			var back:=maxf(0.,cos(phi))
			var ax:float=[.115,.201,.240,.241][j]
			var az:float=[.100,.132,.145,.148][j]
			var hem:=.349+absf(sin(phi))*.043+front*.031-back*.054
			var y:float=[.487,.450,hem+.023,hem][j]
			ring.append(Vector3(ax*sin(phi),y,az*cos(phi)+.010))
			nring.append(Vector3(.85*sin(phi),[.82,.78,.32,.18][j],cos(phi)).normalized())
		rings.append(ring);norms.append(nring)
	for j in 3:
		for n in COUNT:
			var k:=(n+1)%COUNT
			var c:=tone if j<2 else tone.darkened(.09)
			g.emit(rings[j][n],rings[j+1][n],rings[j+1][k],norms[j][n],norms[j+1][n],norms[j+1][k],c)
			g.emit(rings[j][n],rings[j+1][k],rings[j][k],norms[j][n],norms[j+1][k],norms[j][k],c)
			if j==2:
				g.rod(rings[3][n],rings[3][k],.0035,tone.lightened(.18),6)

func _basket(g,hand:Vector3)->void:
	var tan:=Color("b59166"); var dark:=Color("796347")
	var mid:=hand+Vector3(-.024,-.226,.015)
	g.loft(mid,[Vector4(-.109,.081,.127,0),Vector4(-.08,.09,.140,0),Vector4(.036,.110,.164,0),Vector4(.048,.109,.163,0)],tan,20)
	for i in 5:
		var y:float=lerpf(-.089,.034,float(i)/4.)
		var u:=float(i)/4.
		var rx:=lerpf(.088,.111,u);var rz:=lerpf(.139,.166,u)
		g.loft(mid,[Vector4(y,rx,rz,0),Vector4(y+.007,rx+.001,rz+.001,0)],dark,20)
	for n in 16:
		var phi:=TAU*n/16.
		g.rod(mid+Vector3(.083*sin(phi),-.101,.133*cos(phi)),mid+Vector3(.111*sin(phi),.043,.164*cos(phi)),.003,tan.lightened(.15),5)
	for end in [-1.,1.]:
		g.rod(mid+Vector3(0,.036,.124*end),hand,.009,tan,6)
	g.oval(mid+Vector3(.01,.055,.025),Vector3(.072,.05,.083),Color("65805c"))

# A gore is under tension along each rib; the middle of the span sags and
# retreats towards the mast at the hem. Five radial rings make a bell, not
# an inverted ten-sided dinner plate. Top, hem, lining and hardware still
# share the same original opaque, batched prop.
const GORES:=10
func _silk_point(gore:int,u:float,r:float)->Vector3:
	var phi:=TAU*(gore+u)/GORES
	var slack:=sin(PI*u)
	var radius:=.557*r-.022*slack*pow(r,1.8)
	return Vector3(radius*sin(phi),.014-.172*pow(r,1.68)-.025*slack*r*r,radius*cos(phi))

func _silk_normal(gore:int,u:float,r:float)->Vector3:
	var across:=_silk_point(gore,minf(1.,u+.012),r)-_silk_point(gore,maxf(0.,u-.012),r)
	var outward:=_silk_point(gore,u,r+.01)-_silk_point(gore,u,r-.01)
	return outward.cross(across).normalized()

func _umbrella()->void:
	var g=L.new();var tip:=Vector3(.162,1.976,.005)
	var frame:=Color("676e65");var edge:=Color("b9a48a")
	g.rod(PARASOL_GRIP-Vector3.UP*.050,PARASOL_GRIP+Vector3.UP*.053,.016,Color("655447"),9)
	g.rod(PARASOL_GRIP,tip,.008,frame,9)
	var radius:=[.018,.19,.39,.59,.79,.949,.972,1.]
	for i in GORES:
		var silk:=Color("668789").lightened(.040 if i%2==0 else 0.)
		for row in range(radius.size()-1):
			var r0:float=radius[row];var r1:float=radius[row+1]
			var paint:=Color("a9ad92") if row==5 else silk
			for q in 5:
				var u0:=q/5.;var u1:=(q+1)/5.
				var a:=tip+_silk_point(i,u0,r0);var n0:=_silk_normal(i,u0,r0)
				var b:=tip+_silk_point(i,u1,r0);var n1:=_silk_normal(i,u1,r0)
				var c:=tip+_silk_point(i,u1,r1);var n2:=_silk_normal(i,u1,r1)
				var d:=tip+_silk_point(i,u0,r1);var n3:=_silk_normal(i,u0,r1)
				g.emit(a,b,c,n0,n1,n2,paint);g.emit(a,c,d,n0,n2,n3,paint)
				g.emit(a,c,b,-n0,-n2,-n1,paint.darkened(.29));g.emit(a,d,c,-n0,-n3,-n2,paint.darkened(.29))
				if row==radius.size()-2:g.rod(c,d,.0033,edge,5)
			var ra:=tip+_silk_point(i,0.,r0)-Vector3.UP*.006
			var rb:=tip+_silk_point(i,0.,r1)-Vector3.UP*.006
			g.rod(ra,rb,.0038,frame,5)
		var pin:=tip+_silk_point(i,0.,.57)-Vector3.UP*.008
		g.rod(tip-Vector3.UP*.157,pin,.0038,frame,5)
		g.oval(tip+_silk_point(i,0.,1.),Vector3(.005,.010,.005),edge)
	g.oval(tip+Vector3.UP*.017,Vector3(.014,.022,.014),frame)
	parasol=g.build(self,"TenPanelOiledUmbrella")

func pose(dt:float, travel:float, pace:float, elapsed:float, stride:float)->void:
	if stride<=0:stride=1.12
	var yaw:=global_rotation.y
	var turn:=angle_difference(last_heading,yaw) if heading_set else 0.
	last_heading=yaw;heading_set=true
	# Pivot with little steps rather than swivelling both planted feet in place.
	var pivot:=absf(turn)*.60*stride*(1.-smoothstep(.15,.90,pace))
	var blend:=smoothstep(.014,.52,pace)
	var step_length:=stride*lerpf(.38,1.,blend)
	step_phase=fposmod(step_phase+travel/step_length+pivot/stride,1.)
	var drive:=maxf(blend,smoothstep(.01,.34,pivot/maxf(dt,.001))*.65)
	var wave:=step_phase*TAU
	# Maximum loading is mid-stance: pelvis and upper body move OVER the
	# grounded boot, counter-rotating without an exaggerated side-to-side dip.
	var load_side:=-sin(wave)
	var rise:=-cos(wave*2.)
	var breath:=sin(elapsed*1.75+style_id)*.003
	var hip_y:=.866+breath*(1.-drive)+(.012*rise-.005)*drive
	var hip_shift:=load_side*.031*drive
	var weighted:=(-.009 if style_id==0 else .003)
	torso.position=Vector3(hip_shift+weighted*(1.-drive),hip_y,-.006-.012*drive)
	torso.rotation=Vector3(-.012-.034*drive,.052*cos(wave)*drive,load_side*.032*drive)
	head.position=Vector3(0,.646,-.012)
	head.rotation=Vector3(.018+.016*drive,-torso.rotation.y*.52+sin(elapsed*.83+style_id*2.2)*lerpf(.15,.045,drive),-torso.rotation.z*.62)
	for i in 2:
		var s:float=-1. if i==0 else 1.
		var q:=fposmod(step_phase+.5*i,1.)
		var flat:=q<DUTY
		var stride_local:=step_length/extent
		var z:float
		var h:=0.;var pitch:=0.
		if flat:
			z=(q-DUTY*.5)*stride_local
			# Land behind the heel, accept weight on a flat sole, finish over
			# the toes. Rotation is about that physical edge, not the ankle.
			pitch=.145*(1.-smoothstep(0.,.11,q))-.31*smoothstep(.42,DUTY,q)
		else:
			var u:float=(q-DUTY)/(1.-DUTY)
			var k:=smoothstep(0.,1.,u)
			# Add matching endpoint velocities at release and arrival so the
			# free foot doesn't lurch forward/backward at either transition.
			z=(.5*DUTY*(1.-2.*k)+(1.-DUTY)*u*(1.-u)*(1.-2.*u))*stride_local
			h=.109*pow(sin(u*PI),1.30)
			pitch=lerpf(-.31,.145,smoothstep(.03,.70,u))
		var base:=Vector3(s*.102,0,z*lerpf(blend,1.,.22))
		if flat:
			if not anchored[i]:
				plant[i]=to_global(base);plant_yaw[i]=yaw;anchored[i]=true
			var local:=to_local(plant[i])
			# Floor elevation follows the tested capsule; preserve the two
			# horizontal coordinates even while the root changes heading.
			local.y=0.
			release[i]=local-base
			base=local
		else:
			anchored[i]=false
			var u:float=(q-DUTY)/(1.-DUTY)
			base+=Vector3(release[i])*(1.-smoothstep(0.,.58,u))
		base.y=h*drive
		var local_yaw:=angle_difference(yaw,plant_yaw[i])
		if not flat: local_yaw*=1.-smoothstep(DUTY,1.,q)
		var heel:=.101 if pitch>0 else -.134
		var fulcrum:=Vector3(0,.008,heel)
		var heading:=Basis(Vector3.UP,local_yaw)
		var roll:=Basis(Vector3.RIGHT,pitch*drive)
		var foot:Node3D=feet[i]
		foot.basis=heading*roll
		foot.position=base+heading*(fulcrum-roll*fulcrum)
		last_contact[i]=flat and q>.11 and q<.42 and drive>.98
		var swing:=cos(q*TAU)*.34*drive
		if style_id==0:
			swing*=.10 if i==1 else .60
		shoulder[i].rotation=Vector3(swing-.047,.016*s,-s*(.018+.03*drive))
	# A long decelerating stride can put an otherwise valid target beyond
	# the two measured leg lengths. Settle the *one* pelvis over both boots
	# before solving either knee: no shin lengthening or boot disconnection.
	for i in 2:
		var s:float=-1. if i==0 else 1.
		var ankle:Vector3=feet[i].transform*Vector3(0,.104,.013)
		var dx:=s*.103+hip_shift-ankle.x;var dz:=.011-ankle.z
		var reach:=A+B-.003
		var y_max:=ankle.y+sqrt(maxf(.01,reach*reach-dx*dx-dz*dz))-s*load_side*.009*drive
		hip_y=minf(hip_y,y_max)
	torso.position.y=hip_y
	for i in 2:
		var s:float=-1. if i==0 else 1.
		var ankle:Vector3=feet[i].transform*Vector3(0,.104,.013)
		var hip:=Vector3(s*.103+hip_shift,hip_y+s*load_side*.009*drive,.011)
		var chord:=ankle-hip
		var d:=clampf(chord.length(),.001,A+B-.001)
		var axis:=chord.normalized()
		var forward:=Vector3(s*.08,0,-1.).normalized()
		var bend:=(forward-axis*forward.dot(axis)).normalized()
		var along:=(A*A-B*B+d*d)/(2.*d)
		var knee:=hip+axis*along+bend*sqrt(maxf(.00001,A*A-along*along))
		hips[i].position=hip;hips[i].quaternion=Quaternion(Vector3.DOWN,(knee-hip).normalized())
		calves[i].position=knee;calves[i].quaternion=Quaternion(Vector3.DOWN,(ankle-knee).normalized())
		if style_id==0:
			var thigh:=knee-hip
			raincoat.set_blend_shape_value(i,clampf((-.01-thigh.z*.46)/.13,0.,1.))
	if parasol:
		# Both grip and canopy travel with the hand. A small lagged tilt,
		# measured at the hand, lets the canopy move without sliding off it.
		var grip:=to_local(shoulder[1].to_global(HAND_RIGHT))
		parasol.rotation=Vector3(.045+sin(wave-.45)*.018*drive,-.035,.066+load_side*.025*drive)
		parasol.position=grip-parasol.basis*PARASOL_GRIP
