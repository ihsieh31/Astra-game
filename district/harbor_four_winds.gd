extends RefCounted
## Street-facing dry noodle workshop; not an entry portal or an interactable.
const FINISH:=preload("res://district/four_winds_finish.gdshader")
const GLASS:=preload("res://district/four_winds_glass.gdshader")
const TEXTURE:=preload("res://landmark/art/aggregate.png")
enum { PAINT, WOOD, IRON, STEEL, BRASS, DOUGH, NOODLE, CERAMIC, LINEN, TILE, SACK, GASKET }
var pts:=[PackedVector3Array(),PackedVector3Array()]
var nrms:=[PackedVector3Array(),PackedVector3Array()]
var tex:=[PackedVector2Array(),PackedVector2Array()]
var swatches:=[PackedVector2Array(),PackedVector2Array()]
var near_indices:=[PackedInt32Array(),PackedInt32Array()]
var far_indices:=PackedInt32Array()
var layer:=0
var mode:=0 # 0 uses both LODs, 1 fine-only, 2 distance proxy only
var tint:=.5

static func replace(host:Node3D,face:float,side:float,z:float,width:float,depth:float,height:float,clear:float,shell:Material)->void:
	const RECESS:=1.07
	const HEADER:=2.50
	var cx:=face+side*depth*.5
	# No proxy: the legacy full-size collidable box contains clear glazing.
	# Use the unchanged collision register, a truly opaque back, and a cut-away
	# visual lower front. Roof and outer walls are left on the same coordinates.
	host.call("_collide_box",Vector3(cx,height*.5,z),Vector3(depth,height,width))
	host.call("_box",Vector3(cx,(height+HEADER)*.5,z),Vector3(depth,height-HEADER,width),shell)
	host.call("_box",Vector3(face+side*(depth+RECESS)*.5,HEADER*.5,z),Vector3(depth-RECESS,HEADER,width),shell)
	host.call("_box",Vector3(face+side*RECESS*.5,.218,z),Vector3(RECESS,.436,width),shell)
	var end_pad:=(width-clear)*.5
	for sign_dir:float in [-1.,1.]:
		host.call("_box",Vector3(face+side*RECESS*.5,(HEADER+.436)*.5,z+sign_dir*(clear*.5+end_pad*.5)),Vector3(RECESS,HEADER-.436,end_pad),shell)
	var shop:=Node3D.new()
	shop.name="FourWindsPrep"
	shop.position=Vector3(face,0,z);shop.rotation.y=0. if side<0. else PI
	host.add_child(shop)
	var b:=new()
	b._make(clear)
	for i in 2:
		var piece:=MeshInstance3D.new()
		piece.name="BenchAndDryingFixtures" if i==0 else "SeatedFrontGlass"
		piece.mesh=b._mesh(i)
		var material:=ShaderMaterial.new()
		material.shader=FINISH if i==0 else GLASS
		if i==0:material.set_shader_parameter("grain",TEXTURE)
		else:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override=material
		shop.add_child(piece)

func _mesh(i:int)->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pts[i];a[Mesh.ARRAY_NORMAL]=nrms[i]
	a[Mesh.ARRAY_TEX_UV]=tex[i];a[Mesh.ARRAY_TEX_UV2]=swatches[i];a[Mesh.ARRAY_INDEX]=near_indices[i]
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.0052:far_indices} if i==0 else {})
	return out

func _face(points:Array,k:int,direction:Vector3)->void:
	var first:int=pts[layer].size()
	var unit:=(Vector3(points[1])-Vector3(points[0])).cross(Vector3(points[2])-Vector3(points[0])).normalized()
	if unit.length_squared()<.9:return
	var reverse:=unit.dot(direction)<0.
	if reverse:unit=-unit
	for j in points.size():
		pts[layer].append(points[j])
		nrms[layer].append(unit)
		tex[layer].append([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][j] if points.size()==4 else Vector2(.5,.5))
		swatches[layer].append(Vector2(k,tint))
	for j in range(1,points.size()-1):
		var b:=first+j if reverse else first+j+1
		var c:=first+j+1 if reverse else first+j
		if mode!=2:
			near_indices[layer].append(first);near_indices[layer].append(b);near_indices[layer].append(c)
		if layer==0 and mode!=1:
			far_indices.append(first);far_indices.append(b);far_indices.append(c)

