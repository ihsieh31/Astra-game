extends SceneTree
## Exercise the retail wardrobe on a controlled gentle corner, then brake and
## dwell. Real linkage positions, not an "is planted" flag or a camera trick.
const SUIT:=preload("res://neighbors/wardrobe.gd")
var errors:=PackedStringArray()
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for id in 3:
		var body:=Node3D.new();root.add_child(body)
		var rig:=SUIT.new();body.add_child(rig);rig.prepare(id)
		var elapsed:=0.;var pace:=0.
		var old:Array[Vector3]=[rig.feet[0].global_position,rig.feet[1].global_position]
		var counts:=[0,0];var peaks:=[0.,0.];var roll:=0.;var transfer:=0.;var all_on_floor:=true
		# Curve rate higher than the street's straight sections to expose
		# rotations masquerading as real planted support.
		for tick in 430:
			const DT:=1./60.
			elapsed+=DT
			pace=move_toward(pace,1.04 if tick<355 else 0.,DT*(1.05 if tick<355 else 2.7))
			body.rotation.y+=DT*.62*pace
			body.position-=body.basis.z*pace*DT
			rig.pose(DT,pace*DT,pace,elapsed,1.18)
			for leg in 2:
				var sole:Node3D=rig.feet[leg]
				var q:=fposmod(rig.step_phase+.5*leg,1.)
				var here:=sole.global_position
				if pace>.98 and q>.15 and q<.38:
					var slip:=Vector2(here.x-old[leg].x,here.z-old[leg].z).length()/DT
					counts[leg]+=1;peaks[leg]=maxf(peaks[leg],slip)
					var toward:float=(1. if leg else -1.)*rig.torso.position.x
					transfer=maxf(transfer,toward)
				if pace>.98:roll=maxf(roll,abs(sole.rotation.x))
				old[leg]=here
				if tick>418 and absf(sole.position.y)>.016:all_on_floor=false
		for leg in 2:
			if counts[leg]<55 or peaks[leg]>.034:errors.append("style%d sole%d slips on corner"%[id,leg])
		if roll<.22:errors.append("style%d lacks heel/toe rocker"%id)
		if transfer<.019:errors.append("style%d does not pass weight over support"%id)
		if not all_on_floor:errors.append("style%d parks with raised sole"%id)
		print("RESIDENT_WEIGHT style=",id," support_frames=",counts," peak_slip_m_s=",peaks," rocker_rad=",roll," support_shift_m=",transfer," settled=",all_on_floor)
		body.free()
	if OS.get_cmdline_user_args().has("--wugang-smoke"):
		await _rounds()
	print("RESIDENT_WEIGHT_RESULT failures=",JSON.stringify(errors))
	quit(0 if errors.is_empty() else 1)

## Check the *actual* contacts as each resident accelerates, yields direction
## at its stops, pivots, and returns. In particular, a straight synthetic
## treadmill cannot expose crossed legs or an unreachable ankle on reversal.
func _rounds()->void:
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
		errors.append("retail entry unavailable");return
	await scene_changed
	var people:=get_nodes_in_group("night_neighbors")
	if people.size()!=3:
		errors.append("missing street residents");return
	var max_gap:=[0.,0.,0.];var cross:=[0,0,0];var bottom:=[1.,1.,1.]
	for tick in 3200:
		await physics_frame
		for j in people.size():
			var c=people[j].coat
			if c.feet[0].position.x+.02>c.feet[1].position.x:cross[j]+=1
			for i in 2:
				var sole:Node3D=c.feet[i]
				var want:Vector3=sole.transform*Vector3(0,.104,.013)
				var joint:Vector3=c.calves[i].transform*Vector3(0,-c.B,0)
				max_gap[j]=maxf(max_gap[j],joint.distance_to(want))
				for toe_or_heel:float in [-.146,.115]:
					bottom[j]=minf(bottom[j],(sole.transform*Vector3(0,.008,toe_or_heel)).y)
	for j in people.size():
		if max_gap[j]>.004 or cross[j]>0 or bottom[j]<-.002 or people[j].visited<4:
			errors.append("%s knee/sole or reversal fault"%people[j].name)
	print("RESIDENT_ROUTE_FIT 3200 real physics ticks, ankle_gap_m=",max_gap," crossed_ticks=",cross," sole_min_y=",bottom)
