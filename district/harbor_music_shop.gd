extends RefCounted
## Lightly industrial record and instrument retailer. Local +X faces street,
## with every bin, desk and fixture behind the legacy collision facade.
const FINISH:=preload("res://district/music_shop_finish.gdshader")
const GLAZE:=preload("res://district/music_shop_glass.gdshader")
const GRAIN:=preload("res://landmark/art/aggregate.png")
const FONT:=preload("res://district/MusicLabelTC.otf")
enum { COAT, WOOD, AL, RUBBER, BRASS, VINYL, COVER_A, COVER_B, COVER_C, COVER_D, STRIP, WALL, FELT }
var p:=[PackedVector3Array(),PackedVector3Array()]
var n:=[PackedVector3Array(),PackedVector3Array()]
var tex:=[PackedVector2Array(),PackedVector2Array()]
var tags:=[PackedVector2Array(),PackedVector2Array()]
var inds:=[PackedInt32Array(),PackedInt32Array()]
var lod:=PackedInt32Array()
var material_layer:=0
var detail:=0 # 0 both, 1 fine, 2 coarse only
var tint:=.5
var pose:=Transform3D.IDENTITY

static func replace(host:Node3D,face:float,side:float,z:float,width:float,depth:float,height:float,clear:float,shell:Material)->void:
	# Exact old collider and insertion order, without falsely occluding the
	# display. Leave opaque masonry covering the same exterior roof footprint.
	var old:=Vector3(face+side*depth*.5,height*.5,z)
	host.call("_collide_box",old,Vector3(depth,height,width))
	const RECESS:=1.04
	const TOP:=2.51
	var rear:=Vector3(face+side*(depth+RECESS)*.5,TOP*.5,z)
	var rear_size:=Vector3(depth-RECESS,TOP,width)
	host.call("_box",rear,rear_size,shell)
	# Do not author a wall core for this partial rear visual. The preserved
	# collision box also spans the transparent aperture, so neither box
	# satisfies the paired opaque-volume contract of the wall-core trial.
	host.call("_box",Vector3(old.x,(height+TOP)*.5,z),Vector3(depth,height-TOP,width),shell)
	host.call("_box",Vector3(face+side*RECESS*.5,.228,z),Vector3(RECESS,.456,width),shell)
	var pier:=(width-clear)*.5
	for s:float in [-1.,1.]:
		host.call("_box",Vector3(face+side*RECESS*.5,(TOP+.456)*.5,z+s*(clear*.5+pier*.5)),Vector3(RECESS,TOP-.456,pier),shell)
	var model:=new()
	model._make(clear)
	var shop:=Node3D.new();shop.name="SouthBaySound"
	shop.position=Vector3(face,0,z);shop.rotation.y=0. if side<0. else PI
	host.add_child(shop)
	for i in 2:
		var piece:=MeshInstance3D.new()
		piece.name="RecordAndRepairFixtures" if i==0 else "SeatedShopfrontGlazing"
		piece.mesh=model._mesh(i)
		var skin:=ShaderMaterial.new()
		skin.shader=FINISH if i==0 else GLAZE
		if i==0:skin.set_shader_parameter("grain",GRAIN)
		else:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override=skin
		shop.add_child(piece)

static func label(host:Node3D,at:Vector3,yaw:float)->void:
	var sign0:=Label3D.new()
	sign0.name="SouthBaySoundTitle"
	sign0.text="南灣樂局";sign0.font=FONT;sign0.font_size=52;sign0.pixel_size=1.18/(4.*52.*.66)
	sign0.outline_size=0;sign0.modulate=Color("fff7da");sign0.no_depth_test=false;sign0.shaded=false
	sign0.position=at;sign0.rotation.y=yaw;host.add_child(sign0)

func _mesh(i:int)->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=p[i];a[Mesh.ARRAY_NORMAL]=n[i];a[Mesh.ARRAY_TEX_UV]=tex[i];a[Mesh.ARRAY_TEX_UV2]=tags[i];a[Mesh.ARRAY_INDEX]=inds[i]
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.0085:lod} if i==0 else {})
	return mesh