func _box(o:Vector3,size:Vector3,k:int)->void:
	var h:=size*.5
	var a:=o+Vector3(h.x,-h.y,-h.z);var b:=o+Vector3(h.x,-h.y,h.z)
	var c:=o+Vector3(h.x,h.y,h.z);var d:=o+Vector3(h.x,h.y,-h.z)
	var back:=Vector3.LEFT*size.x
	_face([a,b,c,d],k,Vector3.RIGHT)
	_face([a+back,b+back,c+back,d+back],k,Vector3.LEFT)
	_face([a,a+back,d+back,d],k,Vector3.FORWARD)
	_face([b,b+back,c+back,c],k,Vector3.BACK)
	_face([a,b,b+back,a+back],k,Vector3.DOWN)
	_face([d,c,c+back,d+back],k,Vector3.UP)

func _lathe(center:Vector3,axis:Vector3,profile:Array,k:int,sides:int,ends:=false)->void:
	var u:=(Vector3.RIGHT if absf(axis.y)>.90 else Vector3.UP).slide(axis).normalized()
	var v:=axis.cross(u)
	var rings:Array=[]
	for q:Vector2 in profile:
		var ring:Array=[]
		for i in sides:ring.append(center+axis*q.y+q.x*(u*cos(TAU*i/sides)+v*sin(TAU*i/sides)))
		rings.append(ring)
	for j in rings.size()-1:
		var q:Vector2=profile[j];var r:Vector2=profile[j+1]
		for i in sides:
			var e:=(i+1)%sides
			var normal:=(u*cos(TAU*(i+.5)/sides)+v*sin(TAU*(i+.5)/sides))*signf(r.y-q.y)
			if absf(r.y-q.y)<.000001:normal=-axis*signf(r.x-q.x)
			_face([rings[j][i],rings[j][e],rings[j+1][e],rings[j+1][i]],k,normal)
	if ends:
		_face(rings[0],k,-axis);_face(rings[-1],k,axis)

func _rod(a:Vector3,b:Vector3,rad:float,k:int,fine:int=10,coarse:int=4)->void:
	var v:=[Vector2(rad,0.),Vector2(rad,a.distance_to(b))]
	var axis:=(b-a).normalized()
	var prior:=mode
	if mode!=2:
		mode=1;_lathe(a,axis,v,k,fine,true)
	if prior!=1 and coarse>=3:
		mode=2;_lathe(a,axis,v,k,coarse,true)
	mode=prior

