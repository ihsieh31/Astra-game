extends RefCounted
## East basin shore, west-facing and built in metres. Each portion of the
## frontage has a purpose, not a row of randomly scaled façade prefabs.
const Coating:=preload("res://workpier/bank_finish.gdshader")
enum { CEMENT, BRICK, JADE, STEEL, ZINC, GLASS, WARM, MILK, RUST, ALGAE }
var batch:SurfaceTool
var parent:Node3D
var material:ShaderMaterial
var finish:int
var patina:=.5

func build(h:Node3D)->void:
	parent=Node3D.new();parent.name="WorkingBank";h.add_child(parent)
	material=ShaderMaterial.new();material.shader=Coating
	material.set_shader_parameter("grit_map",preload("res://landmark/art/aggregate.png"))
	# Three opaque batches are culled separately along the long waterfront.
	_start();_quay(-73.,34.);_slip(-75.);_end("RepairSlip")
	_start();_quay(-37.,38.);_net_loft(-45.);_cold_store(-22.);_end("NetAndIce")
	_start();_quay(-2.,32.);_pump_room(-3.5);_end("PumpAndDispatch")

func _start()->void:
	batch=SurfaceTool.new();batch.begin(Mesh.PRIMITIVE_TRIANGLES)
func _end(tag:String)->void:
	batch.index();var mesh:=batch.commit();mesh.surface_set_material(0,material)
	var instance:=MeshInstance3D.new();instance.name=tag;instance.mesh=mesh
	parent.add_child(instance)
func _ink(k:int,c:Vector3)->void:
	finish=k
	patina=fposmod(c.x*.1011+c.y*.41+c.z*.23,1.)
func _tri(a:Vector3,b:Vector3,c:Vector3,n:Vector3)->void:
	var swap:=(b-a).cross(c-a).dot(n)>0.
	for p:Vector3 in [a,c if swap else b,b if swap else c]:
		batch.set_normal(n);batch.set_uv2(Vector2(float(finish),patina));batch.add_vertex(p)
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
	_tri(a,b,c,n);_tri(a,c,d,n)
func _box(p:Vector3,dim:Vector3,k:int,basis:Basis=Basis.IDENTITY)->void:
	_ink(k,p);var half:=dim*.5
	for i in 3:
		for sign_axis:float in [-1.,1.]:
			var n:=Vector3.ZERO;n[i]=sign_axis
			var u:=Vector3.ZERO;u[(i+1)%3]=1.
			var v:=Vector3.ZERO;v[(i+2)%3]=1.
			_quad(p+basis*((n-u-v)*half),p+basis*((n+u-v)*half),p+basis*((n+u+v)*half),p+basis*((n-u+v)*half),basis*n)
func _beam(a:Vector3,b:Vector3,w:float,d:float,k:int)->void:
	var y:=(b-a).normalized()
	var x:=(Vector3.BACK if absf(y.x)>.85 else Vector3.RIGHT).slide(y).normalized()
	_box((a+b)*.5,Vector3(w,a.distance_to(b),d),k,Basis(x,y,x.cross(y)))
func _drum(p:Vector3,r:float,height:float,k:int,top:float=-1.)->void:
	_ink(k,p)
	if top<0.:top=r
	for i in 16:
		var a:=TAU*i/16.;var b:=TAU*(i+1)/16.
		var v:=Vector3(cos(a),0,sin(a));var u:=Vector3(cos(b),0,sin(b))
		var lo:=p+Vector3.DOWN*height*.5;var hi:=p+Vector3.UP*height*.5
		_quad(lo+v*r,lo+u*r,hi+u*top,hi+v*top,(v+u+Vector3.UP*(r-top)*2./height).normalized())
		_tri(hi,hi+u*top,hi+v*top,Vector3.UP)
