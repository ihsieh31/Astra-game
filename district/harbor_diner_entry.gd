extends RefCounted
## The Sea Shed side entrance, not its active service window. Set off the
## existing back wall in metres. Original in-game wall, light and collider
## ownership stay with the district; the assembly has no interaction or light.
const FINISH:=preload("res://district/diner_entry_finish.gdshader")
const GLAZE:=preload("res://district/diner_entry_glass.gdshader")
const GRAIN:=preload("res://landmark/art/aggregate.png")
enum {WOOD,PAINT,IRON,PUTTY,CROCK,TILE,BRASS,PAPER}
var v:=[PackedVector3Array(),PackedVector3Array()]
var ns:=[PackedVector3Array(),PackedVector3Array()]
var uv:=[PackedVector2Array(),PackedVector2Array()]
var marks:=[PackedVector2Array(),PackedVector2Array()]
var idx:=[PackedInt32Array(),PackedInt32Array()]
var surface:=0
var far:=PackedInt32Array()
var detail_pass:=0
var pigment:=.5
var transform:=Transform3D.IDENTITY
var width_scale:=1.

static func place(host:Node3D,face:float,side:float,entry:float,span:float)->void:
	var maker:=new()
	maker.width_scale=span/1.8145
	maker._frame()
	maker._room()
	var anchor:=Node3D.new()
	anchor.name="SeaShedJoinery"
	anchor.position=Vector3(face,0,entry)
	anchor.rotation.y=0. if side<0. else PI
	host.add_child(anchor)
	for i in 2:
		var piece:=MeshInstance3D.new()
		piece.name="OiledTimberAndPortFittings" if i==0 else "SeatedFourMillimetreGlazing"
		piece.mesh=maker._mesh(i)
		var finish:=ShaderMaterial.new()
		finish.shader=FINISH if i==0 else GLAZE
		if i==0:
			finish.set_shader_parameter("grain",GRAIN)
		else:
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override=finish
		anchor.add_child(piece)

func _mesh(i:int)->ArrayMesh:
	var attrs:=[]
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX]=v[i];attrs[Mesh.ARRAY_NORMAL]=ns[i]
	attrs[Mesh.ARRAY_TEX_UV]=uv[i];attrs[Mesh.ARRAY_TEX_UV2]=marks[i];attrs[Mesh.ARRAY_INDEX]=idx[i]
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs,[],{.009:far} if i==0 else {})
	return out

func _poly(poly:Array,k:int,wanted:Vector3)->void:
	var start:int=v[surface].size()
	var pts:Array[Vector3]=[]
	for p:Vector3 in poly:
		p=transform*p
		p.z*=width_scale
		pts.append(p)
	var n:Vector3=(pts[1]-pts[0]).cross(pts[2]-pts[0]).normalized()
	var reverse:=n.dot(transform.basis*wanted)<0.
	if reverse:n=-n
	if n.length_squared()<.8:return
	for i in pts.size():
		v[surface].append(pts[i]);ns[surface].append(n)
		var t:=Vector2(.5,.5)
		if pts.size()==4:
			t=[Vector2(0.,0.),Vector2(1.,0.),Vector2(1.,1.),Vector2(0.,1.)][i]
		uv[surface].append(t);marks[surface].append(Vector2(k,pigment))
	for i in range(1,pts.size()-1):
		var b:=start+i if reverse else start+i+1
		var c:=start+i+1 if reverse else start+i
		if detail_pass!=2:
			idx[surface].append(start);idx[surface].append(b);idx[surface].append(c)
		if surface==0 and detail_pass!=1:
			far.append(start);far.append(b);far.append(c)

func _ring(c:Vector3,a:float,b:float,r:float)->Array:
	return [c+Vector3(0,-a,-b+r),c+Vector3(0,-a+r,-b),c+Vector3(0,a-r,-b),c+Vector3(0,a,-b+r),
		c+Vector3(0,a,b-r),c+Vector3(0,a-r,b),c+Vector3(0,-a+r,b),c+Vector3(0,-a,b-r)]

