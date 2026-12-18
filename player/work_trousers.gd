extends Skeleton3D
## One continuous dock trouser, cut around the two animated legs. The top
## edges of the inseams meet on the same weighted saddle through the seat.
## Use GPU skinning: seven short pose writes, never rebuild cloth each tick.
const HIP_Y := .926
const HIP_X := .104
const HIP_JOINT := HIP_Y-.021
const UPPER := .435
const LOWER := .421
const KNEE := HIP_JOINT-UPPER
const SECTORS := 48
const RINGS := 42
const CUFF := .116
const FORK := .754
const WAIST := .971
# y, half-width, fore-aft radius and offset; quiet straight outside edge,
# broad thigh, biased kneecap, full rear calf, then the break over the boot.
const CUT := [
	Vector4(.116,.072,.070,.004), Vector4(.136,.077,.073,.005),
	Vector4(.18,.071,.072,.009), Vector4(.215,.069,.070,.006),
	Vector4(.26,.072,.078,.009), Vector4(.34,.082,.089,.012),
	Vector4(.405,.079,.076,.002), Vector4(.468,.078,.083,-.007),
	Vector4(.541,.082,.087,-.005), Vector4(.615,.091,.094,.000),
	Vector4(.686,.099,.101,.005), Vector4(.754,.103,.109,.005)
]
var centres := PackedVector3Array()
var garment := MeshInstance3D.new()
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedFloat32Array()
var uv := PackedVector2Array()
var dye := PackedColorArray()
var joints := PackedInt32Array()
var weights := PackedFloat32Array()
var faces := PackedInt32Array()

func _section(y:float) -> Vector4:
	for i in range(1,CUT.size()):
		var b:Vector4=CUT[i]
		if y<=b.x:
			var a:Vector4=CUT[i-1]
			return a.lerp(b,smoothstep(a.x,b.x,y))
	return CUT[-1]

func _shape(y:float,a:float,side:float) -> Vector3:
	# The front and back patterns do not mirror: knee dart is forward,
	# calf fullness is behind the grain; ankle compression runs diagonally.
	var c:=cos(a); var s:=sin(a)
	var ring:=_section(y)
	var wrinkle:=0.
	for f:Vector4 in [Vector4(.152,.015,.018,.009),Vector4(.202,-.017,.023,.006),
			Vector4(.423,.018,.020,.008),Vector4(.494,-.023,.022,.008),Vector4(.563,.019,.025,.006)]:
		var cy:=f.x+f.y*sin(a+.27)*side+.006*cos(2.*a-.4)
		var t:=(y-cy)/f.z
		# Each ridge tapers off round the leg, never a full lathed ring.
		var bias:=.15+.85*pow(.5+.5*cos(a+f.x*15.),1.5)
		wrinkle+=f.w*(exp(-t*t*1.8)-.58*exp(-pow(t-1.07,2.)*1.75))*bias
	var seam:=.0019*exp(-pow(sin(a)*20.,2.))
	var bulge:=wrinkle+seam
	var x:float=HIP_X+(ring.y+bulge)*c
	var z:float=(ring.z+bulge)*s+ring.w
	var loose:=Vector3(side*x,y,z)
	if y<=FORK: return loose
	var h:=clampf((y-FORK)/(WAIST-FORK),0.,1.)
	# Outer half ends at waistband; inside half joins the other pattern along
	# a lower curved seam, not at an open or capped cylinder.
	var inner:=maxf(-c,0.)
	var crest:=Vector3(side*(.172*maxf(c,0.)),WAIST-.17*inner*inner,.119*s+.009)
	var seat:=.023*maxf(s,0.)*sin(h*PI)
	var upper:=Vector3(loose.x,FORK,loose.z).lerp(crest,h)
	upper.x+=side*.021*maxf(c,0.)*sin(PI*h)
	upper.z+=seat
	return upper

func _base_color(y:float,a:float) -> Color:
	var near_seam:=exp(-pow(sin(a)*18.,2.))
	var front:=smoothstep(.65,.99,-sin(a))
	var back:=maxf(sin(a),0.)
	var knee:=exp(-pow((y-(KNEE+.018*sin(2.*a)))/.087,2.))*front
	var dry:=.058*sin(y*19.+sin(a*2.4))+.115*knee+.065*near_seam+.060*smoothstep(.80,.96,y)*back
	var cuff:=smoothstep(.128,.23,y)
	var v:=.83+dry+.093*cuff
	return Color(v*.93,v*.965,v,1.)

