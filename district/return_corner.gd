extends RefCounted
## South of the shops: the former ice works' weigh yard and a rain-sheltered
## overlook. Front surfaces are collidable; the hillside is intentionally
## non-playable distant geometry behind the yard's physical retaining wall.

static func build(d) -> void:
	var concrete: Material = d._material("washed yard concrete",Color("626961"),.79)
	var edge: Material = d._material("wet granite coping",Color("667574"),.49,.13)
	var iron: Material = d._material("marine oxide",Color("38524f"),.54,.39)
	var enamel: Material = d._material("faded brick red enamel",Color("884b40"),.55,.18)
	var warm: Material = d._material("yard worklight glass",Color("b89c6b"),.37,.07,Color("ffaa56"),1.9)
	var asphalt := ShaderMaterial.new()
	asphalt.shader = preload("res://district/asphalt.gdshader")
	d._box(Vector3(0,-.20,37),Vector3(51.8,.38,20),concrete,true)
	d._box(Vector3(0,-.015,36.93),Vector3(11.26,.03,19.86),asphalt)
	d._box(Vector3(0,1.16,47.12),Vector3(52.,2.4,.72),concrete,true)
	d._box(Vector3(0,2.38,47.12),Vector3(52.3,.15,.95),edge)
	# Copper scuppers and patched expansion joints along the retaining wall.
	for j: int in range(-6,7):
		var wx := float(j)*3.94
		d._box(Vector3(wx,1.18,46.747),Vector3(.036,2.18,.028),iron)
		if j%2 == 0:
			d._pipe(Vector3(wx+.64,.49,46.77),Vector3(wx+.64,.49,46.60),.116,iron,1.,12)
			d._box(Vector3(wx+.64,.23,46.745),Vector3(.22,.25,.025),edge)
	d._box(Vector3(0,1.64,46.74),Vector3(50.9,.064,.03),edge)
	d._box(Vector3(-25.57,.74,37.1),Vector3(.68,1.48,20.9),concrete,true)
	# Five-meter open gate to the working pier at z=30…35; keep both flanks
	# solid and end caps outside pedestrian clearance.
	for span: Vector2 in [Vector2(26.65,30.0),Vector2(35.0,47.55)]:
		d._box(Vector3(25.57,.74,(span.x+span.y)*.5),Vector3(.68,1.48,span.y-span.x),concrete,true)
		for limit: float in [span.x,span.y]:
			d._box(Vector3(25.57,1.49,limit),Vector3(.72,.14,.15),edge)
	_pier_waymark(d, iron, warm)
	# A pair of low continuous inclines rather than decorative unwalkable stairs.
	# Ramp collision has its local top edge matched to the flat landing at 38.8.
	const DECK_HEIGHT := .80
	const RUN := 9.8
	var angle := atan(DECK_HEIGHT/RUN)
	var actual_len := sqrt(RUN*RUN+DECK_HEIGHT*DECK_HEIGHT)
	var normal := Vector3(0,cos(angle),-sin(angle))
	for x: float in [8.,14.8]:
		d._box(Vector3(x,DECK_HEIGHT*.5,33.9)-normal*.12,Vector3(2.95,.24,actual_len),edge,true,0.,-angle)
		# Low exterior curb tracks the ramp; curved handrails connect the rails.
		for k: float in [-1.,1.]:
			var x_rail := x+k*1.39
			d._pipe(Vector3(x_rail,.83,29.1),Vector3(x_rail,1.61,38.76),.042,iron,1.,12)
			for z: float in [29.18,32.28,35.6,38.64]:
				var base := Vector3(x_rail,(z-29.)*DECK_HEIGHT/RUN,z)
				d._pipe(base,base+Vector3.UP*.80,.039,iron)
	d._box(Vector3(11.4,.38,41.23),Vector3(9.76,.84,4.86),edge,true)
	for g: int in range(12):
		d._box(Vector3(6.68+float(g)*.86,.803,41.23),Vector3(.015,.006,4.82),concrete)
	for k: float in [6.53,16.25]:
		d._box(Vector3(k,1.24,41.45),Vector3(.13,.86,4.44),iron,true)
	d._box(Vector3(11.4,1.24,43.66),Vector3(9.86,.9,.14),iron,true)
	# A subtle low roof frames the hillside and leaves the main roadway open.
	for x: float in [6.95,15.85]:
		d._box(Vector3(x,2.2,43.03),Vector3(.14,2.85,.14),iron,true)
		d._pipe(Vector3(x,2.78,43.03),Vector3(x,3.4,41.65),.055,iron)
	d._camera_cover_box(Vector3(11.4,3.48,41.92),Vector3(10.21,.145,3.18),iron,.071)
	d._camera_cover_box(Vector3(11.44,3.34,40.34),Vector3(10.24,.21,.1),enamel)
	d._box(Vector3(11.32,3.35,41.42),Vector3(2.41,.058,.11),warm)
	d._local_light(Vector3(11.4,3.0,41.4),Color("ffb976"),1.3,6.5)
	d._label("南灣   /   BAY WALK",Vector3(11.45,3.30,40.26),3.13,Color("edd7ab"),PI,40)
	for x: float in [10.,12.7]:
		d._box(Vector3(x,1.07,42.79),Vector3(.09,.54,.36),iron,true)
	d._box(Vector3(11.35,1.40,42.77),Vector3(3.42,.13,.46),enamel,true)
	# Hand painted route ticks on what was a dry weighbridge.
	for z: float in [29.,31.2,33.4,35.6,37.8,40.,42.2]:
		for side: float in [-1.,1.]:
			d._box(Vector3(side*5.0,.013,z),Vector3(.39,.012,.09),edge)
	_weigh_house(d,iron,enamel,edge,warm)
	_skyline(d)


static func _pier_waymark(d, iron: Material, warm: Material) -> void:
	var board: Material = d._material("pier enamel blue",Color("204a55"),.54,.15)
	var paint: Material = d._material("pier waymark muted yellow",Color("c4a774"),.81)
	# Two side-of-route signs with unambiguous full geometry arrow on the
	# first panel. Text never crosses the old walking/ramp spine.
	for x: float in [5.9,22.5]:
		var z := 28.13 if x<10.0 else 35.72
		d._box(Vector3(x,1.97,z),Vector3(2.85,.46,.08),board)
		for side:float in [-1.,1.]:
			d._box(Vector3(x+side*1.12,.89,z+.04),Vector3(.085,1.78,.081),iron)
		d._box(Vector3(x,2.23,z-.06),Vector3(2.81,.028,.064),warm)
		d._label("南灣 / EAST TALLY",Vector3(x-.13,1.97,z-.052),2.43,Color("f6dfac"),PI,32)
		d._box(Vector3(x+1.13,1.96,z-.052),Vector3(.20,.025,.016),paint)
		d._pipe(Vector3(x+1.16,2.018,z-.057),Vector3(x+1.27,1.96,z-.057),.016,paint,1.,6)
		d._pipe(Vector3(x+1.16,1.902,z-.057),Vector3(x+1.27,1.96,z-.057),.016,paint,1.,6)
	for x:float in [21.45,23.63,24.92]:
		d._box(Vector3(x,.009,32.53),Vector3(.54,.012,.095),paint)
		for side:float in [-1.,1.]:
			d._box(Vector3(x+.25,.01,32.53+side*.091),Vector3(.30,.012,.072),paint,false,side*PI*.25)


static func _weigh_house(d,iron: Material,enamel: Material,edge: Material,warm: Material) -> void:
	var plaster: Material = d._material("weigh house salt limewash",Color("867660"),.91)
	var dark: Material = d._material("wet signal glass",Color("202f37"),.28,.34)
	var roof: Material = d._material("old exchange roof",Color("38484c"),.78,.18)
	d._box(Vector3(-12.1,2.12,39.69),Vector3(10.6,4.28,7.88),plaster,true)
	# Butterfly skylight shared by both faces; right wall carries the tide clock.
	d._box(Vector3(-14.83,4.76,39.7),Vector3(5.9,.23,8.54),roof,false,0.,0.,.154)
	d._box(Vector3(-9.37,4.76,39.7),Vector3(5.87,.23,8.54),roof,false,0.,0.,-.154)
	for x: float in [-15.53,-13.84,-12.15,-10.46]:
		d._box(Vector3(x,2.3,35.71),Vector3(1.35,1.65,.14),iron)
		d._box(Vector3(x,2.32,35.61),Vector3(1.13,1.39,.08),warm)
		d._box(Vector3(x,2.33,35.55),Vector3(.055,1.41,.07),dark)
		d._box(Vector3(x,2.53,35.55),Vector3(1.15,.055,.07),dark)
	d._box(Vector3(-8.41,1.53,35.72),Vector3(1.47,2.96,.14),iron)
	d._box(Vector3(-8.41,2.12,35.63),Vector3(1.13,.74,.05),dark)
	d._box(Vector3(-12.01,3.76,35.55),Vector3(8.96,.61,.26),enamel)
	d._label("WUGANG  /  ICE EXCHANGE",Vector3(-12.12,3.76,35.39),5.44,Color("e9d8b9"),PI,42)
	d._box(Vector3(-12.2,3.40,34.97),Vector3(10.96,.10,1.63),edge,false,0.,-.10)
	for x: float in [-16.88,-7.27]:
		d._pipe(Vector3(x,2.56,35.67),Vector3(x,3.46,34.27),.047,iron)
	d._local_light(Vector3(-13.36,2.75,34.71),Color("ffbc7d"),1.85,6.0)
	# Gasketed analog clock, exposed gearing housing and square counterweight.
	d._pipe(Vector3(-6.76,3.8,38.07),Vector3(-6.44,3.8,38.07),.88,iron,1.,32)
	d._pipe(Vector3(-6.42,3.8,38.07),Vector3(-6.4,3.8,38.07),.75,warm,1.,32)
	for k: int in 12:
		var a := float(k)*TAU/12.
		var direction := Vector3(0,cos(a),sin(a))
		d._pipe(Vector3(-6.37,3.8,38.07)+direction*.56,Vector3(-6.37,3.8,38.07)+direction*.69,.026,dark,1.,8)
	d._pipe(Vector3(-6.34,3.8,38.07),Vector3(-6.34,4.02,38.34),.045,dark)
	d._pipe(Vector3(-6.33,3.8,38.07),Vector3(-6.33,3.42,37.75),.031,dark)

