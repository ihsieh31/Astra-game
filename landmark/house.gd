extends Node3D
## West Breakwater Recording House. Local +Z is the public front elevation;
## a narrow wing joins the existing west quay aperture at (-19.5,-69.3).
const Forge = preload("res://landmark/fabrication.gd")
const MASONRY = preload("res://landmark/masonry.gdshader")
const GLASS = preload("res://landmark/fluted.gdshader")
const Drum = preload("res://landmark/register_drum.gd")
var g: Forge
var paint := {}

func _paint(key:String,tint:String,rough:=.70,metal:=0.,glow:=0.)->void:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(tint);m.roughness=rough;m.metallic=metal
	if glow>0.:m.emission_enabled=true;m.emission=Color(tint);m.emission_energy_multiplier=glow
	paint[key]=m

func _finish(key:String,tint:String,kind:int)->void:
	var s:=ShaderMaterial.new();s.shader=MASONRY;s.set_shader_parameter("surface_atlas",preload("res://landmark/art/surface.png"))
	s.set_shader_parameter("aggregate",preload("res://landmark/art/aggregate.png"))
	s.set_shader_parameter("pigment",Color(tint));s.set_shader_parameter("surface_kind",kind);paint[key]=s

func _ready()->void:
	_finish("cast","a69e88",0);_finish("edge","bfaf90",0)
	_finish("deck","827d6d",2);_finish("enamel","52817b",1)
	_finish("damp","49594f",0);_finish("verdigris","46766a",1)
	_finish("shutter","a47663",1)
	_paint("iron","303c3a",.54,.28);_paint("brass","b48f59",.39,.49)
	_paint("paper","e2ce9f",.73);_paint("cream","cebda0",.50,.13)
	_paint("light","ffdba1",.36,0.,2.1);_paint("lantern","ffdc9e",.52,0.,.82);_paint("indicator","b6ece0",.35,.08,.9)
	_paint("whiter","e9ebcf",.56,.05,.11);_paint("oxide","b76647",.62,.19)
	var gl:=ShaderMaterial.new();gl.shader=GLASS;gl.set_shader_parameter("glass_film",preload("res://landmark/art/surface.png"));paint["glass"]=gl
	g=Forge.new(self,paint)
	_landing();_hall();_tower();_instruments();_gate_sign();g.flush()
	set_meta("landmark_source_parts",g.count)
	g=null

func _landing()->void:
	# The broad apron meets its narrow east spur edge-to-edge at x=8.3.
	# The old west quay's permanent rails bracket that spur on both sides.
	g.box(Vector3(0,-.235,1.43),Vector3(16.6,.54,15.62),"deck",.037,true)
	g.box(Vector3(11.07,-.235,8.23),Vector3(5.54,.54,1.88),"deck",.035,true)
	g.rail(Vector3(8.26,.038,7.32),Vector3(13.52,.038,7.32),4)
	g.rail(Vector3(8.26,.038,9.13),Vector3(13.48,.038,9.13),4)
	g.rail(Vector3(8.23,.038,-6.31),Vector3(8.23,.038,7.28),7)
	g.rail(Vector3(-8.24,.038,-6.31),Vector3(8.23,.038,-6.31),8)
	g.rail(Vector3(-8.24,.038,-6.31),Vector3(-8.24,.038,9.17),8)
	g.rail(Vector3(-8.24,.038,9.17),Vector3(8.25,.038,9.17),8)
	for x:float in [-7.6,-2.4,3.,7.7]:
		for z:float in [-5.65,1.05,8.65]:
			g.pipe(Vector3(x,-2.4,z),Vector3(x,-.470,z),.326,"damp",14)
	for x:float in [-5.54,-1.71,2.12,5.95]:
		g.box(Vector3(x,.0365,6.64),Vector3(.019,.004,5.08),"iron")
	# A small local west basin continues the district's existing water sheet
	# north of z=-84.4; the broad surface does not overlap the playable lane.
	var sheet:=PlaneMesh.new();sheet.size=Vector2(82.,16.6)
	var wmat:=ShaderMaterial.new();wmat.shader=preload("res://district/water.gdshader");sheet.material=wmat
	var sea:=MeshInstance3D.new();sea.name="WestInlet";sea.mesh=sheet;sea.position=Vector3(-27.54,-.707,1.39)
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(sea)
	# Copper-skinned scuppers and replaceable black collision fenders along the pile deck.
	for x:float in [-6.55,-1.31,3.93,7.86]:
		g.box(Vector3(x,-.28,-6.40),Vector3(.44,.72,.15),"iron",.072)
		for z:float in [-6.46,-6.48]:g.pipe(Vector3(x-.11,-.31,z),Vector3(x+.11,-.31,z),.034,"brass",8)
	# A gridded drain trough indicates the transition from rain to shelter.
	g.box(Vector3(1.5,.040,3.73),Vector3(5.1,.008,.25),"iron")
	for i:int in 58:g.box(Vector3(-.98+i*.087,.049,3.73),Vector3(.025,.009,.22),"enamel")
	# Cast sill/no extra step; all shared movement routes stay level.
	g.box(Vector3(.53,.071,-.69),Vector3(11.25,.070,8.48),"deck",.02,true)

