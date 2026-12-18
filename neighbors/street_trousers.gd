extends Skeleton3D
## Two continuous dyed panels meeting at the seat. Seven bind frames follow the
## existing IK; a bisector around each kneecap prevents blended matrices from
## flattening the cloth at the deepest bend.
const HIP := .866
const KNEE := .451
const CUFF := .075
const TOP := .929
const FORK := .749
const LEG_X := .103
const SECTORS := 24
const HEIGHTS := [.075,.093,.113,.128,.149,.173,.202,.247,.293,.341,.377,.406,.429,.451,.474,.502,.538,.582,.631,.683,.728,.749,.790,.835,.883,.929]
const PROFILE := [
	Vector4(.075,.057,.061,.008),Vector4(.128,.060,.063,.008),Vector4(.181,.062,.066,.007),Vector4(.271,.071,.072,.014),
	Vector4(.350,.073,.074,.012),Vector4(.451,.075,.076,.002),Vector4(.512,.081,.080,-.007),
	Vector4(.600,.091,.092,.002),Vector4(.692,.096,.096,.006),Vector4(.749,.100,.102,.008)
]
var garment: MeshInstance3D
var mesh_data: Array
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var palette := PackedInt32Array()
var influence := PackedFloat32Array()
var indices := PackedInt32Array()

func _profile(y:float) -> Vector4:
	for i in range(1,PROFILE.size()):
		var a:Vector4=PROFILE[i-1]
		var b:Vector4=PROFILE[i]
		if y<=b.x:return a.lerp(b,smoothstep(a.x,b.x,y))
	return PROFILE[-1]

func _shape(y:float,a:float,s:float) -> Vector3:
	var cut:=_profile(y)
	var fold:=0.
	# Broken creases: a bias in the cloth, not rings around the entire leg.
	for row:Vector4 in [Vector4(.155,.014,.018,.006),Vector4(.207,-.018,.025,.005),
			Vector4(.426,.019,.025,.006),Vector4(.470,-.017,.025,.007),Vector4(.521,.014,.030,.004)]:
		var f:float=(y-row.x-row.y*sin(a+.37)*s)/row.z
		var front:float=.22+.78*pow(.5+.5*cos(a+row.x*15.),2.)
		fold+=front*row.w*(exp(-f*f*1.8)-.47*exp(-pow(f-1.1,2.)*1.7))
	var c:=cos(a)
	var sleeve:=Vector3(s*(LEG_X+(cut.y+fold)*c),y,(cut.z+fold)*sin(a)+cut.w)
	if y<=FORK:return sleeve
	var w:=clampf((y-FORK)/(TOP-FORK),0.,1.)
	var inner:=maxf(-c,0.)
	var hem:=Vector3(s*.170*maxf(c,0.),TOP-.121*inner*inner,.119*sin(a)+.010)
	var p:=Vector3(sleeve.x,FORK,sleeve.z).lerp(hem,w)
	p.x+=s*.018*maxf(c,0.)*sin(w*PI)
	p.z+=.022*maxf(sin(a),0.)*sin(w*PI)
	return p

