extends "res://landmark/fabrication.gd"
## Fisherman's Lamp: a real 3.46 m room in the east-front shop opening.
## Local X runs into the room, local Z along the counter. Every fixture
## here is original geometry; surfaces are batched by finish.
const WOOD = preload("res://district/cafe_wood.gdshader")
const HEAD := 2.82
const DEEP := 3.46
const PENDANTS := [Vector3(.96,2.02,1.73),Vector3(1.64,1.94,-3.04)]

static func build(d:Node3D,face:float,z:float,width:float,depth:float,height:float,bay:float,shell:Material)->void:
	var n:=Node3D.new();n.name="FishermansLamp";n.position=Vector3(face,0,z);d.add_child(n)
	var timber:=ShaderMaterial.new();timber.shader=WOOD;timber.set_shader_parameter("pigment",Color("9c6544"))
	var stile:=timber.duplicate() as ShaderMaterial;stile.set_shader_parameter("vertical",true)
	var paints_ := {"wood":timber,"stile":stile,"tiles":d._tile(Color("659893")),"shell":shell}
	for row:Array in [
		["cream","e2d0aa",.73,0.],["ink","26383a",.59,.12],["copper","c18053",.32,.56],
		["silver","b3c3ba",.29,.53],["teal","326361",.48,.12],["coffee","51352d",.82,0.],
		["linen","dbb17c",.85,0.],["paper","f3deba",.80,0.],["floor","66584b",.77,.02],
		["seat","a35640",.61,.02],["blue","425762",.68,.02]
	]:
		paints_[row[0]]=d._material("café "+str(row[0]),Color(row[1]),row[2],row[3])
	paints_["lamp"]=d._material("café warm opal",Color("ffdeab"),.43,0.,Color("ffc684"),1.95)
	var g:=new(n,paints_);g.collision.name="CafeStructure"
	# Upper and rear masses meet the room's finished ceiling and back.
	d._box(Vector3(face+depth*.5,(height+HEAD)*.5,z),Vector3(depth,height-HEAD,width),shell,true)
	d._box(Vector3(face+(depth+DEEP)*.5,HEAD*.5,z),Vector3(depth-DEEP,HEAD,width),shell,true)
	g.room(width,bay)
	g.press_bar()
	g.tables()
	g.lighting()
	g.flush()
	# Text is painted only on opaque substrates. Use the existing sign font.
	d._label("FISHERMAN’S LAMP",n.position+Vector3(DEEP-.122,2.11,1.54),1.42,Color("f6dcaa"),-PI*.5,56)
	d._label("HOUSE BLEND   /   06",n.position+Vector3(DEEP-.123,1.88,1.54),.83,Color("e0b581"),-PI*.5,34)
	d._label("COFFEE",n.position+Vector3(-.278,.67,2.81),.67,Color("d7bbb0"),-PI*.5,48)
	d._label("OPEN",n.position+Vector3(2.48,1.73,-bay*.5),.43,Color("f5dfac"),-PI*.5,40)
	# Let light leave through the actual apertures. The small offset clears
	# the turned opal so it doesn't shadow its own bulb.
	for at:Vector3 in PENDANTS:
		var bulb:OmniLight3D=d._local_light(n.position+at-Vector3.UP*.045,Color("ffd297"),.55,13.,true)
		bulb.name="CafeCounter" if at.z>0. else "CafeTables"
		bulb.omni_attenuation=1.65
		bulb.light_specular=.68
		bulb.shadow_bias=.028
		bulb.shadow_normal_bias=.62
		bulb.distance_fade_enabled=true
		bulb.distance_fade_shadow=20.
		bulb.distance_fade_begin=32.
		bulb.distance_fade_length=8.