# 45-degree arrises, actual bevel rings and end returns. Structural shared
# dimensions leave enough wood behind the glass rebate for hardware screws.
func _block(c:Vector3,d:Vector3,edge:float,k:int)->void:
	var b:=edge
	var r:=maxf(.00024,minf(b,minf(d.y,d.z)*.24))
	var h:=d*.5
	var outer:=_ring(c+Vector3(h.x,0,0),h.y-r*.67,h.z-r*.67,r*.32)
	var front:=_ring(c+Vector3(h.x-minf(h.x*.43,b),0,0),h.y,h.z,r)
	var back:=_ring(c-Vector3(h.x-minf(h.x*.43,b),0,0),h.y,h.z,r)
	var inner:=_ring(c-Vector3(h.x,0,0),h.y-r*.67,h.z-r*.67,r*.32)
	var rings:=[outer,front,back,inner]
	detail_pass=1
	for i in 3:
		for j in 8:
			var nxt:=(j+1)%8
			var a:Vector3=rings[i][j];var b0:Vector3=rings[i][nxt];var b1:Vector3=rings[i+1][nxt];var a1:Vector3=rings[i+1][j]
			_poly([a,b0,b1,a1],k,((a+b0+b1+a1)*.25-c).normalized())
	_poly(outer,k,Vector3.RIGHT);_poly(inner,k,Vector3.LEFT)
	# Far keeps full silhouettes, joinery gaps and glass; subpixel
	# chamfers collapse without extra surfaces or runtime node swaps.
	detail_pass=2
	var a0:=c+Vector3(h.x,-h.y,-h.z);var b0:=c+Vector3(h.x,-h.y,h.z)
	var c0:=c+Vector3(h.x,h.y,h.z);var d0:=c+Vector3(h.x,h.y,-h.z)
	var shift:=Vector3.LEFT*d.x
	var a1:=a0+shift;var b1:=b0+shift;var c1:=c0+shift;var d1:=d0+shift
	_poly([a0,b0,c0,d0],k,Vector3.RIGHT);_poly([a1,b1,c1,d1],k,Vector3.LEFT)
	_poly([a0,a1,d1,d0],k,Vector3.FORWARD);_poly([b0,b1,c1,c0],k,Vector3.BACK)
	_poly([a0,b0,b1,a1],k,Vector3.DOWN);_poly([d0,c0,c1,d1],k,Vector3.UP)
	detail_pass=0

func _tube(a:Vector3,b:Vector3,r:float,k:int,n:int=10)->void:
	var axis:=(b-a).normalized()
	var x:=(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.UP).slide(axis).normalized()
	var y:=axis.cross(x)
	var rows:Array[Array]=[[],[]]
	for i in n:
		var t:=TAU*i/n;var bump:=(x*cos(t)+y*sin(t))*r
		rows[0].append(a+bump);rows[1].append(b+bump)
	for i in n:
		var j:=(i+1)%n
		_poly([rows[0][i],rows[0][j],rows[1][j],rows[1][i]],k,(Vector3(rows[0][i])+Vector3(rows[0][j]))*.5-a)
	_poly(rows[0],k,-axis);_poly(rows[1],k,axis)

func _bar(x:float,y:float,left:float,right:float,height:float,depth:float,k:int)->void:
	_block(Vector3(x,y,(left+right)*.5),Vector3(depth,height,right-left),.004,k)
func _post(x:float,z:float,y0:float,y1:float,width:float,depth:float,k:int)->void:
	_block(Vector3(x,(y0+y1)*.5,z),Vector3(depth,y1-y0,width),.004,k)