func cut(tone:Color) -> void:
	name="TailoredRainTrousers"
	var skin:=Skin.new()
	var rests:=[Vector3(0,HIP,0),Vector3(-LEG_X,HIP,0),Vector3(-LEG_X,KNEE,0),Vector3(LEG_X,HIP,0),Vector3(LEG_X,KNEE,0),Vector3(-LEG_X,KNEE,0),Vector3(LEG_X,KNEE,0)]
	for i in rests.size():
		var rest:=Transform3D(Basis.IDENTITY,rests[i])
		add_bone(["Seat","ThighL","ShinL","ThighR","ShinR","KneeL","KneeR"][i])
		set_bone_rest(i,rest)
		reset_bone_pose(i)
		skin.add_bind(i,rest.affine_inverse())
	for l in 2:
		var s:float=-1. if l==0 else 1.
		var start:=positions.size()
		for y:float in HEIGHTS:
			for c in SECTORS+1:
				var a:=TAU*(float(c)/SECTORS-.5)
				var forward:=sin(a)
				var along:=_shape(y,a+.002,s)-_shape(y,a-.002,s)
				var vertical:=_shape(minf(TOP,y+.001),a,s)-_shape(maxf(CUFF,y-.001),a,s)
				var n:=vertical.cross(along).normalized()*s
				if y>TOP-.013 and cos(a)<0.:
					n.x*=smoothstep(.04,.21,absf(cos(a)+1.))
					n=n.normalized()
				if n.length_squared()<.5:n=Vector3(s*cos(a),0.,sin(a))
				positions.append(_shape(y,a,s))
				normals.append(n)
				var double_seam:float=pow(absf(cos(a)),75.)
				var wear:float=.105*exp(-pow((y-KNEE)/.067,2.))*maxf(0.,-forward)
				var fold_light:float=.048*sin(y*23.+2.*forward)
				var stained:=tone.lightened(maxf(0.,wear+fold_light+.074*double_seam))
				if y<=.155:stained=stained.darkened(.11)
				colors.append(stained)
				var torso:=smoothstep(.695,TOP,y)
				var upper:=smoothstep(KNEE-.082,KNEE+.094,y)
				var knee:=.69*exp(-pow((y-KNEE)/.053,2.))
				palette.append_array(PackedInt32Array([0,1+l*2,2+l*2,5+l]))
				influence.append_array(PackedFloat32Array([torso,(1.-torso)*(1.-knee)*upper,(1.-torso)*(1.-knee)*(1.-upper),(1.-torso)*knee]))
		for r in range(HEIGHTS.size()-1):
			for c in SECTORS:
				var i:=start+r*(SECTORS+1)+c
				var j:=i+SECTORS+1
				if s>0.:
					indices.append_array(PackedInt32Array([i,i+1,j,i+1,j+1,j]))
				else:
					indices.append_array(PackedInt32Array([i,j,i+1,i+1,j,j+1]))
	mesh_data=[]
	mesh_data.resize(Mesh.ARRAY_MAX)
	mesh_data[Mesh.ARRAY_VERTEX]=positions
	mesh_data[Mesh.ARRAY_NORMAL]=normals
	mesh_data[Mesh.ARRAY_COLOR]=colors
	mesh_data[Mesh.ARRAY_BONES]=palette
	mesh_data[Mesh.ARRAY_WEIGHTS]=influence
	mesh_data[Mesh.ARRAY_INDEX]=indices
	var cloth:=ArrayMesh.new()
	cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh_data)
	garment=MeshInstance3D.new()
	garment.name="ContinuousCloth"
	garment.mesh=cloth
	garment.skin=skin
	garment.skeleton=NodePath("..")
	garment.custom_aabb=AABB(Vector3(-.55,-.10,-.70),Vector3(1.1,1.11,1.40))
	var matte:=StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo=true
	matte.vertex_color_is_srgb=true
	matte.roughness=.86
	garment.material_override=matte
	add_child(garment)

func fit(torso:Node3D,thighs:Array[Node3D],shins:Array[Node3D])->void:
	set_bone_pose(0,torso.transform)
	for i in 2:
		var thigh:=_frame(thighs[i],torso.basis.x)
		var shin:=_frame(shins[i],torso.basis.x)
		set_bone_pose(1+2*i,thigh)
		set_bone_pose(2+2*i,shin)
		var a:=thigh.basis.get_rotation_quaternion()
		var b:=shin.basis.get_rotation_quaternion()
		set_bone_pose(5+i,Transform3D(Basis(a.slerp(b,.5)),shin.origin))

func _frame(part:Node3D,lateral:Vector3)->Transform3D:
	var y:=part.basis.y.normalized()
	var x:=lateral.slide(y)
	if x.length_squared()<.001:x=Vector3.BACK.slide(y)
	x=x.normalized()
	return Transform3D(Basis(x,y,x.cross(y)),part.position)
