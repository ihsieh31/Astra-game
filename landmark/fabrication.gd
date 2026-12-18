extends RefCounted
## Bake a single opaque surface per finish; sub-metre edges have a true
## chamfer rather than silhouette-breaking normal-map fakery.
var host: Node3D
var collision: StaticBody3D
var paints: Dictionary
var batches: Dictionary = {}
var count := 0

func _init(h:Node3D, p:Dictionary) -> void:
	host=h;paints=p
	collision=StaticBody3D.new();collision.name="RecorderStructure";host.add_child(collision)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,n:Vector3)->void:
	var swap:bool=(b-a).cross(c-a).dot(n)>0.
	for v:Vector3 in [a,c if swap else b,b if swap else c]:
		st.set_normal(n);st.add_vertex(v)

func _surface(key:String)->SurfaceTool:
	if not batches.has(key):
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);batches[key]=st
	return batches[key] as SurfaceTool

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
	_tri(st,a,b,c,n);_tri(st,a,c,d,n)

func solid(p:Vector3,dim:Vector3,r:=Vector3.ZERO,tag:=&"concrete")->void:
	var sh:=BoxShape3D.new();sh.size=dim
	var c:=CollisionShape3D.new();c.shape=sh;c.transform=Transform3D(Basis.from_euler(r),p)
	c.set_meta(&"foley_surface",tag);collision.add_child(c)

func box(p:Vector3,dim:Vector3,finish:String,edge:=0.0,block:=false,r:=Vector3.ZERO)->void:
	assert(dim.x>0. and dim.y>0. and dim.z>0.)
	var half:=dim*.5;var rot:=Basis.from_euler(r)
	var st:=_surface(finish)
	if edge<=.0001:
		for axis:int in 3:
			for s:float in [-1.,1.]:
				var n:=Vector3.ZERO;n[axis]=s
				var u:=Vector3.ZERO;u[(axis+1)%3]=1.
				var v:=Vector3.ZERO;v[(axis+2)%3]=1.
				_quad(st,p+rot*((n-u-v)*half),p+rot*((n+u-v)*half),p+rot*((n+u+v)*half),p+rot*((n-u+v)*half),rot*n)
	else:
		var e:=minf(edge,half[half.min_axis_index()]*.84)
		var rim:Array[Vector2]=[Vector2(-half.x+e,-half.z),Vector2(half.x-e,-half.z),Vector2(half.x,-half.z+e),Vector2(half.x,half.z-e),Vector2(half.x-e,half.z),Vector2(-half.x+e,half.z),Vector2(-half.x,half.z-e),Vector2(-half.x,-half.z+e)]
		# octagonal mid-ring, top and bottom ring with mitred arris.
		for i:int in 8:
			var a:=rim[i];var b:=rim[(i+1)%8]
			var out:=Vector3((b-a).y,0,-(b-a).x).normalized()
			var lo:=Vector3(a.x,-half.y+e,a.y);var hi:=Vector3(a.x,half.y-e,a.y)
			var lj:=Vector3(b.x,-half.y+e,b.y);var hj:=Vector3(b.x,half.y-e,b.y)
			_quad(st,p+rot*lo,p+rot*hi,p+rot*hj,p+rot*lj,rot*out)
			for s:float in [-1.,1.]:
				var aa:=Vector3(clampf(a.x,-half.x+e,half.x-e),s*half.y,clampf(a.y,-half.z+e,half.z-e))
				var bb:=Vector3(clampf(b.x,-half.x+e,half.x-e),s*half.y,clampf(b.y,-half.z+e,half.z-e))
				var a1:=hi if s>0. else lo;var b1:=hj if s>0. else lj
				var normal:=(Vector3.UP*s+out).normalized()
				_tri(st,p+rot*aa,p+rot*a1,p+rot*b1,rot*normal)
				if aa!=bb:
					_tri(st,p+rot*aa,p+rot*b1,p+rot*bb,rot*normal)
					_tri(st,p+rot*Vector3(0,s*half.y,0),p+rot*aa,p+rot*bb,rot*(s*Vector3.UP))
	if block:solid(p,dim,r)
	count+=1

func pipe(a:Vector3,b:Vector3,rad:float,finish:String,sides:=12,r2:=-1.)->void:
	var st:=_surface(finish);var axis:=(b-a).normalized()
	var tangent:=axis.cross(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.BACK).normalized()
	var bitangent:=tangent.cross(axis).normalized()
	if r2<0.:r2=rad
	for i:int in sides:
		var n:=tangent*cos(TAU*i/sides)+bitangent*sin(TAU*i/sides)
		var nj:=tangent*cos(TAU*(i+1)/sides)+bitangent*sin(TAU*(i+1)/sides)
		var a0:=a+n*rad;var a1:=a+nj*rad;var b0:=b+n*r2;var b1:=b+nj*r2
		var normal:=(n+nj+axis*(rad-r2)*2./a.distance_to(b)).normalized()
		_quad(st,a0,a1,b1,b0,normal)
		_tri(st,b,b0,b1,axis);_tri(st,a,a0,a1,-axis)
	count+=1

func rail(a:Vector3,b:Vector3,posts:int)->void:
	var d:=b-a
	for i:int in posts:
		var foot:=a.lerp(b,float(i)/(posts-1))
		box(foot+Vector3.UP*.025,Vector3(.17,.05,.17),"iron",.011)
		pipe(foot,foot+Vector3.UP*1.02,.037,"enamel")
	for h:float in [.32,.68,1.01]:
		pipe(a+h*Vector3.UP,b+h*Vector3.UP,.035 if h<1. else .052,"enamel",10)
	solid((a+b)*.5+Vector3.UP*.49,Vector3(.12,1.04,d.length()),Vector3(0,atan2(d.x,d.z),0))

func flush()->void:
	for key:String in batches:
		var st:=batches[key] as SurfaceTool;st.index()
		var mesh:=st.commit();mesh.surface_set_material(0,paints[key]);var m:=MeshInstance3D.new()
		m.mesh=mesh;m.name=key;host.add_child(m)
	batches.clear()
