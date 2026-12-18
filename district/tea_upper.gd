extends RefCounted
## Layered circa-1960s upper elevation for the night tea front. True openings,
## usable furniture scale, original finished wood and a sheltered cavity.
const PLASTER := preload("res://district/tea_plaster.gdshader")
const CAVITY := .98
const KNEE := 3.80
const HEAD := 5.18
const OPENING := 1.46

static func build(host, face: float, side: float, z: float, width: float, depth: float, height: float, base: float) -> void:
	var masonry := ShaderMaterial.new()
	masonry.shader=PLASTER
	masonry.resource_name="brushed ochre lime exterior"
	masonry.set_shader_parameter("tint",Color("847563"))
	var reveal := host._tile(Color("b2a284")) as Material
	var leaf: Material=host._material("tea blue green oil paint",Color("42625c"),.57,.04)
	var edge: Material=host._material("tea worn edge grain",Color("765941"),.66)
	var steel: Material=host._material("tea blackened hinge brass",Color("696457"),.43,.54)
	var sill: Material=host._material("tea rounded sandstone sill",Color("877668"),.63)
	var inner: Material=host._material("tea unlit stair interior",Color("3e3b33"),.92)
	var thin: Material=host._material("tea thin evening muslin",Color("ac8f62"),.79,0.,Color("dd9f61"),.23)
	var trim: Material=host._material("tea upper timber muted olive",Color("48564f"),.60,.14)
	# Hide only the front wedge where openings are carved. The structural
	# body and its collision footprint remain exactly as authored below.
	host._collide_box(Vector3(face+side*depth*.5,(height+base)*.5,z),Vector3(depth,height-base,width))
	host._box(Vector3(face+side*(depth+CAVITY)*.5,(height+base)*.5,z),Vector3(depth-CAVITY,height-base,width),masonry)
	host._box(Vector3(face+side*CAVITY*.5,(KNEE+base)*.5,z),Vector3(CAVITY,KNEE-base,width),masonry)
	host._box(Vector3(face+side*CAVITY*.5,(HEAD+height)*.5,z),Vector3(CAVITY,height-HEAD,width),masonry)
	var centers: Array[float]=[z-width*.277,z,z+width*.283]
	var left:=z-width*.5
	for i in centers.size():
		var p:=centers[i]
		var cut:=p-OPENING*.5
		_pier(host,face,side,left,cut,masonry)
		_window(host,face,side,p,i,reveal,leaf,edge,steel,sill,inner,thin)
		left=p+OPENING*.5
	_pier(host,face,side,left,z+width*.5,masonry)
	# A shallow continuous tile drip string sits below all three casements.
	host._box(Vector3(face-side*.063,3.746,z),Vector3(.153,.075,width-.16),sill)
	host._box(Vector3(face-side*.104,3.707,z),Vector3(.129,.036,width-.20),trim)

static func _pier(host,face:float,side:float,from:float,to:float,plaster:Material)->void:
	host._box(Vector3(face+side*CAVITY*.5,(KNEE+HEAD)*.5,(from+to)*.5),Vector3(CAVITY,HEAD-KNEE,to-from),plaster)

static func _window(host,face:float,side:float,z:float,i:int,tile:Material,paint:Material,wood:Material,metal:Material,stone:Material,dark:Material,cloth:Material)->void:
	const HEIGHT:=HEAD-KNEE
	var y:=(KNEE+HEAD)*.5
	# Bright glazed returns make the recessed frame readable from the road as
	# well as close to the opposite sidewalk, rather than painted onto it.
	for edge_z:float in [-1.,1.]:
		var p:=z+edge_z*(OPENING*.5-.024)
		host._box(Vector3(face+side*.43,y,p),Vector3(.88,HEIGHT,.048),tile)
		host._box(Vector3(face+side*.14,y,p-edge_z*.028),Vector3(.18,HEIGHT+.024,.074),paint)
	host._box(Vector3(face+side*.38,HEAD-.032,z),Vector3(.77,.066,OPENING),tile)
	host._box(Vector3(face+side*.24,KNEE+.037,z),Vector3(.96,.073,OPENING+.14),stone,false,0.,0.,-side*.045)
	host._box(Vector3(face-side*.225,KNEE+.011,z),Vector3(.12,.075,OPENING+.168),stone)
	host._box(Vector3(face+side*.918,y,z),Vector3(.055,HEIGHT,OPENING),dark)
	var frame:=face+side*.30
	for u:float in [-.60,0.,.60]:
		host._box(Vector3(frame,y,z+u),Vector3(.105,1.24,.054),paint)
		host._box(Vector3(frame-side*.058,y+.023,z+u),Vector3(.019,1.12,.028),wood)
	for v:float in [-.60,.14,.60]:
		host._box(Vector3(frame,y+v,z),Vector3(.107,.050,1.24),paint)
	# One unevenly hung reed screen and two slightly opened solid casement
	# leaves let the parallax show room depth instead of hiding it with glow.
	if i==1:
		for k in 21:
			var drop:=.30+.095*sin(float(k)*.23)
			var p:=z+(float(k)-10.)*.054
			host._box(Vector3(face+side*.52+sin(float(k)*.75)*.043,y+.57-drop*.5,p),Vector3(.045,drop,.062),cloth)
		for k in range(8):
			var py:=y-.44+float(k)*.084
			host._pipe(Vector3(face+side*.49,py,z-.58),Vector3(face+side*.49,py,z+.58),.015,wood,1.,8)
	else:
		var flipped:=1. if i==0 else -1.
		var swing:=.48 if i==0 else .80
		var hinge:=Vector3(frame,y-.21,z+flipped*.552)
		var leaf_yaw:=flipped*side*swing
		var az:=Basis(Vector3.UP,leaf_yaw)
		for p:float in [-.495,0.]:
			var center:=hinge+az*Vector3(0.,0.,p*flipped)
			host._box(center,Vector3(.073,.766,.069),paint,false,leaf_yaw)
		for q:float in [-.338,.338]:
			host._box(hinge+az*Vector3(0.,q,-flipped*.246),Vector3(.075,.071,.54),paint,false,leaf_yaw)
		for k in 9:
			host._box(hinge+az*Vector3(-side*.005,(float(k)-4.)*.067,-flipped*.25),Vector3(.058,.041,.489),wood,false,leaf_yaw,side*.48)
		for y_o:float in [-.25,.258]:
			host._pipe(hinge+Vector3(0.,y_o-.034,0.),hinge+Vector3(0.,y_o+.025,0.),.014,metal,1.,10)
		# The far side remains visible past the swung shutter.
		host._box(Vector3(face+side*.70,y-.49,z-flipped*.43),Vector3(.21,.091,.34),wood)