static func _skyline(d) -> void:
	var corner := Node3D.new()
	corner.name = "SouthTerraces"
	d.add_child(corner)
	# Painterly basalt folds: actual opaque terrain placed through depth, not sky cards.
	# Foreground blocks sit on tiered retaining banks; tier roofs follow each bench.
	var stone: Material = d._material("ridge pine",Color("334848"),.99)
	var distant: Material = d._material("far mountain slate",Color("506469"),.98)
	var granite: Material = d._material("terrace wall",Color("465450"),.96)
	_ridge(corner,127.,10.,63.,28.,.35,distant)
	_ridge(corner,89.,5.,38.,18.,2.26,stone)
	var batches := {}
	var block_mesh := BoxMesh.new()
	var round_mesh := CylinderMesh.new()
	round_mesh.top_radius=1.
	round_mesh.bottom_radius=1.
	round_mesh.height=1.
	round_mesh.radial_segments=12
	round_mesh.rings=0
	var cement: Material = d._material("terraced cement",Color("77817a"),.94)
	var brick: Material = d._material("terraced brick",Color("846b60"),.89)
	var charcoal: Material = d._material("terrace zinc",Color("424f51"),.65,.18)
	var pane: Material = d._material("hill two-room lamp",Color("c3a379"),.42,.07,Color("ffbe83"),1.08)
	var moss: Material = d._material("hill damp mortar",Color("4d5c55"),.95)
	var rail: Material = d._material("hill balcony rail",Color("586661"),.65,.13)
	var shutter: Material = d._material("hill closed storm shutter",Color("536169"),.7,.12)
	var blue: Material = d._material("hill kitchen lamp",Color("698e91"),.45,.1,Color("91c4ba"),.67)
	var rng := RandomNumberGenerator.new()
	rng.seed=194901
	for tier: int in range(3):
		var z := 57. + float(tier)*13.8
		# Tier banks turn slowly with the hillside; individual homes have shared roof patios.
		for i: int in range(-7,8):
			var x := float(i)*10.64+rng.randf_range(-.7,.7)+float(tier%2)*5.0
			var level := 1.4 + float(tier)*3.75 + 2.8*sin(x*.042+1.1)+1.5*cos(x*.087+.5)
			level = maxf(.32,level)
			var bend := 2.2*cos(x*.051+float(tier)*.73)
			var p := Vector3(x,0,z+bend)
			_placed(batches,block_mesh,granite,p+Vector3(0,level*.5,1.1),Vector3(11.0,level,10.45))
			var width := rng.randf_range(5.7,9.0)
			var height := rng.randf_range(3.9,8.2)
			var skin: Material = brick if rng.randf()<.39 else cement
			_placed(batches,block_mesh,skin,p+Vector3(0,level+height*.5,0.),Vector3(width,height,5.95))
			_placed(batches,block_mesh,charcoal,p+Vector3(0,level+height+.08,0.),Vector3(width+.38,.22,6.25))
			# Deep projections cast their own shadow bands instead of window decals.
			_placed(batches,block_mesh,moss,p+Vector3(width*.38,level+1.05,-3.0),Vector3(.69,2.10,.10))
			var balcony_y := level+height*.61
			var balcony_x := width*.19*(1. if i%2==0 else -1.)
			_placed(batches,block_mesh,cement,p+Vector3(balcony_x,balcony_y,-3.43),Vector3(width*.49,.17,1.09))
			_placed(batches,block_mesh,rail,p+Vector3(balcony_x,balcony_y+.61,-3.93),Vector3(width*.49,.074,.091))
			for post: int in range(4):
				_placed(batches,block_mesh,rail,p+Vector3(balcony_x+float(post-1)*width*.14-width*.07,balcony_y+.34,-3.93),Vector3(.068,.56,.068))
			if i%3==1:
				_placed(batches,block_mesh,brick,p+Vector3(-width*.24,level+height+.94,.71),Vector3(width*.40,1.72,3.05))
				_placed(batches,block_mesh,charcoal,p+Vector3(-width*.24,level+height+1.82,.71),Vector3(width*.43,.15,3.26))
				_placed(batches,block_mesh,shutter,p+Vector3(-width*.24,level+height+.89,-.855),Vector3(width*.24,.59,.07))
			if rng.randf()<.52:
				var tank := p+Vector3(width*.22,level+height+.93,.72)
				_placed(batches,round_mesh,charcoal,tank,Vector3(.70,1.6,.70))
				_placed(batches,round_mesh,cement,tank+Vector3.UP*.84,Vector3(.76,.091,.76))
			for floor_num: int in range(2):
				for win: int in range(3):
					var off := rng.randf()<.40
					var wx := -.31*width+float(win)*width*.31
					var wy := level+height*(.285+float(floor_num)*.46)
					var mat: Material = pane if rng.randf()<.69 else blue
					var pane_width := [.76,1.22,.87][posmod(i+win,3)] as float
					var pane_height := height*.168
					_placed(batches,block_mesh,shutter if off else mat,p+Vector3(wx,wy,-2.989),Vector3(pane_width,pane_height,.061))
					_placed(batches,block_mesh,rail,p+Vector3(wx,wy-pane_height*.48,-3.07),Vector3(pane_width+.18,.075,.22))
					if i%4==0 and floor_num==1:
						_placed(batches,block_mesh,charcoal,p+Vector3(wx,wy+pane_height*.58,-3.24),Vector3(pane_width+.42,.093,.64))
					_placed(batches,block_mesh,charcoal,p+Vector3(wx,wy,-3.036),Vector3(.047,pane_height,.052))
	# Roof-top standpipe is a strong, non-repetitive silhouette from the street.
	var beacon := Vector3(19.3,14.75,72.5)
	var strut: Material = d._material("red oxide standpipe",Color("8c5d48"),.7,.25)
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			_placed(batches,block_mesh,strut,beacon+Vector3(sx*1.62,-3.0,sz*1.62),Vector3(.22,6.5,.22))
	_placed(batches,round_mesh,strut,beacon+Vector3(0,1.,0),Vector3(2.63,3.57,2.63))
	_placed(batches,round_mesh,charcoal,beacon+Vector3(0,2.82,0),Vector3(2.74,.14,2.74))
	_placed(batches,round_mesh,charcoal,beacon+Vector3(0,-.82,0),Vector3(2.76,.14,2.76))
	_placed(batches,block_mesh,pane,beacon+Vector3(.0,3.03,-1.94),Vector3(.18,.28,.18))
	for key in batches:
		var batch: Dictionary=batches[key]
		var transforms: Array=batch.t
		var multimesh := MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		multimesh.mesh=batch.m
		multimesh.instance_count=transforms.size()
		for j: int in transforms.size(): multimesh.set_instance_transform(j,transforms[j])
		var instance:=MultiMeshInstance3D.new()
		instance.multimesh=multimesh
		instance.material_override=batch.s
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corner.add_child(instance)