func _gable(x:float,z:float,y:float,depth:float,width:float,rise:float,k:int)->void:
	# Faceted gable, with a visible rake and steel fascia.
	var half:=width*.5;var f:=x-depth*.5
	var l:=Vector3(f,y,z-half);var m:=Vector3(f,y+rise,z);var r:=Vector3(f,y,z+half)
	var dx:=Vector3(depth,0,0)
	_ink(k,l);_tri(l,m,r,Vector3.LEFT);_tri(l+dx,m+dx,r+dx,Vector3.RIGHT)
	_quad(l,l+dx,m+dx,m,Vector3(0,half,-rise).normalized());_quad(m,m+dx,r+dx,r,Vector3(0,half,rise).normalized())
	_beam(l+Vector3.LEFT*.09,m+Vector3.LEFT*.09,.18,.22,STEEL)
	_beam(m+Vector3.LEFT*.09,r+Vector3.LEFT*.09,.18,.22,STEEL)
	_box(Vector3(x,y+rise+.06,z),Vector3(depth+.24,.14,.24),ZINC)
func _window(x:float,y:float,z:float,w:float,h:float,cols:int,k:int)->void:
	_box(Vector3(x,y,z),Vector3(.22,h+.22,w+.20),STEEL)
	_box(Vector3(x-.13,y,z),Vector3(.05,h,w),k)
	for i in range(1,cols):_box(Vector3(x-.18,y,z-w*.5+w*i/cols),Vector3(.09,h,.105),STEEL)
	_box(Vector3(x-.18,y-h*.10,z),Vector3(.09,.08,w),STEEL)
	_box(Vector3(x-.16,y-h*.5-.07,z),Vector3(.60,.13,w+.40),CEMENT)
func _quay(z:float,width:float)->void:
	_box(Vector3(88.4,-1.15,z),Vector3(16.,2.40,width),CEMENT)
	_box(Vector3(80.28,-.43,z),Vector3(.52,.58,width),ALGAE)
	_box(Vector3(80.14,.13,z),Vector3(.86,.28,width),CEMENT)
	for j in range(4):
		var zz:=z-width*.5+2.+j*(width-4.)/3.
		_box(Vector3(79.78,-.56,zz),Vector3(.37,1.58,.30),STEEL)
		_box(Vector3(79.72,.18,zz),Vector3(.48,.22,.45),RUST)
func _slip(z:float)->void:
	# Open gabled repair hall. A suspended rail and angled cradle can be
	# seen through the void between two masonry piers.
	_box(Vector3(92.,3.1,z),Vector3(.45,6.15,21.8),JADE)
	for s:float in [-1.,1.]:
		_box(Vector3(87.,3.14,z+s*10.65),Vector3(10.,6.3,.48),BRICK)
		_box(Vector3(81.9,3.2,z+s*10.45),Vector3(.9,6.4,1.10),CEMENT)
		_beam(Vector3(81.9,3.8,z+s*10.3),Vector3(81.9,6.6,z+s*6.9),.32,.30,STEEL)
	_gable(86.9,z,6.4,12.4,23.3,4.1,JADE)
	_box(Vector3(81.7,6.1,z),Vector3(.49,.42,21.25),STEEL)
	for j in [-1,0,1]:
		_box(Vector3(88.5,3.3,z+j*5.9),Vector3(.28,.90,3.8),WARM)
		_beam(Vector3(83.,.4,z+j*4.8),Vector3(84.2,1.92,z+j*4.8),.51,.30,RUST)
	for j in 2:
		_box(Vector3(84.3,2.14,z-1.3+j*2.7),Vector3(8.0,.42,.38),ZINC)
	_box(Vector3(85.,5.0,z+4.6),Vector3(9.8,.48,.32),RUST)