func _window(x:float,l:float,r:float,lo:float,hi:float)->void:
	# Timber rabbet at +18mm, narrow glazing stop at rear, then 4mm glass.
	# Each pane has a front, back and physical perimeter, not a coloured wall.
	for z:float in [l,r]:
		_post(x+.015,z,lo,hi,.028,.065,WOOD)
		_post(x-.019,z+( .012 if z==l else -.012),lo,hi,.012,.016,PUTTY)
	for y:float in [lo,hi]:
		_bar(x+.015,y,l,r,.028,.065,WOOD)
		_bar(x-.019,y+(.012 if y==lo else -.012),l,r,.012,.016,PUTTY)
	surface=1
	var z0:=l+.008;var z1:=r-.008
	var y0:=lo+.008;var y1:=hi-.008
	for f:float in [x-.008,x-.012]:
		_poly([Vector3(f,y0,z0),Vector3(f,y0,z1),Vector3(f,y1,z1),Vector3(f,y1,z0)],PUTTY,Vector3.RIGHT if f>x-.010 else Vector3.LEFT)
	for z:float in [z0,z1]:
		_poly([Vector3(x-.008,y0,z),Vector3(x-.012,y0,z),Vector3(x-.012,y1,z),Vector3(x-.008,y1,z)],PUTTY,Vector3.FORWARD if z==z0 else Vector3.BACK)
	for y:float in [y0,y1]:
		_poly([Vector3(x-.008,y,z0),Vector3(x-.012,y,z0),Vector3(x-.012,y,z1),Vector3(x-.008,y,z1)],PUTTY,Vector3.DOWN if y==y0 else Vector3.UP)
	surface=0

func _screw(p:Vector3)->void:
	detail_pass=1 # heads are subpixel before the coarse index set is used
	_tube(p-Vector3.RIGHT*.004,p+Vector3.RIGHT*.002,.006,BRASS,6)
	detail_pass=0

func _frame()->void:
	var x:=-1.128
	for z:float in [-.849,.012,.844]:
		_post(x,z,.134,2.413,.091 if z!=.012 else .102,.132,PAINT)
		_post(x+.066,z,.155,2.383,.030,.022,WOOD)
	_bar(x,2.396,-.892,.891,.102,.153,PAINT)
	_bar(x+.047,2.333,-.804,.800,.040,.044,WOOD)
	_bar(x,2.085,-.842,.835,.099,.132,PAINT)
	_window(x,-.781,-.046,2.151,2.316)
	_window(x,.067,.778,2.151,2.316)
	# Right sidelight is fixed above a tiled pony wall and the existing
	# receiver's cabinet. A sash rail is bolted into shoulders, not the glass.
	_bar(x+.005,.908,.053,.807,.071,.146,WOOD)
	_bar(x+.004,1.491,.067,.780,.056,.124,PAINT)
	_window(x,.068,.777,.948,1.452)
	_window(x,.068,.777,1.526,2.027)
	_block(Vector3(x-.028,.515,.423),Vector3(.059,.714,.740),.008,TILE)
	for z:float in [.116,.735]:
		var p:=Vector3(x+.104,1.135,z)
		_block(p-Vector3(.025,0,0),Vector3(.028,.104,.063),.005,IRON)
		_tube(p-Vector3(.031,0,0),p+Vector3(.059,0,0),.012,IRON,10)
		for q:float in [-.031,.031]:
			_screw(p+Vector3(-.008,q,0))
	_tube(Vector3(x+.163,1.135,.116),Vector3(x+.163,1.135,.735),.015,IRON,14)
	# Left hinged inner leaf is held ajar, creating a real view behind the
	# stile. Hinge axis and bottom clearance remain measurable.
	var pivot:=Vector3(x,.0,-.791)
	var turn:=Basis(Vector3.UP,-.2967)
	transform=Transform3D(turn,pivot-turn*pivot)
	for z:float in [-.752,-.101]:
		_post(x,z,.157,2.026,.080,.067,PAINT)
	_bar(x,.229,-.749,-.099,.144,.057,PAINT)
	_bar(x,1.00,-.749,-.099,.130,.063,PAINT)
	_bar(x,1.998,-.749,-.099,.095,.060,PAINT)
	_window(x,-.708,-.145,1.073,1.937)
	_block(Vector3(x-.012,.599,-.428),Vector3(.044,.648,.526),.011,WOOD)
	pigment=.37
	_block(Vector3(x+.016,.60,-.428),Vector3(.016,.488,.406),.009,PAINT)
	pigment=.5
	# Backplate and curved pull run into the lock stile; strike is on
	# the resilient jamb, not floating next to the leaf.
	var h:=Vector3(x+.048,1.105,-.087)
	_block(h-Vector3(.012,0,0),Vector3(.021,.155,.048),.005,BRASS)
	_tube(h+Vector3(0,-.050,0),h+Vector3(.043,-.04,-.003),.009,BRASS,8)
	_tube(h+Vector3(.043,-.04,-.003),h+Vector3(.047,.042,-.004),.009,BRASS,8)
	_tube(h+Vector3(.047,.042,-.004),h+Vector3(0,.053,0),.009,BRASS,8)
	_screw(h+Vector3(-.004,.064,0))
	_screw(h+Vector3(-.004,-.064,0))
	transform=Transform3D.IDENTITY
	for y:float in [.392,1.70]:
		var p:=Vector3(x+.029,y,-.791)
		_block(p+Vector3(.007,0,-.039),Vector3(.016,.117,.048),.003,BRASS)
		_tube(p-Vector3.UP*.068,p+Vector3.UP*.066,.012,BRASS,10)
		for h0:float in [-.034,.034]:
			_screw(p+Vector3(.017,h0,-.039))
	_block(Vector3(x+.055,1.106,-.034),Vector3(.017,.123,.022),.003,IRON)

