extends RefCounted
## Original harbour noodle trolley, built in metres around the established
## single cart collider. Brass boiler, dock wheels and barrel-vault cover are
## connected solids; the pot openings actually pass through the counter.
const FINISH := preload("res://district/noodle_cart_finish.gdshader")
const GRAIN := preload("res://landmark/art/aggregate.png")
enum { ENAMEL, WOOD, IRON, TIN, BRASS, RUBBER, CANVAS, OXIDE, PAPER, CROCK, BROTH }
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var tex:=PackedVector2Array()
var codes:=PackedVector2Array()
var near:=PackedInt32Array()
var middle:=PackedInt32Array()
var far:=PackedInt32Array()
var tint:=.5
var max_lod:=2

static func place(host:Node3D,p:Vector3)->void:
	var piece:=MeshInstance3D.new();piece.name="SeaboardNoodleTrolley"
	var builder:=new()
	piece.mesh=builder.make_mesh()
	var finish:=ShaderMaterial.new();finish.shader=FINISH;finish.set_shader_parameter("grain",GRAIN)
	finish.resource_name="Salt-weathered trolley workshop finishes"
	piece.material_override=finish;piece.position=p;host.add_child(piece)
	# Same sole solid, dimensions, rotation and creation order as the old cart.
	host.call("_collide_box",p+Vector3(0,.54,0),Vector3(.77,.66,1.33))
	# Painted lettering lives on an actual cream-faced enamel panel. The
	# existing light centre (.46,1.35,0) becomes a real paper shade.
	host.call("_label","海棚食堂",p+Vector3(.565,1.824,0.),.357,Color("382e2a"),PI*.5,40)

func make_mesh()->ArrayMesh:
	_frame_and_body();_wheels();_worktop();_cover()
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=tex;arrays[Mesh.ARRAY_TEX_UV2]=codes;arrays[Mesh.ARRAY_INDEX]=near
	var mesh:=ArrayMesh.new();mesh.resource_name="Original Seaboard noodle trolley"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.0035:middle,.012:far})
	return mesh

# Surface rings are recorded once. Lower-detail indices retain the physical
# openings; near-only rivets and strainer wires never become distant glitter.
func _vert(p:Vector3,n:Vector3,uv:Vector2,k:int)->int:
	var id:=vertices.size();vertices.append(p);normals.append(n);tex.append(uv);codes.append(Vector2(k,tint));return id
func _out(l:int)->PackedInt32Array:return near if l==0 else (middle if l==1 else far)
func _columns(level:int,count:int,rounded:bool)->PackedInt32Array:
	# Rounded 20-column rectangles have four long edges; their endpoints are
	# never skipped. Drop only the samples inside each corner.
	if rounded and count==20 and level==2:return PackedInt32Array([0,4,5,9,10,14,15,19,20])
	if rounded and count==20 and level==1:return PackedInt32Array([0,2,4,5,7,9,10,12,14,15,17,19,20])
	var step:=1
	if level==1 and count>=12:step=2
	if level==2:step=4 if count>=20 else (2 if count>=6 else 1)
	var cols:=PackedInt32Array()
	for i in range(0,count,step):cols.append(i)
	cols.append(count)
	return cols
