extends Node3D
## East Tally co-op: inspect a waybill and dispatch one tray to its matching bay.
## Coordinates and the moving freight rail are deliberately independent of the pawn.
const Forge=preload("res://landmark/fabrication.gd")
const Paint=preload("res://workpier/finish.gdshader")
const FONT=preload("res://workpier/type/TallyTC.otf")
const STORE:="user://east_tally.cfg"
const X_SCALE:=16.
const BAYS:=[27.0,36.0]
const MAIL_STOP:=Vector3(22.25,0,3.92)
const TRACK_Z:=-3.12
const DOCK_Y:=.036
const REACH:=1.70
const ROUTE:=[0,1,1,0]
enum Mode { READY, INSPECTED, TRANSPORT, UNLOAD, RETURN }
var mode:=Mode.READY
var completed:=0
var target_bay:=0
var motion_t:=0.
var notice:=""
var notice_left:=0.
var actor:CharacterBody3D
var cart:Node3D
var motor:AudioStreamPlayer3D
var stamp:AudioStreamPlayer3D
var crate:Node3D
var cargo_icons:Array[Node3D]=[]
var ticket:Label3D
var lamps:Array[MeshInstance3D]=[]
var panel:Label
var materials:Dictionary={}
var mail_office:Node
var mail_state:StringName=&"locked"
var mail_flag:Node3D
var mail_window:Label3D
var mail_fault:=0.
var mail_click:AudioStreamPlayer3D
var g:Forge
signal inspected(destination:int)
signal consigned(destination:int, total:int)

func _ready()->void:
	_palette()
	g=Forge.new(self,materials);g.collision.name="PierDeckAndFittings"
	_waterfront();_pier();_shed();_machinery();_workboat();_mailbox()
	g.flush();g=null
	_rolling_stock();_hud()
	var cfg:=ConfigFile.new()
	if cfg.load(STORE)==OK: completed=clampi(int(cfg.get_value("manifest","receipts",0)),0,9999999)
	_next_consignment()
	call_deferred("_bind_mail")

func _color(key:String,code:String,rough:=.65,metal:=.0,lit:=.0)->void:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(code);m.roughness=rough;m.metallic=metal
	if lit>0.: m.emission_enabled=true;m.emission=Color(code);m.emission_energy_multiplier=lit
	materials[key]=m

func _palette()->void:
	for pair:Array in [["deck","848473",0],["enamel","326263",1],["primer","955b41",1],["sheet","688984",1],["iron","384848",1],["rubber","313e3c",0]]:
		var s:=ShaderMaterial.new();s.shader=Paint;s.set_shader_parameter("pigment",Color(pair[1]));s.set_shader_parameter("kind",pair[2]);s.set_shader_parameter("paper",preload("res://landmark/art/aggregate.png"));materials[pair[0]]=s
	_color("gold","d2a35e",.4,.33);_color("line","d8c69d",.62);_color("char","293435",.56,.26)
	_color("lens","ffd79e",.34,.03,2.4);_color("moss","37605d",.32,.16)
	_color("cold","afcfc8",.65);_color("amber","d29355",.59);_color("label","f3e6bf",.7,.01,.2)
	_color("post_blue","2c5879",.39,.27);_color("glass","365456",.23,.38);_color("gear","777e70",.42,.39)

func _sign(words:String,at:Vector3,ang:float,pixels:float,col:String="f9eaca",on:Node3D=self)->Label3D:
	var l:=Label3D.new();l.text=words;l.font=FONT;l.font_size=54;l.pixel_size=pixels;l.modulate=Color(col);l.outline_size=0;l.double_sided=false
	l.visibility_range_end=32.0 if pixels<.0035 else 67.0;l.visibility_range_end_margin=3.0
	l.position=at;l.rotation.y=ang;l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;on.add_child(l);return l

func _light(at:Vector3,col:String,power:float,radius:float)->void:
	var l:=OmniLight3D.new();l.position=at;l.light_color=Color(col);l.light_energy=power;l.omni_range=radius;l.shadow_enabled=false
	l.distance_fade_enabled=true;l.distance_fade_begin=22;l.distance_fade_length=18;add_child(l)