func room(width:float,bay:float)->void:
	var half_open:=bay*2.
	var cheek:=width*.5-half_open
	for side:float in [-1.,1.]:
		box(Vector3(DEEP*.5,HEAD*.5,(half_open+cheek*.5)*side),Vector3(DEEP,HEAD,cheek),"shell",0.,true)
		box(Vector3(DEEP*.5,1.43,(half_open-.027)*side),Vector3(DEEP,2.75,.051),"cream",.014)
		box(Vector3(DEEP*.5,.45,(half_open-.067)*side),Vector3(DEEP,.75,.06),"wood",.012)
	# Camera can see across the three window bays; no luminous proxy panes.
	box(Vector3(DEEP*.5,.085,0),Vector3(DEEP+.16,.075,2.*half_open),"floor",.012,true)
	box(Vector3(DEEP*.5,2.78,0),Vector3(DEEP,.08,2.*half_open),"cream",.012)
	box(Vector3(DEEP-.035,1.63,0),Vector3(.07,2.22,2.*half_open),"cream",.012)
	for i:int in range(11):
		box(Vector3(DEEP*.5,.125,-half_open+.36+float(i)*.76),Vector3(DEEP-.08,.006,.014),"ink")
	for i:int in range(5):
		var zz:float=-half_open+bay*i
		box(Vector3(.09,1.42,zz),Vector3(.26,2.60,.11),"stile",.018,true)
		box(Vector3(DEEP*.5,2.66,zz),Vector3(DEEP,.155,.132),"wood",.018)
	for k:int in [0,2,3]:
		var mid:float=(float(k)-1.5)*bay
		var sill:=.63 if k==0 else .89
		box(Vector3(.08,sill*.5+.045,mid),Vector3(.42,sill,bay-.09),"tiles",.014,true)
		box(Vector3(.10,sill+.072,mid),Vector3(.55,.09,bay-.045),"wood",.019)
		for edge:float in [-1.,1.]:
			box(Vector3(.12,1.59,mid+edge*bay*.464),Vector3(.16,1.89,.064),"stile",.013)
		box(Vector3(.18,2.36,mid),Vector3(.14,.095,bay-.12),"wood",.013)
		# Hinged top sash and three brass retaining lugs give the open frontage a thickness.
		for rung:float in [-.33,0.,.33]:
			box(Vector3(.14,2.505,mid+bay*rung),Vector3(.052,.23,.027),"copper",.005)
	# Folded, louvred storm shutters. The two narrow leaves meet at a
	# barrel hinge, so the return reads from the pavement as well as head-on.
	for side:float in [-1.,1.]:
		var hinge:=Vector3(-.28,0,side*(half_open+.12))
		for leaf:int in 2:
			var yaw:=side*(-.59 if leaf==0 else .45)
			var frame:=Basis(Vector3.UP,yaw)
			var center:=hinge+frame*Vector3(0,0,side*.236)
			for dy:float in [.50,1.30,2.31]:
				box(center+Vector3.UP*dy,Vector3(.106,.104,.47),"stile",.012,false,Vector3(0,yaw,0))
			for edge:float in [-1.,1.]:
				box(center+frame*Vector3(0,1.40,edge*.203),Vector3(.096,1.90,.063),"stile",.012,false,Vector3(0,yaw,0))
			for j:int in 13:
				var q:=center+Vector3.UP*(.61+j*.127)
				box(q,Vector3(.077,.119,.347),"teal",.009,false,(frame*Basis(Vector3.BACK,-.46)).get_euler())
			for hh:float in [.65,2.11]:
				pipe(hinge+Vector3(0,hh,0),hinge+Vector3(0,hh+.137,0),.021,"copper",12)
			hinge+=frame*Vector3(0,0,side*.472)
	# A single staff-side door across the entry keeps the original recess walkable.
	var door_z:=-bay*.5
	box(Vector3(2.63,1.27,door_z),Vector3(.12,2.35,1.29),"teal",.017,true)
	for s:float in [-1.,1.]:
		box(Vector3(2.58,1.29,door_z+s*.71),Vector3(.22,2.40,.087),"stile",.014,true)
	# Recessed vestibule returns connect its casement to the rear wall.
	for s:float in [-1.,1.]:
		box(Vector3(3.02,1.41,door_z+s*.759),Vector3(.85,2.62,.087),"cream",.008,true)
	box(Vector3(2.58,2.51,door_z),Vector3(.22,.12,1.51),"wood",.016,true)
	box(Vector3(2.55,1.83,door_z),Vector3(.045,.80,.92),"ink",.021)
	box(Vector3(2.52,1.81,door_z),Vector3(.028,.64,.79),"blue",.019)
	box(Vector3(2.502,1.73,door_z),Vector3(.026,.22,.54),"wood",.008)
	for j:int in 3: box(Vector3(2.547,.56+float(j)*.145,door_z),Vector3(.041,.028,.96),"wood",.007)
	pipe(Vector3(2.51,.97,door_z-.47),Vector3(2.51,1.23,door_z-.47),.018,"copper")
	# Raised-inset cabinet fronts, toe kick and tiled splashback; an open pocket between.
	box(Vector3(2.99,.48,1.84),Vector3(.89,.68,4.35),"teal",.031,true)
	box(Vector3(2.94,.855,1.84),Vector3(1.03,.116,4.48),"cream",.018)
	box(Vector3(DEEP-.078,1.21,1.86),Vector3(.078,.59,4.47),"tiles")
	for j:int in 5:
		var v:=.13+float(j)*.86
		box(Vector3(2.524,.49,v),Vector3(.041,.49,.72),"wood",.017)
		box(Vector3(2.50,.67,v),Vector3(.05,.025,.23),"copper",.008)
	box(Vector3(DEEP-.081,2.01,1.54),Vector3(.061,.61,2.16),"wood",.019)
	box(Vector3(DEEP-.111,2.01,1.54),Vector3(.018,.50,2.06),"teal",.008)
	# Street-facing sill is a service bar with a teak lip and knee-side ceramic wainscot.
	box(Vector3(.855,.53,2.14),Vector3(.95,.79,3.89),"wood",.038,true)
	box(Vector3(.825,.985,2.14),Vector3(1.24,.133,4.09),"wood",.031)
	box(Vector3(.815,1.057,2.14),Vector3(1.23,.023,4.09),"cream",.009)
	box(Vector3(-.24,.67,2.81),Vector3(.06,.305,1.14),"teal",.022)

