extends RefCounted
## Original late-shift step-through, dimensions in metres. Both parked bikes
## use one shared indexed opaque mesh; only the baked-lacquer colour changes.
## Axis X is the wheel spindle, -Z the nose. No added gameplay collision.
const FINISH := preload("res://district/scooter_finish.gdshader")
const PAPER := preload("res://landmark/art/aggregate.png")
enum { ENAMEL, CREAM, CAST, ALLOY, RUBBER, LEATHER, AMBER, RED, GLASS, MIRROR }
var pts:=PackedVector3Array()
var norms:=PackedVector3Array()
var coords:=PackedVector2Array()
var codes:=PackedVector2Array()
var tris:=PackedInt32Array()
var mid_indices:=PackedInt32Array()
var far_indices:=PackedInt32Array()

static func coating(tint:Color)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=FINISH;m.resource_name="Salt air lacquer"
	m.set_shader_parameter("lacquer",tint);m.set_shader_parameter("grain",PAPER);return m

func make_mesh()->ArrayMesh:
	for z:float in [-.67,.60]:
		_wheel(Vector3(0,.265,z),z<0.)
	# Low footboard leaves a clear U between rear shell and leg shield.
	_loft([Vector4(-.51,.14,.341,.410),Vector4(-.46,.215,.323,.432),Vector4(-.30,.217,.313,.401),Vector4(.12,.204,.326,.397),Vector4(.24,.187,.354,.457)],CAST,false,16,.49)
	_loft([Vector4(-.46,.175,.396,.422),Vector4(-.31,.203,.385,.415),Vector4(.14,.189,.378,.413),Vector4(.25,.158,.394,.433)],RUBBER,false,16,.43)
	for side:float in [-1.,1.]:
		for j in 3:
			var x:=side*(.078+.041*j)
			_bar(Vector3(x,.412,-.32),Vector3(x,.411,.10),.004,CAST,5)
	# Side stampings meet below the saddle; the underside arches around the wheel.
	_loft([Vector4(-.045,.063,.395,.542),Vector4(.020,.148,.379,.651),Vector4(.121,.211,.377,.747),Vector4(.255,.247,.417,.796),Vector4(.42,.263,.479,.835),Vector4(.59,.259,.514,.854),Vector4(.725,.237,.498,.848),Vector4(.83,.197,.47,.817),Vector4(.913,.126,.473,.756),Vector4(.953,.046,.510,.675)],ENAMEL,false,24,.79)
	# Concave pressing on each side also houses a removable battery-cover
	# gasket: an actual separate, crowned shell, rather than a flat marking.
	for side:float in [-1.,1.]:
		var flank:=[Vector4(.16,.208,.57,.612),Vector4(.26,.239,.532,.669),Vector4(.42,.256,.55,.695),Vector4(.60,.254,.594,.722),Vector4(.73,.231,.62,.733),Vector4(.809,.198,.655,.712)]
		_cheek(flank,side)
		var rail:=[Vector3(side*.226,.696,.255),Vector3(side*.250,.728,.415),Vector3(side*.25,.758,.59),Vector3(side*.224,.764,.728),Vector3(side*.19,.752,.812)]
		_path(rail,.0068,CREAM,6)
	# Saddler's base and a two-person shaped, raised pillion. Real piping.
	_loft([Vector4(.059,.052,.733,.752),Vector4(.106,.110,.722,.796),Vector4(.204,.166,.746,.816),Vector4(.347,.197,.771,.831),Vector4(.519,.220,.788,.887),Vector4(.693,.216,.802,.903),Vector4(.803,.188,.807,.892),Vector4(.868,.111,.817,.871),Vector4(.889,.037,.829,.855)],LEATHER,false,28,.69)
	for side:float in [-1.,1.]:
		_path([Vector3(.11*side,.757,.11),Vector3(.16*side,.768,.206),Vector3(.194*side,.790,.35),Vector3(.219*side,.823,.53),Vector3(.211*side,.836,.70),Vector3(.176*side,.846,.808),Vector3(.071*side,.844,.88)],.004,CAST,6)
		_path([Vector3(.178*side,.776,.681),Vector3(.230*side,.848,.793),Vector3(.207*side,.866,.921),Vector3(.153*side,.861,.958),Vector3(0,.862,.965)],.014,ALLOY,8)
	# Double-skinned pressed apron. High lip opens toward the rider; cockpit
	# and horn cover are independently formed and have real edge reveals.
	_loft([Vector4(.366,.155,-.488,-.293),Vector4(.414,.219,-.521,-.317),Vector4(.51,.235,-.550,-.342),Vector4(.646,.228,-.578,-.385),Vector4(.786,.198,-.583,-.419),Vector4(.868,.134,-.561,-.421),Vector4(.902,.069,-.531,-.441)],ENAMEL,true,24,.62)
	_loft([Vector4(.41,.102,-.47,-.325),Vector4(.52,.175,-.445,-.318),Vector4(.70,.163,-.482,-.366),Vector4(.817,.114,-.482,-.402),Vector4(.845,.046,-.46,-.421)],CAST,true,18,.66)
	_loft([Vector4(.513,.037,-.558,-.508),Vector4(.57,.066,-.578,-.524),Vector4(.694,.077,-.600,-.552),Vector4(.775,.046,-.595,-.555),Vector4(.795,.018,-.577,-.555)],CREAM,true,18,.70)
	for j in 4:
		var y:=.596+.030*j
		_bar(Vector3(-.041,y,-.577-.005*j),Vector3(.041,y,-.577-.005*j),.0058,CAST,6)
	# Pressed fender shell swept concentrically over the tire; rolled lip on
	# both cheeks. Real fork stanchions descend behind its skirt to the axle.
	_fender()
	for s:float in [-1.,1.]:
		_bar(Vector3(s*.112,.263,-.67),Vector3(s*.115,.501,-.61),.026,ALLOY,12)
		_bar(Vector3(s*.115,.473,-.622),Vector3(s*.118,.684,-.562),.032,CAST,12)
	# Rounded headset carries glass and separate turn signals.
	_loft([Vector4(.824,.048,-.524,-.43),Vector4(.886,.082,-.543,-.423),Vector4(.942,.093,-.582,-.432),Vector4(.984,.079,-.554,-.449)],ENAMEL,true,18,.78)
	_loft([Vector4(-.697,.099,.960,1.030),Vector4(-.683,.159,.928,1.061),Vector4(-.647,.197,.916,1.075),Vector4(-.564,.199,.922,1.08),Vector4(-.501,.158,.934,1.066),Vector4(-.467,.09,.947,1.025)],ENAMEL,false,24,.64)
	_loft([Vector4(-.708,.115,.949,1.044),Vector4(-.690,.144,.939,1.058),Vector4(-.672,.154,.938,1.061)],ALLOY,false,24,.65)
	_loft([Vector4(-.720,.086,.959,1.039),Vector4(-.714,.118,.950,1.047),Vector4(-.699,.138,.944,1.054)],GLASS,false,28,.72)
	for s:float in [-1.,1.]:
		_bar(Vector3(s*.105,.977,-.535),Vector3(s*.278,.996,-.454),.019,ALLOY,10)
		_bar(Vector3(s*.264,.993,-.453),Vector3(s*.355,1.006,-.417),.025,RUBBER,12)
		_path([Vector3(s*.226,.979,-.474),Vector3(s*.256,.967,-.524),Vector3(s*.33,.974,-.519),Vector3(s*.357,.981,-.503)],.009,ALLOY,8)
		_path([Vector3(s*.206,1.001,-.51),Vector3(s*.212,1.107,-.502),Vector3(s*.300,1.216,-.521)],.0085,ALLOY,8)
		var m:=Vector3(s*.307,1.224,-.52)
		_ellipsoid(m,Vector3(.077,.046,.027),CAST,16,8)
		_ellipsoid(m+Vector3(0,0,.014),Vector3(.067,.038,.018),MIRROR,16,8)
		_ellipsoid(Vector3(s*.158,.967,-.673),Vector3(.029,.024,.027),AMBER,12,7)
	# Red tailglass, mount, side reflectors and rear mud flap.
	_loft([Vector4(.853,.124,.663,.723),Vector4(.921,.139,.660,.739),Vector4(.943,.115,.672,.727)],CAST,false,20,.62)
	_loft([Vector4(.934,.114,.677,.720),Vector4(.951,.106,.676,.718),Vector4(.957,.089,.679,.712)],RED,false,20,.65)
	for s:float in [-1.,1.]:_ellipsoid(Vector3(s*.134,.704,.913),Vector3(.028,.022,.032),AMBER,12,6)
	_loft([Vector4(.305,.073,.865,.878),Vector4(.363,.081,.862,.894),Vector4(.525,.088,.831,.895),Vector4(.632,.096,.811,.888)],RUBBER,true,14,.53)
	# Fork swing, shock, ventilated belt case and muffler fit beside the wheel,
	# not a solid axle joining both wheel faces.
	_bar(Vector3(-.118,.270,.600),Vector3(-.131,.434,.195),.040,CAST,10)
	_bar(Vector3(-.155,.299,.616),Vector3(-.171,.650,.472),.023,ALLOY,10)
	var spring:Array=[]
	for i in 38:
		var f:=float(i)/37.;spring.append(Vector3(-.156,.338,.601).lerp(Vector3(-.169,.566,.51),f)+Vector3(cos(f*TAU*5.)*.033,sin(f*TAU*5.)*.011,sin(f*TAU*5.)*.03))
	_path(spring,.0065,CAST,6)
	_ellipsoid(Vector3(-.136,.299,.399),Vector3(.067,.096,.292),CAST,24,10)
	_ellipsoid(Vector3(-.192,.293,.361),Vector3(.015,.052,.125),ALLOY,16,7)
	_path([Vector3(.11,.286,.227),Vector3(.141,.180,.345),Vector3(.182,.192,.49),Vector3(.19,.291,.64)],.023,CAST,10)
	_bar(Vector3(.181,.257,.47),Vector3(.195,.344,.905),.057,CAST,16)
	_bar(Vector3(.187,.263,.50),Vector3(.201,.335,.857),.061,ALLOY,16)
	_path([Vector3(-.105,.387,-.02),Vector3(-.210,.184,.041),Vector3(-.27,.042,.098),Vector3(-.296,.039,.108)],.013,ALLOY,8)
	# The scene registers curb props 29 mm above the carriageway. Seat both
	# tyre shoulders on the road and settle the parked chassis onto its stand.
	var lean:=Basis(Vector3.BACK,.081)
	var tyre_bottom:=INF
	for i in pts.size():
		pts[i]=lean*pts[i];norms[i]=lean*norms[i]
		if codes[i].y>.5:tyre_bottom=minf(tyre_bottom,pts[i].y)
	for i in pts.size():pts[i].y-=.029+tyre_bottom
	var arr:=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pts;arr[Mesh.ARRAY_NORMAL]=norms;arr[Mesh.ARRAY_TEX_UV]=coords;arr[Mesh.ARRAY_TEX_UV2]=codes;arr[Mesh.ARRAY_INDEX]=tris
	var mesh:=ArrayMesh.new();mesh.resource_name="Original Harbor Step-Through"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.003:mid_indices,.012:far_indices})
	return mesh