func _face(poly:Array,k:int,out:Vector3,coords:Array=[])->void:
	var i:=material_layer
	var first:int=p[i].size()
	var a:=Vector3(poly[0]);var b:=Vector3(poly[1]);var c:=Vector3(poly[2])
	var normal:=(b-a).cross(c-a).normalized()
	if normal.length_squared()<.8:return
	var reverse:=normal.dot(out)<0.
	if reverse:normal=-normal
	for j in poly.size():
		p[i].append(pose*Vector3(poly[j]));n[i].append(pose.basis*normal)
		var u:=Vector2(.5,.5)
		if j<coords.size():u=coords[j]
		elif poly.size()==4:u=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][j]
		tex[i].append(u);tags[i].append(Vector2(k,tint))
	for j in range(1,poly.size()-1):
		var b0:=first+j if reverse else first+j+1
		var c0:=first+j+1 if reverse else first+j
		if detail!=2:
			inds[i].append(first);inds[i].append(b0);inds[i].append(c0)
		if i==0 and detail!=1:
			lod.append(first);lod.append(b0);lod.append(c0)

func _box(o:Vector3,s:Vector3,m:int,front:=-1)->void:
	var h:=s*.5
	var a:=o+Vector3(h.x,-h.y,-h.z);var b:=o+Vector3(h.x,-h.y,h.z);var c:=o+Vector3(h.x,h.y,h.z);var d:=o+Vector3(h.x,h.y,-h.z)
	var off:=Vector3.LEFT*s.x
	_face([a,b,c,d],m if front<0 else front,Vector3.RIGHT)
	_face([a+off,b+off,c+off,d+off],m,Vector3.LEFT)
	_face([a,a+off,d+off,d],m,Vector3.FORWARD);_face([b,b+off,c+off,c],m,Vector3.BACK)
	_face([a,b,b+off,a+off],m,Vector3.DOWN);_face([d,c,c+off,d+off],m,Vector3.UP)

func _sweep(points:Array,r:float,k:int,count:=10)->void:
	var rows:Array=[]
	var u:=Vector3.ZERO
	for j in points.size():
		var t:=(Vector3(points[mini(j+1,points.size()-1)])-Vector3(points[maxi(j-1,0)])).normalized()
		u=u.slide(t).normalized()
		if u.length_squared()<.8:u=(Vector3.UP if absf(t.y)<.9 else Vector3.RIGHT).slide(t).normalized()
		var v:=t.cross(u)
		var ring:Array=[]
		for i in count:ring.append(Vector3(points[j])+r*(u*cos(TAU*i/count)+v*sin(TAU*i/count)))
		rows.append(ring)
	for j in rows.size()-1:
		for i in count:
			var q:=(i+1)%count
			_face([rows[j][i],rows[j][q],rows[j+1][q],rows[j+1][i]],k,(Vector3(rows[j][i])+Vector3(rows[j][q]))*.5-Vector3(points[j]))
	_face(rows[0],k,Vector3(points[0])-Vector3(points[1]))
	_face(rows[-1],k,Vector3(points[-1])-Vector3(points[-2]))

func _lathe(c:Vector3,a:Vector3,profile:Array,k:int,sides:int,ends:=false)->void:
	var u:=(Vector3.RIGHT if absf(a.y)>.9 else Vector3.UP).slide(a).normalized()
	var w:=a.cross(u)
	for j in profile.size()-1:
		var b:Vector2=profile[j];var d:Vector2=profile[j+1]
		for i in sides:
			var t:=TAU*i/sides;var e:=TAU*(i+1)/sides
			var e0:=u*cos(t)+w*sin(t);var e1:=u*cos(e)+w*sin(e)
			var wanted:=(e0+e1)*signf(d.y-b.y)-a*signf(d.x-b.x)*float(is_equal_approx(d.y,b.y))
			if wanted.length_squared()<.05:wanted=e0+e1
			_face([c+a*b.y+e0*b.x,c+a*b.y+e1*b.x,c+a*d.y+e1*d.x,c+a*d.y+e0*d.x],k,wanted,
				[Vector2(float(i)/sides,b.x*6.),Vector2(float(i+1)/sides,b.x*6.),Vector2(float(i+1)/sides,d.x*6.),Vector2(float(i)/sides,d.x*6.)])
	if ends:
		for end in [0,profile.size()-1]:
			var ring:Array=[]
			var q:Vector2=profile[end]
			for i in sides:ring.append(c+a*q.y+q.x*(u*cos(TAU*i/sides)+w*sin(TAU*i/sides)))
			_face(ring,k,-a if end==0 else a)