## Reusable turned profiles with smooth ring normals, baked into each material.
## Profile coordinates are radius,height; hollow wares include an inner return.
func turn(p:Vector3,profile:Array,finish:String,steps:int=32,basis:=Basis.IDENTITY)->void:
	var st:=_surface(finish)
	for row:int in range(profile.size()-1):
		var u:Vector2=profile[row];var v:Vector2=profile[row+1]
		var before:Vector2=profile[maxi(row-1,0)];var after:Vector2=profile[mini(row+2,profile.size()-1)]
		var nu:=Vector2(v.y-before.y,before.x-v.x).normalized()
		var nv:=Vector2(after.y-u.y,u.x-after.x).normalized()
		for j:int in steps:
			var r:=Vector3(cos(TAU*j/steps),0.,sin(TAU*j/steps))
			var s:=Vector3(cos(TAU*(j+1)/steps),0.,sin(TAU*(j+1)/steps))
			var data:=[[r,u,nu],[s,u,nu],[r,v,nv],[s,u,nu],[s,v,nv],[r,v,nv]]
			for q:Array in data:
				var direction:Vector3=q[0];var span:Vector2=q[1];var normal:Vector2=q[2]
				st.set_normal(basis*(direction*normal.x+Vector3.UP*normal.y))
				st.add_vertex(p+basis*(direction*span.x+Vector3.UP*span.y))
	count+=1

func bezier_tube(a:Vector3,b:Vector3,c:Vector3,e:Vector3,r:float,finish:String)->void:
	var prev:=a
	for i:int in range(1,11):
		var q:=a.bezier_interpolate(b,c,e,float(i)*.10)
		pipe(prev,q,r,finish,9);prev=q

