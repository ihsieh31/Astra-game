extends RefCounted
## Authored vertex-painted mesh builder. Every rigid joint gets ONE opaque surface;
## piping and pockets don't become additional draw calls.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
static var shared_cloth: StandardMaterial3D

func emit(a: Vector3,b: Vector3,c: Vector3, na: Vector3,nb: Vector3,nc: Vector3, tone: Color) -> void:
	# Godot treats clockwise triangles as fronts. Use authored outward normals
	# for handedness, including tiny fittings, tube bends and both canopy faces.
	if (b-a).cross(c-a).dot(na+nb+nc)>0.:
		var tmp:=b;b=c;c=tmp
		tmp=nb;nb=nc;nc=tmp
	for p in [a,b,c]: vertices.append(p)
	for n in [na,nb,nc]: normals.append(n.normalized())
	for _i in 3: tints.append(tone)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,t: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	emit(a,c,b,normal,normal,normal,t)
	emit(a,d,c,normal,normal,normal,t)

func box(p: Vector3,size: Vector3,t: Color,rotation: Basis=Basis.IDENTITY) -> void:
	var h:=size*.5
	var corners:Array[Vector3]=[]
	for q in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)]:
		corners.append(p+rotation*(h*q))
	for side in [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]]:
		quad(corners[side[0]],corners[side[1]],corners[side[2]],corners[side[3]],t)

## Rows are Vector4(y, radius x, radius z, center z). Includes top/bottom.
func loft(p: Vector3, rows: Array, base: Color, segments: int=12, seam: bool=false, soft_profile:bool=false) -> void:
	for j in range(rows.size()-1):
		var lo:Vector4=rows[j]; var hi:Vector4=rows[j+1]
		for i in segments:
			var th0:=TAU*i/segments; var th1:=TAU*(i+1)/segments
			# Ring normals include the slope; analytically calculated from the ellipse tangent.
			var n0 := Vector3((lo.z+hi.z)*sin(th0),((lo.y-hi.y)*(lo.z+hi.z)*sin(th0)*sin(th0)+(lo.z-hi.z)*(lo.y+hi.y)*cos(th0)*cos(th0))/maxf(hi.x-lo.x,.001),(lo.y+hi.y)*cos(th0)).normalized()
			var n1 := Vector3((lo.z+hi.z)*sin(th1),((lo.y-hi.y)*(lo.z+hi.z)*sin(th1)*sin(th1)+(lo.z-hi.z)*(lo.y+hi.y)*cos(th1)*cos(th1))/maxf(hi.x-lo.x,.001),(lo.y+hi.y)*cos(th1)).normalized()
			var a:=p+Vector3(sin(th0)*lo.y,lo.x,cos(th0)*lo.z+lo.w)
			var b:=p+Vector3(sin(th1)*lo.y,lo.x,cos(th1)*lo.z+lo.w)
			var c:=p+Vector3(sin(th1)*hi.y,hi.x,cos(th1)*hi.z+hi.w)
			var d:=p+Vector3(sin(th0)*hi.y,hi.x,cos(th0)*hi.z+hi.w)
			var t:=base.darkened(.08) if seam and i%5==1 else base
			var n2:=n1;var n3:=n0
			if soft_profile:
				n0=_ring_normal(rows,j,th0);n1=_ring_normal(rows,j,th1)
				n2=_ring_normal(rows,j+1,th1);n3=_ring_normal(rows,j+1,th0)
			emit(a,c,b,n0,n2,n1,t); emit(a,d,c,n0,n3,n2,t)
			if j==0:emit(p+Vector3(0,lo.x,lo.w),a,b,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,base)
			if j==rows.size()-2:emit(p+Vector3(0,hi.x,hi.w),c,d,Vector3.UP,Vector3.UP,Vector3.UP,base)

## Averaged tangent in both surface directions (including the fore/aft
## offset of the jaw, brow, and boot instep). Leave hard tailoring edges on
## ordinary lofts; round profiles opt in locally.
func _ring_normal(rows:Array,j:int,phi:float)->Vector3:
	var r:Vector4=rows[j]
	var span:Vector4=rows[mini(j+1,rows.size()-1)]-rows[maxi(j-1,0)]
	var a:=sin(phi);var b:=cos(phi)
	return Vector3(r.z*span.x*a,-r.z*span.y*a*a-r.y*b*(span.z*b+span.w),r.y*span.x*b).normalized()

