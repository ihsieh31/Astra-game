extends RefCounted
## Garment patterns in metres. Profiles encode Y, half-width, half-depth, shifted Z.
## Coordinates remain bone-local, leaving the gait and its joint constraints independent.

static func _power(v: float, exponent: float) -> float:
	return signf(v) * pow(absf(v), exponent)

static func _point(r: Vector4, u: float, exponent: float, crush: float, seed_value: float) -> Vector3:
	# Irregular but deterministic seam tension: prevents perfectly lathed sleeves and trousers.
	var a := cos(u)
	var b := sin(u)
	var grain := crush * (0.63*sin(3*u+5.2*r.x+seed_value) + 0.30*sin(6*u-11.0*r.x+seed_value))
	return Vector3(_power(a,exponent)*r.y*(1.0+grain),r.x,_power(b,exponent)*r.z*(1.0+grain)+r.w)

static func form(rings: Array[Vector4], exponent: float, crush: float, segments: int, seed_value := 1.4) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var ids := PackedInt32Array()
	for row in range(rings.size()):
		var r := rings[row]
		var lo := rings[maxi(0,row-1)]
		var hi := rings[mini(row+1,rings.size()-1)]
		for col in range(segments+1):
			var u := TAU * float(col) / segments
			var at := _point(r,u,exponent,crush,seed_value)
			var tangent := (_point(r,u+0.007,exponent,crush,seed_value) - _point(r,u-0.007,exponent,crush,seed_value)).normalized()
			var up := (_point(hi,u,exponent,crush,seed_value) - _point(lo,u,exponent,crush,seed_value)).normalized()
			vertices.push_back(at)
			normals.push_back(up.cross(tangent).normalized())
			uv.push_back(Vector2(float(col)/segments * 3.5, r.x*7.0))
			if row+1<rings.size() and col<segments:
				var a := row*(segments+1)+col
				ids.append_array(PackedInt32Array([a,a+segments+2,a+segments+1,a,a+1,a+segments+2]))
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := SurfaceTool.new()
	surface.create_from(mesh, 0)
	surface.generate_tangents()
	return surface.commit()

