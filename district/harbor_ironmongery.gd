extends "res://landmark/fabrication.gd"
## Harbor ironmonger: two actual shop windows frame a closed rolling delivery
## door. The fitted recess never changes the street-side collision boundary.
const HIGH := 2.84
const RECESS := .98

static func place(d:Node3D,face:float,z:float,width:float,depth:float,height:float)->void:
	var host:=Node3D.new()
	host.name="TurnwindHardware"
	host.position=Vector3(face,0.,z)
	d.add_child(host)
	var finishes:Dictionary={}
	for palette in [
		["brick","8a6752",.94,0.],["mortar","9d8875",.90,0.],["stone","7d796a",.84,0.],
		["green","31584b",.63,.08],["edge","1e3833",.70,.10],["lined","b5a487",.84,0.],
		["iron","484f4e",.54,.33],["zinc","8a9790",.39,.55],["ink","352922",.85,0.],
		["oak","8b633e",.75,0.],["copper","9c6546",.53,.20],["linen","d7c6a9",.81,0.],
		["rubber","2e2c29",.89,0.],["roof","4c5551",.63,.35]
	]:
		finishes[palette[0]]=d._material("ironmonger "+str(palette[0]),Color(palette[1]),palette[2],palette[3])
	finishes["brick_faces"]=d._tile(Color("8a6c59"))
	finishes["lamp"]=d._material("ironmonger opal shade",Color("ffdcac"),.54,0.,Color("ffbc66"),.85)
	var g:=new(host,finishes)
	# This is the same exterior solid used by the old building. The threshold
	# opens only visually; don't direct the player into non-gameplay interiors.
	d._collide_box(Vector3(face+depth*.5,height*.5,z),Vector3(depth,height,width))
	g.structural(width,depth,height)
	for i in 2:
		var shelf_z:float=2.55 if i==1 else -2.55
		g.display_window(shelf_z,i==1)
		d._local_light(Vector3(face+.49,2.21,z+shelf_z),Color("ffd2a0"),1.12,2.36)
	g.central_shutter()
	g.above(height)
	g.flush()
	d._label("順風五金",Vector3(face-.348,3.062,z),1.43,Color("e6d9a7"),-PI*.5,60)
	d._label("TRADE COUNTER    /    07",Vector3(face-.349,2.856,z),.97,Color("d8cbb1"),-PI*.5,26)
	d._label("工具",Vector3(face-.265,1.993,z-2.57),.36,Color("f0dab6"),-PI*.5,38)
	d._label("配件",Vector3(face-.265,1.993,z+2.57),.36,Color("f0dab6"),-PI*.5,38)

func structural(width:float,depth:float,height:float)->void:
	box(Vector3((depth+RECESS)*.5,height*.5,0.),Vector3(depth-RECESS,height,width),"brick_faces")
	box(Vector3(RECESS*.5,(HIGH+height)*.5,0.),Vector3(RECESS,height-HIGH,width),"brick_faces")
	box(Vector3(RECESS*.5,.33,0.),Vector3(RECESS,.66,width),"stone")
	box(Vector3(RECESS*.5,2.66,0.),Vector3(RECESS,.36,width),"brick_faces")
	for side:float in [-1.,1.]:
		var fringe:float=width*.5-3.70
		box(Vector3(RECESS*.5,1.56,side*(3.70+fringe*.5)),Vector3(RECESS,2.5,fringe),"brick_faces")
		box(Vector3(-.07,1.52,side*(width*.5-.32)),Vector3(.24,2.81,.37),"stone",.023)
		for yy in [.68,1.04,1.40,1.76,2.12,2.48]:
			box(Vector3(-.105,yy,side*(width*.5-.32)),Vector3(.18,.024,.39),"mortar",.006)
	box(Vector3(RECESS*.5,1.54,0.),Vector3(RECESS,2.46,2.82),"brick_faces")
	box(Vector3(-.195,2.999,0.),Vector3(.244,.57,width*.88),"green",.026)
	for h:float in [2.74,3.26]:
		box(Vector3(-.302,h,0.),Vector3(.089,.058,width*.86),"oak",.009)
	for j in 4:
		var f:=float(j)
		box(Vector3(-.23,.152+f*.023,0),Vector3(.35-f*.043,.044,2.55-f*.055),"stone",.010)

