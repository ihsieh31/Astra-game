extends Node3D
## Camera-only optical geometry. Do not insert shapes in gameplay physics:
## even masked-out bodies can reorder contact candidates at a street curb.
const GROUP := &"wugang_camera_covers"
const CELL := 8.0
var _nearby := {}
var _panels: Array[OpticalSlab] = []

class OpticalSlab:
	var inverse: Transform3D
	var half: Vector3
	var box: AABB

	func _init(frame: Transform3D, dimensions: Vector3) -> void:
		inverse=frame.affine_inverse()
		half=dimensions*.5
		box=frame*AABB(-half,dimensions)

	func first_contact(a: Vector3, b: Vector3, radius: float, upper: float) -> float:
		# Exact sweep against a rounded oriented box. Distance-to-box squared
		# is quadratic between crossings of the six original face planes.
		var p:=inverse*a
		var q:=inverse*b-p
		var closest:=p.clamp(-half,half)
		var rr:=radius*radius
		if p.distance_squared_to(closest)<=rr:return 0.0
		var stop:=PackedFloat64Array([0.,upper])
		for k in 3:
			if absf(q[k])<0.000001:continue
			var t0:=(-half[k]-p[k])/q[k]
			var t1:=(half[k]-p[k])/q[k]
			if t0>0. and t0<upper:stop.append(t0)
			if t1>0. and t1<upper:stop.append(t1)
		stop.sort()
		for i in range(stop.size()-1):
			var lo:=stop[i];var hi:=stop[i+1]
			if hi<=lo:continue
			var mid:=p+q*((lo+hi)*.5)
			var origin:=Vector3.ZERO
			var slope:=Vector3.ZERO
			for k in 3:
				if mid[k]<-half[k] or mid[k]>half[k]:
					origin[k]=p[k]-clampf(mid[k],-half[k],half[k])
					slope[k]=q[k]
			var aa:=slope.length_squared()
			if aa<1e-12:
				if origin.length_squared()<=rr:return lo
				continue
			var bb:=origin.dot(slope)
			var cc:=origin.length_squared()-rr
			var disc:=bb*bb-aa*cc
			if disc<0.:continue
			var hit:=(-bb-sqrt(disc))/aa
			if hit>=lo-.000001 and hit<=hi+.000001:return clampf(hit,lo,hi)
		return upper

func _init() -> void:
	name=&"CameraCover"
	add_to_group(GROUP)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func near_panel(p: Vector3) -> bool:
	return _nearby.has(_cell(to_local(p)))

func panel_count() -> int:
	return _panels.size()

func add_panel(center: Vector3, size: Vector3, euler: Vector3) -> void:
	var panel:=OpticalSlab.new(Transform3D(Basis.from_euler(euler),center),size)
	_panels.append(panel)
	# Index the possible origins of a boom+short lookahead. Exact distance
	# above, not this coarse cell or the axial box, decides a camera contact.
	var wide:=panel.box.grow(7.)
	var lo:=_cell(wide.position);var hi:=_cell(wide.end)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var cell:=Vector2i(x,z)
			if not _nearby.has(cell):_nearby[cell]=[]
			_nearby[cell].append(panel)

func sweep(a: Vector3, b: Vector3, radius: float) -> float:
	var from:=to_local(a)
	var cell:=_cell(from)
	if not _nearby.has(cell):return 1.
	var to:=to_local(b)
	var limit:=1.
	for panel: OpticalSlab in _nearby[cell]:
		var broad:=panel.box.grow(radius+.001)
		if broad.has_point(from) or broad.intersects_segment(from,to)!=null:
			limit=panel.first_contact(from,to,radius,limit)
			if limit<=0.:break
	return limit