func _room()->void:
	# Fixed sideboard at the back of the real recess, not printed onto
	# glass. Heavy items sit on the lower shelf and the cloth slips over its lip.
	for z:float in [-.798,.79]:
		_post(-1.572,z,.154,2.180,.068,.134,TILE)
	_block(Vector3(-1.638,1.308,.001),Vector3(.047,1.910,1.607),.006,TILE)
	_bar(-1.586,.386,-.80,.80,.145,.113,PAINT)
	_bar(-1.514,1.288,-.771,.765,.076,.238,WOOD)
	for z:float in [-.64,.49]:
		_post(-1.498,z,.337,1.271,.058,.084,WOOD)
		_tube(Vector3(-1.436,1.24,z),Vector3(-1.561,1.109,z),.014,IRON,8)
	# A small graduated crock stack can be seen in parallax beyond both panes.
	for i in 3:
		_bowl(Vector3(-1.505,1.325+i*.025,.37),.083,.042)
	# Real ledger recess, raised lip and single faded docket.
	_bar(-1.594,1.791,-.59,-.17,.056,.095,PAINT)
	_block(Vector3(-1.549,1.735,-.377),Vector3(.011,.128,.090),.002,PAPER)
	_block(Vector3(-1.535,1.797,-.377),Vector3(.021,.023,.112),.003,BRASS)

func _bowl(p:Vector3,r:float,h:float)->void:
	var profile:=[Vector2(.36,0.),Vector2(.60,.20),Vector2(.92,.77),Vector2(1.,1.),Vector2(.92,1.),Vector2(.79,.74),Vector2(.39,.21),Vector2(.10,.14)]
	for j in profile.size()-1:
		for i in 12:
			var t:=TAU*i/12.;var end:=TAU*(i+1)/12.
			var a:=Vector3(cos(t),0,sin(t));var b:=Vector3(cos(end),0,sin(end))
			var u:Vector2=profile[j];var v0:Vector2=profile[j+1]
			_poly([p+a*u.x*r+Vector3.UP*u.y*h,p+b*u.x*r+Vector3.UP*u.y*h,p+b*v0.x*r+Vector3.UP*v0.y*h,p+a*v0.x*r+Vector3.UP*v0.y*h],CROCK,(a+b)*(.5 if j<3 else -.5)+Vector3.UP*(.4 if j>=3 else -.1))
	# Seal the ceramic foot and the interior bottom. Their lower rings are
	# at the shelf and nest into one another, not suspended decals.
	var foot:Array=[]
	var floor_ring:Array=[]
	for i in 12:
		var a:=TAU*i/12.
		var ray:=Vector3(cos(a),0,sin(a))
		foot.append(p+ray*r*.36)
		floor_ring.append(p+Vector3.UP*h*.14+ray*r*.10)
	detail_pass=1
	_poly(foot,CROCK,Vector3.DOWN)
	_poly(floor_ring,CROCK,Vector3.UP)
	detail_pass=0
