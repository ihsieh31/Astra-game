extends Node3D
## Parallel to the old four-instrument route. The passport is read only.
signal departed(outbound: bool)
signal moored(at_island: bool)
signal alignment_locked(index: int)
signal optic_restored
signal dispatch_changed(status: StringName)

const Hull = preload("res://crossing/tender.gd")
const Station = preload("res://crossing/saltflower.gd")
const START := Vector3(23.03,0,-69.10)
const END := Vector3(64.03,0,-133.)
const STAR := [48., 216., 307.]
const KEEP := "user://saltflower_optic.cfg"
const SECONDS := 18.
var boat: AnimatableBody3D
var actor: CharacterBody3D
var story: Node
var art: Dictionary
var wake: Node3D
var at_island := false
var sailing := false
var elapsed := 0.
var outbound := true
var anchor: Vector3
var stage := 0
var dispatch_mark: StringName = &"offered"
var angle := 0.
var adjusting := false
var down := false
var lapsed := 0.
var note := ""
var motor: AudioStreamPlayer3D
var chime: AudioStreamPlayer3D
var panel: PanelContainer
var lines: Label
var unlocked_last := false
var gamepad := false

func _ready()->void:
	process_physics_priority=-10
	add_to_group("saltflower_crossing")
	boat=AnimatableBody3D.new();boat.name="MailTender07";boat.collision_layer=1;boat.collision_mask=0;boat.sync_to_physics=false
	add_child(boat);boat.position=START
	wake=Hull.build(boat)
	art=Station.build(self)
	motor=AudioStreamPlayer3D.new();motor.name="TenderMachinery";motor.stream=preload("res://crossing/audio/motor.wav");motor.max_distance=22.;motor.unit_size=2.5;motor.volume_db=-10.;boat.add_child(motor)
	chime=AudioStreamPlayer3D.new();chime.name="BronzeBell";chime.stream=preload("res://crossing/audio/bronze.wav");chime.unit_size=3.;chime.max_distance=22.;add_child(chime)
	_hud()
	var cfg:=ConfigFile.new()
	if cfg.load(KEEP)==OK and cfg.get_value("optic","restored",false)==true:
		stage=3
		var stored=cfg.get_value("optic","dispatch","offered")
		if stored in ["carried","filed"]:dispatch_mark=StringName(stored)
		if dispatch_mark==&"carried":_flash("航燈回報在包裡。沿主街往南，送到東棧的藍色信箱。",6.)
	_render_lens()
	call_deferred("_bind")

func _bind()->void:
	if not get_parent():return
	actor=get_tree().get_first_node_in_group("player") as CharacterBody3D
	for child in get_parent().get_children():
		if child.has_signal("voyage_complete"):
			story=child;break

func _exit_tree()->void:
	if sailing and is_instance_valid(actor) and actor.has_method("set_carried"):
		actor.call("set_carried",false)

func _input(event: InputEvent)->void:
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value)>.45):gamepad=true
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():gamepad=false