## Wrap continuous taped seams and welt cords around the irregular fabric shape.
static func cord(path: PackedVector3Array, radius: float, sides := 5) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var ns: Array[PackedVector3Array] = []
	for i in range(path.size()):
		var axis := (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		var ref := Vector3.BACK if absf(axis.z)<0.91 else Vector3.RIGHT
		var a := axis.cross(ref).normalized()
		var b := a.cross(axis).normalized()
		var points := PackedVector3Array()
		var directions := PackedVector3Array()
		for n in range(sides):
			var t := TAU*n/sides
			var out := a*cos(t)+b*sin(t)
			points.push_back(path[i]+out*radius)
			directions.push_back(out)
		rings.append(points)
		ns.append(directions)
	for i in range(path.size()-1):
		for n in range(sides):
			var m := (n+1)%sides
			for vertex in [Vector2i(i,n),Vector2i(i+1,m),Vector2i(i+1,n),Vector2i(i,n),Vector2i(i,m),Vector2i(i+1,m)]:
				surface.set_normal(ns[vertex.x][vertex.y])
				surface.set_uv(Vector2(float(vertex.y)/sides, float(vertex.x)/path.size()))
				surface.add_vertex(rings[vertex.x][vertex.y])
	surface.index()
	surface.generate_tangents()
	return surface.commit()

## Rounded eight-sided section with rounded selvedges; interpolate position and the garment
## normal separately so the tape lies flat over the shoulder instead of twisting.
static func sling(points: PackedVector3Array, frames: PackedVector3Array, width: float, depth: float, fit:=Callable()) -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var coords:=PackedVector2Array()
	for i in range(points.size()-1):
		var a:=points[i]
		var b:=points[i+1]
		var tan_a:=(b-points[maxi(i-1,0)])*.155
		var tan_b:=(points[mini(i+2,points.size()-1)]-a)*.155
		var steps:=6
		for j in range(steps+1 if i==points.size()-2 else steps):
			var f:=float(j)/steps
			var pos:=a.bezier_interpolate(a+tan_a,b-tan_b,b,f)
			var t:=a.bezier_derivative(a+tan_a,b-tan_b,b,f).normalized()
			var up:=frames[i].lerp(frames[i+1],f).normalized()
			var across:=t.cross(up).normalized()
			up=across.cross(t).normalized()
			for k in range(9):
				var ang:=TAU*float(k)/8.0
				var h:=cos(ang)
				var v:=sin(ang)
				var point:=pos+across*signf(h)*pow(absf(h),.42)*.5*width+up*signf(v)*pow(absf(v),.48)*.5*depth
				if fit.is_valid(): point=fit.call(point)
				verts.push_back(point)
				norms.push_back((across*h*.32+up*v).normalized())
				coords.push_back(Vector2(float(k)/8,float(i)+f))
	for i in range(verts.size()/9-1):
		for k in range(8):
			var a:=i*9+k
			for tri in [[a,a+1,a+9],[a+1,a+10,a+9]]:
				var n:Vector3=(verts[tri[1]]-verts[tri[0]]).cross(verts[tri[2]]-verts[tri[0]])
				if n.dot(norms[tri[0]])>0.:tri.reverse()
				for id:int in tri:
					surface.set_normal(norms[id]);surface.set_uv(coords[id]);surface.add_vertex(verts[id])
	surface.index();surface.generate_tangents()
	return surface.commit()

# A sewn panel is held at its outer edges; diagonal bias buckles terminate before
# circling the limb. The geometry carries these folds into silhouette / shadows;
# fine threads and wax reflectance are independent of the shape of the folds.
static func _pinch(y:float, center:float, width:float) -> float:
	var q := (y-center)/width
	return exp(-q*q)*-1.0 + .49*exp(-pow((q-1.22)*.70,2)) + .27*exp(-pow((q+1.24)*.79,2))

static func _bias_point(row:Vector4,u:float,expo:float,crush:float,seedv:float,cut:int) -> Vector3:
	var p:=_point(row,u,expo,crush,seedv)
	var a:=cos(u)
	var b:=sin(u)
	var h:=row.x
	var shift:=0.
	if cut==1: # shell: gathers from both hips, asymmetric strain over the ribs
		var side:=pow(absf(a),.87)
		var taper:=smoothstep(-.045,.025,h)*(1.-smoothstep(.28,.365,h))
		shift=taper*(
			(.003+.007*side)*_pinch(h,.087+.051*a-.036*b,.014)
			+.009*(.33+.67*side)*_pinch(h,.164-.057*a+.033*sin(2.*u+.6),.018)
			+.008*maxf(0.,-a)*_pinch(h,.234+.031*b,.017))
	elif cut==2: # continuous sleeve: elbow dart fans and angled cuff gathers
		var outer:=.26+.74*smoothstep(-.55,.8,b)
		shift=outer*.0070*_pinch(h,-.036+.034*a,.015)+.0063*(1.-.58*outer)*_pinch(h,.038-.033*a,.018)
		shift+=.0064*(.46+.54*a*a)*_pinch(h,-.202+.033*sin(u+.54),.016)
		shift+=.0053*(.40+.60*outer)*_pinch(h,.130-.027*sin(u-.32),.022)
	p+=Vector3(a,0,b)*shift
	return p

static func bias_form(profile:Array[Vector4], expo:float, crush:float, segments:int, cut:int, skin_weights:Callable=Callable()) -> ArrayMesh:
	var rings:Array[Vector4]=[]
	var profile_rows:=PackedInt32Array()
	for i in profile.size()-1:
		profile_rows.append(rings.size())
		var steps:=maxi(1,ceili((profile[i+1].x-profile[i].x)/.0075))
		for j in steps:
			var f:=float(j)/steps
			var r:=profile[i].lerp(profile[i+1],f)
			rings.append(r)
	profile_rows.append(rings.size())
	rings.append(profile.back())
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size():
		for n in segments+1:
			var u:=TAU*n/segments
			var p:=_bias_point(rings[i],u,expo,crush,1.4,cut)
			var tangent:=_bias_point(rings[i],u+.004,expo,crush,1.4,cut)-_bias_point(rings[i],u-.004,expo,crush,1.4,cut)
			var up:=_bias_point(rings[mini(rings.size()-1,i+1)],u,expo,crush,1.4,cut)-_bias_point(rings[maxi(0,i-1)],u,expo,crush,1.4,cut)
			surface.set_normal(up.cross(tangent).normalized())
			surface.set_uv(Vector2(float(n)/segments*3.5,rings[i].x*7.))
			surface.add_vertex(p)
	for i in rings.size()-1:
		for j in segments:
			var a:=i*(segments+1)+j
			for v:int in [a,a+segments+2,a+segments+1,a,a+1,a+segments+2]:
				surface.add_index(v)
	# Close only the two free ends (wrist and crown on the continuous sleeve).
	# The elbow itself is shared indexed cloth; it has no cut or cap.
	for end:int in [0,rings.size()-1]:
		var base_idx:=(segments+1)*rings.size() + (0 if end==0 else segments+2)
		var sign_y:=-1. if end==0 else 1.
		var r:=rings[end]
		var normal:=Vector3.UP*sign_y
		surface.set_normal(normal);surface.set_uv(Vector2(.5,.5))
		surface.add_vertex(Vector3(0,r.x,r.w))
		for n in segments+1:
			var u:=TAU*n/segments
			var edge:=_bias_point(r,u,expo,crush,1.4,cut)
			surface.set_normal(normal);surface.set_uv(Vector2(cos(u),sin(u))*.48+Vector2(.5,.5))
			surface.add_vertex(edge)
		for n in segments:
			var first:=base_idx+1+n
			surface.add_index(base_idx)
			surface.add_index(first if end!=0 else first+1)
			surface.add_index(first+1 if end!=0 else first)
	surface.generate_tangents()
	var arrays:=surface.commit_to_arrays()
	if skin_weights.is_valid():
		var bones:=PackedInt32Array();var shares:=PackedFloat32Array()
		var indices:=PackedInt32Array([0,1,2,3])
		for v:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			bones.append_array(indices)
			shares.append_array(skin_weights.call(v.y))
		arrays[Mesh.ARRAY_BONES]=bones;arrays[Mesh.ARRAY_WEIGHTS]=shares
	# The near shape, tangents, UVs, rim angles and end caps remain unchanged.
	# Mesh LOD is selected by Godot separately for each active view/projection.
	# Join every original cut-profile station, skipping only intermediate rings.
	var detailed:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var caps:=detailed.slice((rings.size()-1)*segments*6)
	var mesh:=ArrayMesh.new()
	mesh.resource_name = "Bias-cut shell" if cut==1 else "Bias-cut sleeve"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{
		0.0025: _stitch_lod(profile_rows,segments,2,caps),
		0.0052: _stitch_lod(profile_rows,segments,4,caps),
	})
	return mesh