func _tri(out:PackedInt32Array,a:int,b:int,c:int)->void:
	var nn:Vector3=(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
	if nn.length_squared()<1e-18:return
	# Godot faces have clockwise winding.
	out.append(a)
	if nn.dot(normals[a]+normals[b]+normals[c])>0.:out.append(c);out.append(b)
	else:out.append(b);out.append(c)
func _grid(rows:Array,k:int,flip:bool=false,closed:bool=true,thin_rows:bool=false,keep_corners:bool=false)->void:
	var nr:=rows.size();var nc:int=rows[0].size();var start:=vertices.size()
	for j in nr:
		for i in nc:
			var ip:=i-1 if i>0 else (nc-2 if closed else 0)
			var iq:=i+1 if i<nc-1 else (1 if closed else i)
			var du:Vector3=Vector3(rows[j][iq])-Vector3(rows[j][ip])
			var dv:Vector3=Vector3(rows[mini(j+1,nr-1)][i])-Vector3(rows[maxi(j-1,0)][i])
			var n:=du.cross(dv).normalized()
			_vert(rows[j][i],-n if flip else n,Vector2(float(i)/(nc-1),float(j)/(nr-1)),k)
	for l in max_lod+1:
		var out:=_out(l);var cols:=_columns(l,nc-1,keep_corners);var dy:=(l+1 if thin_rows else 1)
		for j in range(0,nr-1,dy):
			var jj:=mini(j+dy,nr-1)
			for col in cols.size()-1:
				var i:=cols[col];var ii:=cols[col+1]
				var a:=start+j*nc+i;var b:=start+j*nc+ii;var c:=start+jj*nc+i;var d:=start+jj*nc+ii
				_tri(out,a,b,c);_tri(out,b,d,c)
func _cap(ring:PackedVector3Array,n:Vector3,k:int,keep:=false)->void:
	var count:=ring.size()-1;var c:=Vector3.ZERO
	for i in count:c+=ring[i]
	c/=float(count)
	var mid:=_vert(c,n,Vector2(.5,.5),k);var start:=vertices.size()
	for i in count:_vert(ring[i],n,Vector2(float(i)/count,0.),k)
	for l in max_lod+1:
		var cols:=_columns(l,count,keep);var out:=_out(l)
		for cidx in cols.size()-1:_tri(out,mid,start+cols[cidx],start+cols[cidx+1]%count)
func _tube(pts:Array,r:float,k:int,n:int=8,cap:=true)->void:
	var rings:Array=[];var u:=Vector3.ZERO
	for j in pts.size():
		var axis:=(Vector3(pts[mini(j+1,pts.size()-1)])-Vector3(pts[maxi(j-1,0)])).normalized()
		u=u.slide(axis).normalized()
		if u.length_squared()<.5:u=(Vector3.UP if absf(axis.y)<.85 else Vector3.RIGHT).slide(axis).normalized()
		var v:=axis.cross(u);var ring:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*float(i)/n;ring.append(Vector3(pts[j])+r*(u*cos(a)+v*sin(a)))
		rings.append(ring)
	_grid(rings,k)
	if cap:
		_cap(rings[0],(Vector3(pts[0])-Vector3(pts[1])).normalized(),k)
		_cap(rings[-1],(Vector3(pts[-1])-Vector3(pts[-2])).normalized(),k)
func _spin(c:Vector3,axis:Vector3,profile:Array,k:int,n:int=28,ends:=false)->void:
	var u:=(Vector3.UP if absf(axis.y)<.85 else Vector3.RIGHT).slide(axis).normalized()
	var v:=axis.cross(u);var rows:Array=[]
	for pt:Vector2 in profile:
		var ring:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*i/n;ring.append(c+axis*pt.y+(u*cos(a)+v*sin(a))*pt.x)
		rows.append(ring)
	_grid(rows,k)
	if ends:_cap(rows[0],-axis,k);_cap(rows[-1],axis,k)
func _roundring(c:Vector3,hx:float,hz:float,r:float)->PackedVector3Array:
	var ring:=PackedVector3Array()
	for corner in 4:
		var a0:=PI*.5*corner
		var dx:=1. if corner==0 or corner==3 else -1.
		var dz:=-1. if corner<2 else 1.
		for s in 5:
			var a:=a0+PI*.5*s/4.;ring.append(c+Vector3(dx*(hx-r)+r*cos(a),0,dz*(hz-r)-r*sin(a)))
	ring.append(ring[0]);return ring
func _cab(c:Vector3,hx:float,hz:float,prof:Array,k:int,ends:=true)->void:
	var rows:Array=[]
	for p:Vector3 in prof:rows.append(_roundring(c+Vector3.UP*p.y,hx*p.x,hz*p.x,p.z))
	_grid(rows,k,false,true,false,true)
	if ends:_cap(rows[0],Vector3.DOWN,k,true);_cap(rows[-1],Vector3.UP,k,true)
func _slab(c:Vector3,size:Vector3,r:float,k:int)->void:
	var hx:=size.x*.5;var hz:=size.z*.5;var hy:=size.y*.5
	var b:=minf(.005,hy*.42)
	_cab(c,hx,hz,[Vector3(.975,-hy,r),Vector3(1.,-hy+b,r),Vector3(1.,hy-b,r),Vector3(.975,hy,r)],k)

# Two rebated cabinets hung on a frame. Wheels, not the cabinet, carry weight.
func _frame_and_body()->void:
	_cab(Vector3.ZERO,.372,.622,[Vector3(.83,.272,.070),Vector3(.975,.332,.055),Vector3(1.,.371,.054),Vector3(1.,.805,.054),Vector3(.975,.861,.051)],ENAMEL)
	for z:float in [-.505,.425]:
		_tube([Vector3(-.425,.297,z),Vector3(.425,.297,z)],.038,IRON,12)
	for x:float in [-.29,.29]:
		_tube([Vector3(x,.306,-.58),Vector3(x,.306,.585)],.027,IRON)
	for s:float in [-1.,1.]:
		for i in 4:
			var y:=.449+i*.082
			tint=[.36,.58,.44,.51][i]
			_slab(Vector3(s*.372,y,-.189),Vector3(.025,.076,.729),.009,WOOD)
		tint=.5
		# Fitted stove clean-out door and projecting intake.
		_plate(s*.386,.579,.328,.30,.300,.018,.024,IRON)
		for j in 5:
			var y:=.506+j*.032
			_tube([Vector3(s*.404,y,.228),Vector3(s*.412,y+.006,.238),Vector3(s*.412,y+.006,.415),Vector3(s*.404,y,.425)],.0065,TIN,6)
		_tube([Vector3(s*.402,.694,.280),Vector3(s*.422,.700,.277),Vector3(s*.425,.701,.371),Vector3(s*.402,.694,.373)],.007,BRASS,8)
		max_lod=0
		for z:float in [-.514,.143]:
			for y:float in [.45,.534,.610,.693]:
				_spin(Vector3(s*.386,y,z),Vector3.RIGHT*s,[Vector2(.006,-.002),Vector2(.007,.001),Vector2(.004,.004)],IRON,8,true)
		max_lod=2
		for z:float in [-.555,.477]:
			_tube([Vector3(s*.396,.402,z),Vector3(s*.396,.726,z)],.019,IRON,8)
		_tube([Vector3(s*.394,.767,-.515),Vector3(s*.394,.767,.473)],.012,BRASS)
		# Double-ended wrapping chassis-to-counter stanchions.
		for z:float in [-.605,.60]:
			_tube([Vector3(s*.327,.304,z*.89),Vector3(s*.386,.432,z),Vector3(s*.404,.858,z)],.023,IRON,10)
			_tube([Vector3(s*.408,.908,z),Vector3(s*.433,1.856,z),Vector3(s*.464,1.928,z)],.0165,BRASS,12)
			_spin(Vector3(s*.409,.977,z),Vector3.UP,[Vector2(.020,-.033),Vector2(.024,-.03),Vector2(.024,.019),Vector2(.019,.021)],IRON,12,true)
		_tube([Vector3(s*.31,.546,.594),Vector3(s*.349,.727,.679),Vector3(s*.350,.866,.742)],.023,IRON)
	_tube([Vector3(-.350,.866,.742),Vector3(-.318,.880,.75),Vector3(.318,.880,.75),Vector3(.350,.866,.742)],.023,IRON)
	_tube([Vector3(-.257,.880,.75),Vector3(.257,.880,.75)],.029,WOOD,12)

func _wheels()->void:
	for s:float in [-1.,1.]:
		var axis:=Vector3.RIGHT*s
		var pos:=Vector3(s*.427,.272,.422)
		_spin(pos,axis,[Vector2(.246,-.027),Vector2(.263,-.028),Vector2(.274,-.019),Vector2(.276,.007),Vector2(.270,.021),Vector2(.257,.029),Vector2(.244,.023),Vector2(.241,.014),Vector2(.243,-.014),Vector2(.246,-.027)],RUBBER,40)
		_spin(pos,axis,[Vector2(.233,-.012),Vector2(.244,-.018),Vector2(.249,-.014),Vector2(.249,.014),Vector2(.243,.019),Vector2(.233,.012),Vector2(.233,-.012)],TIN,40)
		for j in 12:
			var a:=TAU*j/12.;var r:=Vector3(0,cos(a),sin(a));var ob:=Vector3(0,cos(a+.13),sin(a+.13))
			_tube([pos+r*.045+axis*(.018 if j%2 else -.018),pos+ob*.237],.0065,IRON,6,false)
		_spin(pos,axis,[Vector2(.040,-.050),Vector2(.056,-.025),Vector2(.056,.013),Vector2(.042,.032),Vector2(.035,.045)],ENAMEL,20,true)
		_spin(pos,axis,[Vector2(.024,.045),Vector2(.026,.049),Vector2(.026,.057),Vector2(.018,.061)],BRASS,8,true)
		pos=Vector3(s*.316,.108,-.543)
		_spin(pos,axis,[Vector2(.064,-.026),Vector2(.093,-.028),Vector2(.109,-.017),Vector2(.112,.004),Vector2(.106,.023),Vector2(.091,.029),Vector2(.061,.023),Vector2(.061,-.020),Vector2(.064,-.026)],RUBBER,28)
		_spin(pos,axis,[Vector2(.030,-.026),Vector2(.071,-.018),Vector2(.076,.014),Vector2(.059,.022),Vector2(.029,.027)],TIN,20,true)
		for side:float in [-1.,1.]:
			var q:=pos+axis*(side*.036)
			_tube([q,q+Vector3(0,.036,.004),q+Vector3(0,.104,.043),q+Vector3(0,.130,.046)],.014,IRON,8)
		_spin(pos+Vector3(0,.126,.046),Vector3.UP,[Vector2(.050,0),Vector2(.052,.016),Vector2(.030,.027),Vector2(.030,.061)],IRON,12,true)

# The counter top is milled around the two actual vessels, rather than a
# solid box with intersecting lids. The landing between them stays usable.
func _well_surface(z:float,r:float)->void:
	var ctr:=Vector3(0,.932,z)
	var corners:=_roundring(ctr,.431,.345,.028)
	var outer:=PackedVector3Array()
	var inner:=PackedVector3Array()
	# Resample the outer straight segments too; otherwise long chords
	# cut four false edges into the circular tank mouth.
	for i in corners.size()-1:
		var from:=corners[i];var to:=corners[i+1]
		var divs:=maxi(1,ceili(from.distance_to(to)/.040))
		for j in divs:
			var p:=from.lerp(to,float(j)/divs);outer.append(p);inner.append(ctr+(p-ctr).normalized()*r)
	outer.append(outer[0]);inner.append(inner[0])
	_grid([outer,inner],TIN,false,true,false,true)
	_cab(ctr,.431,.345,[Vector3(.979,-.051,.027),Vector3(1.,-.038,.028),Vector3(1.,-.006,.028),Vector3(.998,0.,.028)],TIN,false)
	# Opening is machined from the same irregular angular sample as the
	# worktop. A rolled lip overlaps it a few mm around the entire rim.
func _worktop()->void:
	var a:=Vector3(0,.932,-.345);var b:=Vector3(0,.932,.345)
	_well_surface(-.345,.215);_well_surface(.345,.194)
	# Tapered open copper blanching bath, recessed broth surface, rolled lip.
	_spin(a,Vector3.UP,[Vector2(.177,-.085),Vector2(.197,-.054),Vector2(.205,-.006),Vector2(.218,.001),Vector2(.229,.010),Vector2(.228,.018),Vector2(.221,.022),Vector2(.214,.017),Vector2(.205,.009),Vector2(.193,-.039),Vector2(.177,-.080)],BRASS,36)
	_spin(a,Vector3.UP,[Vector2(.180,-.067),Vector2(.188,-.058)],BROTH,32,true)
	# Pierced spider basket: circling rim, longitudinal ribs and a long
	# upward wood grip. The basket is offset inside the bath.
	var sk:=a+Vector3(.048,.025,-.030)
	_spin(sk,Vector3.UP,[Vector2(.115,-.004),Vector2(.122,-.003),Vector2(.124,.002),Vector2(.120,.006),Vector2(.115,.003),Vector2(.115,-.004)],TIN,28)
	max_lod=1
	for j in 8:
		var d:=Vector3(cos(TAU*j/8.),0,sin(TAU*j/8.))
		_tube([sk+d*.026+Vector3.DOWN*.077,sk+d*.073+Vector3.DOWN*.060,sk+d*.102+Vector3.DOWN*.033,sk+d*.118],.0028,TIN,5,false)
	for k in 2:
		var rr:=.072+k*.027;var y:=-.059+k*.025
		_spin(sk,Vector3.UP,[Vector2(rr-.002,y-.002),Vector2(rr+.002,y-.002),Vector2(rr+.002,y+.002),Vector2(rr-.002,y+.002)],TIN,24)
	max_lod=2
	_tube([sk+Vector3(.070,0.,.089),sk+Vector3(.112,.015,.156),sk+Vector3(.157,.065,.194)],.0075,TIN)
	_tube([sk+Vector3(.152,.061,.188),sk+Vector3(.224,.131,.253)],.014,WOOD)
	# Stepped stockpot has rim, slip lid and a raised bridge handle.
	_spin(b,Vector3.UP,[Vector2(.174,-.040),Vector2(.195,.009),Vector2(.202,.020),Vector2(.203,.183),Vector2(.211,.189),Vector2(.214,.199),Vector2(.211,.205),Vector2(.200,.207)],TIN,36)
	_spin(b,Vector3.UP,[Vector2(.203,.199),Vector2(.214,.205),Vector2(.215,.210),Vector2(.210,.215),Vector2(.185,.224),Vector2(.133,.248),Vector2(.059,.263),Vector2(.028,.264)],ENAMEL,36,true)
	_tube([b+Vector3(0,.259,-.047),b+Vector3(0,.282,-.045),b+Vector3(0,.295,-.031),b+Vector3(0,.295,.030),b+Vector3(0,.282,.045),b+Vector3(0,.259,.047)],.0075,BRASS)
	for s:float in [-1.,1.]:
		_tube([b+Vector3(s*.199,.147,-.050),b+Vector3(s*.235,.157,-.050),b+Vector3(s*.249,.165,-.039),b+Vector3(s*.249,.165,.039),b+Vector3(s*.235,.157,.050),b+Vector3(s*.199,.147,.050)],.008,IRON)
	# Two nested glazed soup bowls on the landing. Interiors are concave.
	for j in 2:
		var c:=Vector3(-.284,.950+j*.025,-.046)
		_spin(c,Vector3.UP,[Vector2(.044,-.012),Vector2(.046,-.002),Vector2(.065,.008),Vector2(.087,.032),Vector2(.092,.047),Vector2(.092,.051),Vector2(.088,.053),Vector2(.085,.041),Vector2(.058,.013),Vector2(.035,.005)],CROCK,24,true)

func _cover()->void:
	# Cross-street barrel vault, with rain-shedding roll hems and steel bows.
	var roof:Array=[]
	for j in 6:
		var z:=lerpf(-.77,.77,j/5.)
		var row:=PackedVector3Array()
		for i in 17:
			var d:=float(i-8)/8.
			row.append(Vector3(d*.551,2.058-.140*d*d,z))
		roof.append(row)
	_grid(roof,CANVAS,true,false,true)
	var under:Array=[]
	for ring:PackedVector3Array in roof:
		var lower:=PackedVector3Array()
		for q:Vector3 in ring:lower.append(q-Vector3.UP*.005)
		under.append(lower)
	_grid(under,CANVAS,false,false,true)
	for z:float in [-.765,0.,.765]:
		var path:Array=[]
		for i in 17:
			var d:=float(i-8)/8.;path.append(Vector3(d*.551,2.051-.140*d*d,z))
		_tube(path,.0095,IRON,8)
	for s:float in [-1.,1.]:
		_tube([Vector3(s*.549,1.916,-.765),Vector3(s*.549,1.916,.765)],.013,OXIDE,10)
		_tube([Vector3(s*.432,1.852,-.628),Vector3(s*.432,1.852,.628)],.016,BRASS)
		for z:float in [-.60,.60]:
			_tube([Vector3(s*.432,1.735,z),Vector3(s*.451,1.823,z),Vector3(s*.536,1.902,z)],.0105,IRON)
		for panel in 3:
			var zs:float=[-.765,-.398,.409][panel];var ze:float=[-.410,.398,.765][panel]
			var rows:Array=[]
			for h in 3:
				var line:=PackedVector3Array()
				for i in 13:
					var t:=i/12.;var u:=h/2.
					var y:=1.916-u*((.148 if panel==1 else .123)+.024*sin(t*PI)+.014*pow(sin(t*PI*2.),2.))
					line.append(Vector3(s*(.541+.005*sin(t*PI*4.)*u+.004*u),y,lerpf(zs,ze,t)))
				rows.append(line)
			_grid(rows,CANVAS if panel==1 else OXIDE,s<0,false)
	# Rigid inset enamel fascia. The original sign text remains on one plane.
	_plate(.549,1.824,0,.807,.170,.027,.012,OXIDE)
	_plate(.557,1.824,0,.787,.155,.024,.012,CANVAS)
	for zz:float in [-.369,.369]:
		_spin(Vector3(.563,1.824,zz),Vector3.RIGHT,[Vector2(.006,0),Vector2(.008,.002),Vector2(.005,.004)],BRASS,8,true)
	# Paper lantern: retains established position but no new active light.
	var lp:=Vector3(.46,1.35,0)
	_tube([Vector3(.432,1.852,0),Vector3(.46,1.835,0),Vector3(.46,1.512,0)],.0055,IRON)
	_spin(lp,Vector3.UP,[Vector2(.049,-.139),Vector2(.072,-.131),Vector2(.092,-.099),Vector2(.097,-.056),Vector2(.098,.058),Vector2(.091,.099),Vector2(.071,.130),Vector2(.047,.139)],PAPER,24,true)
	for s:float in [-1.,1.]:
		_spin(lp+Vector3.UP*.141*s,Vector3.UP,[Vector2(.048,-.013),Vector2(.054,-.009),Vector2(.054,.006),Vector2(.046,.012)],OXIDE,20,true)

func _plate(x:float,y:float,z:float,w:float,h:float,r:float,thick:float,k:int)->void:
	var tmpl:=_roundring(Vector3.ZERO,h*.5,w*.5,r)
	var front:=PackedVector3Array();var back:=PackedVector3Array()
	for p:Vector3 in tmpl:
		front.append(Vector3(x+thick*.5,y+p.x,z+p.z))
		back.append(Vector3(x-thick*.5,y+p.x,z+p.z))
	_grid([back,front],k,true,true,false,true)
	_cap(back,Vector3.LEFT,k,true);_cap(front,Vector3.RIGHT,k,true)
