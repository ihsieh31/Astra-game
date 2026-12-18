extends RefCounted
## Saltflower is a small decommissioned prism test station. The tidal shoal,
## stepped breakwater, dial pavilion and open glazed finding light are navigable.
const Art=preload("res://crossing/naval_art.gd")
const ISLE=Vector3(78,0,-133)
const DIAL=Vector3(83.3,0,-139.3)

static func build(host:Node3D)->Dictionary:
	var body:=StaticBody3D.new();body.name="SaltflowerMasonry";body.collision_layer=1;body.collision_mask=0;host.add_child(body)
	var g=Art.new(host,body)
	# The original harbor renders water until z=-135.6, x=±82.5. Continue
	# below its surface, and cover the inlet beside the east terminal.
	var water:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(290,191)
	water.mesh=plane;water.position=Vector3(27,-.722,-162)
	var sea:=ShaderMaterial.new();sea.shader=preload("res://district/water.gdshader")
	water.material_override=sea;water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;host.add_child(water)
	# Matched finger landings on the port side of Wugang / starboard on the islet.
	_board(g,Vector3(20.34,.025,-69.1),Vector3(1.95,.09,1.52))
	_board(g,Vector3(66.64,.025,-133),Vector3(1.97,.09,1.52))
	for side:float in [-1.,1.]:
		for p:Vector2 in [Vector2(20.65,-69.10),Vector2(66.32,-133.)]:
			g.pipe(Vector3(p.x,-.74,p.y+side*.78),Vector3(p.x,.48,p.y+side*.78),.145,"teak")
			g.cylinder(Vector3(p.x,.40,p.y+side*.78),Vector3(.153,.11,.153),"ivory")
	# Gangway identification is visible before a player has filled the passport.
	g.box(Vector3(18.62,.91,-70.2),Vector3(.12,1.83,.12),"jade",true)
	g.box(Vector3(18.62,1.69,-70.2),Vector3(1.36,.53,.10),"ink")
	g.label("候船 07  ›",Vector3(18.62,1.72,-70.135),.005,"f4deb3")
	g.label("S A L T F L O W E R",Vector3(18.62,1.51,-70.132),.0025,"afd2bf")
	g.box(Vector3(3,.56,-71.05),Vector3(.91,.33,.07),"jade",false,Vector3(0,.10,0))
	g.pipe(Vector3(3,.05,-71.05),Vector3(3,.50,-71.05),.053,"copper")
	g.label("離島船班   →",Vector3(3.0,.57,-70.997),.00275,"ffe6ab",.10)
	# Flat landing is an estimated high-water apron raised above encrusted blocks.
	g.box(ISLE+Vector3(0,-.40,0),Vector3(21,.82,23),"apron",true,Vector3.ZERO,&"concrete")
	for side:float in [-1.,1.]:
		for j in 16:
			var p:=ISLE+Vector3((j-7.5)*1.39,-.37,side*(11.65+.43*sin(j*2.2)))
			g.oval(p,Vector3(2.97,1.21,2.10),"basalt" if j%3 else "darkrock",Vector3(.15,j*.82,.08))
		for j in 14:
			var p:=ISLE+Vector3(side*(10.72+.34*cos(j*2.0)),-.49,(j-6.5)*1.70)
			if side<0 and absf(p.z+133.)<1.9:continue
			g.oval(p,Vector3(2.13,1.23,3.25),"darkrock" if j%3 else "basalt",Vector3(.1,j*.64,.12))
	g.rail(ISLE+Vector3(-10.40,.02,-11.35),ISLE+Vector3(10.4,.02,-11.35),9)
	g.rail(ISLE+Vector3(-10.4,.02,11.35),ISLE+Vector3(10.4,.02,11.35),9)
	g.rail(ISLE+Vector3(10.40,.02,-11.35),ISLE+Vector3(10.4,.02,11.35),9)
	g.rail(ISLE+Vector3(-10.40,.02,-11.35),ISLE+Vector3(-10.40,.02,-.85),6)
	g.rail(ISLE+Vector3(-10.40,.02,.85),ISLE+Vector3(-10.40,.02,11.35),6)
	for j in 9:
		var p:=ISLE+Vector3(-7.70+float(j)*1.25,.019,-4.2)
		g.box(p,Vector3(.94,.012,.08),"salt")
	# Brass survey lines, drainage and faded ferry path arrows set into the apron.
	for i in 4:
		var end:=ISLE+Vector3(-8.0+4.55*i,.02,5.15)
		g.box(end,Vector3(1.16,.015,.30),"ink")
		for j in 9:g.box(end+Vector3(-.5+j*.125,.012,0),Vector3(.051,.015,.24),"basalt")
	for i in 3:
		var a:=ISLE+Vector3(-8.15+i*2.45,.029,-2.65)
		for zside:float in [-1.,1.]:g.box(a+Vector3(-.12,0,zside*.12),Vector3(.47,.012,.072),"amber",false,Vector3(0,zside*.56,0))
	# Salvaged salt vents, hampered scrub, specimen trays along the seaward edge.
	for j in 7:
		var p:=ISLE+Vector3(-6.5+j*2.0,.06,8.67+.36*sin(j*2.2))
		g.box(p+Vector3.UP*.18,Vector3(1.72,.39,1.36),"basalt",true)
		for k in 6:
			var a:=float(k)*TAU/6.+j
			var size:=Vector3(.35+.13*cos(a+j),.44+.27*sin(a*1.23),.28)
			g.oval(p+Vector3(.50*cos(a),.49,.36*sin(a)),size,"moss",Vector3(.21,a,-.22))
	# A bulbous original optic house with open shutters under a scalloped metal cap.
	var tower:=ISLE+Vector3(5,0,-7.55)
	g.cylinder(tower+Vector3.UP*.32,Vector3(2.46,.64,2.46),"basalt")
	g.cylinder(tower+Vector3.UP*1.14,Vector3(1.95,1.10,1.95),"ivory")
	g.cylinder(tower+Vector3.UP*2.25,Vector3(1.68,1.25,1.68),"jade")
	g.box(tower+Vector3.UP*1.38,Vector3(1.40,2.76,1.40),"jade",true)
	g.cylinder(tower+Vector3.UP*2.96,Vector3(2.14,.18,2.14),"copper")
	g.cylinder(tower+Vector3.UP*4.16,Vector3(2.16,.17,2.16),"roof")
	g.oval(tower+Vector3.UP*4.35,Vector3(2.31,.64,2.31),"jade")
	g.pipe(tower+Vector3.UP*4.59,tower+Vector3.UP*5.16,.062,"copper")
	for i in 8:
		var a:=float(i)*TAU/8.
		var p:=tower+Vector3(.93*cos(a),0,.93*sin(a))
		g.pipe(p+Vector3.UP*3.0,p+Vector3.UP*4.14,.057,"copper")
	g.cylinder(tower+Vector3.UP*3.56,Vector3(.77,.76,.77),"ink")
	# Cast access hatch, hinge knuckles, rungs, and the copper lightning downlead.
	g.box(tower+Vector3(-.64,1.00,.57),Vector3(.63,1.24,.106),"ink",false,Vector3(0,-.70,0))
	g.box(tower+Vector3(-.68,1.0,.62),Vector3(.50,1.10,.081),"roof",false,Vector3(0,-.70,0))
	for i in 11:
		var a:=TAU*i/11.
		g.cylinder(tower+Vector3(1.05*cos(a),.655,1.05*sin(a)),Vector3(.093,.052,.093),"copper")
	for j in 9:
		var y:=.31+j*.29
		g.pipe(tower+Vector3(.37,y,.88),tower+Vector3(.76,y,.66),.047,"copper")
	for off:Vector3 in [Vector3(.37,0,.88),Vector3(.76,0,.66)]:
		g.pipe(tower+off+Vector3.UP*.24,tower+off+Vector3.UP*2.72,.048,"copper")
	g.pipe(tower+Vector3(-.74,.20,.65),tower+Vector3(-.74,2.88,.65),.036,"copper")
	for i in 4:
		var a:=i*PI*.5+PI*.25
		var post:=tower+Vector3(.91*cos(a),0,.91*sin(a))
		g.oval(post+Vector3.UP*3.62,Vector3(.115,.77,.115),"jade")
	var lens:=Node3D.new();lens.name="RestoredOptic";lens.position=tower+Vector3.UP*3.55;host.add_child(lens)
	var lg=Art.new(lens)
	for i in 11:
		var y:float=(i-5)*.060
		var radius:=.97-sqrt(absf(y))*.24
		lg.cylinder(Vector3(0,y,0),Vector3(radius,.043,radius),"lamp" if i%2==0 else "glass")
	lg.lamp(Vector3.ZERO,"ffe09a",2.15,10.);lg.finish();lens.hide()
	# The calibration console is viewed from the open front. Its broad dial
	# lives on an angled worktop and accompanies the higher-contrast receiver.
	g.box(DIAL+Vector3(0,.55,-.33),Vector3(1.6,1.10,.66),"jade",true)
	g.box(DIAL+Vector3(0,1.07,-.30),Vector3(1.72,.12,.86),"teak")
	g.box(DIAL+Vector3(0,.68,.018),Vector3(1.42,.47,.06),"ink")
	g.label("燈室校位   03",DIAL+Vector3(0,.69,.06),.0047,"ebd6a4")
	g.cylinder(DIAL+Vector3(0,1.18,-.18),Vector3(.71,.08,.71),"copper")
	for i in 24:
		var a:=float(i)*TAU/24
		g.box(DIAL+Vector3(.31*sin(a),1.225,-.18-.31*cos(a)),Vector3(.018,.009,.055),"salt",false,Vector3(0,-a,0))
	var needle:=Node3D.new();needle.name="MeasuringArm";needle.position=DIAL+Vector3(0,1.245,-.18);host.add_child(needle)
	var ng=Art.new(needle)
	ng.box(Vector3(0,0,-.12),Vector3(.031,.028,.34),"red");ng.cylinder(Vector3(0,.04,0),Vector3(.080,.070,.080),"copper");ng.finish()
	# Carbon-copy clip at the starboard end of the dial table. A real
	# layer of paper vanishes into the courier's bag when they tap E/X.
	var clip:=DIAL+Vector3(.585,1.135,-.29)
	g.box(clip,Vector3(.326,.010,.442),"ink")
	g.box(clip+Vector3(0,.023,-.178),Vector3(.168,.040,.053),"copper")
	var report:=Node3D.new();report.name="LensDispatchCopy";report.position=clip;host.add_child(report)
	report.add_to_group(&"rain_bake_exclude")
	var pg=Art.new(report)
	pg.box(Vector3(0,.012,.013),Vector3(.283,.009,.360),"ivory",false,Vector3(0,.024,0))
	for line in 4:pg.box(Vector3(-.028,.018,.021+line*.026),Vector3(.139-line*.012,.002,.006),"ink")
	pg.box(Vector3(.049,.019,.107),Vector3(.056,.003,.035),"red",false,Vector3(0,-.08,0))
	pg.finish();report.hide()
	# A former tool shelter and workbench, ferry return marker and approach lights.
	var shed:=ISLE+Vector3(-3.9,0,-7.85)
	g.box(shed+Vector3(0,1.35,-1.43),Vector3(4.7,2.7,.18),"clapboard",true)
	for s:float in [-1.,1.]:
		g.box(shed+Vector3(s*2.2,1.36,1.42),Vector3(.15,2.72,.15),"jade",true)
		g.box(shed+Vector3(s*2.2,1.36,-1.34),Vector3(.15,2.72,.15),"jade",true)
	for i in 18:g.box(shed+Vector3((i-8.5)*.28,2.83,0),Vector3(.30,.12,3.42),"roof",false,Vector3(.06,0,0))
	g.box(shed+Vector3(0,1.67,-1.30),Vector3(3.45,.91,.07),"ivory")
	g.label("鹽花嶼   /   測光站",shed+Vector3(0,1.72,-1.25),.0062,"233b3e")
	g.label("OPTICAL RANGE   1938",shed+Vector3(0,1.39,-1.25),.0036,"4e655f")
	g.box(shed+Vector3(0,.56,-.62),Vector3(3.83,.12,.45),"teak",true)
	for s:float in [-1.,1.]:g.box(shed+Vector3(s*1.53,.27,-.62),Vector3(.15,.54,.44),"ink",true)
	# A windside louver panel and fitted bench, rather than a bus shelter.
	for i in 13:
		g.box(shed+Vector3(-2.18,.98+i*.111,.02),Vector3(.11,.097,2.65),"teak",false,Vector3(0,0,.17))
	for j in 2:
		var lampbase:=shed+Vector3(-1.54+j*3.08,2.16,-1.03)
		g.pipe(lampbase+Vector3(0,.18,-.27),lampbase+Vector3(0,.18,0),.04,"ink")
		g.cylinder(lampbase+Vector3.UP*.10,Vector3(.36,.13,.36),"jade")
		g.oval(lampbase,Vector3(.18,.15,.18),"lamp")
	var instruments:=shed+Vector3(.82,.68,-.64)
	g.box(instruments,Vector3(.92,.13,.42),"ink")
	for k in 3:
		var z:=instruments+Vector3(-.29+.28*k,.16,0)
		g.cylinder(z,Vector3(.20,.18,.20),"copper")
		g.cylinder(z+Vector3.UP*.12,Vector3(.16,.062,.16),"glass")
	for j in 5:
		var o:=shed+Vector3(-1.31+j*.22,1.20,-1.26)
		g.pipe(o,o+Vector3(.02,-.38+.04*(j%2),.02),.041,"ink")
		g.cylinder(o+Vector3.UP*.042,Vector3(.10,.024,.10),"copper",Vector3(PI*.5,0,0))
	g.lamp(shed+Vector3(0,2.6,.25),"edb876",1.60,6.8)
	g.box(ISLE+Vector3(-7.85,1.0,1.45),Vector3(.1,2,.1),"jade",true)
	g.box(ISLE+Vector3(-7.85,1.77,1.45),Vector3(.1,.49,1.44),"ink")
	g.label("↙  渡船",ISLE+Vector3(-7.784,1.8,1.45),.0048,"e7d5a4",PI*.5)
	var lights:Array=[]
	for i in 3:
		var light:=Node3D.new();light.position=ISLE+Vector3(-6.8+i*2.18,0,-3.65);host.add_child(light)
		g.cylinder(light.position+Vector3.UP*.37,Vector3(.21,.74,.21),"ink")
		var bg=Art.new(light);bg.cylinder(Vector3.UP*.82,Vector3(.19,.20,.19),"nav");bg.finish();light.hide();lights.append(light)
	g.finish()
	return {"lens":lens,"needle":needle,"lights":lights,"report":report}

static func _board(g, p:Vector3,d:Vector3)->void:
	g.box(p,d,"teak",true,Vector3.ZERO,&"timber")
	for j in 7:g.box(p+Vector3((j-3)*.265,.052,0),Vector3(.015,.012,d.z-.02),"ink")