func press_bar()->void:
	# Lever espresso press: lacquered plinth and drip well, spun copper boiler,
	# twin sprung heads, counterweighted handles and a radial pressure dial.
	var p:=Vector3(.89,1.073,1.17)
	box(p+Vector3(-.08,.066,.02),Vector3(.80,.132,1.11),"teal",.047)
	box(p+Vector3(-.225,.143,.02),Vector3(.46,.033,1.03),"ink",.014)
	for i:int in 13: box(p+Vector3(-.234,.162,-.43+i*.074),Vector3(.397,.011,.016),"silver",.003)
	var boiler:=p+Vector3(.035,.131,0)
	turn(boiler,[Vector2(.005,0),Vector2(.249,0),Vector2(.266,.028),Vector2(.266,.080),Vector2(.226,.108),Vector2(.222,.188),Vector2(.228,.238),Vector2(.230,.525),Vector2(.237,.550),Vector2(.242,.568),Vector2(.236,.593),Vector2(.215,.619),Vector2(.189,.650),Vector2(.154,.680),Vector2(.109,.701),Vector2(.051,.718),Vector2(.016,.723)],"copper",48)
	for h:float in [.108,.492,.553]:
		turn(boiler+Vector3.UP*h,[Vector2(.225,0),Vector2(.235,.004),Vector2(.236,.013),Vector2(.224,.019)],"silver",40)
	turn(boiler+Vector3.UP*.719,[Vector2(.012,0),Vector2(.043,.006),Vector2(.045,.020),Vector2(.026,.035),Vector2(.024,.061),Vector2(.048,.071),Vector2(.049,.092),Vector2(.037,.113),Vector2(.004,.128)],"ink",28)
	for s:float in [-1.,1.]:
		var b:=p+Vector3(-.041,.245,s*.33)
		pipe(boiler+Vector3(0,.29,s*.18),b+Vector3(0,.15,0),.045,"silver",18)
		turn(b,[Vector2(.026,0),Vector2(.099,.018),Vector2(.108,.044),Vector2(.098,.071),Vector2(.072,.084),Vector2(.070,.215),Vector2(.082,.23),Vector2(.079,.248),Vector2(.046,.259),Vector2(.042,.303)],"silver")
		pipe(b+Vector3(0,.251,0),b+Vector3(.061,.377,s*.036),.021,"copper")
		pipe(b+Vector3(.061,.377,s*.036),b+Vector3(.106,.545,s*.172),.027,"silver")
		pipe(b+Vector3(.106,.545,s*.172),b+Vector3(.139,.666,s*.260),.039,"ink",16,.033)
		pipe(b+Vector3(-.038,.047,s*.044),b+Vector3(-.15,.039,s*.094),.022,"silver")
		pipe(b+Vector3(-.15,.039,s*.094),b+Vector3(-.288,.026,s*.149),.030,"ink",16,.037)
		cup(p+Vector3(-.215,.171,s*.33),1.)
	var dial:=boiler+Vector3(-.228,.406,0)
	var axis:=Basis(Quaternion(Vector3.UP,Vector3.LEFT))
	turn(dial,[Vector2(.077,-.021),Vector2(.105,-.008),Vector2(.108,.025),Vector2(.095,.035),Vector2(.003,.035)],"copper",40,axis)
	pipe(dial+Vector3.LEFT*.035,dial+Vector3.LEFT*.039,.087,"paper",36)
	for k:int in 9:
		var ang:=deg_to_rad(-124.+k*31.)
		var dir:=Vector3(0,cos(ang),sin(ang))
		pipe(dial+Vector3.LEFT*.041+dir*.061,dial+Vector3.LEFT*.042+dir*.077,.0034,"ink",6)
	pipe(dial+Vector3.LEFT*.045,dial+Vector3(-.045,.043,.035),.0047,"seat",8)
	# Passenger side: grinder with hopper, bean seam and removable grounds tin.
	var mill:=Vector3(.84,1.073,3.21)
	box(mill+Vector3(.01,.057,0),Vector3(.42,.11,.395),"ink",.034)
	turn(mill+Vector3(.066,.09,0),[Vector2(.17,0),Vector2(.142,.057),Vector2(.096,.13),Vector2(.104,.20),Vector2(.143,.246),Vector2(.151,.292),Vector2(.141,.339),Vector2(.104,.367)],"teal",36)
	turn(mill+Vector3(.067,.45,0),[Vector2(.081,0),Vector2(.092,.055),Vector2(.16,.121),Vector2(.19,.213),Vector2(.19,.29),Vector2(.18,.31)],"coffee",32)
	turn(mill+Vector3(.067,.45,0),[Vector2(.176,.291),Vector2(.198,.298),Vector2(.20,.314),Vector2(.174,.337),Vector2(.036,.352),Vector2(.024,.373),Vector2(.010,.381)],"copper",36)
	box(mill+Vector3(-.101,.354,0),Vector3(.166,.135,.14),"silver",.020)
	turn(mill+Vector3(-.11,.115,0),[Vector2(.060,0),Vector2(.075,.014),Vector2(.088,.14),Vector2(.092,.154),Vector2(.076,.154),Vector2(.061,.026)],"silver",24)
	# Rear counter: crock shelf, coffee tins on rail, and a fabric stock sack.
	box(Vector3(3.20,1.56,3.22),Vector3(.42,.059,1.40),"wood",.015)
	for j:int in 3:
		var t:=Vector3(3.18,1.594,2.79+.40*j)
		turn(t,[Vector2(.115,0),Vector2(.126,.018),Vector2(.126,.236),Vector2(.131,.246),Vector2(.129,.263),Vector2(.011,.264)],"linen" if j%2==0 else "teal",22)
		pipe(t+Vector3.UP*.216,t+Vector3.UP*.23,.129,"copper",20)
	for i:int in 3: cup(Vector3(2.91,.918,.02+i*.21),.92)
	box(Vector3(3.21,.937,1.76),Vector3(.45,.043,.71),"wood",.014)