func _hall()->void:
	# Four solid walls are split where the public gallery truly opens.
	g.box(Vector3(.28,1.83,-4.80),Vector3(11.84,3.52,.34),"cast",.045,true)
	g.box(Vector3(-5.5,1.75,-.75),Vector3(.32,3.41,7.93),"cast",.045,true)
	g.box(Vector3(-2.82,1.67,3.03),Vector3(5.69,3.22,.42),"cast",.052,true)
	g.box(Vector3(4.68,.64,3.03),Vector3(3.25,1.14,.43),"cast",.047,true)
	g.box(Vector3(6.10,.66,-.74),Vector3(.32,1.18,7.81),"cast",.040,true)
	# Punched bronze/green steel frames. The east reading window has a deep sill,
	# a physical louvre sill and spaced panes, not one flat painted window.
	g.box(Vector3(6.12,1.295,-.77),Vector3(.55,.16,7.93),"edge",.032,true)
	for i:int in 5:
		var z:float=-4.26+i*1.66
		g.box(Vector3(6.08,2.79,z),Vector3(.28,3.02,.145),"enamel",.023,true)
	for i:int in 4:
		var z:float=-3.44+i*1.66
		g.box(Vector3(6.045,2.40,z),Vector3(.037,2.04,1.49),"glass")
	g.solid(Vector3(6.05,2.36,-.99),Vector3(.11,2.12,7.14))
	g.box(Vector3(6.10,3.48,-.78),Vector3(.27,.17,7.94),"enamel",.024)
	# Late-sun fins only to the north end; sight lines to the machinery remain open.
	for z:float in [-4.6,-3.88,-3.16]:
		g.box(Vector3(6.26,2.4,z),Vector3(.68,2.08,.105),"edge",.036,false,Vector3(0,.28,0))
	for x:float in [3.18,4.74,6.15]:
		g.box(Vector3(x,2.32,3.04),Vector3(.115,2.08,.20),"enamel",.02)
	for x:float in [3.96,5.45]:
		g.box(Vector3(x,2.28,3.026),Vector3(1.39,2.0,.048),"glass")
	g.solid(Vector3(4.71,2.29,3.01),Vector3(3.0,2.1,.12))
	# Three asymmetrical north-facing sawteeth with vertical glazed upper ribbons.
	for k:int in 3:
		var z:float=1.85-2.86*k
		g.box(Vector3(.28,4.40,z),Vector3(12.51,.21,2.99),"verdigris",.054,false,Vector3(.215,0,0))
		g.box(Vector3(.28,4.55,z-1.41),Vector3(12.40,.29,.12),"enamel",.023)
		g.box(Vector3(.28,4.0,z-1.43),Vector3(12.15,.71,.08),"glass")
		for x:float in [-5.6,-3.6,-1.59,.42,2.43,4.44,6.16]:
			g.box(Vector3(x,4.03,z-1.43),Vector3(.09,.84,.16),"enamel",.015)
		for x:float in [-5.62,6.18]:
			g.box(Vector3(x,3.84,z),Vector3(.22,.35,2.90),"edge",.039,false,Vector3(.215,0,0))
		# Precisely fitted trapezoidal vent cheeks beneath the sloped rim.
		# Split into horizontal blades clipped at the roof line by progressive length.
		for xf:float in [6.07,-5.57]:
			for j:int in 7:
				var yy:float=3.64+j*.118
				var end:float=minf(1.41,(4.296-yy)/.216)
				var span:float=clampf(end+1.41,.142,2.82)
				g.box(Vector3(xf,yy,z-1.41+span*.5),Vector3(.118,.089,span),"enamel",.015,false,Vector3(0,0,.09))
		g.box(Vector3(.26,3.66,z-1.43),Vector3(12.02,.19,.22),"cast",.024)
	# An eave floats above the entrance on two tapered struts. Exposed top flashing,
	# soffit reveal and shaped corners are distinct at eye level.
	g.box(Vector3(.42,3.52,3.62),Vector3(12.57,.31,2.28),"edge",.073)
	g.box(Vector3(.42,3.685,3.61),Vector3(12.62,.058,2.29),"verdigris",.019)
	g.box(Vector3(.48,3.36,4.57),Vector3(12.12,.038,.052),"iron")
	for x:float in [-5.11,5.94]:
		g.pipe(Vector3(x,.105,4.05),Vector3(x,3.40,3.65),.113,"enamel",12,.069)
		g.solid(Vector3(x,1.68,3.86),Vector3(.20,3.21,.25),Vector3(-.12,0,0))
		g.box(Vector3(x,.12,4.05),Vector3(.32,.17,.33),"edge",.033)
	for x:float in [-1.60,1.79,4.42]:
		g.box(Vector3(x,3.332,3.55),Vector3(1.14,.085,.18),"iron",.019)
		g.box(Vector3(x,3.284,3.55),Vector3(1.03,.061,.12),"light",.025)
	_light(Vector3(1.9,3.01,3.75),"ffd4a1",1.75,7.0)
	# The right-hand rear wall is a gasketed watch-room door; the front remains open.
	g.box(Vector3(4.63,1.33,-4.595),Vector3(1.47,2.44,.085),"iron",.024)
	g.box(Vector3(4.63,1.32,-4.535),Vector3(1.34,2.31,.078),"enamel",.022)
	g.box(Vector3(4.63,1.80,-4.479),Vector3(.65,.67,.037),"brass",.018)
	g.box(Vector3(4.63,1.80,-4.459),Vector3(.57,.59,.039),"glass",.015)
	for xoff:float in [-.21,-.07,.07,.21]:
		g.box(Vector3(4.63+xoff,1.80,-4.425),Vector3(.018,.59,.02),"iron")
	g.pipe(Vector3(5.09,1.12,-4.40),Vector3(5.25,1.12,-4.40),.021,"brass")
	g.box(Vector3(4.63,2.90,-4.602),Vector3(1.05,.31,.08),"iron",.024)
	_label("儀器室",Vector3(4.63,2.90,-4.547),.0043,"e9d8ad")

