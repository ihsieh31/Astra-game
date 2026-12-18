extends RefCounted
## Small original casting builder. +Z is the operator side. All surfaces are
## genuinely closed except the open center of the punched card.
const FINISH := preload("res://story/press_finish.gdshader")
const PALETTE := [
	["37655c",.40,.13], ["4f5957",.57,.42], ["ac8554",.42,.46],
	["d3b681",.34,.52], ["d3c6a5",.75,.02], ["303531",.68,.10],
	["9e4c3d",.48,.08], ["77736b",.46,.55], ["413b35",.87,.02],
	["eee2bd",.78,.02], ["648d83",.46,.16], ["69503f",.68,.23],
]
static var material: ShaderMaterial
var p := PackedVector3Array()
var n := PackedVector3Array()
var colors := PackedColorArray()
var finish := PackedVector2Array()
var idx := PackedInt32Array()
var palette: Array[Color] = []
func _init() -> void:
	for row in PALETTE:palette.append(Color(row[0]))
	if not material:
		material=ShaderMaterial.new();material.shader=FINISH;material.resource_name="Enamel, bronze, paper and iron"
func done(host:Node3D,label:String)->MeshInstance3D:
	var a:=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=p;a[Mesh.ARRAY_NORMAL]=n;a[Mesh.ARRAY_COLOR]=colors;a[Mesh.ARRAY_TEX_UV]=finish;a[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new();mesh.resource_name=label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);mesh.surface_set_material(0,material)
	var item:=MeshInstance3D.new();item.name=label;item.mesh=mesh;host.add_child(item)
	p=PackedVector3Array();n=PackedVector3Array();colors=PackedColorArray();finish=PackedVector2Array();idx=PackedInt32Array()
	return item
func _v(pos:Vector3,norm:Vector3,k:int)->int:
	var i:=p.size();p.append(pos);n.append(norm.normalized());colors.append(palette[k]);finish.append(Vector2(PALETTE[k][1],PALETTE[k][2]));return i
func tri(a:Vector3,b:Vector3,c:Vector3,want:Vector3,k:int)->void:
	var normal:Vector3=(b-a).cross(c-a)
	if normal.length_squared()<1.e-18:return
	if normal.dot(want)<0.:normal=-normal
	var ia:=_v(a,normal,k);var ib:=_v(b,normal,k);var ic:=_v(c,normal,k)
	if (b-a).cross(c-a).dot(normal)>0.:idx.append_array(PackedInt32Array([ia,ic,ib]))
	else:idx.append_array(PackedInt32Array([ia,ib,ic]))
func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,want:Vector3,k:int)->void:
	tri(a,b,c,want,k);tri(a,c,d,want,k)
func tube(a:Vector3,b:Vector3,r:float,k:int,segments:=16,r_end:=-1.)->void:
	var dir:Vector3=(b-a).normalized()
	var axis:=Vector3.UP if absf(dir.y)<.89 else Vector3.RIGHT
	var u:=dir.cross(axis).normalized();var v:=dir.cross(u)
	var endr:=r if r_end<0.0 else r_end
	var ai:=PackedInt32Array();var bi:=PackedInt32Array()
	for i in segments:
		var rad:=u*cos(TAU*i/segments)+v*sin(TAU*i/segments)
		var norm:Vector3=(rad+dir*(r-endr)/a.distance_to(b)).normalized()
		ai.append(_v(a+rad*r,norm,k));bi.append(_v(b+rad*endr,norm,k))
	for i in segments:
		var j:=(i+1)%segments
		idx.append_array(PackedInt32Array([ai[i],bi[i],bi[j],ai[i],bi[j],ai[j]]))
		tri(a,p[ai[i]],p[ai[j]],-dir,k);tri(b,p[bi[i]],p[bi[j]],dir,k)
# A stack of real tapered castings, specified as Y, half width, back and front.
func cast(spec:Array,k:int,radius:float=.045)->void:
	var rows:Array[PackedVector3Array]=[]
	for s:Vector4 in spec:
		var row:=PackedVector3Array()
		var r:=minf(radius,minf(s.y*.9,(s.w-s.z)*.44))
		for corner in 4:
			var cx:=s.y-r if corner==0 or corner==3 else -s.y+r
			var cz:=s.w-r if corner<2 else s.z+r
			for j in 5:
				var a:float=PI*.5*(corner+j/4.)
				row.append(Vector3(cx+r*cos(a),s.x,cz+r*sin(a)))
		rows.append(row)
	for i in rows.size()-1:
		var a:=rows[i];var b:=rows[i+1]
		for j in a.size():
			var m:=(j+1)%a.size();var vec:Vector3=(a[m]-a[j]).cross(Vector3.UP)
			quad(a[j],a[m],b[m],b[j],-vec,k)
	for end in [0,rows.size()-1]:
		var loop:=rows[end];var avg:=Vector3.ZERO
		for pt in loop:avg+=pt
		avg/=loop.size()
		for j in loop.size():tri(avg,loop[j],loop[(j+1)%loop.size()],Vector3.DOWN if end==0 else Vector3.UP,k)
# Flat-front embossed plate/forging with solid sided profile in X,Y.
func face(poly:PackedVector2Array,z0:float,z1:float,k:int)->void:
	var cap:=Geometry2D.triangulate_polygon(poly)
	var ccw:=0.
	for i in poly.size():ccw+=poly[i].cross(poly[(i+1)%poly.size()])
	for i in range(0,cap.size(),3):
		var a:=poly[cap[i]];var b:=poly[cap[i+1]];var c:=poly[cap[i+2]]
		for z in [z0,z1]:
			tri(Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),Vector3(c.x,c.y,z),Vector3.FORWARD if z==z0 else Vector3.BACK,k)
	for i in poly.size():
		var a:=poly[i];var b:=poly[(i+1)%poly.size()];var e:=b-a
		quad(Vector3(a.x,a.y,z0),Vector3(a.x,a.y,z1),Vector3(b.x,b.y,z1),Vector3(b.x,b.y,z0),signf(ccw)*Vector3(e.y,-e.x,0),k)
func bar_xy(a:Vector2,b:Vector2,r:float,z0:float,z1:float,k:int)->void:
	var e:=(b-a).normalized();var side:=Vector2(-e.y,e.x)
	var poly:=PackedVector2Array()
	for j in 7:
		var t:=PI*j/6.;poly.append(b+r*(side*cos(t)+e*sin(t)))
	for j in 7:
		var t:=PI*j/6.;poly.append(a+r*(-side*cos(t)-e*sin(t)))
	face(poly,z0,z1,k)
func disk(x:float,y:float,z:float,r:float,d:float,k:int,segments:=24)->void:
	tube(Vector3(x,y,z),Vector3(x,y,z+d),r,k,segments)
# Hollow horizontal sleeve: two radial walls plus visible annular cut ends.
func sleeve(c:Vector3,bottom:float,top:float,outer:float,inner:float,k:int)->void:
	const SEG:=32
	for j in SEG:
		var a:=TAU*j/SEG;var b:=TAU*(j+1)/SEG
		var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
		var lo:=c+Vector3.UP*bottom;var hi:=c+Vector3.UP*top
		quad(lo+u*outer,lo+v*outer,hi+v*outer,hi+u*outer,u+v,k)
		quad(lo+u*inner,lo+v*inner,hi+v*inner,hi+u*inner,-u-v,k)
		quad(hi+u*outer,hi+v*outer,hi+v*inner,hi+u*inner,Vector3.UP,k)
		quad(lo+u*outer,lo+v*outer,lo+v*inner,lo+u*inner,Vector3.DOWN,k)