func _waterfront()->void:
	var plane:=PlaneMesh.new();plane.size=Vector2(143,109)
	var sea:=MeshInstance3D.new();var water:=ShaderMaterial.new();water.shader=preload("res://district/water.gdshader")
	plane.material=water;sea.mesh=plane;sea.position=Vector3(71.8,-1.13,-35.6);sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(sea)
	# Far bank is the edge of the narrow working basin, not an infinite sheet.
	for j in 9:
		var z:float=-84.+j*11.3
		g.box(Vector3(89.,-.81,z),Vector3(15.,1.32,11.33),"deck")
		g.box(Vector3(84.+(j%3)*.97,1.8+float(j%2)*.43,z),Vector3(7.8,4.+float(j%2)*.86,9.95),"sheet")
		g.box(Vector3(84.+(j%3)*.97,3.86+float(j%2)*.86,z),Vector3(8.2,.18,10.33),"iron")
		for k in 4:g.box(Vector3(80.06+(j%3)*.97,2.72,z-3.65+k*2.34),Vector3(.044,.52,1.38),"gold" if (k+j)%3==0 else "glass")
	# Piled breakwater at mouth, tying the side inlet back to the harbor.
	g.box(Vector3(41.,-.75,-90.),Vector3(84.,1.1,2.4),"deck")
	for k in 8:g.pipe(Vector3(8.+k*9.,-1.65,-89.),Vector3(8.+k*9.,.53,-89.),.28,"iron")

func _pier()->void:
	# 5 m opening at the weigh yard narrows gently to a steel trestle.
	g.box(Vector3(6.54,-.173,0),Vector3(13.35,.406,4.99),"deck",.016,true)
	g.box(Vector3(26.99,-.224,0),Vector3(27.92,.52,12.2),"deck",.025,true)
	g.rail(Vector3(-.1,DOCK_Y,-2.43),Vector3(13.1,DOCK_Y,-2.43),7)
	g.rail(Vector3(-.1,DOCK_Y,2.43),Vector3(13.1,DOCK_Y,2.43),7)
	for s:float in [-1.,1.]:
		g.rail(Vector3(13.14,DOCK_Y,s*2.44),Vector3(13.14,DOCK_Y,s*6.02),3)
		g.rail(Vector3(13.15,DOCK_Y,s*6.02),Vector3(40.85,DOCK_Y,s*6.02),13)
	g.rail(Vector3(40.85,DOCK_Y,-6.02),Vector3(40.85,DOCK_Y,6.02),7)
	for x:float in [1.35,5.5,9.8,14.4,19.4,24.4,29.4,34.4,39.4]:
		var extent:=2.04 if x<13. else 5.4
		for s:float in [-1.,1.]:
			g.pipe(Vector3(x,-2.68,s*extent),Vector3(x,-.19,s*extent),.26,"iron")
			g.pipe(Vector3(x,-.85,s*(extent-.03)),Vector3(x+1.1,-.22,s*(extent-.03)),.082,"enamel")
		g.box(Vector3(x,-.46,0),Vector3(.41,.34,extent*2.+.40),"primer",.012)
		if x>=13.:
			g.box(Vector3(x,-.38,6.17),Vector3(.40,.71,.26),"rubber",.058)
	for k in 8:
		var x:=1.6+float(k)*1.42
		g.box(Vector3(x,.031,.0),Vector3(.019,.003,4.68),"iron")
	for k in 26:
		var x:=13.6+float(k)*1.04
		g.box(Vector3(x,.039,-1.24),Vector3(.60,.006,.086),"gold")
	for k in 7:
		var x:=14.7+k*3.92
		g.box(Vector3(x,.039,2.08),Vector3(.018,.005,7.35),"iron")
	# Painted portal sign on two gusseted steel standards.
	for s:float in [-1.,1.]:
		g.box(Vector3(.54,1.91,s*2.31),Vector3(.17,3.78,.15),"enamel",.024,true)
		g.pipe(Vector3(.54,3.24,s*2.3),Vector3(.54,3.86,s*1.65),.057,"iron")
	g.box(Vector3(.54,3.90,0),Vector3(.22,.82,4.9),"enamel",.034)
	_sign("東 棧 理 貨 所",Vector3(.416,4.00,0),-PI/2.,.0072)
	_sign("EAST TALLY   /   PIER  07",Vector3(.417,3.68,0),-PI/2.,.0024)
	_sign("南 灣 磅 場   ←",Vector3(.668,3.96,0),PI/2.,.0056)
	_light(Vector3(1.1,3.48,.7),"ffd8a1",1.25,6.5)