func _tower()->void:
	var base:=Vector3(-3.55,0,-1.24)
	# Octadecagonal stilling well. Heavy battered toe, board-formed shaft and
	# recessed control ribbon carry up to a transparent, overhanging lantern.
	g.pipe(base-Vector3.UP*.48,base+Vector3.UP*1.46,1.99,"damp",24,1.65)
	g.pipe(base+Vector3.UP*1.46,base+Vector3.UP*6.83,1.65,"cast",28,1.58)
	var sh:=CylinderShape3D.new();sh.radius=1.99;sh.height=6.8;var c:=CollisionShape3D.new()
	c.shape=sh;c.position=base+Vector3.UP*3.4;g.collision.add_child(c)
	for j:int in 4:
		var y:=2.1+j*1.13
		g.pipe(base+Vector3.UP*y,base+Vector3.UP*(y+.034),1.677-j*.018,"damp",28)
	g.pipe(base+Vector3.UP*6.74,base+Vector3.UP*7.00,1.70,"edge",32,1.86)
	g.pipe(base+Vector3.UP*7.00,base+Vector3.UP*7.11,1.89,"brass",32)
	# Solid machinery core is visible through the segmented glazing.
	g.pipe(base+Vector3.UP*7.12,base+Vector3.UP*8.42,1.02,"iron",24,.91)
	g.pipe(base+Vector3.UP*7.29,base+Vector3.UP*8.22,1.07,"lantern",32)
	for j:int in 10:
		var a:float=j*TAU/10.;var n:=Vector3(sin(a),0,cos(a));var tang:=Vector3(cos(a),0,-sin(a))
		g.box(base+n*1.55+Vector3.UP*7.80,Vector3(.88,1.32,.047),"glass",0.,false,Vector3(0,a,0))
		g.pipe(base+n*1.54+tang*.47+Vector3.UP*7.05,base+n*1.54+tang*.47+Vector3.UP*8.48,.049,"iron",10)
		g.box(base+n*1.091+Vector3.UP*7.76,Vector3(.044,.96,.038),"brass",.009,false,Vector3(0,a,0))
	for y:float in [7.31,7.54,7.78,8.02,8.20]:
		g.pipe(base+Vector3.UP*y,base+Vector3.UP*(y+.028),1.101,"brass",32)
	g.pipe(base+Vector3.UP*8.42,base+Vector3.UP*8.53,1.71,"iron",32)
	g.pipe(base+Vector3.UP*8.53,base+Vector3.UP*8.69,1.90,"verdigris",32,1.87)
	g.pipe(base+Vector3.UP*8.69,base+Vector3.UP*8.98,1.84,"enamel",32,.30)
	g.pipe(base+Vector3.UP*8.93,base+Vector3.UP*9.75,.047,"brass",10,.02)
	# Identification band faces the working quay rather than the distant sea.
	var p:=base+Vector3(1.632,5.72,.07)
	g.box(p,Vector3(.095,1.52,1.56),"verdigris",.045)
	_label("07",p+Vector3(.064,.08,0),.0165,"e6e0bc",PI/2.)
	_label("WEST  /  DATUM",p+Vector3(.065,-.49,0),.0025,"dacba6",PI/2.)