func _wheel(c:Vector3,front:bool)->void:
	# An open rim and convex tire cross-section; front five-spoke hub shows
	# daylight through the two rims and the smaller front brake disc.
	const N:=36
	_profile(c,[Vector2(-.050,.169),Vector2(-.070,.184),Vector2(-.079,.214),Vector2(-.071,.240),Vector2(-.047,.257),Vector2(-.017,.265),Vector2(.017,.265),Vector2(.047,.257),Vector2(.071,.240),Vector2(.079,.214),Vector2(.070,.184),Vector2(.050,.169)],RUBBER,N,1.)
	_profile(c,[Vector2(-.059,.138),Vector2(-.068,.157),Vector2(-.068,.177),Vector2(-.055,.185),Vector2(-.047,.175),Vector2(.047,.175),Vector2(.055,.185),Vector2(.068,.177),Vector2(.068,.157),Vector2(.059,.138),Vector2(.049,.149),Vector2(-.049,.149),Vector2(-.059,.138)],ALLOY,N)
	_bar(c-Vector3(.079,0,0),c+Vector3(.079,0,0),.048,CAST,16)
	for side:float in [-1.,1.]:
		_bar(c+Vector3(side*.059,0,0),c+Vector3(side*.083,0,0),.036,ALLOY,14)
		for k in 5:
			var a:float=TAU*float(k)/5.+.25
			var p:=c+Vector3(side*.044,cos(a)*.04,sin(a)*.04)
			var m:=c+Vector3(side*.035,cos(a+.19)*.103,sin(a+.19)*.103)
			var q:=c+Vector3(side*.058,cos(a+.25)*.165,sin(a+.25)*.165)
			_bar(p,m,.016,CAST,7);_bar(m,q,.013,ALLOY,7)
	if front:
		_profile(c,[Vector2(-.080,.064),Vector2(-.080,.114),Vector2(-.075,.117),Vector2(-.073,.114),Vector2(-.073,.064),Vector2(-.080,.064)],ALLOY,32)
		_ellipsoid(c+Vector3(-.081,.068,.090),Vector3(.029,.045,.030),CAST,12,7)
		for k in 6:
			var a:=TAU*k/6.;
			_bar(c+Vector3(-.077,cos(a)*.045,sin(a)*.045),c+Vector3(-.077,cos(a+.14)*.081,sin(a+.14)*.081),.007,CAST,6)
	else:_bar(c-Vector3(.07,0,0),c+Vector3(.068,0,0),.081,CAST,20)

