extends Skeleton3D
## One rain shell from wrist to shoulder. Bind space has a straight arm,
## elbow at zero, wrist below. Four dress frames share the solved arm, so
## even the sharpest swing has actual cloth crossing the elbow rather than
## two moving tubes with an exposed cap.
const T := preload("res://player/tailoring.gd")
const PROFILE: Array[Vector4] = [
	Vector4(-.280,.050,.047,.002),Vector4(-.268,.059,.052,.002),
	Vector4(-.251,.061,.055,.001),Vector4(-.223,.057,.054,.001),
	Vector4(-.177,.066,.059,.000),Vector4(-.130,.068,.062,-.001),
	Vector4(-.080,.069,.066,-.002),Vector4(-.040,.072,.072,-.002),
	Vector4(0.,.074,.075,.002),Vector4(.038,.073,.073,.004),
	Vector4(.081,.076,.073,.006),Vector4(.140,.076,.074,.003),
	Vector4(.193,.081,.076,.003),Vector4(.244,.087,.083,.002),
	Vector4(.278,.086,.084,.003),Vector4(.312,.076,.076,.003),
	Vector4(.339,.054,.058,.003),Vector4(.350,.026,.032,.002)]
const SEG := 28
var upper_length:float
var outer_sign:float
var base:MeshInstance3D
var cuff:MeshInstance3D
var palette:=Skin.new()

# Indices: forearm, elbow crease support, upper arm, raglan shoulder seam.
static func weights_at(h:float)->PackedFloat32Array:
	var high:=smoothstep(.012,.100,h)
	var low:=1.-smoothstep(-.097,-.009,h)
	var socket:=smoothstep(.228,.346,h)
	return PackedFloat32Array([low,1.-low-high,high*(1.-socket),high*socket])

func setup(side:float,up_len:float,lo_len:float,mat:Material,yoke:Material,trim:Material,knit:Material)->void:
	upper_length=up_len;outer_sign=side
	var centres:=[-lo_len*.5,0.,up_len*.5,up_len]
	var names:=["Forearm","Crease","UpperArm","ShoulderSeam"]
	for i in 4:
		var bind:=Transform3D(Basis.IDENTITY,Vector3.UP*float(centres[i]))
		add_bone(names[i]);set_bone_rest(i,bind);reset_bone_pose(i)
		palette.add_bind(i,bind.affine_inverse())
	base=_mount(T.bias_form(PROFILE,.91,.025,SEG,2,weights_at),mat,"ContinuousSleeve")
	# Dyed storm patch is a shallow overlaid panel sampled off the base cut.
	# Armhole seam climbs at the inside instead of a horizontal stack of discs.
	_mount(_patch(false),yoke,"StormSaddle")
	_mount(_patch(true),trim,"PipedShoulder")
	var cuff_rows:Array[Vector4]=[Vector4(-.301,.042,.041,0),Vector4(-.296,.052,.044,.001),
		Vector4(-.286,.054,.047,.001),Vector4(-.273,.055,.048,.001),Vector4(-.264,.051,.045,.001)]
	cuff=_mount(T.bias_form(cuff_rows,.86,.022,20,0,weights_at),knit,"WristGasket")
	cuff.mesh.resource_name="Wrist gasket"

func _mount(mesh:ArrayMesh,mat:Material,label:String)->MeshInstance3D:
	var garment:=MeshInstance3D.new()
	garment.name=label
	garment.mesh=mesh;garment.material_override=mat
	garment.skin=palette;garment.skeleton=NodePath("..")
	garment.custom_aabb=AABB(Vector3(-.9,.53,-.80),Vector3(1.8,1.24,1.6))
	add_child(garment)
	return garment

func _patch(piping:bool)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=2 if piping else 16
	for j in rows+1:
		for k in SEG+1:
			var u:=float(k)/SEG
			var a:=u*TAU
			var bottom:=.242-.034*outer_sign*cos(a)+.012*sin(a)
			var h:=lerpf(bottom-.009,bottom-.004,float(j)/rows) if piping else lerpf(bottom,.35,float(j)/rows)
			var v:=T.cloth_at(PROFILE,h,a,.91,.025,2)
			var along:=T.cloth_at(PROFILE,h,a+.003,.91,.025,2)-T.cloth_at(PROFILE,h,a-.003,.91,.025,2)
			var up:=T.cloth_at(PROFILE,minf(.350,h+.0004),a,.91,.025,2)-T.cloth_at(PROFILE,maxf(-.280,h-.0004),a,.91,.025,2)
			var normal:=up.cross(along).normalized()
			# Move along the radial ray, not along an inclined cloth normal
			# that could turn the panel edge back into the parent at the crown.
			v+=Vector3(cos(a),0.,sin(a))*(.0035 if piping else .0043)
			st.set_bones(PackedInt32Array([0,1,2,3]));st.set_weights(weights_at(h))
			st.set_normal(normal);st.set_uv(Vector2(u*3.5,h*7.));st.add_vertex(v)
	for j in rows:
		for k in SEG:
			var i:=j*(SEG+1)+k
			for n:int in [i,i+SEG+2,i+SEG+1,i,i+1,i+SEG+2]:st.add_index(n)
	st.generate_tangents()
	return st.commit()

func _frame(source:Transform3D,lateral:Vector3)->Transform3D:
	var axis:=source.basis.y.normalized()
	var x:=lateral.slide(axis)
	if x.length_squared()<.001:x=Vector3.BACK.slide(axis)
	x=x.normalized()
	return Transform3D(Basis(x,source.basis.y,x.cross(axis).normalized()),source.origin)

func fit(upper:Transform3D,fore:Transform3D,chest:Basis)->void:
	var hi:=_frame(upper,chest.x)
	var lo:=_frame(fore,chest.x)
	var h:=hi.basis.orthonormalized().get_rotation_quaternion()
	var l:=lo.basis.orthonormalized().get_rotation_quaternion()
	var elbow:=hi*Vector3(0.,-upper_length*.5,0.)
	var socket:=hi*Vector3(0.,upper_length*.5,0.)
	var seam:=Basis(h.slerp(chest.orthonormalized().get_rotation_quaternion(),.77))
	set_bone_pose(0,lo)
	set_bone_pose(1,Transform3D(Basis(l.slerp(h,.5)),elbow))
	set_bone_pose(2,hi)
	set_bone_pose(3,Transform3D(seam,socket))