func cup(p:Vector3,f:float)->void:
	turn(p,[Vector2(.031,0)*f,Vector2(.047,.007)*f,Vector2(.053,.018)*f,Vector2(.068,.047)*f,Vector2(.075,.081)*f,Vector2(.074,.09)*f,Vector2(.066,.09)*f,Vector2(.061,.060)*f,Vector2(.026,.017)*f],"paper",24)
	bezier_tube(p+Vector3(0,.073,.063)*f,p+Vector3(0,.102,.121)*f,p+Vector3(0,.006,.111)*f,p+Vector3(0,.026,.048)*f,.006*f,"paper")

func tables()->void:
	# Dining side: a wall bench, a pair of staggered little round tables and
	# cane bentwood seats. Shifted depth makes the second booth visibly separate.
	box(Vector3(2.97,.35,-3.14),Vector3(.76,.41,1.89),"wood",.032,true)
	box(Vector3(2.93,.605,-3.14),Vector3(.78,.143,1.89),"seat",.052)
	box(Vector3(3.29,.96,-3.14),Vector3(.144,.68,1.93),"seat",.053,false,Vector3(0,0,-.125))
	for j:int in 9: box(Vector3(3.207,.96,-3.96+j*.207),Vector3(.021,.45,.019),"coffee",.007,false,Vector3(0,0,-.125))
	for p:Vector3 in [Vector3(1.61,.126,-3.15),Vector3(1.84,.126,-.03)]:
		turn(p,[Vector2(.032,.0),Vector2(.232,.0),Vector2(.249,.018),Vector2(.226,.039),Vector2(.074,.063),Vector2(.042,.089),Vector2(.034,.511),Vector2(.078,.562),Vector2(.129,.591)],"ink")
		turn(p+Vector3.UP*.588,[Vector2(.012,0),Vector2(.368,0),Vector2(.394,.013),Vector2(.395,.044),Vector2(.382,.056),Vector2(.002,.056)],"wood",40)
		solid(p+Vector3.UP*.37,Vector3(.59,.68,.59),Vector3.ZERO,&"wood")
		cup(p+Vector3(.052,.644,.116),1.03)
	for c:Vector3 in [Vector3(.82,.13,-3.27),Vector3(1.64,.13,.60)]:
		var ang:=.27 if c.x<1. else -.73
		var r:=Basis(Vector3.UP,ang)
		solid(c+Vector3.UP*.242,Vector3(.39,.48,.39),Vector3(0,ang,0),&"wood")
		for s:float in [-1.,1.]:
			for t:float in [-1.,1.]:
				pipe(c+r*Vector3(s*.16,0,t*.16),c+r*Vector3(s*.115,.42,t*.115),.021,"stile",12,.027)
		turn(c+Vector3.UP*.39,[Vector2(.008,0),Vector2(.183,0),Vector2(.205,.015),Vector2(.208,.039),Vector2(.197,.066),Vector2(.084,.053),Vector2(.005,.052)],"wood")
		bezier_tube(c+r*Vector3(-.13,.04,-.15),c+r*Vector3(-.18,1.18,-.18),c+r*Vector3(-.18,1.18,.18),c+r*Vector3(-.13,.04,.15),.024,"stile")
		bezier_tube(c+r*Vector3(-.13,.42,-.135),c+r*Vector3(-.20,.87,-.15),c+r*Vector3(-.20,.87,.15),c+r*Vector3(-.13,.42,.135),.015,"wood")
	# Small framed regatta picture, cut veneers rather than another screen.
	var q:=Vector3(DEEP-.093,1.96,-3.03)
	box(q,Vector3(.078,.79,1.39),"wood",.015)
	box(q+Vector3.LEFT*.048,Vector3(.023,.67,1.26),"blue",.006)
	for k:int in 3:
		var zz:float=-.30+.315*k;var hh:float=.22+.067*(k%2)
		var mast:=q+Vector3(-.067,-.134,zz)
		pipe(mast,mast+Vector3.UP*(hh+.033),.006,"cream",6)
		var st:=_surface("paper" if k%2==0 else "linen")
		_tri(st,mast+Vector3(0,.01,-.126),mast+Vector3(0,hh,-.015),mast+Vector3(0,.024,-.016),Vector3.LEFT)
		_tri(st,mast+Vector3(0,.028,.016),mast+Vector3(0,hh-.044,.016),mast+Vector3(0,.038,.108),Vector3.LEFT)
		pipe(mast+Vector3(0,-.014,-.132),mast+Vector3(0,-.009,.132),.017,"seat",8)

