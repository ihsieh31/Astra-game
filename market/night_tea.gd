extends Node3D
## The south yard's night-shift tea window. Story interaction is self-contained;
## every operation is optional, and has no effect on the ferry punch card.
signal infusion_started
signal pour_started(world_position: Vector3)
signal cup_collected(number: int)
const Craft := preload("res://market/craft.gd")
const STEAM := preload("res://market/steam.gdshader")
const BREW_SECONDS:=3.40
const CUP_X:=-0.24
const VIGNETTES := [
	"昨夜末班船，把霧也載走了。",
	"補網的人，天亮前又來添水。",
	"潮退之後，碼頭留下兩行鞋印。",
]
enum State { REST, BREWING, POURED }
var phase: State=State.REST
var cup_count:=0
var elapsed:=0.0
var kettle: Node3D
var stream: MeshInstance3D
var tea: MeshInstance3D
var steam: Node3D
var message: Label3D
var slip: Node3D
var dial_hand: Node3D
var player: CharacterBody3D
var in_reach:=false
var slip_home:=0.0
var fresh_ticket:=0.0
var brewer: Vector3=Vector3(CUP_X,0,-.8)
var c: Craft

func _ready() -> void:
	add_to_group("night_tea")
	c=Craft.new(self)
	var colors: Dictionary={
		"plaster":["bba380",.93,0.0,0.0],"spruce":["57453b",.79,0.0,0.0],
		"rail":["3d5c56",.55,.22,0.0],"tea_green":["62816c",.46,.15,0.0],
		"oxblood":["7b4541",.74,.08,0.0],"shade":["b49a68",.40,.42,0.0],
		"pewter":["9ca5a0",.30,.73,0.0],"soot":["353935",.62,.43,0.0],
		"slate":["606762",.59,.12,0.0],"grout":["797e70",.89,0.0,0.0],
		"porcelain":["cec1a3",.25,.09,0.0],"celadon":["8ea898",.29,.11,0.0],
		"umber":["473c29",.25,.15,0.0],"bamboo":["ac855c",.72,0.0,0.0],
		"paper":["ddd4b5",.91,0.0,0.0],"lamp":["ffd39c",.36,0.0,2.0],
		"ink":["384640",.85,.0,0.0],"water":["a97737",.21,.11,.17],
		"canvas":["57766c",.86,.0,.0],"ceramic":["bd9c73",.49,.10,0.0],
	}
	for name_:String in colors:
		var a:Array=colors[name_]
		c.make(name_,a[0],a[1],a[2],a[3])
	_structure()
	_counter()
	_service()
	c.finish()
	_draw_notice()

func _structure() -> void:
	# Timber storefront: front +Z (east in world space), opening 2.24 m wide.
	c.box(Vector3(0,-.045,0),Vector3(7.64,.083,5.2),"grout",true,Vector3.ZERO,&"paving")
	# Flush patterned cement tiles. A single collision floor under all grout lines.
	for ix in range(-6,7):
		for iz in range(-4,5):
			var p:=Vector3(ix*.58,.0005,iz*.565)
			var material: String="slate" if (abs(ix)+abs(iz))%4!=1 else "grout"
			c.box(p,Vector3(.572,.005,.557),material)
	for x:float in [-3.78,3.78]:
		c.box(Vector3(x,1.68,0),Vector3(.16,3.36,5.2),"plaster",true)
		for z:float in [-2.25,-1.16,0.,1.16,2.25]:
			c.box(Vector3(x*.970,1.62,z),Vector3(.11,3.25,.105),"spruce")
	c.box(Vector3(0,1.69,-2.53),Vector3(7.55,3.38,.16),"plaster",true)
	c.box(Vector3(0,3.47,-.03),Vector3(7.97,.18,5.72),"rail",true)
	for x:float in [-3.42,-2.15,-.8,.66,2.05,3.45]:
		c.box(Vector3(x,3.29,0),Vector3(.11,.23,5.1),"spruce")
	for side:float in [-1.,1.]:
		c.box(Vector3(side*2.42,.54,2.53),Vector3(2.56,1.06,.13),"canvas",true)
		for k in 8:
			c.box(Vector3(side*(1.21+k*.329),.58,2.609),Vector3(.052,.90,.022),"rail")
		c.box(Vector3(side*2.41,1.08,2.53),Vector3(2.67,.085,.25),"spruce",true)
		c.box(Vector3(side*2.4,2.95,2.56),Vector3(2.55,.43,.14),"spruce",true)
		# Window openings are barred by a slim rail instead of an invisible pane.
		c.box(Vector3(side*2.43,1.67,2.54),Vector3(2.59,.055,.10),"rail",true)
		for k in 4:
			c.box(Vector3(side*(1.15+k*.855),1.90,2.54),Vector3(.067,1.62,.095),"spruce",true)
	c.box(Vector3(0,2.955,2.57),Vector3(2.28,.44,.16),"rail",true)
	c.box(Vector3(0,3.18,2.75),Vector3(7.88,.39,.13),"rail")
	c.box(Vector3(0,3.38,2.65),Vector3(8.02,.08,1.0),"soot")
	c.label("夜 班 茶 室",Vector3(-.12,3.18,2.835),.0051,"f7e3b3")
	c.label("夜勤   24 H",Vector3(3.07,3.18,2.836),.0028,"d2c7a1")
	c.label("SECOND STEEP     /     WUGANG",Vector3(-2.45,3.18,2.836),.0018,"d2c7a1")
	# Folded awning stacked above part of the display window, not the doorway.
	for i in 7:
		var x:=1.12+i*.389
		c.box(Vector3(x,2.61,2.89),Vector3(.392,.035,.71),"oxblood" if i%2==0 else "paper",false,Vector3(.11,0,0))
		c.box(Vector3(x,2.52,3.23),Vector3(.392,.13,.03),"oxblood" if i%2==0 else "paper")
	var floorlight:=OmniLight3D.new()
	floorlight.position=Vector3(-1.84,2.60,-.31);floorlight.light_color=Color("ffd5a5");floorlight.light_energy=2.05;floorlight.omni_range=6.7
	add_child(floorlight)
	for x:float in [-1.84,1.69]:
		c.pipe(Vector3(x,3.29,-.31),Vector3(x,2.84,-.31),.026,"soot")
		var shade:=c.lathe("spun enamel shade",[Vector2(.025,.14),Vector2(.07,.105),Vector2(.23,-.025),Vector2(.235,-.055)],32)
		c.batch(shade,"tea_green",Transform3D(Basis.IDENTITY,Vector3(x,2.79,-.31)))
		c.round_at(Vector3(x,2.735,-.31),Vector3(.40,.025,.40),"lamp")