func _bay(z:float,w:float,no:int)->void:
	var base:=.617 if no!=2 else .739
	for offset:float in [-.5,.5]:
		var pivot:=z+offset*w
		_box(Vector3(-.059,1.459,pivot),Vector3(.153,1.969,.100),PAINT)
		mode=1
		_box(Vector3(.015,1.482,pivot),Vector3(.024,1.900,.021),WOOD)
		_box(Vector3(-.117,1.508,pivot-offset*.068),Vector3(.027,1.810,.035),GASKET)
		_box(Vector3(.006,.559,pivot),Vector3(.061,.217,.118),STEEL)
		_rod(Vector3(.030,.535,pivot),Vector3(.045,.535,pivot),.008,BRASS,7,0)
		_rod(Vector3(.030,.610,pivot),Vector3(.045,.610,pivot),.008,BRASS,7,0)
		mode=0
	_box(Vector3(-.054,2.403,z),Vector3(.172,.092,w+.112),PAINT)
	_box(Vector3(-.041,base,z),Vector3(.225,.077,w+.111),WOOD)
	_box(Vector3(-.112,(.459+base)*.5,z),Vector3(.073,base-.459,w-.040),TILE)
	if no in [1,2]:
		_box(Vector3(-.056,2.033,z),Vector3(.117,.053,w),PAINT)
	# Seated 4 mm glass. The kitchen uses no new emitter, water or steam.
	var aperture:=[Vector2(base+.040,2.355)] if no in [0,3] else [Vector2(base+.040,2.009),Vector2(2.058,2.355)]
	layer=1
	tint=.74 if no==2 else .12
	for interval:Vector2 in aperture:
		_box(Vector3(-.101,(interval.x+interval.y)*.5,z),Vector3(.004,interval.y-interval.x,w-.065),GASKET)
	tint=.5;layer=0
	_box(Vector3(-.998,1.417,z),Vector3(.047,1.882,w+.082),TILE)
	_box(Vector3(-.576,.481,z),Vector3(.926,.057,w+.084),WOOD)
	mode=1
	_box(Vector3(-.952,1.030,z),Vector3(.031,.063,w+.080),WOOD)
	mode=0

func _bench(z:float,y:float,w:float)->void:
	_box(Vector3(-.516,y,z),Vector3(.569,.079,w),WOOD)
	_box(Vector3(-.676,(y+.510)*.5,z),Vector3(.225,y-.507,w*.91),PAINT)
	mode=1
	_box(Vector3(-.531,y-.102,z),Vector3(.039,.117,w*.72),WOOD)
	_box(Vector3(-.494,y-.105,z),Vector3(.043,.024,.120),BRASS)
	_box(Vector3(-.236,y+.018,z),Vector3(.028,.046,w*.96),WOOD)
	mode=0

func _noodles(z:float)->void:
	_bench(z,.808,1.38)
	for q:float in [-.587,.587]:
		_box(Vector3(-.465,1.351,z+q),Vector3(.087,1.009,.066),WOOD)
	_rod(Vector3(-.443,1.791,z-.623),Vector3(-.443,1.791,z+.625),.015,WOOD,12,5)
	mode=1
	_rod(Vector3(-.680,1.722,z-.574),Vector3(-.680,1.722,z+.572),.012,WOOD,10,0)
	mode=0
	for bunch in 6:
		var c:=z+(bunch-2.5)*.178
		var short:=.113*(.50+.50*sin(bunch*3.61))
		mode=1
		for strand in 9:
			var pos:=c+(strand-4)*.0129
			var length:=.615-short+.024*cos(strand*2.41+bunch)
			var front:=Vector3(-.421,1.799,pos)
			var mid:=front+Vector3(.009,-.282,.009*sin(strand*1.83+bunch))
			var down:=front+Vector3(.015,-length,.022*cos(strand*2.31+bunch))
			var b:=Vector3.BACK*(.0043+.0011*sin(strand*4.))
			_face([front-b,front+b,mid+b,mid-b],NOODLE,Vector3.RIGHT)
			_face([mid-b,mid+b,down+b,down-b],NOODLE,Vector3.RIGHT)
			_face([front-b,front+b,front-Vector3(.050,.038,0)+b,front-Vector3(.050,.038,0)-b],NOODLE,Vector3.UP)
		mode=2
		var y:=1.798
		_face([Vector3(-.427,y,c-.058),Vector3(-.427,y,c+.058),Vector3(-.400,1.196+short,c+.061),Vector3(-.402,1.175+short,c-.055)],NOODLE,Vector3.RIGHT)
		mode=0
	# Resting catch tray, not a kitchen steam or water source.
	_box(Vector3(-.444,.858,z+.061),Vector3(.289,.021,.854),WOOD)
	for ends:float in [-1.,1.]:
		mode=1
		_box(Vector3(-.439,.880,z+.061+ends*.414),Vector3(.293,.054,.026),WOOD)
		mode=0

