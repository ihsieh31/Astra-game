extends RefCounted
## Tiny construction palette. Identical static pieces share one draw group;
## all primitive dimensions below are in metres. This palette serves this shop only.
var host: Node3D
var meshes: Dictionary = {}
var mats: Dictionary = {}
var groups: Dictionary = {}
var solids: StaticBody3D
var boxmesh := BoxMesh.new()
var roundmesh := CylinderMesh.new()
var font: Font
const WEAR := preload("res://market/wear.gdshader")

func _init(n: Node3D) -> void:
	host = n
	boxmesh.size = Vector3.ONE
	roundmesh.height = 1
	roundmesh.top_radius = 0.5
	roundmesh.bottom_radius = 0.5
	roundmesh.radial_segments = 24
	roundmesh.rings = 0
	solids = StaticBody3D.new()
	solids.name="ShopSolids"
	solids.collision_layer=1
	solids.collision_mask=0
	host.add_child(solids)
	font=load("res://market/type/NightCounterTC.otf") as Font

func make(name: String, hex: String, rough: float, metal: float=0.0, glow: float=0.0) -> void:
	if name in ["spruce","rail","grout","slate","plaster"]:
		var sm:=ShaderMaterial.new()
		sm.resource_name=name
		sm.shader=WEAR
		sm.set_shader_parameter("pigment",Color(hex))
		sm.set_shader_parameter("roughness_base",rough)
		sm.set_shader_parameter("metal",metal)
		var finish:=2 if name in ["slate","grout"] else (1 if name=="spruce" else (3 if name=="rail" else 0))
		sm.set_shader_parameter("finish",finish)
		mats[name]=sm
		return
	var m:=StandardMaterial3D.new()
	m.resource_name=name
	m.albedo_color=Color(hex)
	m.roughness=rough
	m.metallic=metal
	if glow>0:
		m.emission_enabled=true
		m.emission=Color(hex)
		m.emission_energy_multiplier=glow
	mats[name]=m

func batch(mesh: Mesh, material: String, transform: Transform3D) -> void:
	var key := str(mesh.get_instance_id())+":"+material
	if not groups.has(key): groups[key]={"mesh":mesh, "mat":mats[material], "xf":[]}
	groups[key].xf.append(transform)

func box(pos: Vector3, size: Vector3, mat: String, solid:=false, rot:=Vector3.ZERO, surface: StringName=&"") -> void:
	var basis := Basis.from_euler(rot)
	batch(boxmesh,mat,Transform3D(basis.scaled_local(size),pos))
	if solid:
		var c := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size=size
		c.shape=shape
		c.transform=Transform3D(basis,pos)
		if not surface.is_empty(): c.set_meta(&"foley_surface",surface)
		solids.add_child(c)

func round_at(pos: Vector3, size: Vector3, mat: String, rot:=Vector3.ZERO) -> void:
	batch(roundmesh,mat,Transform3D(Basis.from_euler(rot).scaled_local(size),pos))

func pipe(a: Vector3, b: Vector3, diam: float, mat: String) -> void:
	var axis := b-a
	var up := axis.normalized()
	var right:=up.cross(Vector3.FORWARD)
	if right.length_squared()<0.001: right=up.cross(Vector3.RIGHT)
	right=right.normalized()
	var basis:=Basis(right,up,right.cross(up)).scaled_local(Vector3(diam,axis.length(),diam))
	batch(roundmesh,mat,Transform3D(basis,(a+b)*0.5))

func lathe(key: String, profile: Array[Vector2], steps:=32) -> ArrayMesh:
	if meshes.has(key): return meshes[key]
	var pts:=PackedVector3Array()
	var normal:=PackedVector3Array()
	var ix:=PackedInt32Array()
	for row in profile.size():
		var v:=profile[row]
		var d:=profile[mini(row+1,profile.size()-1)]-profile[maxi(0,row-1)]
		for i in steps:
			var a:=TAU*i/steps
			pts.append(Vector3(v.x*cos(a),v.y,v.x*sin(a)))
			normal.append(Vector3(d.y*cos(a),-d.x,d.y*sin(a)).normalized())
	for row in range(profile.size()-1):
		for i in steps:
			var a:=row*steps+i
			var b:=row*steps+(i+1)%steps
			ix.append_array(PackedInt32Array([a,b,a+steps,b,b+steps,a+steps]))
	var arr:=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pts;arr[Mesh.ARRAY_NORMAL]=normal;arr[Mesh.ARRAY_INDEX]=ix
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	meshes[key]=mesh
	return mesh

func item(mesh: Mesh, pos: Vector3, scale3: Vector3, mat: String, parent: Node3D) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh;part.material_override=mats[mat];part.position=pos;part.scale=scale3
	parent.add_child(part)
	return part

func label(value:String, pos:Vector3, pixel:float, hue:String, yaw:=0.0, parent:Node3D=null) -> Label3D:
	var l:=Label3D.new()
	l.text=value;l.font=font;l.font_size=64;l.pixel_size=pixel
	l.outline_size=0;l.modulate=Color(hue);l.position=pos;l.rotation.y=yaw;l.double_sided=false
	l.alpha_cut=Label3D.ALPHA_CUT_DISABLED;l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else host).add_child(l)
	return l

func finish() -> void:
	for key in groups:
		var g:Dictionary=groups[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=g.mesh;mm.instance_count=g.xf.size()
		for i in g.xf.size(): mm.set_instance_transform(i,g.xf[i])
		var geo:=MultiMeshInstance3D.new()
		geo.material_override=g.mat;geo.multimesh=mm;host.add_child(geo)
	groups.clear()
