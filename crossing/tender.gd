extends RefCounted
const Art=preload("res://crossing/naval_art.gd")

static func build(node:AnimatableBody3D)->Node3D:
	var g=Art.new(node,node)
	g.planking(false);g.planking(true);g.cap_hull()
	# Lower open passenger deck aligns to identical berths.
	g.box(Vector3(0,-.035,.30),Vector3(3.42,.19,6.78),"planks",true,Vector3.ZERO,&"timber")
	for i in 24:g.box(Vector3(0,.063,-2.94+i*.275),Vector3(3.40,.008,.010),"ink")
	for s:float in [-1.,1.]:
		g.rail(Vector3(s*1.70,.068,-2.82),Vector3(s*1.70,.068,-.95),3)
		g.rail(Vector3(s*1.70,.068,.98),Vector3(s*1.70,.068,3.46),4)
		for z:float in [-2.34,1.62,2.90]:
			g.oval(Vector3(s*1.78,-.21,z),Vector3(.22,.48,.28),"ink")
			g.pipe(Vector3(s*1.72,.17,z-.09),Vector3(s*1.79,-.12,z),.022,"ivory")
		g.cylinder(Vector3(s*1.15,.13,3.21),Vector3(.16,.19,.16),"ink")
	g.rail(Vector3(-1.70,.068,3.46),Vector3(1.70,.068,3.46),4)
	# Mooring fittings and original stencilled work marks.
	for z:float in [-3.77,3.74]:
		g.cylinder(Vector3(0,.087,z),Vector3(.49,.075,.26),"ink")
		for x:float in [-.14,.14]:
			g.cylinder(Vector3(x,.15,z),Vector3(.115,.16,.115),"copper")
			g.cylinder(Vector3(x,.237,z),Vector3(.17,.045,.17),"ink")
	# Sliding wheelhouse door and a wraparound four-light windscreen.
	g.box(Vector3(0,.93,-2.08),Vector3(2.60,1.74,1.96),"ivory",true)
	g.box(Vector3(0,1.33,-1.087),Vector3(2.46,.78,.06),"ink")
	for sx:float in [-.85,0.,.85]:
		g.box(Vector3(sx,1.34,-1.043),Vector3(.73,.63,.055),"pane")
		g.pipe(Vector3(sx-.22,1.10,-1.010),Vector3(sx+.12,1.37,-1.010),.024,"ink")
	for s:float in [-1.,1.]:
		for z:float in [-2.57,-1.66]:g.box(Vector3(s*1.314,1.33,z),Vector3(.05,.62,.74),"pane")
		g.cylinder(Vector3(s*1.31,1.95,-2.),Vector3(.13,.17,.13),"nav" if s<0. else "red")
	# Cabin lip, drip gutters and enamel service trim.
	for x:float in [-1.24,1.24]:
		g.pipe(Vector3(x,.88,-1.012),Vector3(x,1.75,-1.012),.034,"copper")
		for y:float in [.26,.62,.86]:g.cylinder(Vector3(x,y,-1.065),Vector3(.043,.025,.043),"copper",Vector3(PI/2.,0,0))
	for x:float in [-.91,.91]:
		for j in 4:g.box(Vector3(x,.31+j*.067,-1.068),Vector3(.33,.022,.036),"hull")
	g.box(Vector3(0,.19,-1.066),Vector3(2.5,.07,.052),"hull")
	g.box(Vector3(0,1.85,-2.10),Vector3(2.88,.13,2.32),"jade")
	g.box(Vector3(0,.59,-1.066),Vector3(1.38,.32,.06),"ink")
	g.label("鹽花  /  07",Vector3(0,.60,-1.022),.0042,"e8d5a4")
	g.pipe(Vector3(-.63,1.90,-2.),Vector3(-.63,2.86,-2.),.047,"jade")
	g.cylinder(Vector3(-.63,2.87,-2.),Vector3(.11,.16,.11),"lamp")
	g.cylinder(Vector3(.80,2.08,-2.72),Vector3(.26,.5,.26),"ink")
	g.box(Vector3(0,1.94,-1.1),Vector3(.57,.087,.081),"lamp")
	g.lamp(Vector3(0,1.60,-.62),"ffce86",.9,4.)
	for s:float in [-1.,1.]:
		g.box(Vector3(s*.98,.53,2.50),Vector3(1.04,.13,.51),"teak",true)
		for xoff:float in [-.34,.34]:g.box(Vector3(s*.98+xoff,.27,2.5),Vector3(.067,.46,.35),"jade")
		g.box(Vector3(s*.98,.83,2.84),Vector3(1.04,.38,.093),"jade")
	g.finish()
	var wake:=Node3D.new();wake.name="SternFoam";node.add_child(wake)
	var wg=Art.new(wake)
	for s:float in [-1.,1.]:
		for i:int in 6:
			var z:=3.6+float(i)*.75
			wg.oval(Vector3(s*(1.24+i*.23),-.674,z),Vector3(.18-i*.013,.012,.85),"jade",Vector3(0,s*.36,0))
	wg.finish();wake.visible=false
	return wake
