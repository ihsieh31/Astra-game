extends SceneTree
## Exercise the physical player; measure the mesh with its actual imported binds
## and per-vertex weights, not the driver's advertised joint positions alone.
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label)
	print("RAGLAN ","PASS " if ok else "FAIL ",label)
func _initialize()->void:call_deferred("run")
func key(code:Key,pressed:bool)->void:
	var e:=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=pressed
	Input.parse_input_event(e);Input.flush_buffered_events()

func skin(a:Array,vs:Array[Transform3D],i:int)->Vector3:
	var v:Vector3=a[Mesh.ARRAY_VERTEX][i]
	var p:=Vector3.ZERO
	for k in 4:
		var w:float=a[Mesh.ARRAY_WEIGHTS][4*i+k]
		if w>0.:p+=(vs[a[Mesh.ARRAY_BONES][4*i+k]]*v)*w
	return p
func row(a:Array,y:float,width:int)->int:
	var best:=INF;var n:=0
	var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	# Omit duplicated vertices for the endcaps.
	for i in range(0,vs.size()-2*(width+1),width):
		if absf(vs[i].y-y)<best:best=absf(vs[i].y-y);n=i
	return n
func run()->void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	for i in 24:await physics_frame
	var player:=get_first_node_in_group("player") as CharacterBody3D
	var hero:Node3D=player.get("avatar")
	var rigs:=hero.find_children("Raglan*","Skeleton3D",false,false)
	check(rigs.size()==2,"one continuous carrier over each bent elbow (old two-piece shells fail)")
	if rigs.size()!=2:
		print("RAGLAN_RESULT checks=",checks," failures=",failures);quit(1);return
	var garment:=[];var cuffs:=[];var marks:=[];var seam_probes:=[]
	var networks:=true;var patch_bound:=true
	for rig:Skeleton3D in rigs:
		var mesh:=rig.get_node("ContinuousSleeve") as MeshInstance3D
		var cuff:=rig.get_node("WristGasket") as MeshInstance3D
		var a:=mesh.mesh.surface_get_arrays(0)
		var c:=cuff.mesh.surface_get_arrays(0)
		garment.append(a);cuffs.append(c)
		var center:=row(a,0.,29)
		var lower:=row(a,-.065,29);var upper:=row(a,.063,29)
		marks.append([lower,center,upper,row(c,-.273,21),row(a,.312,29)])
		# Every angular lane bridges from low to high through indexed shared rows;
		# a pair of closed, coincident but disconnected meshes cannot pass.
		var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for i in range(lower,upper,29):
			for k in 28:
				var start:=(i/29*28+k)*6
				networks=networks and ix[start]==i+k and ix[start+1]==i+30+k and ix[start+2]==i+29+k

		var probes:=[]
		for name in ["StormSaddle","PipedShoulder","WristGasket"]:
			var patch:=rig.get_node(name) as MeshInstance3D
			patch_bound=patch_bound and patch.skin==mesh.skin and patch.skeleton==mesh.skeleton and patch.material_override!=null
			if name=="WristGasket":continue
			var pa:=patch.mesh.surface_get_arrays(0)
			# Sample the slanted lower edge of the saddle and its separate piped welt.
			# Interpolate the actual outer shell at the same angle and height.
			for k in range(0,28,2):
				var h:float=pa[Mesh.ARRAY_VERTEX][k].y
				var lo:=row(a,h,29)
				if a[Mesh.ARRAY_VERTEX][lo].y>h:lo-=29
				var blend:=inverse_lerp(a[Mesh.ARRAY_VERTEX][lo].y,a[Mesh.ARRAY_VERTEX][lo+29].y,h)
				probes.append([pa,k,lo,blend])
		seam_probes.append(probes)
	check(networks,"unbroken indexed cloth filaments traverse both sides of the elbow")
	check(patch_bound,"storm saddle, welt and knit wrist use the shell's bind palette")
	var min_dia:=INF;var max_dia:=0.;var min_inner:=INF;var peak_angle:=0.
	var min_lift:=INF;var max_lift:=0.;var min_out:=INF
	var elbow_drift:=0.;var wrist_drift:=0.;var shoulder_drift:=0.
	var begin:=player.position;var travel:=0.;var air:=false
	for tick in 174:
		match tick:
			0:key(KEY_W,true)
			32:key(KEY_SHIFT,true)
			82:key(KEY_D,true)
			100:key(KEY_D,false);key(KEY_SHIFT,false);key(KEY_W,false)
			132:key(KEY_SPACE,true)
			136:key(KEY_SPACE,false)
		await physics_frame
		air=air or not player.is_on_floor();travel=maxf(travel,player.position.distance_to(begin))
		for i in 2:
			var rig:Skeleton3D=rigs[i]
			var mesh:=rig.get_node("ContinuousSleeve") as MeshInstance3D
			var vs:Array[Transform3D]=[]
			for k in 4:vs.append(rig.get_bone_global_pose(k)*mesh.skin.get_bind_pose(k))
			var a:Array=garment[i];var m:Array=marks[i]
			var hi:Node3D=hero.uppers[i];var lo:Node3D=hero.forearms[i]
			var joint:Vector3=hi.transform*(Vector3.DOWN*hero.ARM_UP*.5)
			peak_angle=maxf(peak_angle,hi.basis.y.angle_to(lo.basis.y))
			var cross_center:=Vector3.ZERO
			for quadrant in 4:cross_center+=skin(a,vs,m[1]+quadrant*7)*.25
			elbow_drift=maxf(elbow_drift,joint.distance_to(cross_center))
			# Check elbow and transition regions, not only the wholly crease-bound mid-ring.
			for r:int in [m[0],m[1],m[2]]:
				for k in 7:
					var dia:=skin(a,vs,r+k).distance_to(skin(a,vs,r+k+14))
					min_dia=minf(min_dia,dia);max_dia=maxf(max_dia,dia)
			# Adjacent pattern stations must not pinch to the same ring.
			for k in 28:
				min_inner=minf(min_inner,skin(a,vs,m[0]+k).distance_to(skin(a,vs,m[2]+k)))
			if tick%5==0:
				for p:Array in seam_probes[i]:
					var k:int=p[1];var low:int=p[2];var f:float=p[3]
					var shell:=skin(a,vs,low+k).lerp(skin(a,vs,low+29+k),f)
					var across:=skin(a,vs,low+(k+14)%28).lerp(skin(a,vs,low+29+(k+14)%28),f)
					var delta:=skin(p[0],vs,k)-shell
					min_lift=minf(min_lift,delta.length());max_lift=maxf(max_lift,delta.length())
					min_out=minf(min_out,delta.dot((shell-across).normalized()))
			var wrist:=Vector3.ZERO;var crown:=Vector3.ZERO
			for k in 4:
				wrist+=skin(cuffs[i],vs,m[3]+k*5)*.25
				crown+=skin(a,vs,m[4]+k*7)*.25
			wrist_drift=maxf(wrist_drift,wrist.distance_to(hero.hands[i].position))
			shoulder_drift=maxf(shoulder_drift,crown.distance_to(hi.transform*(Vector3.UP*hero.ARM_UP*.5)))
	check(travel>4. and air and peak_angle>1.15,"route run, turn, stop and jump exercise a genuinely flexed elbow")
	check(min_dia>.110 and max_dia<.170 and min_inner>.012,"elbow and bend transitions retain cloth width; inner fold never collapses")
	check(min_out>.001 and min_lift>.001 and max_lift<.008,"strip and slanted shoulder patch remain proud of shell without floating")
	check(elbow_drift<.011 and wrist_drift<.014 and shoulder_drift<.021,"sleeve follows the solved elbow, cuff follows hand and crown stays at socket")
	print("RAGLAN_RESULT checks=",checks," failures=",failures," peak_bend_deg=",rad_to_deg(peak_angle)," diameter_m=",[min_dia,max_dia]," fold_m=",min_inner," rim_m=",[min_lift,max_lift,min_out]," drift_m=",[elbow_drift,wrist_drift,shoulder_drift])
	quit(0 if failures.is_empty() else 1)