func _shed()->void:
	# Sawtooth roof sheets and armoured clerestories. The five small canopy
	# slopes are distinct, not a single full-rect wetness proxy.
	for i in 6:
		var x:=15.0+i*4.73
		for z:float in [-5.65,-.47]:
			g.box(Vector3(x,1.91,z),Vector3(.15,3.76,.18),"enamel",.017,true)
			g.box(Vector3(x,.14,z),Vector3(.34,.23,.34),"iron",.024)
			g.pipe(Vector3(x,3.18,z),Vector3(x+.72,3.86,z),.067,"enamel")
		g.box(Vector3(x,3.61,-3.03),Vector3(.18,.24,5.64),"iron",.008)
		if i==5:continue
		g.box(Vector3(x+2.36,3.97,-3.03),Vector3(4.79,.14,5.96),"sheet",.010,false,Vector3(0,0,.142))
		g.box(Vector3(x+4.64,3.98,-3.02),Vector3(.075,.60,5.83),"glass")
		g.box(Vector3(x+4.65,4.33,-3.02),Vector3(.16,.11,6.02),"enamel",.015)
		for j in 8:
			g.box(Vector3(x+2.36,4.046,-5.74+j*.79),Vector3(4.80,.025,.045),"enamel",.006,false,Vector3(0,0,.142))
		g.box(Vector3(x+2.36,3.82,-.127),Vector3(4.79,.34,.092),"sheet",.0,false,Vector3(0,0,.142))
		# Back wall interrupted by deep berth receiving bays.
		g.box(Vector3(x+2.33,1.35,-5.77),Vector3(4.49,2.67,.17),"sheet",.02,true)
		for j in 16:g.box(Vector3(x+.24+j*.268,1.35,-5.66),Vector3(.052,2.58,.043),"enamel",.006)
		var lamp:=Vector3(x+2.35,3.49,-1.11)
		g.box(lamp,Vector3(1.82,.14,.26),"iron",.023)
		g.box(lamp+Vector3.DOWN*.078,Vector3(1.54,.035,.16),"lens",.009)
		if i%2==0: _light(lamp+Vector3.DOWN*.2,"ffdfad",1.41,7.0)
	for i in 2:
		var x:float=BAYS[i]
		g.box(Vector3(x,1.50,-5.49),Vector3(3.10,2.88,.27),"primer",.033)
		g.box(Vector3(x,1.14,-5.32),Vector3(2.77,2.15,.095),"char")
		for j in 9:g.box(Vector3(x,1.71+j*.091,-5.24),Vector3(2.80,.08,.09),"gear",.013)
		g.box(Vector3(x,2.81,-5.31),Vector3(1.72,.44,.08),"enamel",.024)
		_sign("A  冷 藏" if i==0 else "B  網 具",Vector3(x,2.84,-5.252),0,.0048)
		# A receiving throat ending against the dark shutter recess.
		g.box(Vector3(x,.79,-4.31),Vector3(1.93,.22,1.92),"iron",.045)
		for j in 8:g.pipe(Vector3(x-.90,.912,-3.56-j*.22),Vector3(x+.90,.912,-3.56-j*.22),.086,"gear",12)
	# Low wall is the physical separation between the working freight rail
	# and the walkable human apron. The open sightline reveals moving crates.
	g.box(Vector3(26.64,.31,-1.67),Vector3(25.0,.55,.22),"deck",.045,true)
	g.rail(Vector3(14.12,DOCK_Y,-1.67),Vector3(39.15,DOCK_Y,-1.67),10)
	for x:float in [14.12,39.15]:
		g.rail(Vector3(x,DOCK_Y,-1.67),Vector3(x,DOCK_Y,-5.64),4)
	for z:float in [-3.58,-2.66]:
		g.box(Vector3(26.56,.185,z),Vector3(23.4,.27,.087),"gear",.025)
	for j in 24:g.box(Vector3(15.14+j*.965,.082,TRACK_Z),Vector3(.14,.08,1.54),"iron",.009)
	g.box(Vector3(24.1,3.23,-.418),Vector3(6.65,.51,.10),"enamel",.031)
	_sign("東棧水產轉運   /   EAST TALLY",Vector3(24.1,3.24,-.350),0,.0041)