func _profile(c:Vector3,profile:Array,k:int,n:int,tread:=0.)->void:
	var rows:Array=[]
	for s:Vector2 in profile:
		var ring:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*float(i)/n
			ring.append(c+Vector3(s.x,s.y*cos(a),s.y*sin(a)))
		rows.append(ring)
	_grid(rows,k,false,true,tread)

func _fender()->void:
	var rows:Array=[];var left:Array=[];var right:Array=[]
	for j in 19:
		var f:=float(j)/18.;var a:=lerpf(-1.14,1.22,f)
		var width:=.115+.026*pow(maxf(sin(PI*f),0.),.55)
		var row:=PackedVector3Array()
		for i in 13:
			var w:=float(i)/6.-1.
			var rad:=.299+.030*(1.-w*w)-.022*pow(absf(w),5.)
			row.append(Vector3(w*width,.265+cos(a)*rad,-.67+sin(a)*rad))
		left.append(row[0]);right.append(row[12]);rows.append(row)
	_grid(rows,ENAMEL,true,false,0.,true)
	_path(left,.0042,ALLOY,6);_path(right,.0042,ALLOY,6)

func _cheek(stations:Array,side:float)->void:
	var rows:Array=[];var seam:Array=[]
	for s:Vector4 in stations:
		var row:=PackedVector3Array()
		for j in 7:
			var v:=float(j)/6.
			row.append(Vector3(side*(s.y+.003+.010*sin(v*PI)),lerpf(s.z,s.w,v),s.x))
		seam.append(row[0]);rows.append(row)
	_grid(rows,ENAMEL,side<0.,false)
	_path(seam,.004,CAST,6)