static func _stitch_lod(profile_rows:PackedInt32Array, segments:int, stride:int, caps:PackedInt32Array) -> PackedInt32Array:
	var indices:=PackedInt32Array()
	for span in profile_rows.size()-1:
		var first:=profile_rows[span]
		var last:=profile_rows[span+1]
		var bands:=ceili(float(last-first)/stride)
		var low:=first
		for band in bands:
			var high:=first+roundi(float(band+1)*(last-first)/bands)
			for j in segments:
				var a:=low*(segments+1)+j
				var b:=high*(segments+1)+j
				indices.append_array(PackedInt32Array([a,b+1,b,a,a+1,b+1]))
			low=high
	indices.append_array(caps)
	return indices

# Evaluate the same bias-cut surface for patches & topstitching. The offsets
# follow the actual jacket in millimetres; they are not flat decals floating
# on planes tangent at just one point.
static func cloth_at(profile:Array[Vector4], h:float, u:float, expo:float, crush:float, cut:int) -> Vector3:
	for n in profile.size()-1:
		if h<=profile[n+1].x:
			var row:=profile[n].lerp(profile[n+1],clampf(inverse_lerp(profile[n].x,profile[n+1].x,h),0.,1.))
			return _bias_point(row,u,expo,crush,1.4,cut)
	return _bias_point(profile.back(),u,expo,crush,1.4,cut)

static func hood_welt(rows:Array[Vector4], high:float, dip:float, u0:float, u1:float) -> PackedVector3Array:
	var path:=PackedVector3Array()
	for n in 35:
		var f:=float(n)/34
		var u:=lerpf(u0,u1,f)
		path.append(cloth_at(rows,high-dip*sin(f*PI),u,.92,.059,0)+Vector3(cos(u),0,sin(u))*.0018)
	return path

static func bellow(rows:Array[Vector4],side:float,flap:bool) -> ArrayMesh:
	var s:=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slices:=16; var steps:=10
	for j in steps+1:
		var v:=float(j)/steps
		for i in slices+1:
			var u:=float(i)/slices
			var a:=-PI/2.+side*.63+(u-.5)*(.79 if flap else .75)
			var edge:=smoothstep(.76,1.,absf(2.*u-1.))
			var lo:=(.102 if flap else .049)+edge*.009+absf(u-.43)*(.016 if flap else .003)
			var top:=(.146 if flap else .131)-edge*.003
			var h:=lerpf(lo,top,v)
			var offset:=(.005+.011*(1.-v)+.005*sin(PI*u)) if flap else (.0018+.012*sqrt(maxf(0.,sin(PI*u)*sin(PI*v))))
			var p:=cloth_at(rows,h,a,.87,.035,1)+Vector3(cos(a),0,sin(a))*offset
			s.set_uv(Vector2(u*.76,v*.63)); s.add_vertex(p)
	for j in steps:
		for i in slices:
			var a:=j*(slices+1)+i
			for k:int in [a,a+slices+2,a+slices+1,a,a+1,a+slices+2]: s.add_index(k)
	s.generate_normals();s.generate_tangents()
	return s.commit()

# Locate the front face of a cut at a given x without assuming a circular
# torso. The strip may stand clear of the shell but must not dive through it.
static func front_z(rows:Array[Vector4], p:Vector3, expo:float, crush:float, cut:int) -> float:
	var lo:=-PI;var hi:=0.
	for i in 12:
		var mid:=(lo+hi)*.5
		if cloth_at(rows,p.y,mid,expo,crush,cut).x<p.x: lo=mid
		else: hi=mid
	return cloth_at(rows,p.y,(lo+hi)*.5,expo,crush,cut).z