func _net_loft(z:float)->void:
	# Raised timber net loft; deep offset bays, braced apron, narrow windows
	# tucked below the long eave. One end of the loft is working late.
	_box(Vector3(88.,1.28,z),Vector3(6.65,2.56,19.5),STEEL)
	_box(Vector3(86.4,4.02,z),Vector3(8.58,3.04,20.55),ZINC)
	_box(Vector3(86.35,5.74,z),Vector3(10.4,.38,21.73),JADE,Basis(Vector3.BACK,.065))
	_box(Vector3(81.65,2.54,z),Vector3(2.45,.29,20.68),RUST)
	for j in 5:
		var zz:=z-8.65+j*4.34
		_box(Vector3(81.10,1.20,zz),Vector3(.26,2.40,.27),JADE)
		_beam(Vector3(81.10,1.27,zz),Vector3(81.10,2.42,zz+1.12),.15,.17,STEEL)
		_window(82.02,4.37,zz,2.93,1.08,3,WARM if j in [1,2] else GLASS)
	_box(Vector3(81.25,3.35,z),Vector3(1.65,.16,21.25),JADE,Basis(Vector3.BACK,.085))
	for zz:float in [z-9.8,z+9.8]:
		_box(Vector3(81.77,2.91,zz),Vector3(.18,5.70,.16),RUST)
func _cold_store(z:float)->void:
	# Ice-making house, with insulated lower walls, three narrow gabled bays and
	# a pair of compressor receiver vessels in the adjoining yard.
	_box(Vector3(87.4,2.77,z),Vector3(9.7,5.54,18.25),CEMENT)
	for i in 3:
		var middle:=z-6.24+i*6.24
		_gable(87.3,middle,5.53,10.75,6.20,2.10,ZINC)
		_window(82.02,3.90,middle,4.32,1.31,3,MILK if i!=1 else WARM)
		_box(Vector3(81.94,1.34,middle),Vector3(.26,2.56,3.43),JADE if i!=0 else STEEL)
		for j in 3:
			_box(Vector3(81.78,.57+j*.62,middle),Vector3(.10,.085,3.26),ZINC)
	_box(Vector3(81.12,2.85,z),Vector3(2.78,.19,18.58),JADE,Basis(Vector3.BACK,.10))
	for i in 2:
		var x:=85.0+i*3.85;var zz:=z+11.24
		_drum(Vector3(x,2.45,zz),1.42,4.48,ZINC)
		_drum(Vector3(x,4.94,zz),1.42,.54,ZINC,.38)
		for y:float in [1.18,3.89]:_drum(Vector3(x,y,zz),1.47,.15,STEEL)
	_box(Vector3(86.96,4.14,z+11.24),Vector3(3.98,.32,.32),JADE)
func _pump_room(z:float)->void:
	# Original brick pumping station: stepped parapets, a glazed stair tower
	# and a banded stack, read as one connected silhouette from the working pier.
	_box(Vector3(88.,3.04,z),Vector3(9.0,6.08,15.4),BRICK)
	_box(Vector3(88.,6.18,z),Vector3(9.82,.22,16.14),ZINC)
	for j in 3:
		_box(Vector3(83.64,6.35+.19*j,z),Vector3(.62,.45,15.65-j*2.40),BRICK)
	_window(83.40,4.68,z+3.1,5.92,1.62,5,WARM)
	_window(83.40,4.68,z-4.3,4.42,1.62,4,GLASS)
	_box(Vector3(83.26,1.56,z-3.86),Vector3(.45,2.98,3.39),STEEL)
	_box(Vector3(82.42,3.16,z-3.86),Vector3(2.31,.23,4.47),JADE,Basis(Vector3.BACK,.10))
	_window(83.39,1.80,z+2.36,3.42,1.57,3,MILK)
	_box(Vector3(87.90,4.71,z+9.02),Vector3(7.32,9.42,3.19),CEMENT)
	_box(Vector3(87.9,9.56,z+9.02),Vector3(7.87,.26,3.67),STEEL)
	_window(84.15,7.65,z+9.02,1.68,2.76,2,MILK)
	for j in 2:
		_box(Vector3(83.96,3.3+j*2.05,z+9.02),Vector3(.19,1.43,.47),GLASS)
	var chimney:=Vector3(90.6,0,z-5.30)
	_drum(chimney+Vector3.UP*6.76,1.22,13.52,BRICK,.76)
	for y:float in [7.4,9.3,11.2,13.12]:
		_drum(chimney+Vector3.UP*y,1.31-(y/13.52)*.46,.16,STEEL)
	_drum(chimney+Vector3.UP*13.57,.94,.24,CEMENT)