func _machinery()->void:
	for k in 3:
		var x:float=X_SCALE if k==0 else float(BAYS[k-1])
		g.box(Vector3(x,.64,-1.02),Vector3(.72,1.21,.54),"enamel",.065,true)
		g.box(Vector3(x,.14,-1.02),Vector3(.89,.21,.65),"iron",.030)
		g.box(Vector3(x,1.35,-1.02),Vector3(.96,.49,.59),"iron",.045)
		g.box(Vector3(x,1.37,-.715),Vector3(.78,.28,.032),"char",.01)
		_sign("磅單  07" if k==0 else ("A  冷藏" if k==1 else "B  網具"),Vector3(x,1.399,-.69),0,.0026)
		var lamp:=MeshInstance3D.new();var lens:=SphereMesh.new()
		lens.radius=.056;lens.height=.112;lens.radial_segments=12;lens.rings=5
		lens.material=materials["gold"];lamp.mesh=lens;lamp.position=Vector3(x+.36,1.60,-.91);add_child(lamp);lamps.append(lamp)
		g.box(Vector3(x-.19,1.62,-.91),Vector3(.24,.035,.13),"amber",.009)
		g.box(Vector3(x,.91,-.73),Vector3(.35,.15,.011),"label")
		for j in 9:g.box(Vector3(x-.139+j*.034,.909,-.72),Vector3(.010+.004*(j%3),.105,.012),"char")
	ticket=_sign("",Vector3(X_SCALE,2.03,-1.57),0,.0034)
	g.box(Vector3(X_SCALE,2.03,-1.61),Vector3(2.18,.54,.06),"char",.018)
	for side:float in [-1.,1.]:g.pipe(Vector3(X_SCALE+side*.85,.31,-1.63),Vector3(X_SCALE+side*.85,2.23,-1.63),.04,"iron")
	# Old dock hoist: constrained to the apron edge; no moving hook in player space.
	var p:=Vector3(35.1,0.,4.73)
	g.pipe(p,p+Vector3.UP*.33,.80,"iron",24);g.pipe(p+Vector3.UP*.33,p+Vector3.UP*.53,.62,"gold",24)
	g.pipe(p+Vector3.UP*.53,p+Vector3.UP*3.95,.25,"enamel",16,.19)
	g.solid(p+Vector3.UP*1.82,Vector3(1.14,3.57,1.08))
	var tip:=p+Vector3(1.10,5.1,3.9)
	for sign_x:float in [-1.,1.]:
		var a:=p+Vector3(sign_x*.19,2.28,0);var b:=p+Vector3(sign_x*.19,3.88,0);var c:=tip+Vector3(sign_x*.12,0,0)
		g.pipe(a,c,.084,"primer");g.pipe(b,c,.099,"primer");g.pipe(a,b,.08,"primer")
		for j in 5:
			var f:=float(j)/5.;var h:=(j+1.)/5.
			g.pipe(a.lerp(c,f),b.lerp(c,h),.038,"primer")
	g.pipe(tip,tip-Vector3.UP*2.11,.021,"iron");g.pipe(tip-Vector3.UP*2.11,tip+Vector3(.21,-2.17,0),.059,"gold")
	g.pipe(p+Vector3(-.37,1.12,-.27),p+Vector3(.38,1.12,-.27),.19,"iron",18)
	for j in 12:g.pipe(p+Vector3(-.32+j*.052,1.12,-.27),p+Vector3(-.30+j*.052,1.12,-.27),.205,"gear",16)