static func _placed(batches:Dictionary,mesh:Mesh,mat:Material,p:Vector3,size:Vector3)->void:
	var key := "%s/%s" % [mesh.get_instance_id(),mat.get_instance_id()]
	if not batches.has(key): batches[key]={"m":mesh,"s":mat,"t":[]}
	batches[key].t.append(Transform3D(Basis.IDENTITY.scaled(size),p))

static func _ridge(corner:Node3D,z:float,base_height:float,height:float,depth:float,phase:float,mat:Material)->void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	var lengths:=PackedFloat32Array([0.,.26,.61,1.])
	var rows:Array[PackedVector3Array]=[]
	for row: int in lengths.size():
		var points:=PackedVector3Array()
		for ix: int in 141:
			var x:float= -210.+float(ix)*3.0
			var contour := .45+.26*sin(x*.029+phase)+.135*sin(x*.074+phase*2.71)+.085*cos(x*.153-phase*2.10)+.033*sin(x*.292+phase)+.018*cos(x*.492+phase*2.55)+.008*sin(x*.973+phase)
			var y:float= -3. if row==0 else base_height+height*contour*lengths[row]
			points.append(Vector3(x,y,z+depth*lengths[row]+sin(x*.049+phase)*3.4))
		rows.append(points)
	for row:int in range(3):
		for i:int in range(140):
			for offset:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				surface.add_vertex(rows[row+offset.y][i+offset.x])
	surface.generate_normals()
	var instance:=MeshInstance3D.new()
	instance.mesh=surface.commit()
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corner.add_child(instance)
