extends SceneTree
## Real entry point. Test open sightlines independently of native pixels.
func _initialize()->void: call_deferred("_run")
func _run()->void:
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK: quit(2);return
	await scene_changed
	for i in 4: await physics_frame
	var tree:=current_scene as Node3D
	var space:=tree.get_world_3d().direct_space_state
	var failures:PackedStringArray=[]
	for item:Array in [
		[.43,15.68,8.12,8.58,"real solid sill"],
		[1.62,15.69,11.75,12.1,"equipment bay clear above sill"],
		[1.62,9.39,11.75,12.1,"dining bay clear at eye level"],
		[1.35,11.53,11.0,11.27,"door is reachable at the back"],
		[1.53,12.60,8.42,8.7,"retained solid front mullion"],
		[3.04,14.56,8.45,8.58,"solid storey above"]
	]:
		var y:=float(item[0]);var z:=float(item[1])
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(8.,y,z),Vector3(12.1,y,z),1))
		var x:=float((hit["position"] as Vector3).x) if not hit.is_empty() else INF
		if x<float(item[2]) or x>float(item[3]): failures.append("%s: x=%f"%[item[4],x])
	var cafe:=current_scene.find_child("FishermansLamp",true,false)
	if cafe==null or not cafe.has_node("copper") or not cafe.has_node("stile"): failures.append("fitted room not present in game")
	var weather := current_scene.get_node("Weather")
	if weather.roof_height_at(Vector2(6.75,12.60))<2.4:
		failures.append("new awning lip is not present in the roof map")
	if weather.roof_height_at(Vector2(5.65,12.60))>.03:
		failures.append("exposed street acquires false café shelter")
	print("CAFE_GEOMETRY ",failures)
	quit(1 if not failures.is_empty() else 0)