func _workboat()->void:
	# An ice carrier sits below the outer rail; tapered strakes keep the bow
	# slender rather than stacking cuboids. She remains a moored, non-boardable prop.
	var hull:=[Vector3(21.4,-.67,8.93),Vector3(23.4,-.67,7.37),Vector3(30.6,-.67,7.31),Vector3(32.2,-.67,7.72),Vector3(32.2,-.67,10.01),Vector3(30.5,-.67,10.41),Vector3(23.4,-.67,10.47)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid:=Vector3(27.,-1.33,8.91)
	for i in hull.size():
		var a:Vector3=hull[i];var b:Vector3=hull[(i+1)%hull.size()]
		var c:Vector3=mid+(a-mid)*Vector3(.88,0,.63);var d:Vector3=mid+(b-mid)*Vector3(.88,0,.63)
		for v:Vector3 in [a,c,d,a,d,b,b,d,c,b,c,a]:st.add_vertex(v)
		for v:Vector3 in [Vector3(27.,a.y,8.91),a,b,Vector3(27.,a.y,8.91),b,a]:st.add_vertex(v)
		g.pipe(a,b,.067,"rubber",10)
	st.generate_normals();var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=materials["enamel"];add_child(mi)
	g.box(Vector3(30.,-.26,8.91),Vector3(2.73,.77,2.31),"cold",.07)
	g.box(Vector3(30.05,.40,8.91),Vector3(2.06,.57,1.85),"glass",.05)
	g.box(Vector3(30.05,.76,8.91),Vector3(2.46,.14,2.25),"cold",.05)
	for x:float in [29.12,29.89,30.70]:g.box(Vector3(x,.42,7.965),Vector3(.068,.58,.055),"cold")
	g.pipe(Vector3(30.2,.79,8.91),Vector3(30.2,2.52,8.91),.034,"gear")
	g.box(Vector3(30.2,2.29,8.91),Vector3(.91,.055,.09),"cold")
	for j in 3:g.box(Vector3(24.1+j*1.56,-.598,8.91),Vector3(1.35,.12,1.95),"amber",.035)
	# Hatches have separate staves, vents and dark flush handles. A line
	# of rubber fenders sits between boat and quay; each has its own lash.
	for j in 3:
		var x:=24.1+j*1.56
		for k in 5:g.box(Vector3(x-.48+k*.24,-.534,8.91),Vector3(.013,.007,1.77),"primer")
		for z:float in [8.16,9.66]:
			g.box(Vector3(x,-.532,z),Vector3(.21,.018,.052),"iron",.007)
	for x:float in [23.5,25.6,28.1,31.42]:
		g.pipe(Vector3(x,-1.03,7.24),Vector3(x,-.58,7.24),.16,"rubber",18,.15)
		g.pipe(Vector3(x,-.585,7.24),Vector3(x+.11,-.485,7.49),.020,"line",8)
	# Capped bull-nose on the bow and fine rail stanchions; leave the
	# midship hatch openings free, as on a boat actually moving pallets.
	for side:float in [-1.,1.]:
		var a:=Vector3(21.95,-.65,8.91+side*.39)
		var b:=Vector3(23.42,-.65,8.91+side*1.37)
		var c:=Vector3(25.60,-.65,8.91+side*1.40)
		for q:Vector3 in [a,b,b.lerp(c,.5),c]:g.pipe(q,q+Vector3.UP*.55,.023,"gear",8)
		for h:float in [.27,.56]:
			g.pipe(a+Vector3.UP*h,b+Vector3.UP*h,.022,"gear",8)
			g.pipe(b+Vector3.UP*h,c+Vector3.UP*h,.022,"gear",8)
	for x:float in [29.16,30.91]:
		for z:float in [8.04,8.50,9.28,9.78]:g.box(Vector3(x,.381,z),Vector3(.056,.51,.037),"cold")
	for z:float in [7.96,9.86]:
		g.box(Vector3(30.04,.15,z),Vector3(2.10,.058,.065),"enamel",.01)
	for z:float in [8.20,8.90,9.65]:
		g.box(Vector3(28.999,.41,z),Vector3(.042,.56,.059),"cold")
	# The rounded flue, roof vents, signal lantern and nameplate give the
	# carrier a working silhouette and a distinct identity at harbor scale.
	g.pipe(Vector3(30.71,.77,9.29),Vector3(30.71,1.21,9.29),.112,"enamel",18)
	g.pipe(Vector3(30.71,1.20,9.29),Vector3(30.90,1.23,9.29),.105,"iron",18)
	for z:float in [8.27,8.60]:g.box(Vector3(29.41,.873,z),Vector3(.56,.06,.20),"gear",.028)
	g.pipe(Vector3(30.20,2.20,8.91),Vector3(30.20,2.53,8.91),.052,"cold",10)
	g.pipe(Vector3(30.20,2.53,8.91),Vector3(30.20,2.61,8.91),.062,"lens",10)
	g.box(Vector3(30.02,-.266,7.738),Vector3(1.97,.38,.031),"enamel",.018)
	_sign("冰 運  •  叁 號",Vector3(30.02,-.264,7.713),PI,.0032)
	# A cork ring hangs above the gunwale, not intersecting the cabin glass.
	var centre:=Vector3(31.23,-.16,7.72)
	for i in 24:
		var a:=TAU*i/24.;var b:=TAU*(i+1)/24.
		g.pipe(centre+Vector3(cos(a)*.30,sin(a)*.30,0),centre+Vector3(cos(b)*.30,sin(b)*.30,0),.083,"line" if i%6 in [0,1] else "primer",9)
	for x:float in [24.05,31.75]:
		var a:=Vector3(x-.5,.29,5.65);var b:=Vector3(x,-.57,7.46)
		for j in 6:
			var f:=float(j)/6.;var h:=float(j+1)/6.
			g.pipe(a.lerp(b,f)-Vector3.UP*.25*sin(PI*f),a.lerp(b,h)-Vector3.UP*.25*sin(PI*h),.033,"gold",8)
		g.pipe(Vector3(x-.5,.036,5.65),Vector3(x-.5,.35,5.65),.105,"iron")
		g.pipe(Vector3(x-.68,.32,5.65),Vector3(x-.32,.32,5.65),.054,"gear")

## The letter box faces the freight lanes, but stands away from the three
## dispatch pedestals. Its low rain hood is not shelter for a standing person.
func _mailbox()->void:
	var p:=MAIL_STOP
	# Mail may be filed while a crate unloads. Reuse the small PCM resource
	# but never move, interrupt or retune the working cargo emitter.
	mail_click=AudioStreamPlayer3D.new();mail_click.name="MailFlap";add_child(mail_click)
	mail_click.position=p+Vector3.UP;mail_click.stream=preload("res://workpier/sound/waybill.wav")
	mail_click.pitch_scale=.68;mail_click.max_distance=9.;mail_click.unit_size=1.6;mail_click.volume_db=-15.
	g.box(p+Vector3(0,.075,0),Vector3(.65,.13,.57),"deck",.032)
	g.box(p+Vector3(0,.41,0),Vector3(.19,.71,.22),"iron",.02)
	g.box(p+Vector3(0,.995,0),Vector3(.77,.78,.51),"post_blue",.048,true)
	g.box(p+Vector3(0,1.402,-.024),Vector3(.84,.078,.61),"post_blue",.026,false,Vector3(.075,0,0))
	g.box(p+Vector3(0,1.264,-.262),Vector3(.58,.064,.030),"char",.008)
	g.box(p+Vector3(0,1.30,-.304),Vector3(.62,.026,.098),"gear",.008,false,Vector3(.12,0,0))
	g.box(p+Vector3(0,.927,-.258),Vector3(.61,.44,.030),"enamel",.017)
	for y:float in [.80,1.06]:
		g.pipe(p+Vector3(-.29,y-.035,-.278),p+Vector3(-.29,y+.035,-.278),.018,"gear",10)
	g.box(p+Vector3(.262,.917,-.288),Vector3(.037,.064,.018),"gold",.010)
	g.box(p+Vector3(0,.843,-.279),Vector3(.35,.113,.018),"char",.009)
	_sign("夜航信箱",p+Vector3(0,1.057,-.283),PI,.00225)
	mail_window=_sign("等回報",p+Vector3(0,.845,-.290),PI,.0015,"ead6a7")
	# The semaphore both changes its silhouette and has an adjacent written
	# receipt, so the shift change is legible independently of color.
	mail_flag=Node3D.new();mail_flag.name="DispatchSemaphore";add_child(mail_flag)
	mail_flag.position=p+Vector3(-.405,1.043,-.037)
	mail_flag.add_to_group(&"rain_bake_exclude")
	g.pipe(p+Vector3(-.385,1.043,-.037),p+Vector3(-.447,1.043,-.037),.038,"gear",14)
	var fg:=Forge.new(mail_flag,materials)
	fg.box(Vector3(0,.124,0),Vector3(.026,.275,.030),"gold",.007)
	fg.box(Vector3(0,.225,-.062),Vector3(.034,.085,.152),"primer",.010)
	fg.flush()

func _bind_mail()->void:
	mail_office=get_tree().get_first_node_in_group(&"saltflower_crossing")
	if not is_instance_valid(mail_office) or not mail_office.has_method("dispatch_status"):return
	mail_office.connect(&"dispatch_changed",_set_mail_state)
	_set_mail_state(mail_office.call("dispatch_status"))

func _set_mail_state(state:StringName)->void:
	mail_state=state
	mail_flag.rotation.x=deg_to_rad(-83.) if state==&"filed" else 0.
	mail_window.text="已收件" if state==&"filed" else "等回報"

func _at_mail(p:Vector3)->bool:
	return absf(p.y-DOCK_Y)<.8 and p.z<=MAIL_STOP.z+.21 and Vector2(p.x-MAIL_STOP.x,p.z-MAIL_STOP.z+.48).length()<1.36

func _rolling_stock()->void:
	var moving:=Node3D.new();moving.add_to_group(&"rain_bake_exclude");add_child(moving)
	cart=Node3D.new();cart.name="RailCarriage";moving.add_child(cart)
	motor=AudioStreamPlayer3D.new();motor.name="Traction";cart.add_child(motor)
	var loop:=preload("res://workpier/sound/gearbed.wav").duplicate() as AudioStreamWAV
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD;loop.loop_begin=0;loop.loop_end=roundi(loop.mix_rate*loop.get_length())
	motor.stream=loop;motor.max_distance=19.;motor.unit_size=3.;motor.volume_db=-24.
	stamp=AudioStreamPlayer3D.new();stamp.name="WaybillStamp";add_child(stamp)
	stamp.stream=preload("res://workpier/sound/waybill.wav");stamp.max_distance=13.;stamp.unit_size=2.;stamp.volume_db=-12.
	var form:=Forge.new(cart,materials)
	form.box(Vector3(0,.54,0),Vector3(1.86,.24,1.37),"primer",.045)
	for x:float in [-.66,.66]:
		form.pipe(Vector3(x,.376,-.53),Vector3(x,.376,.53),.063,"iron")
		for z:float in [-.46,.46]:form.pipe(Vector3(x,.375,z-.06),Vector3(x,.375,z+.06),.19,"iron",20)
	for i in 7:form.pipe(Vector3(-.78+i*.26,.745,-.62),Vector3(-.78+i*.26,.745,.62),.085,"gear")
	form.flush()
	crate=Node3D.new();crate.name="Consignment";cart.add_child(crate)
	for k in 2:
		var box:=Node3D.new();crate.add_child(box);cargo_icons.append(box)
		var m:=Forge.new(box,materials)
		m.box(Vector3(0,.052,0),Vector3(1.39,.105,1.02),"gear",.023)
		if k==0:
			m.box(Vector3(0,.44,0),Vector3(1.24,.71,.90),"cold",.067)
			m.box(Vector3(0,.815,0),Vector3(1.27,.10,.95),"cold",.047)
			for x:float in [-.39,.39]:m.box(Vector3(x,.48,0),Vector3(.062,.83,.96),"enamel",.025)
			m.box(Vector3(0,.47,.467),Vector3(.43,.29,.026),"enamel",.007)
			_sign("冰  A",Vector3(0,.48,.49),0,.0028,"fff4d0",box)
		else:
			for s:float in [-1.,1.]:
				for j in 4:m.box(Vector3(0,.19+j*.16,s*.42),Vector3(1.28,.122,.062),"amber",.018)
				for j in 4:m.box(Vector3(s*.604,.19+j*.16,0),Vector3(.07,.122,.80),"amber",.018)
			for x:float in [-.44,.44]:
				for z:float in [-.35,.35]:m.box(Vector3(x,.455,z),Vector3(.09,.72,.10),"gold",.016)
			for j in 9:
				var x:float=-.48+float(j%3)*.47;var z:float=-.25+floori(j/3.)*.236
				m.pipe(Vector3(x,.41,z),Vector3(x+.12,.75,z+.055),.11,"moss",12)
			m.box(Vector3(0,.47,.461),Vector3(.43,.29,.026),"iron",.007)
			_sign("網  B",Vector3(0,.48,.49),0,.0028,"fff4d0",box)
		m.flush()

func _hud()->void:
	var layer:=CanvasLayer.new();layer.layer=10;layer.add_to_group(&"wugang_play_hud");add_child(layer)
	panel=Label.new();layer.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left=-510;panel.offset_right=-22;panel.offset_top=-116;panel.offset_bottom=-27
	panel.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;panel.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;panel.add_theme_font_override("font",FONT);panel.add_theme_font_size_override("font_size",17)
	panel.add_theme_color_override("font_color",Color("#f7e7bd"))
	var bg:=StyleBoxFlat.new();bg.bg_color=Color("#14282bf2");bg.border_width_right=4;bg.border_color=Color("#d18e50")
	bg.content_margin_right=14;bg.content_margin_left=12;panel.add_theme_stylebox_override("normal",bg);panel.hide()

func _next_consignment()->void:
	if motor.playing:motor.stop()
	mode=Mode.READY;target_bay=ROUTE[completed%ROUTE.size()]
	cart.position=Vector3(X_SCALE,0,TRACK_Z);crate.position=Vector3(0,.837,0);crate.show()
	for i in 2:cargo_icons[i].visible=i==target_bay
	ticket.text="磅單待讀   /   WEIGHBRIDGE"
	_lamps()

func _lamps()->void:
	for i in 3:lamps[i].material_override=materials["lens"] if (i==0 and mode==Mode.READY) or (i==target_bay+1 and mode==Mode.INSPECTED) else materials["rubber"]

func _tag()->String: return "A 冷藏" if target_bay==0 else "B 網具"
func _post(p:Vector3)->int:
	if absf(p.y-DOCK_Y)>.80:return -1
	for i in 3:
		var x:float=X_SCALE if i==0 else float(BAYS[i-1])
		if p.z> -1.36 and Vector2(p.x-x,p.z+.85).length()<REACH:return i
	return -1

func _physics_process(dt:float)->void:
	if not is_instance_valid(actor):actor=get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	if not actor:return
	notice_left=maxf(0.,notice_left-dt)
	var p:=to_local(actor.global_position);var station:=_post(p)
	var at_mail:=_at_mail(p);mail_fault=maxf(0.,mail_fault-dt)
	if at_mail and Input.is_action_just_pressed(&"interact") and mail_state==&"carried" and is_instance_valid(mail_office):
		if mail_office.call("file_dispatch"):
			mail_click.play()
		else:mail_fault=3.
	if mode>=Mode.TRANSPORT:_move_load(dt)
	elif Input.is_action_just_pressed(&"interact") and station>=0:
		if mode==Mode.READY and station==0:
			mode=Mode.INSPECTED;ticket.text="棧單 %03d   →   %s"%[completed+1,_tag()];inspected.emit(target_bay);_lamps()
			stamp.position=Vector3(X_SCALE,1.20,-1.02);stamp.pitch_scale=1.;stamp.play()
		elif mode==Mode.INSPECTED and station==target_bay+1:
			mode=Mode.TRANSPORT;motion_t=0.;notice_left=0.;_lamps();motor.play()
		elif station>0:
			notice="先至西端磅臺讀單" if mode==Mode.READY else "此處不是指定貨道   /   請至 "+_tag()
			notice_left=2.0
	if p.x<12. or p.x>42. or absf(p.z)>6.1 or absf(p.y)>2.:panel.hide();return
	var msg:=""
	if at_mail:
		var msg_by_state:={"locked":"等候鹽花嶼的航燈回報","offered":"光路已校正，回報還在鹽花嶼測光臺。","carried":"E / X　投遞鹽花嶼航燈回報","filed":"末班收件：航燈正常。明晨可照常進港。"}
		msg="東棧夜航信箱　｜　"+String(msg_by_state.get(mail_state,"等候回報"))
		if mail_fault>0.:msg="未能存檔，回報還在包裡。請再投一次。"
	elif notice_left>0.:msg=notice
	elif mode==Mode.READY and station==0:msg="E / X　讀取磅單"
	elif mode==Mode.INSPECTED:
		msg="棧單 %03d　→　%s"%[completed+1,_tag()]
		if station>0:msg+="　｜　E / X　核對送貨"
	elif mode>=Mode.TRANSPORT:msg="軌車傳送中" if mode!=Mode.RETURN else "已入棧　｜　空車回程"
	elif station>0:msg="先至西端磅臺讀單"
	elif mail_state==&"carried":msg="航燈回報　→　送到海側藍色信箱"
	elif p.x<21.:msg="西端磅臺讀單　→　至指定貨道送貨"
	if msg=="":panel.hide()
	else:
		panel.text="東棧理貨所　/　EAST TALLY     %03d\n%s"%[completed,msg];panel.show()

func _move_load(dt:float)->void:
	motion_t+=dt
	var end:float=BAYS[target_bay]
	var before:=cart.position.x
	if mode==Mode.TRANSPORT:
		var duration:float=1.6+(end-X_SCALE)*.12
		cart.position.x=lerpf(X_SCALE,end,smoothstep(0.,duration,motion_t))
		if motion_t>=duration:mode=Mode.UNLOAD;motion_t=0.
	elif mode==Mode.UNLOAD:
		crate.position.z=lerpf(0.,-2.58,smoothstep(0.,1.32,motion_t))
		if motion_t>=1.32:
			crate.hide();mode=Mode.RETURN;motion_t=0.;completed=mini(9999999,completed+1)
			var cfg:=ConfigFile.new();cfg.set_value("manifest","receipts",completed)
			if cfg.save(STORE)!=OK: push_warning("East tally could not save receipt count")
			consigned.emit(target_bay,completed);ticket.text="已入棧   /   RECEIVED"
			stamp.position=Vector3(end,1.1,-4.2);stamp.pitch_scale=.79;stamp.play()
	else:
		cart.position.x=lerpf(end,X_SCALE,smoothstep(0.,2.5,motion_t))
		if motion_t>=2.5:_next_consignment()
	var tread:=clampf(absf(cart.position.x-before)/maxf(.0001,dt)/7.,0.,1.)
	motor.volume_db=lerpf(-30.,-13.,tread);motor.pitch_scale=lerpf(.74,1.12,tread)