func _bar(x:float,y:float,z:float,span:float,high:float,deep:float,k:int)->void:
	_box(Vector3(x,y,z),Vector3(deep,high,span),k)

func _rebated_bay(z:float,w:float,k:int)->void:
	var l:=z-w*.5;var r:=z+w*.5
	var sill:=.612 if k!=3 else .798
	var x:=-.022
	# Thick aluminium storefront extrusion, thin liner and putty seat. The
	# glass sits 30 mm behind the weathering edge, not in front of the jamb.
	for q:float in [l,r]:
		_box(Vector3(x,1.483,q),Vector3(.17,1.902,.103),COAT)
		_box(Vector3(x+.084,1.493,q),Vector3(.019,1.815,.030),AL)
		_box(Vector3(x-.046,(sill+2.36)*.5,q+(.038 if q==l else -.038)),Vector3(.025,2.36-sill,.036),RUBBER)
		var g:=Vector3(x+.039,.525,q)
		_box(g,Vector3(.141,.19,.122),AL)
		detail=1
		_lathe(g+Vector3(.073,0,0),Vector3.RIGHT,[Vector2(.012,0),Vector2(.012,.010),Vector2(.008,.013)],BRASS,6,true)
		detail=0
	_bar(x,2.402,z,w+.105,.087,.168,COAT)
	_bar(x+.023,sill,z,w+.104,.077,.222,AL)
	_bar(x-.069,sill+.038,z,w-.060,.023,.039,RUBBER)
	if k!=0:
		_bar(x,2.087,z,w-.067,.045,.116,COAT)
	_bar(x-.059,(.478+sill)*.5,z,w-.04,sill-.478,.098,COAT)
	material_layer=1
	var bs:=[Vector2(sill+.027,2.372)] if k==0 else [Vector2(sill+.027,2.066),Vector2(2.109,2.372)]
	for extent:Vector2 in bs:
		_box(Vector3(x-.044,(extent.x+extent.y)*.5,z),Vector3(.004,extent.y-extent.x,w-.076),RUBBER)
	material_layer=0
	# One thin practical reflector with a shaded diffuser; never lights up
	# the whole window. Existing street lamps alone illuminate the meshes.
	_bar(-.484,2.243,z,w*.68,.055,.104,COAT)
	_bar(-.443,2.225,z,w*.66,.020,.039,STRIP)
	_bar(-.943,.732,z,w,.458,.068,WALL)
	_bar(-.943,1.643,z,w,1.365,.068,WALL)
	_bar(-.848,.489,z,w,.053,.242,WOOD)

func _hinge(c:Vector3)->void:
	detail=1
	_box(c,Vector3(.023,.093,.072),AL)
	_sweep([c+Vector3(.016,-.050,.033),c+Vector3(.016,.050,.033)],.010,BRASS,8)
	detail=0

func _plinth(z:float,y:float,width:float)->void:
	_bar(-.552,y,z,width,.073,.567,WOOD)
	for off:float in [-.37,.37]:
		_box(Vector3(-.746,(.51+y)*.5,z+width*off),Vector3(.102,y-.51,.092),AL)
		_box(Vector3(-.773,.52,z+width*off),Vector3(.167,.046,.116),RUBBER)

func _jacket(x:float,y:float,z:float,angle:float,k:int)->void:
	var c:=Vector3(x,y,z)
	var turn:=Basis(Vector3.BACK,angle)
	pose=Transform3D(turn,c)
	_box(Vector3.ZERO,Vector3(.017,.309,.307),WOOD,k)
	pose=Transform3D.IDENTITY