static func _exp_s(value:float,power:float)->float:
	return signf(value)*pow(absf(value),power)

func _loft(stations:Array,k:int,along_y:bool,n:int,square:float)->void:
	var rows:Array=[]
	for s:Vector4 in stations:
		var row:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*float(i)/n
			var x:=s.y*_exp_s(cos(a),square)
			var v:float=(s.z+s.w)*.5+(s.w-s.z)*.5*_exp_s(sin(a),square)
			row.append(Vector3(x,s.x,v) if along_y else Vector3(x,v,s.x))
		rows.append(row)
	_grid(rows,k,along_y,true)
	var axis:=Vector3.UP if along_y else Vector3.BACK
	_cap(rows[0],-axis,k);_cap(rows[-1],axis,k)

func _ellipsoid(c:Vector3,dim:Vector3,k:int,n:int,m:int)->void:
	var rows:Array=[]
	for j in m+1:
		var el:=lerpf(-1.5698,1.5698,float(j)/m)
		var ring:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*float(i)/n
			ring.append(c+dim*Vector3(cos(a)*cos(el),sin(el),sin(a)*cos(el)))
		rows.append(ring)
	_grid(rows,k,true,true,0.,true)
	_cap(rows[0],Vector3.DOWN,k);_cap(rows[-1],Vector3.UP,k)