func _wheel(center:Vector3)->void:
	var profile:=[Vector2(.120,0.),Vector2(.147,0.),Vector2(.154,.013),Vector2(.148,.026),Vector2(.125,.027),Vector2(.120,.019),Vector2(.120,0.)]
	mode=1
	_lathe(center,Vector3.FORWARD,profile,IRON,30)
	mode=2
	_lathe(center,Vector3.FORWARD,[Vector2(.120,0.),Vector2(.154,0.),Vector2(.154,.018),Vector2(.120,.018),Vector2(.120,0.)],IRON,8)
	mode=0
	_rod(center+Vector3.FORWARD*.009,center+Vector3.BACK*.078,.034,BRASS,14,5)
	for i in 4:
		var angle:=TAU*i/4.+.32
		var d:=Vector3(cos(angle),sin(angle),0.)
		_rod(center+d*.029,center+d*.131,.010,IRON,6,3)
	mode=1
	var hand:=center+Vector3(.122,-.072,-.021)
	_rod(hand,hand+Vector3.FORWARD*.091,.014,STEEL,10,0)
	_rod(hand+Vector3.FORWARD*.062,hand+Vector3.FORWARD*.110,.021,WOOD,10,0)
	mode=0

func _pinion(c:Vector3,phase:float)->void:
	# Tooth shoulders have real depth; the two parallel roller axles share
	# this pitched pair. Subpixel teeth are not a second distant draw.
	mode=1
	var face_end:=Vector3.FORWARD*.017
	for i in 40:
		var ni:=(i+1)%40
		var a:=TAU*i/40.+phase;var b:=TAU*ni/40.+phase
		var r0:=.051 if i%4 in [1,2] else .043
		var r1:=.051 if ni%4 in [1,2] else .043
		var p:=c+Vector3(cos(a)*r0,sin(a)*r0,0)
		var q:=c+Vector3(cos(b)*r1,sin(b)*r1,0)
		_face([c,p,q],BRASS,Vector3.BACK)
		_face([c+face_end,p+face_end,q+face_end],BRASS,Vector3.FORWARD)
		_face([p,q,q+face_end,p+face_end],BRASS,(p+q)*.50-c)
	mode=0

func _roller(z:float)->void:
	_bench(z,.944,1.34)
	var c:=Vector3(-.536,1.261,z+.021)
	for q:float in [-1.,1.]:
		_box(c+Vector3(0,-.139,q*.266),Vector3(.310,.199,.071),IRON)
		_box(c+Vector3(.028,.045,q*.266),Vector3(.321,.231,.054),PAINT)
		mode=1
		for height:float in [-.032,.067]:
			_rod(c+Vector3(0,height,q*.265),c+Vector3(0,height,q*.303),.025,BRASS,12,0)
		mode=0
	# Two steel rollers, with enough non-intersecting separation for the sheet.
	for h:float in [-.007,.092]:
		_rod(c+Vector3(.051,h,-.271),c+Vector3(.051,h,.271),.039,STEEL,20,7)
	# Handwheel is concentric with the lower roller and joined by the shaft.
	_pinion(c+Vector3(.051,-.007,-.306),0.)
	_pinion(c+Vector3(.051,.092,-.306),PI*.05)
	_wheel(c+Vector3(.051,-.007,-.343))
	mode=1
	for side:float in [-1.,1.]:
		var screw:=c+Vector3(.045,.157,side*.264)
		_rod(screw,screw+Vector3.UP*.075,.010,IRON,10,0)
		_rod(screw+Vector3(-.044,.071,0),screw+Vector3(.044,.071,0),.012,WOOD,10,0)
	mode=0
	var a:=c+Vector3(.057,.037,-.154)
	var b:=c+Vector3(.057,.037,.154)
	var front0:=c+Vector3(.295,-.049,-.149)
	var front1:=c+Vector3(.294,-.055,.132)
	var bend0:=front0+Vector3(.046,-.058,-.006)
	var bend1:=front1+Vector3(.043,-.071,.014)
	_face([a,b,front1,front0],DOUGH,Vector3.UP)
	_face([front0,front1,bend1,bend0],DOUGH,Vector3.UP)
	_face([bend0,bend1,front1,front0],DOUGH,Vector3.DOWN)
	mode=1
	_rod(Vector3(-.469,1.009,z+.406),Vector3(-.291,1.017,z+.383),.023,WOOD,14,0)
	mode=0
	_box(Vector3(-.622,1.079,z-.461),Vector3(.327,.036,.179),WOOD)