func _records(z:float,lean:float)->void:
	_plinth(z,.906,1.43)
	# Filleted lips and separators keep the LP jackets tilted back, with
	# meaningful offsets like a browse bin rather than evenly cloned boxes.
	_bar(-.288,.997,z,1.37,.176,.046,WOOD)
	_bar(-.734,1.017,z,1.37,.216,.039,WOOD)
	_box(Vector3(-.511,1.010,z),Vector3(.472,.202,.041),WOOD)
	for off:float in [-.673,.673]:
		_box(Vector3(-.511,1.020,z+off),Vector3(.472,.216,.041),WOOD)
	for j in 5:
		var c:Array=[COVER_A,COVER_D,COVER_B,COVER_C,COVER_B]
		_jacket([-.413,-.475,-.605,-.427,-.550][j],1.137+[0.,.016,.045,.009,.031][j],z+[-.334,-.344,-.325,.308,.325][j],lean+[.00,.035,-.05,.017,-.08][j],c[j])
	_hinge(Vector3(-.259,.956,z+.46))
	_hinge(Vector3(-.259,.956,z-.46))

func _turntable(z:float)->void:
	_plinth(z,.977,1.40)
	var c:=Vector3(-.536,1.079,z-.150)
	pose=Transform3D(Basis(Vector3.BACK,-.34),c)
	_box(Vector3.ZERO,Vector3(.498,.055,.586),WOOD)
	_box(Vector3(0,.038,0),Vector3(.476,.021,.558),AL)
	var plate:=Vector3(.016,.047,-.056)
	var disk:=[Vector2(.011,.0),Vector2(.151,.0),Vector2(.154,.004),Vector2(.154,.009),Vector2(.151,.012),Vector2(.012,.012),Vector2(.011,.011),Vector2(.011,.0)]
	var base:=[Vector2(.162,.0),Vector2(.170,.003),Vector2(.170,.011),Vector2(.166,.015)]
	detail=1
	_lathe(plate,Vector3.UP,base,AL,48,true)
	_lathe(plate+Vector3.UP*.015,Vector3.UP,disk,VINYL,64)
	detail=2
	_lathe(plate,Vector3.UP,base,AL,16,true)
	_lathe(plate+Vector3.UP*.015,Vector3.UP,disk,VINYL,16)
	detail=0
	_lathe(plate+Vector3.UP*.024,Vector3.UP,[Vector2(.010,0),Vector2(.041,0),Vector2(.041,.003),Vector2(.010,.003),Vector2(.010,0)],COVER_A,18)
	_lathe(plate+Vector3.UP*.026,Vector3.UP,[Vector2(.005,0),Vector2(.005,.017)],AL,8,true)
	var arm:=Vector3(-.181,.051,.178)
	_lathe(arm,Vector3.UP,[Vector2(.041,0),Vector2(.041,.044),Vector2(.024,.067)],AL,14,true)
	_sweep([arm+Vector3.UP*.063,arm+Vector3(.047,.082,-.064),Vector3(.104,.095,.015),Vector3(.133,.084,.001)],.006,AL,8)
	_box(Vector3(.139,.081,.0),Vector3(.042,.024,.022),RUBBER)
	pose=Transform3D.IDENTITY
	# A jacket on the slanted rest, with a deep, vulnerable outer edge.
	_jacket(-.591,1.183,z+.442,-.15,COVER_D)
	_sweep([Vector3(-.396,.999,z+.306),Vector3(-.396,.999,z+.574)],.011,AL,8)

func _speaker_face(c:Vector3,a:Vector3,lo:float,hi:float,r:float)->void:
	# A genuine hole in the baffle: connect each rectangular stock edge
	# to the circular speaker rebate. Nothing covers the recessed cone.
	var x:=c.x+.184
	var corner:Array[Vector3]=[
		Vector3(x,c.y+lo,c.z-.188),Vector3(x,c.y+lo,c.z+.188),
		Vector3(x,c.y+hi,c.z+.188),Vector3(x,c.y+hi,c.z-.188)]
	var center:=Vector3(x,a.y,a.z)
	for j in 4:
		var q:=(j+1)%4
		for i in 8:
			var b:=corner[j].lerp(corner[q],i/8.)
			var d:=corner[j].lerp(corner[q],(i+1)/8.)
			var b0:=center+(b-center).normalized()*r
			var d0:=center+(d-center).normalized()*r
			_face([b,d,d0,b0],FELT,Vector3.RIGHT)