func _path(points:Array,r:float,k:int,n:int)->void:
	var rows:Array=[]
	var last_right:=Vector3.ZERO
	for j in points.size():
		var p:Vector3=points[j]
		var axis:Vector3=(Vector3(points[mini(j+1,points.size()-1)])-Vector3(points[maxi(0,j-1)])).normalized()
		var u:=last_right.slide(axis).normalized() if last_right!=Vector3.ZERO else Vector3.ZERO
		if u.length_squared()<.1:u=(Vector3.UP if absf(axis.y)<.85 else Vector3.RIGHT).slide(axis).normalized()
		var v:=axis.cross(u).normalized()
		last_right=u
		var ring:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*float(i)/n
			ring.append(p+r*(u*cos(a)+v*sin(a)))
		rows.append(ring)
	_grid(rows,k,false,true)
	_cap(rows[0],(Vector3(points[0])-Vector3(points[1])).normalized(),k)
	_cap(rows[-1],(Vector3(points[-1])-Vector3(points[-2])).normalized(),k)

func _bar(p:Vector3,q:Vector3,r:float,k:int,n:int)->void:
	_path([p,q],r,k,n)

func _add(p:Vector3,n:Vector3,uv:Vector2,k:int,detail:float)->int:
	var ix:=pts.size();pts.append(p);norms.append(n);coords.append(uv);codes.append(Vector2(k,detail));return ix

func _cap(ring:PackedVector3Array,n:Vector3,k:int)->void:
	var count:=ring.size()-1
	var centre:=Vector3.ZERO
	for i in count:centre+=ring[i]
	centre/=float(count)
	var mid:=_add(centre,n,Vector2(.5,.5),k,0.)
	var start:=pts.size()
	for i in count:
		_add(ring[i],n,Vector2(float(i)/count,.5),k,0.)
	for level in 3:
		var out:=_indices(level);var step:=_stride(level,count)
		for i in range(0,count,step):
			var a:=start+i;var b:=start+mini(i+step,count)%count
			if (pts[a]-centre).cross(pts[b]-centre).dot(n)>0.:
				out.append_array(PackedInt32Array([mid,b,a]))
			else:out.append_array(PackedInt32Array([mid,a,b]))

func _indices(level:int)->PackedInt32Array:
	return tris if level==0 else (mid_indices if level==1 else far_indices)

func _stride(level:int,count:int)->int:
	if level==0:return 1
	if level==1:return 2 if count>=10 else 1
	return 3 if count>=12 else (2 if count>=6 else 1)

func _grid(rows:Array,k:int,flip:bool,closed:bool,tread:=0.,uniform_rows:=false)->void:
	var start:=pts.size()
	var height:=rows.size();var width:int=rows[0].size()
	for j in height:
		var ring:PackedVector3Array=rows[j]
		for i in width:
			var next:=i+1 if i<width-1 else (1 if closed else i)
			var prev:=i-1 if i>0 else (width-2 if closed else 0)
			var a:=ring[next]-ring[prev]
			var b:Vector3=Vector3(rows[mini(j+1,height-1)][i])-Vector3(rows[maxi(j-1,0)][i])
			var n:=a.cross(b).normalized()*(-1. if flip else 1.)
			_add(ring[i],n,Vector2(float(i)/(width-1),float(j)/(height-1)),k,tread)
	for level in 3:
		var out:=_indices(level);var step:=_stride(level,width-1)
		var rise:=(level+1) if uniform_rows else 1
		for j in range(0,height-1,rise):
			var end_j:=mini(j+rise,height-1)
			for i in range(0,width-1,step):
				var end_i:=mini(i+step,width-1)
				var a:=start+j*width+i;var b:=start+j*width+end_i;var c:=start+end_j*width+i;var d:=start+end_j*width+end_i
				if flip:out.append_array(PackedInt32Array([a,b,c,b,d,c]))
				else:out.append_array(PackedInt32Array([a,c,b,b,c,d]))