func _bag(c:Vector3,w:float,h:float)->void:
	var outline:Array[Vector2]=[Vector2(.76,0),Vector2(.98,.055),Vector2(1.,.41),Vector2(.87,.63),Vector2(.66,.78),Vector2(.42,.86),Vector2(.54,1.)]
	mode=1
	_lathe(c,Vector3.UP,_scaled_bag(outline,w,h),SACK,12,true)
	mode=2
	_lathe(c,Vector3.UP,_scaled_bag([outline[0],outline[2],outline[4],outline[6]],w,h),SACK,5,true)
	mode=0
	mode=1
	_lathe(c+Vector3.UP*h*.839,Vector3.UP,[Vector2(w*.459,0.),Vector2(w*.497,.010),Vector2(w*.452,.017)],LINEN,10,false)
	mode=0
func _scaled_bag(data:Array,w:float,h:float)->Array:
	var out:Array=[]
	for q:Vector2 in data:out.append(Vector2(q.x*w,q.y*h))
	return out

func _flour(z:float)->void:
	_bench(z,.753,1.25)
	_bag(Vector3(-.504,.792,z+.302),.193,.624)
	tint=.24
	_bag(Vector3(-.493,.791,z-.177),.161,.494)
	tint=.5
	mode=1
	_box(Vector3(-.816,1.728,z),Vector3(.226,.056,1.28),WOOD)
	for a:float in [-.443,.427]:
		_box(Vector3(-.844,1.631,z+a),Vector3(.155,.146,.052),IRON)
	mode=0

func _prep(z:float)->void:
	_bench(z,.944,1.34)
	mode=1
	var c:=Vector3(-.434,1.0,z+.341)
	_lathe(c,Vector3.UP,[Vector2(.045,0.),Vector2(.055,.009),Vector2(.102,.046),Vector2(.108,.058),Vector2(.102,.063),Vector2(.071,.026),Vector2(.032,.020)],CERAMIC,30,true)
	_lathe(c+Vector3(0,.026,-.012),Vector3.UP,[Vector2(.043,0.),Vector2(.051,.008),Vector2(.094,.042),Vector2(.101,.053),Vector2(.092,.057),Vector2(.058,.017)],CERAMIC,26,true)
	mode=2
	_lathe(c,Vector3.UP,[Vector2(.052,0.),Vector2(.102,.062),Vector2(.052,.042)],CERAMIC,8,false)
	mode=0
	_box(Vector3(-.515,.998,z-.192),Vector3(.341,.032,.517),WOOD)
	_rod(Vector3(-.433,1.034,z-.451),Vector3(-.462,1.034,z-.084),.028,WOOD,14,6)
	mode=1
	_rod(Vector3(-.433,1.034,z-.493),Vector3(-.465,1.034,z-.042),.013,WOOD,9,0)
	_face([Vector3(-.359,1.018,z-.022),Vector3(-.328,1.018,z+.117),Vector3(-.574,1.018,z+.145),Vector3(-.602,1.015,z-.014)],DOUGH,Vector3.UP)
	mode=0

func _make(clear:float)->void:
	var bay:=clear*.25
	for i in 4:
		var z:=(i-1.5)*bay
		_bay(z,bay-.17,i)
		match i:
			0:_noodles(z)
			1:_roller(z)
			2:_flour(z)
			3:_prep(z)
