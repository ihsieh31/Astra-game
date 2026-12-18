extends RefCounted
## Continuous gutters and open, road-flush grates. Keep the original, uninterrupted
## physics strip: street shoes span many ribs; narrow slot apertures aren't foot holes.
const FINISH=preload("res://district/storm_channel.gdshader")
const ROOFS=preload("res://weather/roof_height.png")
const CENTER:=5.345
const EDGES:=[5.155,5.195,5.266,5.345,5.432,5.501,5.535]
const BOWL:=[0.,.008,.015,.018,.015,.008,.002]
const IRON:=1.
const CAVITY:=2.
const GRATE_Y:=.0015
const LEFT:=5.195
const RIGHT:=5.501
const HALF:=.49
const BAND:=.023
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var tags:=PackedVector2Array()
var indices:=PackedInt32Array()
var hand:=1.
var cz:=0.

func mount(district:Node3D)->void:
	var mat:=ShaderMaterial.new()
	mat.resource_name="cast iron and spoon drain concrete"
	mat.shader=FINISH
	mat.set_shader_parameter("roof_heights",ROOFS)
	for sx:float in [-1.,1.]:
		for i in 8:
			hand=sx;cz=18.-float(i)*11.8
			var z0:float=-69.-cz if i==7 else -5.9
			var z1:float=27.-cz if i==0 else 5.9
			var n:=MeshInstance3D.new()
			n.name="Gutter%s%02d"%["West" if sx<0. else "East",i]
			n.position=Vector3(sx*CENTER,0.,cz)
			n.mesh=channel(z0,z1);n.material_override=mat
			district.add_child(n)

func _v(x:float,y:float,z:float)->Vector3:return Vector3(hand*(x-CENTER),y,z)
func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,outward:Vector3,kind:float,detail:=0.)->void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	if n.dot(outward)<0.:
		var tmp:=b;b=d;d=tmp;n=-n
	var ix:=vertices.size()
	for v in [a,b,c,d]:
		vertices.append(v);normals.append(n);tags.append(Vector2(kind,detail))
	indices.append_array(PackedInt32Array([ix,ix+2,ix+1,ix,ix+3,ix+2]))

func _depth(k:int,z:float)->float:
	var outside:=smoothstep(HALF,5.9,absf(z))
	var end_blend:=smoothstep(0.,.42,minf(cz+z+69.,27.-cz-z))
	# Two concrete contraction cuts per bay taper out at asphalt and curb.
	var joint:=1.-smoothstep(0.,.006,absf(absf(z)-2.75))
	var seam:=.004*joint*(0. if k==0 or k==EDGES.size()-1 else 1.)
	return -float(BOWL[k])*(1.-.65*outside)*end_blend-seam
func _surface(z0:float,z1:float,mouth:bool=false)->void:
	for k in EDGES.size()-1:
		if mouth and k!=0 and k!=EDGES.size()-2:continue
		_q(_v(EDGES[k],_depth(k,z0),z0),_v(EDGES[k+1],_depth(k+1,z0),z0),_v(EDGES[k+1],_depth(k+1,z1),z1),_v(EDGES[k],_depth(k,z1),z1),Vector3.UP,0.,.2 if k in [0,5] else .65)
func _flat(x0:float,x1:float,z0:float,z1:float,y:float,k:float,wear:=0.)->void:
	_q(_v(x0,y,z0),_v(x1,y,z0),_v(x1,y,z1),_v(x0,y,z1),Vector3.UP,k,wear)
func _wall_x(x:float,za:float,zb:float,top:float,bottom:float,facing:float,k:float)->void:
	_q(_v(x,top,za),_v(x,top,zb),_v(x,bottom,zb),_v(x,bottom,za),Vector3(hand*facing,0.,0.),k,.10)
func _wall_z(z:float,xa:float,xb:float,top:float,bottom:float,facing:float,k:float)->void:
	_q(_v(xa,top,z),_v(xb,top,z),_v(xb,bottom,z),_v(xa,bottom,z),Vector3(0.,0.,facing),k,.10)