func _put(p:Vector3,n:Vector3,t:Vector3,tex:Vector2,color:Color,y:float,a:float,idx:int) -> int:
	var side:float=-1. if idx==0 else 1.
	var thigh:=1+idx*2
	var lower:=thigh+1
	var k:=smoothstep(KNEE-.089,KNEE+.094,y)
	var pelvis:=smoothstep(.737,WAIST,y)
	if y>FORK:
		# Outer hip stays attached to pelvis later, centre saddle earlier; at
		# the shared top loop both sides have identical, pelvis-only weights.
		pelvis=lerpf(pelvis,smoothstep(.756,.902,y),maxf(0.,-cos(a)))
	var at:=vertices.size()
	vertices.append(p); normals.append(n); uv.append(tex); dye.append(color)
	tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,side]))
	# At high flexion a linear two-matrix blend can also shrink the knee
	# front-to-back even with stable lateral axes. Sew the middle band to
	# a rotation-bisector bone as well; the thigh/shin still own each end.
	var dart:=.64*exp(-pow((y-KNEE)/.050,2.))
	joints.append_array(PackedInt32Array([0,thigh,lower,5+idx]))
	weights.append_array(PackedFloat32Array([pelvis,(1.-pelvis)*(1.-dart)*k,(1.-pelvis)*(1.-dart)*(1.-k),(1.-pelvis)*dart]))
	return at

func _axes(y:float,a:float,side:float) -> Array[Vector3]:
	var along:=(_shape(y,a+.001,side)-_shape(y,a-.001,side)).normalized()
	var dy:=_shape(minf(WAIST,y+.0005),a,side)-_shape(maxf(CUFF,y-.0005),a,side)
	var norm:=dy.cross(along).normalized()*side
	# At the joined crotch the surface turns smoothly through the midline.
	# Along the medial part of this top loop the tangent degenerates only at
	# the two waistband seam endpoints; fall back to the fabric direction.
	if norm.length_squared()<.4:
		norm=Vector3(side*cos(a),0.,sin(a)).normalized()
	if y>FORK and cos(a)<0.:
		var flatten:=smoothstep(.965,1.,(y-FORK)/(WAIST-FORK))*smoothstep(.0,.15,-cos(a))
		norm.x*=1.-flatten
		if norm.length_squared()>.001: norm=norm.normalized()
		else: norm=Vector3.DOWN
	if along.length_squared()<.4: along=Vector3.BACK
	return [norm,along]

func _quad(a:int,b:int,c:int,d:int,side:float) -> void:
	if side>0.: faces.append_array(PackedInt32Array([a,b,c,b,d,c]))
	else: faces.append_array(PackedInt32Array([a,c,b,b,c,d]))

func _leg(idx:int) -> void:
	var side:= -1. if idx==0 else 1.
	var start:=vertices.size()
	for row in RINGS+1:
		var y:=lerpf(CUFF,WAIST,float(row)/RINGS)
		for col in SECTORS+1:
			var a:=TAU*(float(col)/SECTORS-.5)
			var bn:=_axes(y,a,side)
			_put(_shape(y,a,side),bn[0],bn[1],Vector2(float(col)/SECTORS,1.-(y-CUFF)*1.65),_base_color(y,a),y,a,idx)
	for row in RINGS:
		for col in SECTORS:
			var i:=start+row*(SECTORS+1)+col
			_quad(i,i+1,i+SECTORS+1,i+SECTORS+2,side)
	# Gusseted tool pocket with a shaped lower edge and a separate folded
	# flap. Both are sampled off the actual thigh surface, not a strapped box.
	_pocket(idx,false);_pocket(idx,true)

func _pocket_point(u:float,v:float,idx:int,flap:bool) -> Vector3:
	var side:float=-1. if idx==0 else 1.
	var a:=lerpf(-.72,.77,u)+.07*(v-.5)
	var y:=lerpf(.610+.016*absf(2.*u-1.),.759,v)
	if flap: y=lerpf(.717+.015*absf(2.*u-1.),.773,v)
	var body:Vector3=_shape(y,a,side)
	var norm:=_axes(y,a,side)[0]
	var brim:=minf(minf(u,1.-u)*2.,minf(v,1.-v)*2.)
	var pocket:=.001+.014*smoothstep(.02,.23,brim)
	pocket-=.005*exp(-pow((u-.4)/.14,2.))*sin(PI*v)
	if flap:
		# Tailor the flap over the FULL inflated pouch. Its outer edge was
		# dipping below the bellows when the knee flexed on the first cut.
		var base_y:=.610+.016*absf(2.*u-1.)
		var pouch_v:=clampf((y-base_y)/(.759-base_y),0.,1.)
		var pouch_edge:=2.*minf(minf(u,1.-u),minf(pouch_v,1.-pouch_v))
		var underneath:=.001+.014*smoothstep(.02,.23,pouch_edge)
		pocket=underneath+.004+.009*(1.-v)*sin(PI*u)
	return body+norm*pocket

