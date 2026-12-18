extends RefCounted
## Left-hand tea house's two actual display bays. Backboards, pottery and
## shelves occupy depth and cast their own shadows; no emissive window card.
const LOW := .68
const HIGH := 2.405
const REVEAL := .83

static func build(host,face:float,side:float,entry:float,opening:float,start:float,end:float,deep:float,head:float,shell:Material)->void:
	var wood: Material=host._material("tea ink cedar display",Color("514339"),.71)
	var leaf: Material=host._material("tea blue green oil paint",Color("42625c"),.57,.04)
	var tin: Material=host._material("tea oxidized copper utensils",Color("7b7155"),.43,.44)
	var paper: Material=host._material("tea sugar paper tags",Color("b6a98b"),.86)
	var glaze: Material=host._material("tea harvest celadon",Color("90a894"),.35,.06)
	var ash: Material=host._material("tea charcoal ceramics",Color("4b5456"),.40,.11)
	var backdrop: Material=host._tile(Color("b0a88f"))
	# Same wholly solid collision in front of the display, no invisible
	# extensions on the path and no obstruction in the neighboring doorway.
	host._collide_box(Vector3(face+side*deep*.5,head*.5,(start+end)*.5),Vector3(deep,head,end-start))
	var from:=start
	for i in 2:
		var z:=entry-(3.-float(i))*opening
		var span:=opening*.875
		var l:=z-span*.5
		_wall(host,face,side,from,l,deep,head,shell)
		_fill(host,face,side,z,span,deep,head,shell,wood,leaf,backdrop,tin,paper,glaze,ash,i)
		from=z+span*.5
	_wall(host,face,side,from,end,deep,head,shell)

static func _wall(host,face:float,side:float,start:float,end:float,depth:float,head:float,shell:Material)->void:
	host._box(Vector3(face+side*depth*.5,head*.5,(start+end)*.5),Vector3(depth,head,end-start),shell)

static func _fill(host,face:float,side:float,z:float,span:float,deep:float,head:float,shell:Material,wood:Material,paint:Material,tile:Material,tin:Material,paper:Material,glaze:Material,ash:Material,i:int)->void:
	var y:=(LOW+HIGH)*.5
	var h:=HIGH-LOW
	host._box(Vector3(face+side*deep*.5,LOW*.5,z),Vector3(deep,LOW,span),shell)
	host._box(Vector3(face+side*deep*.5,(HIGH+head)*.5,z),Vector3(deep,head-HIGH,span),shell)
	host._box(Vector3(face+side*(deep+REVEAL)*.5,y,z),Vector3(deep-REVEAL,h,span),shell)
	host._box(Vector3(face+side*(REVEAL-.026),y,z),Vector3(.056,h,span),tile)
	host._box(Vector3(face+side*.32,LOW+.024,z),Vector3(.76,.054,span+.019),wood)
	host._box(Vector3(face+side*.07,HIGH-.03,z),Vector3(.16,.086,span),paint)
	for edge:float in [-1.,1.]:
		var q:=z+edge*(span*.5-.026)
		host._box(Vector3(face+side*.42,y,q),Vector3(.83,h,.052),tile)
		host._box(Vector3(face+side*.082,y,q-edge*.046),Vector3(.22,h,.071),paint)
		host._box(Vector3(face+side*.45,y,q-edge*.041),Vector3(.068,h-.12,.073),wood)
	host._box(Vector3(face+side*.063,y+.02,z+(span*.15 if i==0 else -span*.19)),Vector3(.141,h-.082,.047),paint)
	for shelf:int in range(2 if i==0 else 1):
		var sy:=.98+float(shelf)*.43 if i==0 else 1.063
		host._box(Vector3(face+side*.563,sy,z),Vector3(.44,.046,span-.16),wood)
		host._box(Vector3(face+side*.334,sy-.011,z),Vector3(.048,.068,span-.139),paint)
		for k in (4 if shelf==0 else 3):
			var lean:=float(k-1)*.26-.065
			var sz:=z+lean
			var px:=face+side*(.51+.085*cos(float(k)*2.2+float(shelf)))
			var jar:=Vector3(px,sy+.024,sz)
			var color:=ash if (k+shelf+i)%3==0 else glaze
			if i==0:
				_canister(host,jar,color,tin,paper,side,.058+float((k+2*shelf)%3)*.013,.17+float((k+3*shelf)%4)*.04)
			else:
				# Low open cups of alternating colour with darker wells. A
				# sloping body catches the high light at real object scale.
				host._pipe(jar,jar+Vector3(0.,.069,0.),.043,color,1.34,20)
				host._pipe(jar+Vector3(0.,.065,0.),jar+Vector3(0.,.074,0.),.053,ash,1.,20)
	# One local ceiling diffuser, mostly indirect from the pale back tiles.
	var source:=Vector3(face+side*.54,2.316,z)
	host._box(Vector3(source.x,source.y+.028,source.z),Vector3(.20,.037,span*.55),tin)
	host._box(source,Vector3(.148,.025,span*.44),host._rain_shaft)
	host._local_light(Vector3(source.x,source.y-.10,source.z),Color("ffe3ac"),.79,1.68)
	# Handwritten-size suspended price card and an offset brass hook.
	var q:=Vector3(face+side*.46,1.91,z+span*.24)
	host._pipe(q+Vector3(0.,.21,0.),q+Vector3(0.,.083,0.),.008,tin,1.,8)
	host._box(q,Vector3(.021,.19,.14),paper,false,0.,0.,side*.10)
	for k in 3:
		host._box(q+Vector3(-side*.014,.039-.032*float(k),.0),Vector3(.006,.008,.092-float(k)*.014),ash)