func _instruments()->void:
	g.box(Vector3(-2.72,2.31,3.292),Vector3(4.75,1.04,.075),"enamel",.042)
	_label("霧港潮位觀測所",Vector3(-2.72,2.38,3.341),.0079,"e9ddb9")
	_label("WEST BREAKWATER   /   TIDE REGISTER",Vector3(-2.72,2.02,3.342),.00255,"d6c7a0")
	# Gasketed triptych of yesterday's chart, flange bolts and projecting
	# task lamp. Printed original graphs are high enough resolution to approach.
	g.box(Vector3(1.29,1.98,-4.545),Vector3(3.96,2.04,.165),"iron",.067)
	g.box(Vector3(1.29,1.98,-4.445),Vector3(3.80,1.89,.072),"brass",.036)
	var m:=StandardMaterial3D.new();m.albedo_texture=preload("res://landmark/art/paper.png")
	m.roughness=.8;m.emission_enabled=true;m.emission=Color("b2a686")
	m.emission_texture=preload("res://landmark/art/paper.png");m.emission_energy_multiplier=.17
	var print_mesh:=QuadMesh.new();print_mesh.size=Vector2(3.62,1.75);print_mesh.material=m
	var chart:=MeshInstance3D.new();chart.name="LastTideTrace";chart.mesh=print_mesh;chart.position=Vector3(1.29,1.98,-4.396);add_child(chart)
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			var p:=Vector3(1.29+sx*1.91,1.98+sy*.93,-4.425)
			g.pipe(p,p+Vector3.BACK*.06,.036,"brass",6)
	for x:float in [.37,2.21]:
		g.pipe(Vector3(x,3.18,-4.61),Vector3(x,3.28,-4.03),.035,"enamel")
	g.box(Vector3(1.29,3.25,-4.01),Vector3(2.44,.16,.24),"enamel",.045)
	g.box(Vector3(1.29,3.155,-4.01),Vector3(2.26,.056,.15),"light",.020)
	_light(Vector3(1.25,2.83,-3.65),"ffe3ac",1.37,5.8)
	# Floats in the real stilling well would drive these drums. Here the ink
	# trace and linkages are artefacts to inspect, not a redundant fake quest.
	var center:=Vector3(3.97,0,-1.22)
	g.box(center+Vector3.UP*.30,Vector3(2.10,.55,1.34),"cast",.065,true)
	g.box(center+Vector3.UP*.68,Vector3(2.26,.27,1.45),"enamel",.053,true)
	g.box(center+Vector3.UP*.84,Vector3(2.07,.07,1.23),"brass",.019)
	g.solid(center+Vector3.UP*1.19,Vector3(1.83,1.14,.82))
	for x:float in [-.49,.49]:
		var d:=center+Vector3(x,.88,0)
		var ribbon:=Drum.new();ribbon.position=d+Vector3.UP*.42;add_child(ribbon)
		ribbon.configure(.336,.84,1.01+x,.012 if x>0. else .009)
		for y:float in [0.,.84]:
			g.pipe(d+Vector3.UP*(y-.025),d+Vector3.UP*(y+.041),.365,"brass",28)
		g.pipe(d+Vector3.UP*.875,d+Vector3.UP*.99,.076,"iron",10)
	g.pipe(center+Vector3(-.86,.89,.50),center+Vector3(-.86,1.75,.5),.036,"brass")
	g.pipe(center+Vector3(-.86,1.53,.50),center+Vector3(.56,1.44,.32),.029,"iron")
	g.pipe(center+Vector3(.56,1.44,.32),center+Vector3(.61,1.37,.28),.018,"oxide")
	# Bronze rim, safety-red needle and engraved divisions on a mechanical dial.
	var p:=Vector3(-.89,1.84,-4.43)
	g.pipe(p-Vector3.BACK*.15,p,.43,"brass",32);g.pipe(p,p+Vector3.BACK*.027,.371,"paper",32)
	for i:int in 11:
		var a:float=-2.18+i*.438
		var v:=Vector3(sin(a),cos(a),0)
		g.pipe(p+Vector3.BACK*.041+v*.31,p+Vector3.BACK*.041+v*.35,.009,"iron",6)
	g.pipe(p+Vector3.BACK*.05,p+Vector3.BACK*.05+Vector3(.18,.18,0),.017,"oxide")
	# At the entrance: enamel staff gauge, with 10 cm subdivisions.
	var gauge:=Vector3(-.31,1.40,3.303)
	g.box(gauge,Vector3(.26,2.47,.088),"cream",.025)
	for j:int in 24:
		var wide:=.151 if j%5==0 else .082
		g.box(gauge+Vector3(-.075+wide*.5,-1.15+j*.10,.054),Vector3(wide,.024,.018),"oxide")
	# Gate valve, riser and flanges facing the public undercroft.
	var vp:=Vector3(-4.77,.55,3.33)
	g.pipe(vp+Vector3(-.44,0,.125),vp+Vector3(.55,0,.125),.116,"enamel",16)
	g.pipe(vp+Vector3(-.44,-.44,.125),vp+Vector3(-.44,0,.125),.116,"enamel",16)
	for xo:float in [-.25,.25]:
		g.pipe(vp+Vector3(xo-.03,0,.125),vp+Vector3(xo+.03,0,.125),.166,"brass",14)
	g.pipe(vp+Vector3(0,.11,.12),vp+Vector3(0,.44,.12),.051,"brass")
	var cw:=vp+Vector3(0,.47,.12)
	for i:int in 16:
		var n:=Vector3(sin(i*TAU/16),0,cos(i*TAU/16))
		var n2:=Vector3(sin((i+1)*TAU/16),0,cos((i+1)*TAU/16))
		g.pipe(cw+n*.194,cw+n2*.194,.019,"oxide",8)
		if i%4==0:g.pipe(cw,cw+n*.19,.015,"oxide",6)
	# A maintenance bench sits below the clockwork shaft, not on a through path.
	g.box(Vector3(-3.56,.49,1.93),Vector3(2.35,.163,.53),"shutter",.035,true)
	for x:float in [-4.44,-2.68]:
		g.box(Vector3(x,.29,1.93),Vector3(.20,.42,.41),"cast",.028,true)
	for n:int in 3:
		var bx:float=3.25+n*.72
		g.box(Vector3(bx,.678,-.478),Vector3(.62,.190,.034),"iron",.012)
		g.box(Vector3(bx,.68,-.452),Vector3(.58,.151,.041),"enamel",.012)
		g.pipe(Vector3(bx+.13,.696,-.419),Vector3(bx+.23,.696,-.419),.011,"brass",8)
	# A second pair of conduits bends around the open gauge to its terminal box.
	for ky:float in [.66,.76]:
		g.pipe(Vector3(-1.37,ky,-4.60),Vector3(.63,ky,-4.60),.021,"brass",8)
		g.pipe(Vector3(.63,ky,-4.60),Vector3(.84,ky+.17,-4.60),.021,"brass",8)
		g.pipe(Vector3(.84,ky+.17,-4.60),Vector3(1.08,ky+.17,-4.60),.021,"brass",8)
	g.box(Vector3(-1.45,.75,-4.54),Vector3(.22,.35,.15),"enamel",.026)
	_light(Vector3(4.84,2.81,-1.33),"dae3c3",.95,5.0)
	for z:float in [-2.69,1.02]:
		g.box(Vector3(4.48,3.52,z),Vector3(1.79,.10,.20),"iron",.025)
		g.box(Vector3(4.48,3.45,z),Vector3(1.68,.055,.13),"light",.024)