func _counter() -> void:
	# Wide aisle runs from an open east threshold up to the service counter.
	c.box(Vector3(-.25,.54,-1.38),Vector3(5.64,1.08,.81),"rail",true)
	c.box(Vector3(-.25,1.10,-1.38),Vector3(5.82,.075,.98),"spruce",true)
	for x:float in [-2.95,-1.67,-.38,.92,2.18]:
		c.box(Vector3(x,.52,-.95),Vector3(.078,.90,.05),"shade")
	for y:float in [.24,.87]:
		c.box(Vector3(-.25,y,-.95),Vector3(5.52,.036,.064),"spruce")
	c.label("夜茶　／　為末班留一盞燈",Vector3(.03,.64,-.936),.0021,"e7cf9f")
	for x:float in [-2.65,-2.1,-1.5]:
		c.box(Vector3(x,1.155,-1.45),Vector3(.40,.032,.44),"celadon")
	# Tea canisters with crimped lids, brass rim and handwritten lot labels.
	for row in 2:
		var y:=1.71+row*.59
		c.box(Vector3(-2.27,y,-2.23),Vector3(2.51,.09,.42),"spruce")
		for ix in 6:
			var x:=-3.28+ix*.398
			var h:=.245+.045*((ix*13+row)%3)
			c.round_at(Vector3(x,y+.050+h/2,-2.19),Vector3(.287,h,.287),"tea_green" if (ix+row)%3==0 else ("oxblood" if ix%3==1 else "shade"))
			c.round_at(Vector3(x,y+.057+h,-2.19),Vector3(.298,.031,.298),"pewter")
			c.box(Vector3(x,y+.068+h*.42,-2.046),Vector3(.122,.112,.014),"paper")
			c.box(Vector3(x,y+.075+h*.42,-2.034),Vector3(.055,.019,.009),"ink")
	# Peg board behind a traditional double-pan scale.
	c.box(Vector3(2.27,1.97,-2.42),Vector3(2.01,1.37,.068),"rail")
	c.label("茶樣　/　七號倉",Vector3(2.18,2.36,-2.37),.0027,"ecd6a4")
	for i in 3:
		var x:=1.58+i*.54
		c.box(Vector3(x,1.88,-2.34),Vector3(.39,.49,.03),"paper")
		c.label(["冬","雨","潮"][i], Vector3(x,1.93,-2.30),.0024,"534c3f")
		c.box(Vector3(x,2.12,-2.31),Vector3(.07,.06,.04),"shade")
	c.round_at(Vector3(1.92,1.18,-1.44),Vector3(.57,.09,.41),"soot")
	c.pipe(Vector3(1.92,1.2,-1.44),Vector3(1.92,1.64,-1.44),.046,"shade")
	c.pipe(Vector3(1.53,1.60,-1.44),Vector3(2.30,1.64,-1.44),.026,"shade")
	for sx:float in [1.54,2.29]:
		for dz:float in [-.08,.08]:
			c.pipe(Vector3(sx,1.61,-1.44),Vector3(sx+dz,1.40,-1.44+dz),.010,"pewter")
		c.round_at(Vector3(sx,1.39,-1.44),Vector3(.22,.034,.22),"shade")
	# Low timber benches against the sides; keep the entrance and counter clear.
	for px:float in [-2.99,2.99]:
		c.box(Vector3(px,.48,.69),Vector3(.62,.11,1.66),"spruce",true)
		for pz:float in [.06,1.33]:
			c.box(Vector3(px,.25,pz),Vector3(.50,.45,.13),"rail",true)
	# Small open tins on near sill, stacked cups and trays on the counter.
	var cup:=c.lathe("thrown tea cup",[Vector2(.056,.004),Vector2(.060,.019),Vector2(.073,.035),Vector2(.092,.110),Vector2(.092,.128),Vector2(.085,.131),Vector2(.081,.119),Vector2(.050,.034),Vector2(.000,.034)])
	for i in 7:
		var x:=-2.65+.26*(i%4)
		var z:=-1.43+.205*floori(i/4.)
		c.batch(cup,"porcelain" if i%2==0 else "celadon",Transform3D(Basis.IDENTITY,Vector3(x,1.172,z)))
	for x:float in [1.53,1.94,2.31,2.75,3.17]:
		c.round_at(Vector3(x,1.18,2.50),Vector3(.21,.15,.21),"ceramic")
		c.round_at(Vector3(x,1.263,2.50),Vector3(.206,.021,.206),"spruce")
	c.label("入內候茶",Vector3(.04,2.96,2.669),.0031,"f6e2ad")
	c.label("短歇　／　喝茶　／　再上工",Vector3(0,2.94,-2.414),.0032,"534b3e")