func _stock(z:float)->void:
	# A listening speaker with recessed fabric and real surrounds separates
	# the south display from the paired browsing bins at the corner.
	_plinth(z,.861,1.40)
	var c:=Vector3(-.545,1.130,z+.404)
	_box(c-Vector3(.162,0,0),Vector3(.032,.475,.418),WOOD)
	for q:float in [-1.,1.]:
		_box(c+Vector3(0,q*.228,0),Vector3(.355,.020,.418),WOOD)
		_box(c+Vector3(0,0,q*.199),Vector3(.355,.475,.022),WOOD)
	for i in 2:
		var at:=c+Vector3(.187,-.074 if i==0 else .147,0)
		var r:=.126 if i==0 else .057
		_speaker_face(c,at,-.218 if i==0 else .061,.061 if i==0 else .222,r*.985)
		var edge:=[Vector2(r,-.005),Vector2(r,.004),Vector2(r*.963,.014),Vector2(r*.83,.012),Vector2(r*.77,.002),Vector2(r*.43,-.022),Vector2(r*.20,-.025),Vector2(.006,-.026)]
		detail=1
		_lathe(at,Vector3.RIGHT,edge,RUBBER,32)
		detail=2
		_lathe(at,Vector3.RIGHT,edge,RUBBER,12)
		detail=0
		_lathe(at+Vector3.LEFT*.018,Vector3.RIGHT,[Vector2(r*.31,-.004),Vector2(r*.27,.011),Vector2(r*.17,.016),Vector2(r*.042,.018)],AL,15,true)
	# The single featured sleeve leans against an actual stop. Flat
	# reserve copies are subordinate and have paper spine thickness.
	_bar(-.503,.920,z-.295,.59,.098,.308,WOOD)
	_jacket(-.593,1.172,z-.337,-.24,COVER_C)
	_jacket(-.660,1.165,z-.214,-.28,COVER_D)
	for j in 4:
		_box(Vector3(-.592,.911-float(j)*.022,z-.49),Vector3(.309,.016,.310),COVER_B if j%2==0 else COVER_C)
	_hinge(Vector3(-.259,.890,z+.33))

func _horn(z:float)->void:
	_plinth(z,.973,1.32)
	var c:=Vector3(-.524,1.253,z-.040)
	# Repair stock: a wound brass pocket horn on a tipped saddle, with an
	# open bell and a separate straight mouthpipe. It is not part of WIND.
	var pth:Array=[]
	for i in 31:
		var t:=TAU*i/32.-.72
		pth.append(c+Vector3(cos(t)*.110,sin(t)*.119,sin(t*.5)*.129-.065))
	detail=1
	_sweep(pth,.018,BRASS,10)
	detail=2
	var sparse:Array=[]
	for i in range(0,pth.size(),3):sparse.append(pth[i])
	_sweep(sparse,.018,BRASS,6)
	detail=0
	_sweep([c+Vector3(-.051,.084,-.051),c+Vector3(-.094,.115,-.16),c+Vector3(-.083,.119,-.278)],.014,BRASS,10)
	_lathe(c+Vector3(-.083,.119,-.278),Vector3.FORWARD,[Vector2(.011,0),Vector2(.019,.028),Vector2(.022,.035)],AL,12,false)
	var bell:=c+Vector3(.109,-.051,.018)
	var flare:=[Vector2(.017,0),Vector2(.021,.083),Vector2(.048,.166),Vector2(.079,.219),Vector2(.093,.243),Vector2(.095,.250),Vector2(.091,.254),Vector2(.085,.250),Vector2(.068,.231),Vector2(.039,.176),Vector2(.019,.087)]
	var axis:=Vector3(.48,.057,.875).normalized()
	detail=1
	_lathe(bell,axis,flare,BRASS,36)
	detail=2
	_lathe(bell,axis,flare,BRASS,14)
	detail=0
	for off:float in [-.096,.087]:
		_box(Vector3(-.540,1.063,z+off),Vector3(.164,.139,.055),WOOD)
		_box(Vector3(-.534,1.131,z+off),Vector3(.174,.015,.070),FELT)
	_bar(-.616,1.590,z,.91,.049,.298,WOOD)
	_jacket(-.771,1.784,z-.271,-.10,COVER_C)

func _make(clear:float)->void:
	var bay:=clear*.25
	for i in 4:
		var z:=(i-1.5)*bay
		_rebated_bay(z,bay-.17,i)
		match i:
			0:_stock(z)
			1:_turntable(z)
			2:_records(z,-.27)
			3:_horn(z)