func lighting()->void:
	# Black cord, knurled socket, a flared enamel shade with a real lip and
	# a visible opal diffuser. Only the diffuser emits.
	for at:Vector3 in PENDANTS:
		pipe(Vector3(at.x,2.735,at.z),at+Vector3.UP*.34,.012,"ink",9)
		turn(at,[Vector2(.031,.0),Vector2(.083,.019),Vector2(.119,.054),Vector2(.133,.098),Vector2(.121,.133),Vector2(.032,.151)],"lamp")
		turn(at,[Vector2(.030,.076),Vector2(.194,.081),Vector2(.202,.088),Vector2(.199,.100),Vector2(.160,.107),Vector2(.116,.145),Vector2(.069,.200),Vector2(.041,.226),Vector2(.041,.257),Vector2(.029,.270)],"teal",40)
		turn(at+Vector3.UP*.247,[Vector2(.042,0),Vector2(.049,.012),Vector2(.043,.023),Vector2(.039,.068),Vector2(.021,.088)],"copper",24)
	# A stitched sailcloth canopy wears rounded scallops, not five floating squares.
	# Motifs are real strips following the slope and the full cut edge.
	var awning_width:=8.54;var stripes:=18;var pitch:=.16
	for i:int in stripes:
		var w:=awning_width/stripes
		var midz:=.54-awning_width*.5+w*(i+.5)
		var cloth:="teal" if i%2==0 else "linen"
		box(Vector3(-1.07,2.719,midz),Vector3(2.164,.024,w+.001),cloth,0.,false,Vector3(0,0,pitch))
		var st:=_surface(cloth);var upper_y:=2.548;var base:=2.339
		for j:int in 8:
			var a:float=float(j)/8.;var b:float=float(j+1)/8.
			var za:=midz-w*.5+a*w;var zb:=midz-w*.5+b*w
			var ya:=base-.078*sin(PI*a);var yb:=base-.078*sin(PI*b)
			_quad(st,Vector3(-2.174,upper_y,za),Vector3(-2.174,upper_y,zb),Vector3(-2.20,yb,zb),Vector3(-2.20,ya,za),Vector3.LEFT)
			pipe(Vector3(-2.2,ya,za),Vector3(-2.2,yb,zb),.007,"wood",6)
	for zz:float in [-3.52,.55,4.58]:
		pipe(Vector3(-.06,1.95,zz),Vector3(-1.87,2.461,zz),.029,"copper")
		pipe(Vector3(-1.87,2.461,zz),Vector3(-.07,2.73,zz),.024,"ink")
		box(Vector3(-.059,2.16,zz),Vector3(.061,.63,.092),"teal",.009)