func _service() -> void:
	c.box(Vector3(-.45,1.159,-1.26),Vector3(1.47,.061,.62),"bamboo")
	for i in range(12):
		c.box(Vector3(-1.12+i*.122,1.198,-1.26),Vector3(.020,.016,.48),"spruce")
	c.round_at(Vector3(-.76,1.22,-1.29),Vector3(.53,.07,.53),"soot")
	var pot:=c.lathe("rolled kettle",[Vector2(.142,.00),Vector2(.198,.034),Vector2(.219,.113),Vector2(.212,.216),Vector2(.179,.276),Vector2(.111,.297)])
	kettle=Node3D.new();kettle.position=Vector3(-.76,1.26,-1.29);add_child(kettle)
	c.item(pot,Vector3.ZERO,Vector3.ONE,"pewter",kettle)
	c.item(c.roundmesh,Vector3(0,.293,0),Vector3(.258,.024,.258),"soot",kettle)
	c.item(c.roundmesh,Vector3(0,.323,0),Vector3(.060,.039,.060),"bamboo",kettle)
	for i in range(16):
		var angle:=PI*float(i)/16.
		var angle2:=PI*float(i+1)/16.
		var p:=Vector3(cos(angle)*.185,.195+sin(angle)*.318,0)
		var q:=Vector3(cos(angle2)*.185,.195+sin(angle2)*.318,0)
		var tube:=c.item(c.roundmesh,(p+q)/2,Vector3.ONE,"bamboo" if i%3!=0 else "soot",kettle)
		tube.basis=Basis(Vector3.FORWARD,Vector3.UP.signed_angle_to((q-p).normalized(),Vector3.FORWARD)).scaled_local(Vector3(.028,(q-p).length()+.003,.028))
	var spout:=c.lathe("gooseneck",[Vector2(.063,0.),Vector2(.049,.092),Vector2(.033,.165),Vector2(.036,.195)])
	var sp:=c.item(spout,Vector3(.163,.152,0),Vector3.ONE,"pewter",kettle)
	sp.rotation.z=-.78
	var cup:=c.meshes["thrown tea cup"] as Mesh
	c.batch(cup,"celadon",Transform3D(Basis.IDENTITY.scaled(Vector3(1.49,1.49,1.49)),Vector3(CUP_X,1.194,-1.29)))
	tea=c.item(c.roundmesh,Vector3(CUP_X,1.29,-1.29),Vector3(.213,.012,.213),"umber",self)
	stream=c.item(c.roundmesh,Vector3(CUP_X,1.47,-1.29),Vector3(.014,.21,.014),"water",self)
	stream.visible=false;tea.visible=false
	steam=Node3D.new();steam.position=Vector3(CUP_X,1.34,-1.29);add_child(steam)
	for j in 2:
		var panel:=QuadMesh.new();panel.size=Vector2(.27,.48)
		var mist:=MeshInstance3D.new();mist.mesh=panel
		var s:=ShaderMaterial.new();s.shader=STEAM;s.set_shader_parameter("drift",2.31*j)
		mist.material_override=s;mist.position.y=.25;mist.rotation.y=.63+PI*j*.5;mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steam.add_child(mist)
	steam.hide()
	# Beside the pot, a mechanical dial and a small station's order rail.
	c.box(Vector3(.50,1.315,-1.38),Vector3(.40,.33,.21),"rail")
	c.round_at(Vector3(.50,1.34,-1.262),Vector3(.237,.025,.237),"paper",Vector3(PI/2.,0,0))
	dial_hand=Node3D.new();dial_hand.position=Vector3(.50,1.34,-1.24);add_child(dial_hand)
	c.item(c.boxmesh,Vector3(0,.041,0),Vector3(.012,.088,.012),"oxblood",dial_hand)
	slip=Node3D.new();slip.position=Vector3(.25,1.82,-2.23);add_child(slip)
	c.item(c.boxmesh,Vector3.ZERO,Vector3(2.15,.55,.035),"paper",slip)
	c.item(c.boxmesh,Vector3(0,.24,.019),Vector3(2.19,.06,.050),"spruce",slip)
	message=c.label("",Vector3(0,-.015,.028),.00218,"3e4c3e",0,slip)
	slip_home=slip.position.y

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		player=get_tree().get_first_node_in_group("player") as CharacterBody3D
	var near_now:=false
	if is_instance_valid(player):
		var p:=to_local(player.global_position)
		near_now=absf(p.x-brewer.x)<1.34 and p.z>-.89 and p.z<.87 and p.y>=-.28 and p.y<1.05
	# On collection, the counter clerk's paper slip slides under the brass rail.
	fresh_ticket = maxf(0.0, fresh_ticket-delta)
	var edge:=fresh_ticket/.62
	slip.position.y=slip_home-.19*edge*edge
	if in_reach!=near_now:
		in_reach=near_now;_draw_notice()
	if phase==State.BREWING:
		elapsed+=delta
		var u:=clampf(elapsed/BREW_SECONDS,0.0,1.0)
		var tilt:=smoothstep(.29,.51,u)*(1.-smoothstep(.76,.95,u))
		kettle.position=Vector3(-.76+.18*tilt,1.26+.19*tilt,-1.29)
		kettle.rotation.z=-.76*tilt
		tea.visible=u>.49
		tea.position.y=lerpf(1.25,1.36,smoothstep(.48,.78,u))
		# The little liquid ribbon bridges the actual moving spout to the
		# cup, rather than running through the metal when the pot tilts.
		var mouth:=kettle.transform*Vector3(.163+sin(.78)*.195,.152+cos(.78)*.195,0)
		var surface:=Vector3(CUP_X,tea.position.y+.006,-1.29)
		var thread:=mouth-surface
		var began_pouring := not stream.visible and tilt > .94
		stream.visible=tilt>.94
		if stream.visible:
			var yy:=thread.normalized()
			var xx:=yy.cross(Vector3.FORWARD).normalized()
			stream.transform=Transform3D(Basis(xx,yy,xx.cross(yy)).scaled_local(Vector3(.011,thread.length(),.011)),(mouth+surface)*.5)
			if began_pouring: pour_started.emit(to_global(surface))
		dial_hand.rotation.z=-u*PI*1.65
		if u>=1.0:
			phase=State.POURED
			steam.show();_draw_notice()
		return
	if in_reach and Input.is_action_just_pressed("interact"):
		if phase==State.REST:
			phase=State.BREWING;elapsed=0.;steam.hide();tea.hide()
			infusion_started.emit();_draw_notice()
		elif phase==State.POURED:
			cup_count+=1;phase=State.REST;fresh_ticket=.62;tea.hide();steam.hide();dial_hand.rotation.z=0.
			cup_collected.emit(cup_count);_draw_notice()

func _draw_notice() -> void:
	if not is_instance_valid(message): return
	match phase:
		State.REST:
			var copy:String=VIGNETTES[(cup_count-1)%VIGNETTES.size()] if cup_count>0 else "今日夜茶　｜　焙火烏龍"
			message.text=copy+"\n"+("E / X　泡一杯" if in_reach else "入內候茶　•　24 H")
		State.BREWING:
			message.text="聽水聲，等茶開。\nSTEEPING"
		State.POURED:
			message.text="茶已好。\n"+("E / X　取茶箋" if in_reach else "替你留著　•　READY")