func _chevron(x0:float,x1:float,z0:float,z1:float)->void:
	const W:=.0185
	const BEVEL:=.0038
	var section:=[[-W,.035],[-W,BEVEL],[-W+BEVEL,0.],[W-BEVEL,0.],[W,BEVEL],[W,.035]]
	for j in 5:
		var o:float=section[j][0];var y:float=GRATE_Y-float(section[j][1])
		var oo:float=section[j+1][0];var yy:float=GRATE_Y-float(section[j+1][1])
		var facing:=Vector3.UP if j==2 else Vector3(0.,.25 if j in [1,3] else 0.,-1. if j<2 else 1.)
		_q(_v(x0,y,z0+o),_v(x1,y,z1+o),_v(x1,yy,z1+oo),_v(x0,yy,z0+oo),facing,IRON,[.07,.76,.44,.67,.07][j])
func _inlet()->void:
	var l:=LEFT+BAND;var r:=RIGHT-BAND;var h:=HALF-.040
	_flat(LEFT,l,-HALF,HALF,GRATE_Y,IRON,.33)
	_flat(r,RIGHT,-HALF,HALF,GRATE_Y,IRON,.33)
	for z:float in [-HALF,h]:_flat(l,r,z,z+.040,GRATE_Y,IRON,.34)
	# The end headers bridge real forebays: water can pass beneath them before
	# falling down the sump. Long rails seat on the shoulders alongside the opening.
	_wall_x(LEFT,-HALF,HALF,GRATE_Y,-.008,-1.,IRON)
	_wall_x(RIGHT,-HALF,HALF,GRATE_Y,-.008,1.,IRON)
	for sign_z:float in [-1.,1.]:
		var outer:=sign_z*HALF;var inner:=sign_z*h
		_wall_z(outer,l,r,GRATE_Y,-.0075,sign_z,IRON)
		_wall_z(inner,l,r,GRATE_Y,-.0075,-sign_z,IRON)
		_q(_v(l,-.0075,outer),_v(r,-.0075,outer),_v(r,-.0075,inner),_v(l,-.0075,inner),Vector3.DOWN,IRON)
		for k in range(1,5):
			var xa:float=maxf(l,EDGES[k]);var xb:float=minf(r,EDGES[k+1])
			if xb<=xa:continue
			var ya:=lerpf(_depth(k,outer),_depth(k+1,outer),inverse_lerp(EDGES[k],EDGES[k+1],xa))
			var yb:=lerpf(_depth(k,outer),_depth(k+1,outer),inverse_lerp(EDGES[k],EDGES[k+1],xb))
			_q(_v(xa,ya,outer),_v(xb,yb,outer),_v(xb,-.032,inner),_v(xa,-.032,inner),Vector3.UP,CAVITY)
	_wall_x(l,-h,h,GRATE_Y,-.16,1.,CAVITY)
	_wall_x(r,-h,h,GRATE_Y,-.16,-1.,CAVITY)
	_wall_z(-h,l,r,-.032,-.16,1.,CAVITY)
	_wall_z(h,l,r,-.032,-.16,-1.,CAVITY)
	_q(_v(l,-.125,-h),_v(r,-.134,-h),_v(r,-.156,h),_v(l,-.148,h),Vector3.UP,CAVITY)
	var center:float=(l+r)*.5
	_flat(center-.008,center+.008,-h,h,GRATE_Y,IRON,.32)
	_wall_x(center-.008,-h,h,GRATE_Y,GRATE_Y-.035,-1.,IRON)
	_wall_x(center+.008,-h,h,GRATE_Y,GRATE_Y-.035,1.,IRON)
	for i in 12:
		var z:float=-.413+float(i)*.073
		_chevron(l,center-.008,z,z+.029);_chevron(center+.008,r,z+.029,z)
func channel(z0:float,z1:float)->ArrayMesh:
	vertices.clear();normals.clear();tags.clear();indices.clear()
	var cuts:Array[float]=[z0,z1,-HALF,HALF,-2.756,-2.75,-2.744,2.744,2.75,2.756]
	if cz+z0<-68.6:cuts.append(-68.55-cz)
	if cz+z1>26.6:cuts.append(26.55-cz)
	cuts.sort()
	for j in cuts.size()-1:_surface(cuts[j],cuts[j+1],cuts[j]>=-HALF-.00001 and cuts[j+1]<=HALF+.00001)
	_inlet()
	var a:=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices;a[Mesh.ARRAY_NORMAL]=normals;a[Mesh.ARRAY_TEX_UV]=tags;a[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.resource_name="cast inlet and graded concrete spoon"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh
