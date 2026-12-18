extends RefCounted
## Construction of the Saltflower tender and station. Group repeated original
## maritime castings by material and primitive instead of spawning hundreds of nodes.
var host: Node3D
var paint := {}
var sets := {}
var cube := BoxMesh.new()
var tube := CylinderMesh.new()
var globe := SphereMesh.new()
var solid: PhysicsBody3D

func _init(owner: Node3D, collider: PhysicsBody3D = null) -> void:
	host = owner
	solid = collider
	cube.size = Vector3.ONE
	tube.top_radius = .5
	tube.bottom_radius = .5
	tube.height = 1.
	tube.radial_segments = 20
	tube.rings = 0
	globe.radius = .5
	globe.height = 1.
	globe.radial_segments = 16
	globe.rings = 6
	for pair in [["ink","1f373b"],["hull","325555"],["jade","65918b"],["ivory","c6b699"],["amber","da8c44"],["lamp","ffcf78"],["nav","85e3b7"],["red","d17254"],["stone","656963"],["teak","7c6752"],["basalt","505d60"],["darkrock","43535a"],["roof","526a67"],["copper","a27650"],["glass","62a19a"],["salt","b8b3a0"],["moss","6a7461"]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(pair[1])
		m.roughness=.73
		if pair[0] in ["hull","jade","ink","roof","copper"]:
			m.roughness=.43;m.metallic=.30
		if pair[0] in ["lamp","nav","glass"]:
			m.emission_enabled=true;m.emission=m.albedo_color;m.emission_energy_multiplier=1.35 if pair[0]!="glass" else .35
		paint[pair[0]]=m
	for spec in [["apron","7e8074",0],["planks","956e4e",1],["clapboard","967558",2],["pane","426669",3]]:
		var m:=ShaderMaterial.new();m.shader=preload("res://crossing/finish.gdshader")
		m.set_shader_parameter("tint",Color(spec[1]));m.set_shader_parameter("finish_type",spec[2])
		paint[spec[0]]=m

func box(p:Vector3, dim:Vector3, color:String, blocking:=false, rot:=Vector3.ZERO, surface: StringName=&"")->void:
	var basis:=Basis.from_euler(rot)
	batch(cube,color,Transform3D(basis.scaled_local(dim),p))
	if blocking and solid!=null:
		var s:=CollisionShape3D.new()
		var b:=BoxShape3D.new();b.size=dim;s.shape=b;s.transform=Transform3D(basis,p)
		if surface!=&"":s.set_meta("foley_surface",surface)
		solid.add_child(s)

func cylinder(p:Vector3,dim:Vector3,color:String,rot:=Vector3.ZERO)->void:
	batch(tube,color,Transform3D(Basis.from_euler(rot).scaled_local(dim),p))

func oval(p:Vector3,dim:Vector3,color:String,rot:=Vector3.ZERO)->void:
	batch(globe,color,Transform3D(Basis.from_euler(rot).scaled_local(dim),p))

func pipe(a:Vector3,b:Vector3,width:float,color:String)->void:
	var up:=(b-a).normalized()
	var r:=up.cross(Vector3.FORWARD)
	if r.length_squared()<0.00001:r=up.cross(Vector3.RIGHT)
	r=r.normalized()
	batch(tube,color,Transform3D(Basis(r,up,r.cross(up)).scaled_local(Vector3(width,a.distance_to(b),width)),(a+b)*.5))

func batch(mesh:Mesh,color:String,t:Transform3D)->void:
	var key:=str(mesh.get_instance_id())+color
	if not sets.has(key):sets[key]={"mesh":mesh,"mat":paint[color],"transforms":[]}
	sets[key].transforms.append(t)

func finish()->void:
	for k in sets:
		var g:Dictionary=sets[k]
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D;m.mesh=g.mesh;m.instance_count=g.transforms.size()
		for i in g.transforms.size():m.set_instance_transform(i,g.transforms[i])
		var n:=MultiMeshInstance3D.new();n.multimesh=m;n.material_override=g.mat;host.add_child(n)
	sets.clear()

func label(t:String,p:Vector3,pixel:float,color:String,yaw:float=0.)->Label3D:
	var l:=Label3D.new();l.text=t;l.font=preload("res://crossing/type/SaltflowerTC.otf")
	l.font_size=44;l.pixel_size=pixel;l.modulate=Color(color);l.outline_size=0
	l.double_sided=false;l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;l.position=p;l.rotation.y=yaw;host.add_child(l)
	return l

func lamp(p:Vector3,hue:String,power:float,radius:float)->void:
	var l:=OmniLight3D.new();l.light_color=Color(hue);l.light_energy=power;l.omni_range=radius
	l.position=p;l.shadow_enabled=false;host.add_child(l)

func rail(a:Vector3,b:Vector3,posts:int,guard:=true)->void:
	for i in posts:
		var p:=a.lerp(b,float(i)/(posts-1.))
		pipe(p,p+Vector3.UP*.98,.075,"jade");cylinder(p+Vector3.UP*.055,Vector3(.18,.08,.18),"ink")
	for h:float in [.45,.94]:pipe(a+Vector3.UP*h,b+Vector3.UP*h,.06,"ivory")
	if guard and solid:
		var mid:=(a+b)*.5+Vector3.UP*.47
		var d:=b-a
		var q:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.09,.91,d.length())
		q.shape=sh;q.position=mid;q.rotation.y=atan2(d.x,d.z);solid.add_child(q)

## Cross sections go from tapered stem to square transom; one loft per stripe.
func planking(white:bool)->void:
	var frames:=[[ -4.50,.10],[-3.85,.96],[-2.83,1.59],[-1.26,1.80],[.60,1.86],[2.54,1.79],[3.80,1.56],[4.02,1.33]]
	var heights:=[-.91,-.64,-.25,-.105,-.052,.048]
	var widths:=[.53,.84,.97,.99,1.,1.]
	var mat:StandardMaterial3D=paint["ivory" if white else "hull"]
	var geo:=SurfaceTool.new();geo.begin(Mesh.PRIMITIVE_TRIANGLES);geo.set_material(mat)
	for j in heights.size()-1:
		if (j==3)!=white:continue
		for i in frames.size()-1:
			for s:float in [-1.,1.]:
				var a:=Vector3(s*float(frames[i][1])*widths[j],heights[j],frames[i][0])
				var b:=Vector3(s*float(frames[i+1][1])*widths[j],heights[j],frames[i+1][0])
				var c:=Vector3(s*float(frames[i][1])*widths[j+1],heights[j+1],frames[i][0])
				var d:=Vector3(s*float(frames[i+1][1])*widths[j+1],heights[j+1],frames[i+1][0])
				var order:=[a,b,c,b,d,c] if s>0. else [a,c,b,b,c,d]
				for v:Vector3 in order:geo.add_vertex(v)
	geo.generate_normals()
	var model:=MeshInstance3D.new();model.mesh=geo.commit();host.add_child(model)


## Close exposed sheer line at the stem and stern. The structural walking
## collision remains the main flat passenger deck, not these overhanging tips.
func cap_hull()->void:
	var pts:=[[ -4.50,.10],[-3.85,.96],[-2.83,1.59],[-1.26,1.80],[.60,1.86],[2.54,1.79],[3.80,1.56],[4.02,1.33]]
	var geo:=SurfaceTool.new();geo.begin(Mesh.PRIMITIVE_TRIANGLES);geo.set_material(paint["jade"])
	for i in pts.size()-1:
		var a:=Vector3(-float(pts[i][1]),.047,pts[i][0])
		var b:=Vector3(float(pts[i][1]),.047,pts[i][0])
		var c:=Vector3(-float(pts[i+1][1]),.047,pts[i+1][0])
		var d:=Vector3(float(pts[i+1][1]),.047,pts[i+1][0])
		for v:Vector3 in [a,b,c,b,d,c]:geo.add_vertex(v)
	for s:float in [-1.,1.]:
		var z:=4.02 if s>0. else -4.50
		var w:=1.33 if s>0. else .10
		var a:=Vector3(-w,.046,z);var b:=Vector3(w,.046,z)
		var c:=Vector3(-w*.72,-.72,z);var d:=Vector3(w*.72,-.72,z)
		for v:Vector3 in ([a,b,c,b,d,c] if s>0. else [a,c,b,b,c,d]):geo.add_vertex(v)
	geo.generate_normals();var n:=MeshInstance3D.new();n.mesh=geo.commit();host.add_child(n)