func _physics_process(dt:float)->void:
	if not is_instance_valid(actor) or not is_instance_valid(story):return
	lapsed=maxf(0.,lapsed-dt)
	var held:=Input.is_action_pressed("interact")
	var fresh:=held and not down
	var released:=not held and down
	down=held
	var unlocked:=int(story.get("stage"))==4
	if unlocked and not unlocked_last:
		if _horizontal(actor.global_position,Vector3(3.95,0,-65))<5.:
			_flash("東側棧橋的七號船已開放　→",5.)
	unlocked_last=unlocked
	if sailing:
		_advance_trip(dt)
		_msg("鹽花線  /  07　　"+("往鹽花嶼" if outbound else "往霧港")+"　　%02d 秒" % ceili(maxf(0.,SECONDS-elapsed)), "航程中可轉動視角")
		return
	# Falling outside the islet returns to the appropriate public landing.
	var p:=actor.global_position
	if p.y < -2.8 and p.z < -67.9 and (at_island or p.x>19.3):
		actor.global_position=Vector3(69,.24,-133) if at_island else Vector3(17.4,.22,-69.1)
		if actor.has_method("clear_motion"):actor.call("clear_motion")
		else:actor.velocity=Vector3.ZERO
		adjusting=false
		p=actor.global_position
	var off:=boat.to_local(p)
	var aboard:=absf(off.x)<1.45 and absf(off.z)<.92 and off.y>-.18 and off.y<.33 and actor.is_on_floor()
	var near_dial:=at_island and _horizontal(p, Station.DIAL+Vector3(0,0,1.03))<1.48 and absf(p.y)<.55
	if not near_dial:adjusting=false
	var key:="X" if gamepad else "E"
	if aboard:
		if (unlocked or at_island) and fresh:
			_start_trip();return
		if lapsed>0. and note.begins_with("靠岸"):
			_msg("鹽花線  /  七號交通船",note);return
		_msg("鹽花線  /  七號交通船", ("按 "+key+"  開航：" + ("霧港" if at_island else "鹽花嶼")) if (unlocked or at_island) else "候船中　完成四站港務聲紋簿後發航")
	elif near_dial:
		if stage==3:
			if fresh and dispatch_mark==&"offered":
				if _record_dispatch(&"carried"):
					_ring(Station.DIAL+Vector3.UP,1.10)
					_flash("已收下回報。搭七號船回港，再往南灣東棧。",4.)
				else:_flash("回報未能保存，請再領一次。",3.)
			var body:="按 "+key+" 領航燈回報，幫末班船帶回東棧。"
			if dispatch_mark==&"carried":body="航燈回報在包裡，回港後送到南灣東棧信箱。"
			elif dispatch_mark==&"filed":body="東棧已收件。這盞燈會繼續替末班船指路。"
			_msg("鹽花測光站　光路已校正",note if lapsed>0. else body);return
		if fresh:adjusting=true
		if held and adjusting:
			angle=fposmod(angle+dt*64.,360.)
			art.needle.rotation.y=-deg_to_rad(angle)
		if released and adjusting:
			adjusting=false
			var offset:=absf(wrapf(angle-float(STAR[stage])+180.,0.,360.)-180.)
			if offset<=9.0:
				stage+=1
				_ring(Station.DIAL+Vector3.UP,.88+.11*stage)
				alignment_locked.emit(stage);_render_lens()
				if stage==3:
					if not _save_mark(&"offered"):push_warning("Saltflower optic checkpoint unavailable")
					dispatch_changed.emit(dispatch_status())
					optic_restored.emit()
					_flash("三點成線　航燈點亮了",4.)
				else:_flash("鎖定成功　下一道光",1.3)
			else:_flash("偏離刻度　可繼續轉動",1.5)
		if stage<3:
			_msg("測光站  %d / 3　　%03d° → %03d°" % [stage+1,roundi(angle)%360,roundi(STAR[stage])], note if lapsed>0 else "按住 "+key+" 轉盤，在目標刻度放開（±9°）")
		else:_msg("鹽花測光站　光路已校正","三點成線　航燈點亮了")
	elif lapsed>0:
		_msg("鹽花線   /   S A L T F L O W E R",note)
	elif at_island:
		if stage < 3:_msg("鹽花嶼   /   測光站","走向琥珀燈室，校正三道刻度　%dm" % roundi(_horizontal(p,Station.DIAL)))
		elif _horizontal(p,END)<7.:_msg("回程隨時可搭乘","踏入七號船中央，再按 "+key+" 出港。")
		else:panel.hide()
	elif unlocked and p.z < -63. and p.z> -84.5 and p.x> -9. and p.x<22.:
		_msg("東側棧橋  /  鹽花線","往東側登船口 →　%dm" % roundi(_horizontal(p,START)))
	else:panel.hide()

func _start_trip()->void:
	if not actor.has_method("set_carried"):
		push_error("Saltflower requires CharacterBody3D.set_carried")
		return
	outbound=not at_island;sailing=true;elapsed=0.
	anchor=boat.to_local(actor.global_position)
	actor.call("set_carried",true)
	wake.visible=false
	_ring(boat.position+Vector3.UP*1.2,1. if outbound else .85)
	if AudioServer.get_driver_name()!="Dummy":motor.play()
	departed.emit(outbound)