func display_window(z:float,parts:bool)->void:
	const W:=2.23
	box(Vector3(.34,.665,z),Vector3(.99,.084,W+.13),"stone",.021)
	box(Vector3(.94,1.63,z),Vector3(.08,1.96,W),"lined")
	box(Vector3(.49,2.45,z),Vector3(1.0,.06,W),"lined")
	for side:float in [-1.,1.]:
		var q:=z+side*W*.48
		box(Vector3(.44,1.54,q),Vector3(.93,1.83,.088),"lined",.011)
		box(Vector3(-.088,1.54,q),Vector3(.21,1.86,.12),"green",.011)
		box(Vector3(.033,1.55,q-side*.08),Vector3(.09,1.87,.051),"iron",.005)
	for y:float in [.722,2.35]:
		box(Vector3(-.092,y,z),Vector3(.22,.092,W),"green",.012)
	box(Vector3(.24,1.985,z),Vector3(.23,.19,.83),"edge",.012)
	box(Vector3(-.23,1.993,z),Vector3(.06,.15,.86),"green",.008)
	for h:float in [.895,1.30]:
		box(Vector3(.62,h,z),Vector3(.60,.065,W-.22),"oak",.014)
		box(Vector3(.303,h-.024,z),Vector3(.052,.072,W-.20),"iron",.011)
	box(Vector3(.56,2.375,z),Vector3(.22,.07,.76),"lamp",.022)
	if parts:
		for i in 5:
			var b:=Vector3(.55,.934,z+(.36*float(i)-.75))
			box(b+Vector3(0,.085,0),Vector3(.38,.17,.26),"green" if i%2==0 else "copper",.024)
			box(b+Vector3(-.192,.104,0),Vector3(.025,.082,.12),"linen",.006)
			box(b+Vector3(-.193,.17,0),Vector3(.174,.045,.273),"iron",.009)
		for i in 3:
			var b:=Vector3(.61,1.336,z+(.58*float(i)-.58))
			pipe(b,b+Vector3(0,.20,0),.116,"zinc",24,.107)
			for h in [.03,.16,.21]:
				pipe(b+Vector3(0,h,0),b+Vector3(0,h+.016,0),.120,"iron",18)
	else:
		# Cutaway hand-crank vise and bracket rack behind actual open space.
		var v:=Vector3(.56,1.333,z-.53)
		box(v+Vector3(0,.039,0),Vector3(.40,.08,.35),"copper",.04)
		pipe(v+Vector3(0,.071,0),v+Vector3(0,.20,0),.124,"iron",16)
		for side:float in [-1.,1.]:
			box(v+Vector3(.12*side,.244,0),Vector3(.115,.12,.37),"green",.025)
			box(v+Vector3(.097*side,.307,0),Vector3(.078,.059,.39),"zinc",.01)
		pipe(v+Vector3(-.3,.208,0),v+Vector3(.17,.208,0),.046,"iron",16)
		pipe(v+Vector3(-.29,.208,-.21),v+Vector3(-.29,.208,.19),.022,"zinc",14)
		for i in 4:
			var h:=Vector3(.77,1.42,z-.30+float(i)*.29)
			pipe(h,h+Vector3(0,.35,0),.017,"zinc")
			pipe(h+Vector3(0,.336,0),h+Vector3(0,.41,.078),.022,"zinc")
			pipe(h+Vector3(0,0,0),h+Vector3(0,.106,0),.034,"oak")

func central_shutter()->void:
	box(Vector3(-.032,1.39,0.),Vector3(.13,2.32,2.46),"edge",.013)
	for j in 28:
		var h:=.285+float(j)*.079
		box(Vector3(-.147,h,0.),Vector3(.107,.060,2.40),"iron",.008)
		box(Vector3(-.199,h-.022,0.),Vector3(.014,.013,2.39),"zinc",.003)
	box(Vector3(-.19,2.425,0.),Vector3(.39,.25,2.57),"green",.033)
	for z in [-1.247,1.247]:
		box(Vector3(-.19,1.43,z),Vector3(.28,2.33,.102),"green",.016)
	var l:=Vector3(-.226,1.13,.32)
	box(l,Vector3(.036,.109,.213),"green",.014)
	pipe(l+Vector3(-.055,0,-.082),l+Vector3(-.055,0,.084),.019,"zinc",14)
	# Shallow articulated enamel visor, stopped at the old fabric canopy depth.
	box(Vector3(-.51,2.589,0),Vector3(1.09,.105,2.91),"roof",.016,false,Vector3(0,0,.095))
	for side:float in [-1.,1.]:
		pipe(Vector3(-.09,2.29,1.35*side),Vector3(-.95,2.52,1.35*side),.025,"iron",12)

func above(height:float)->void:
	# Tall narrow bays on the upper service level; piers break the broad
	# masonry mass and paint is confined to the inset sash and iron brackets.
	for z in [-2.50,0.,2.50]:
		box(Vector3(-.05,(height+3.31)*.5,z+1.16),Vector3(.18,height-3.31,.16),"mortar",.015)
		box(Vector3(-.087,4.84,z),Vector3(.18,1.85,1.56),"stone",.024)
		box(Vector3(-.185,4.83,z),Vector3(.115,1.64,1.37),"edge",.016)
		box(Vector3(-.25,4.83,z),Vector3(.044,1.49,1.21),"green",.01)
		for h in [4.18,4.67,5.15]:
			box(Vector3(-.276,h,z),Vector3(.050,.062,1.19),"iron",.005)
		for zz in [-.32,.32]:
			box(Vector3(-.28,4.83,z+zz),Vector3(.058,1.46,.045),"ink",.006)
		box(Vector3(-.28,3.90,z),Vector3(.33,.111,1.64),"stone",.017)
		for s:float in [-1.,1.]:
			pipe(Vector3(-.25,4.10,z+s*.63),Vector3(-.48,3.94,z+s*.63),.025,"iron")