func _gate_sign()->void:
	# A purpose-built lantern just inside the new landing; no relocation of
	# any base-game rail, mission object, resident or dock gate.
	var p:=Vector3(7.71,0,6.77)
	g.pipe(p+Vector3.UP*.03,p+Vector3.UP*1.95,.062,"enamel")
	g.box(p+Vector3.UP*1.64,Vector3(.10,.60,1.12),"enamel",.043)
	_label("觀測所",p+Vector3(.060,1.71,0),.00527,"f2e0b0",PI/2.)
	_label("TIDE  /  07",p+Vector3(.060,1.46,0),.003,"cfdbc2",PI/2.)
	g.box(p+Vector3.UP*1.99,Vector3(.27,.11,1.19),"iron",.025)
	g.box(p+Vector3(.065,1.927,0),Vector3(.11,.046,.98),"indicator",.018)

func _label(words:String,p:Vector3,pixels:float,col:String,yaw:=0.)->void:
	var l:=Label3D.new();l.font=preload("res://landmark/type/RecorderTC.otf");l.text=words
	l.font_size=48;l.pixel_size=pixels;l.modulate=Color(col);l.outline_size=0;l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;l.position=p;l.rotation.y=yaw;add_child(l)

func _light(p:Vector3,tint:String,power:float,radius:float)->void:
	var l:=OmniLight3D.new();l.light_color=Color(tint);l.light_energy=power;l.omni_range=radius
	l.omni_attenuation=1.11;l.position=p;l.shadow_enabled=false;add_child(l)
