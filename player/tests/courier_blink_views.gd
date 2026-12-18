extends SceneTree
## View real installed morphs and spell out which shots use a frozen QA
## camera. "retail" always uses original gameplay camera and physical keys.
const STEPS:=[0.,.32,.62,1.]
const FRAMES:=[38,86,93,99,106,131]
var dest:=""
var shots:Dictionary={}
var motion:Array[Dictionary]=[]
var sampled_idle:=false
var sampled_running:=false

func _initialize()->void:call_deferred("_run")
func _run()->void:
	dest=OS.get_environment("WUGANG_BLINK_FRAMES")
	if not dest.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(dest)!=OK:quit(2);return
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	var model:=actor.find_child("Duty07_Face",true,false) as MeshInstance3D
	var clk:=actor.find_child("CourierBlink",true,false)
	var head:=actor.find_child("Head",true,false) as Node3D
	for i in 28:await physics_frame;await process_frame
	var original:=root.get_camera_3d()
	var stage:=Camera3D.new()
	stage.fov=34.;stage.near=.025
	current_scene.add_child(stage)
	stage.current=true
	paused=true
	set_group(&"wugang_play_hud",&"visible",false)
	var aim:=head.to_global(Vector3(0,.160,0))
	for shot:Array in [["front",Vector3(.04,.03,-.65)],["angle",Vector3(.43,.02,-.48)]]:
		stage.global_position=aim+Vector3(shot[1])
		stage.look_at(aim)
		for i in STEPS.size():
			if clk:clk.apply_closure(Vector2.ONE*STEPS[i])
			if not await _snap("%s_%d" % [shot[0],i],stage,model):quit(1);return
	stage.global_position=aim+Vector3(.43,.05,-8.1)
	stage.look_at(aim)
	stage.fov=45.
	if clk:
		clk._process(.016)
	if not await _snap("distant",stage,model):quit(1);return
	set_group(&"wugang_play_hud",&"visible",true)
	stage.queue_free()
	original.current=true
	paused=false
	# Real keyboard events run through the same controller as normal gameplay.
	# No forced facial weights below. The distance gate restores naturally.
	for i in range(1,152):
		if i==55:_key(KEY_W,true)
		if i==82:_key(KEY_SHIFT,true)
		if i==127:_key(KEY_SHIFT,false)
		if i==146:_key(KEY_W,false)
		await physics_frame
		await process_frame
		var blend:Vector4=clk.get("_last") if clk else Vector4.ZERO
		if i<55:sampled_idle=sampled_idle or blend.length()>.10
		elif actor.velocity.length()>2.:sampled_running=sampled_running or blend.length()>.10
		if i in FRAMES:
			paused=true
			if not await _snap("retail_%d" % i,original,model):quit(1);return
			paused=false
		motion.append({"frame":i,"actor":_vec(actor.global_position),"grounded":actor.is_on_floor(),"speed_m_s":actor.velocity.length(),"blend":[blend.x,blend.y,blend.z,blend.w]})
	var out:=FileAccess.open(dest.path_join("blink.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify({"shots":shots,"trace":motion,"idle_active":sampled_idle,"moving_active":sampled_running,"adapter":RenderingServer.get_video_adapter_name()}, "  "))
	out.close()
	print("BLINK_VIEWS ",shots.size()," moving_active=",sampled_running," idle_active=",sampled_idle)
	quit(0)
func _vec(v:Vector3)->Array[float]:return [v.x,v.y,v.z]
func _snap(key:String,camera:Camera3D,portrait:MeshInstance3D)->bool:
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var pixels:=root.get_texture().get_image()
	if not pixels or pixels.is_empty() or pixels.save_png(dest.path_join(key+".png"))!=OK:return false
	var b:Array[float]=[]
	for i in portrait.get_blend_shape_count():b.append(portrait.get_blend_shape_value(i))
	shots[key]={"calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"camera":_vec(camera.global_position),"fov":camera.fov,"blend":b}
	RenderingServer.render_loop_enabled=false
	return true
func _key(key:Key,on:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=key;event.pressed=on
	Input.parse_input_event(event);Input.flush_buffered_events()