func oval(p: Vector3,r: Vector3,t: Color) -> void:
	var rows:Array=[]
	for i in 8:
		var phi:float=lerpf(-PI/2.,PI/2.,float(i)/7.)
		rows.append(Vector4(r.y*sin(phi),r.x*maxf(.015,cos(phi)),r.z*maxf(.015,cos(phi)),0))
	loft(p,rows,t,12,false,true)

func rod(a:Vector3,b:Vector3,radius:float,t:Color,sides:int=6)->void:
	var axis:=(b-a).normalized()
	if a.distance_squared_to(b)<.000001:return
	var side:=axis.cross(Vector3.RIGHT if absf(axis.x)<.90 else Vector3.UP).normalized()
	var fwd:=side.cross(axis).normalized()
	for i in sides:
		var n:=side*cos(TAU*i/sides)+fwd*sin(TAU*i/sides)
		var m:=side*cos(TAU*(i+1)/sides)+fwd*sin(TAU*(i+1)/sides)
		emit(a+n*radius,b+m*radius,a+m*radius,n,m,m,t)
		emit(a+n*radius,b+n*radius,b+m*radius,n,n,m,t)

func build(parent: Node3D,label:String, skirt:bool=false) -> MeshInstance3D:
	if shared_cloth==null:
		shared_cloth=StandardMaterial3D.new()
		shared_cloth.vertex_color_use_as_albedo=true
		shared_cloth.vertex_color_is_srgb=true
		shared_cloth.roughness=.75
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=tints
	var mesh:=ArrayMesh.new()
	var shapes:Array=[]
	if skirt:
		mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
		# Moving trouser knees press into the two front halves of the hem.
		# Include pocket, piping, and zipper vertices in exactly the same
		# cut. No duplicate skirt draws or moving seams on the waist.
		for side:float in [-1.,1.]:
			mesh.add_blend_shape("LeftHem" if side<0 else "RightHem")
			var delta:=PackedVector3Array();delta.resize(vertices.size())
			var nd:=PackedVector3Array();nd.resize(vertices.size())
			for i in vertices.size():
				var v:=vertices[i]
				var low:=smoothstep(-.012,.146,-v.y)
				var forward:=smoothstep(-.051,.071,-v.z)
				var flank:=smoothstep(-.070,.070,side*v.x)
				delta[i]=Vector3(side*.046,.003,-.161)*low*forward*flank
				nd[i]=Vector3(0,-.19,-.07)*low*forward*flank
			var shape:=[];shape.resize(Mesh.ARRAY_MAX)
			shape[Mesh.ARRAY_VERTEX]=delta;shape[Mesh.ARRAY_NORMAL]=nd
			shapes.append(shape)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes)
	mesh.surface_set_material(0,shared_cloth)
	var obj:=MeshInstance3D.new()
	obj.name=label
	obj.mesh=mesh
	parent.add_child(obj)
	return obj

## Cloth cut around a bent arm: normals follow both the bend and changing
## radius. All sleeve rings stay in one continuous, tapered silhouette.
func sweep(points:Array, radii:Array, cloth:Array, sides:int=14)->void:
	var rings:Array=[]
	for j in points.size():
		var tangent:Vector3=(points[mini(j+1,points.size()-1)]-points[maxi(0,j-1)]).normalized()
		var across:Vector3=(Vector3.RIGHT-tangent*tangent.x).normalized()
		var around:=tangent.cross(across).normalized()
		var ring:=PackedVector3Array()
		for i in sides:
			var ang:=TAU*i/sides
			ring.append(points[j]+across*(cos(ang)*radii[j].x)+around*(sin(ang)*radii[j].y))
		rings.append(ring)
	var norms:Array=[]
	for j in rings.size():
		var normalring:=PackedVector3Array()
		for i in sides:
			var u:Vector3=rings[j][(i+1)%sides]-rings[j][(i+sides-1)%sides]
			var v:Vector3=rings[mini(j+1,rings.size()-1)][i]-rings[maxi(0,j-1)][i]
			var n:=u.cross(v).normalized()
			if n.dot(rings[j][i]-points[j])<0:n=-n
			normalring.append(n)
		norms.append(normalring)
	for j in range(rings.size()-1):
		var col:Color=cloth[j]
		for i in sides:
			var k:=(i+1)%sides
			emit(rings[j][i],rings[j][k],rings[j+1][k],norms[j][i],norms[j][k],norms[j+1][k],col)
			emit(rings[j][i],rings[j+1][k],rings[j+1][i],norms[j][i],norms[j+1][k],norms[j+1][i],col)