func _pocket(idx:int,flap:bool) -> void:
	const N:=12
	const M:=8
	var side:float=-1. if idx==0 else 1.
	var start:=vertices.size()
	for row in M+1:
		for col in N+1:
			var u:=float(col)/N;var v:=float(row)/M
			var p:=_pocket_point(u,v,idx,flap)
			var t:=(_pocket_point(u+.0007,v,idx,flap)-_pocket_point(u-.0007,v,idx,flap)).normalized()
			var d:=_pocket_point(u,v+.0007,idx,flap)-_pocket_point(u,v-.0007,idx,flap)
			var n:=d.cross(t).normalized()*side
			var a:=lerpf(-.72,.77,u)+.07*(v-.5)
			var y:=lerpf(.717+.015*absf(2.*u-1.),.773,v) if flap else lerpf(.610+.016*absf(2.*u-1.),.759,v)
			var color:=_base_color(y,a)
			color=color.darkened(.09 if flap else .06)
			if col==1 or col==N-1 or row==1: color=color.lightened(.10)
			_put(p,n,t,Vector2(.5+a/TAU,1.-(y-CUFF)*1.65),color,y,a,idx)
	for row in M:
		for col in N:
			var i:=start+row*(N+1)+col
			_quad(i,i+1,i+N+1,i+N+2,side)

func cut(material:StandardMaterial3D) -> void:
	name="TrouserRig"; garment.name="ContinuousWorkTrousers"
	centres.append(Vector3(0,HIP_Y,0))
	for side:float in [-1.,1.]:
		centres.append(Vector3(side*HIP_X,HIP_JOINT-UPPER*.5,0))
		centres.append(Vector3(side*HIP_X,KNEE-LOWER*.5,0))
	for side:float in [-1.,1.]:centres.append(Vector3(side*HIP_X,KNEE,0))
	var bind:=Skin.new()
	var names:=["Seat","LeftThigh","LeftShin","RightThigh","RightShin","LeftKneeDart","RightKneeDart"]
	for i in centres.size():
		add_bone(names[i]);set_bone_rest(i,Transform3D(Basis.IDENTITY,centres[i]))
		reset_bone_pose(i)
		bind.add_bind(i,Transform3D(Basis.IDENTITY,-centres[i]))
	_leg(0);_leg(1)
	var data:=[];data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices;data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TANGENT]=tangents;data[Mesh.ARRAY_TEX_UV]=uv;data[Mesh.ARRAY_COLOR]=dye
	data[Mesh.ARRAY_BONES]=joints;data[Mesh.ARRAY_WEIGHTS]=weights;data[Mesh.ARRAY_INDEX]=faces
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	garment.mesh=surface
	garment.material_override=material
	garment.skin=bind;garment.skeleton=NodePath("..")
	# The skinned limb can reach outside its rest AABB on crouch and sprint.
	garment.custom_aabb=AABB(Vector3(-.60,-.16,-.81),Vector3(1.20,1.32,1.62))
	add_child(garment)
	vertices.clear();normals.clear();uv.clear();dye.clear();tangents.clear()
	joints.clear();weights.clear();faces.clear()

func fit(seat:Node3D,thighs:Array[Node3D],shins:Array[Node3D]) -> void:
	_pose(0,seat.transform)
	for i in 2:
		var thigh:=_cloth_frame(thighs[i].transform,seat.basis.x)
		var shin:=_cloth_frame(shins[i].transform,seat.basis.x)
		_pose(1+2*i,thigh)
		_pose(2+2*i,shin)
		var upper_q:=thigh.basis.orthonormalized().get_rotation_quaternion()
		var lower_q:=shin.basis.orthonormalized().get_rotation_quaternion()
		var knee:=thigh*Vector3(0.,-UPPER*.5,0.)
		_pose(5+i,Transform3D(Basis(upper_q.slerp(lower_q,.5)),knee))

func _cloth_frame(segment:Transform3D,lateral:Vector3) -> Transform3D:
	# A heading-derived cylinder can switch its radial reference at a nearly
	# horizontal shin. Interpolating that half-turn with the thigh would
	# pinch the cloth to a line in a deep running swing. Project the same
	# anatomical right axis onto BOTH limb planes; keep solved centres, Y
	# vectors, lengths and offsets unchanged. This does not modify either IK.
	var up:=segment.basis.y.normalized()
	var right:=lateral.slide(up)
	if right.length_squared()<.001:
		right=Vector3.FORWARD.slide(up)
	right=right.normalized()
	var back:=right.cross(up).normalized()
	return Transform3D(Basis(right,segment.basis.y,back),segment.origin)

func _pose(i:int,xform:Transform3D) -> void:
	# Root-bone pose in skeleton space equals the already-solved segment
	# transform. The skin subtracts the matching bind/rest centre once.
	set_bone_pose(i,xform)