static func _canister(host,p:Vector3,color:Material,lip:Material,tag:Material,side:float,r:float,h:float)->void:
	host._pipe(p,p+Vector3(0.,.024,0.),r*.86,color,1.15,18)
	host._pipe(p+Vector3(0.,.023,0.),p+Vector3(0.,h-.044,0.),r,color,1.04,18)
	host._pipe(p+Vector3(0.,h-.046,0.),p+Vector3(0.,h-.012,0.),r*1.04,color,.73,18)
	host._pipe(p+Vector3(0.,h-.014,0.),p+Vector3(0.,h,0.),r*.79,lip,.95,18)
	host._box(p+Vector3(-side*r,.53*h,0.),Vector3(.011,.061,r*1.24),tag,false,0.,0.,side*.062)

static func entry_door(host,face:float,side:float,z:float,opening:float,depth:float)->void:
	# The back of the old entry alcove still meets the original collision.
	# An actual framed inner door replaces the warm box in the empty alcove.
	var tiles: Material=host._tile(Color("9c9b86"))
	var frame: Material=host._material("tea ink cedar display",Color("514339"),.71)
	var paint: Material=host._material("tea blue green oil paint",Color("42625c"),.57,.04)
	var strike: Material=host._material("tea aged brass hardware",Color("928064"),.44,.49)
	var shaded: Material=host._material("tea back door darkened panes",Color("3d4d4b"),.55,.08)
	var x:=face+side*(depth-.067)
	host._box(Vector3(x,1.42,z),Vector3(.103,2.64,opening-.023),tiles)
	host._box(Vector3(x-side*.089,1.221,z),Vector3(.11,2.192,.902),frame)
	host._box(Vector3(x-side*.161,1.19,z),Vector3(.033,2.10,.756),paint)
	for shift:float in [-.411,.411]:
		host._box(Vector3(x-side*.167,1.216,z+shift),Vector3(.068,2.203,.059),frame)
	host._box(Vector3(x-side*.164,2.353,z),Vector3(.079,.055,.950),frame)
	for q:float in [-1.,1.]:
		host._box(Vector3(x-side*.187,1.622,z+q*.151),Vector3(.013,.563,.26),shaded)
		host._box(Vector3(x-side*.188,.62,z+q*.149),Vector3(.018,.569,.26),frame)
		host._box(Vector3(x-side*.202,.625,z+q*.149),Vector3(.011,.50,.212),paint)
	host._box(Vector3(x-side*.189,1.628,z),Vector3(.038,.62,.039),frame)
	host._box(Vector3(x-side*.186,1.656,z),Vector3(.045,.032,.63),frame)
	host._pipe(Vector3(x-side*.192,1.127,z-.31),Vector3(x-side*.252,1.127,z-.31),.021,strike,1.,14)
	host._pipe(Vector3(x-side*.248,1.127,z-.31),Vector3(x-side*.248,1.127,z-.18),.015,strike,.93,14)