func _advance_trip(dt:float)->void:
	elapsed=minf(SECONDS,elapsed+dt)
	# Ease into/out of both fixed piers. Cubic endpoint tangents parallel the
	# quay, easing steerage rather than snapping heading at either end.
	var t:=elapsed/SECONDS
	var eased:=smoothstep(0.,1.,t)
	var u:=eased if outbound else 1.-eased
	var b:=START+Vector3(0,0,-25)
	var c:=END+Vector3(0,0,24)
	var p:=START.bezier_interpolate(b,c,END,u)
	var derivative:=START.bezier_derivative(b,c,END,u)
	var heave:=sin(PI*t)
	boat.position=p+Vector3.UP*sin(elapsed*2.38)*heave*.043
	boat.rotation=Vector3(sin(elapsed*1.25)*heave*.01,atan2(-derivative.x,-derivative.z),sin(elapsed*1.87)*heave*.016)
	actor.global_position=boat.to_global(anchor)
	wake.visible=t>.12 and t<.88
	wake.rotation.y=0.0 if outbound else PI
	motor.pitch_scale=.77+.32*heave
	if elapsed>=SECONDS:
		sailing=false;at_island=outbound;wake.hide();motor.stop()
		boat.rotation=Vector3.ZERO;boat.position=END if at_island else START
		actor.global_position=boat.to_global(anchor)+Vector3.UP*.012
		actor.call("set_carried",false)
		_ring(boat.position+Vector3.UP*1.15,1.25)
		var arrival:="靠岸：右側下船，測光站在前方。" if at_island else "靠岸：左側下船，歡迎回到霧港。"
		if not at_island and dispatch_mark==&"carried":arrival="靠岸：左側下船。帶回報往南灣磅場，過東棧牌樓找藍色信箱。"
		_flash(arrival,6. if dispatch_mark==&"carried" else 4.)
		moored.emit(at_island)

## The crossing owns one checkpoint; the pier does not inspect another module's save.
func dispatch_status()->StringName:
	return dispatch_mark if stage==3 else &"locked"

func file_dispatch()->bool:
	return dispatch_status()==&"carried" and _record_dispatch(&"filed")

func _save_mark(mark:StringName)->bool:
	var cfg:=ConfigFile.new();cfg.set_value("optic","restored",true);cfg.set_value("optic","dispatch",String(mark))
	# Install a complete checkpoint. A failed write leaves the previous state
	# and the physical paper intact for the player's next attempt.
	return cfg.save(KEEP+".tmp")==OK and DirAccess.rename_absolute(KEEP+".tmp",KEEP)==OK

func _record_dispatch(mark:StringName)->bool:
	if not _save_mark(mark):return false
	dispatch_mark=mark
	_render_lens()
	dispatch_changed.emit(dispatch_status())
	return true

func _render_lens()->void:
	art.report.visible=dispatch_status()==&"offered"
	art.lens.visible=stage==3
	for i in 3:art.lights[i].visible=stage>i

func _ring(p:Vector3,pitch:float)->void:
	if AudioServer.get_driver_name()=="Dummy":return
	chime.global_position=p;chime.pitch_scale=pitch;chime.play()

func _flash(value:String,seconds:float)->void:
	note=value;lapsed=seconds

func _horizontal(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _hud()->void:
	var layer:=CanvasLayer.new();layer.layer=9
	layer.add_to_group(&"wugang_play_hud");add_child(layer)
	panel=PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left=23;panel.offset_top=-100;panel.offset_right=470;panel.offset_bottom=-33
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var box:=StyleBoxFlat.new();box.bg_color=Color("#13282ff1");box.border_color=Color("#dbad72");box.border_width_left=3
	box.content_margin_left=12;box.content_margin_right=10;box.content_margin_top=5;box.content_margin_bottom=6
	panel.add_theme_stylebox_override("panel",box);layer.add_child(panel)
	lines=Label.new();lines.mouse_filter=Control.MOUSE_FILTER_IGNORE;lines.add_theme_font_override("font",preload("res://crossing/type/SaltflowerTC.otf"))
	lines.add_theme_font_size_override("font_size",16);lines.add_theme_color_override("font_color",Color("#f1dbb3"));panel.add_child(lines);panel.hide()

func _msg(head:String,body:String)->void:
	var value:=head+"\n"+body
	if lines.text!=value:lines.text=value
	panel.show()
