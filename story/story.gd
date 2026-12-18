extends Node3D
## The Night Tide / 末班潮音. Compact, self-contained four-instrument field route.
signal voyage_complete
signal station_recorded(index: int)

const Instrument = preload("res://story/instrument.gd")
const Receiver = preload("res://story/receiver.gd")
const PLACES: Array[Vector3] = [
	Vector3(-4.45, 0.03, 13), Vector3(4.45, 0.03, -18),
	Vector3(-4.45, 0.03, -46), Vector3(3.95, 0.03, -65)
]
const STATIONS = ["值班鐘", "潮位尺", "風鈴架", "霧燈塔"]
const ACTIONS = ["打上值班戳", "錄下潮聲  /  SIM", "採集風鈴聲", "播送末班暗號"]
const MESSAGES = ["值班卡蓋好了。下一站，沿街找潮位尺。", "一長一短。潮位已記下。 / SIMULATED", "風鈴補上最後一音。去碼頭，把暗號送出去。", "末班船收到了。霧裡，有人為你留了一盞燈。"]
const CODES = ["PUNCH", "WATER", "WIND", "LIGHT"]
const TIMES = [0.45, 1.2, 1.45, 1.25]
const SOUNDS = [
	preload("res://story/audio/stamp.wav"), preload("res://story/audio/tide.wav"),
	preload("res://story/audio/wind.wav"), preload("res://story/audio/reply.wav")
]
const RANGE: float = 3.15
const STORE = "user://night_tide_passport.cfg"
## Saves only this route. Disable for deterministic automated tests or exhibit loops.
@export var remember_route := true
var stage := 0
var instruments: Array[Node3D] = []
var receiver: Control
var player: Node3D
var holding := 0.0
var wait_release := false
var elapsed := 0.0
var message_time := 0.0
var message_line := ""
var near_station := false
var distance_m := 0.0
var bearing_rad := 0.0
var replay_target := -1
var replay_cooldown := 0.0
var voice: AudioStreamPlayer
var end_elapsed := -1.0
var farewelled := false
var _ui_mode := true

func _ready() -> void:
	for i in range(PLACES.size()):
		var unit = Instrument.new()
		unit.setup(i)
		unit.position = PLACES[i]
		unit.rotation.y = PI / 2.0 if i in [0, 2] else -PI / 2.0
		add_child(unit)
		instruments.append(unit)
	var canvas := CanvasLayer.new()
	canvas.layer = 8
	canvas.add_to_group(&"wugang_play_hud")
	add_child(canvas)
	receiver = Receiver.new()
	receiver.route = self
	canvas.add_child(receiver)
	receiver.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	voice = AudioStreamPlayer.new()
	voice.volume_db = -4
	add_child(voice)
	if remember_route:
		var cfg := ConfigFile.new()
		if cfg.load(STORE) == OK:
			stage = clampi(int(cfg.get_value("route", "completed_stations", 0)), 0, 4)
			farewelled = stage == 4
			if stage > 0 and stage < 4:
				message_line = "值班卡已找回。繼續未收錄的聲音。"
				message_time = 3.5
	_update_lamps()

func _process(delta: float) -> void:
	elapsed += delta
	replay_cooldown = maxf(0.0, replay_cooldown - delta)
	message_time = maxf(0.0, message_time - delta)
	if end_elapsed >= 0:
		end_elapsed += delta
		if end_elapsed > 10.0: end_elapsed = -1.0
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
	if is_instance_valid(player):
		var index := mini(stage, 3)
		var to_target := instruments[index].global_position - player.global_position
		var flat := Vector2(to_target.x, to_target.z)
		distance_m = flat.length()
		near_station = distance_m <= RANGE and absf(to_target.y) < 3.0
		replay_target = -1
		if stage == 4 and end_elapsed < 0.0 and replay_cooldown == 0.0:
			# A completed card is useful in the world: the clock starts a fresh
			# shift and the quay lantern can always call the boat one more time.
			for replay_index in [0, 3]:
				var offset: Vector3 = instruments[replay_index].global_position - player.global_position
				if Vector2(offset.x, offset.z).length() <= RANGE and absf(offset.y) < 3.0:
					replay_target = replay_index
					break
		var camera := get_viewport().get_camera_3d()
		if camera != null and flat.length_squared() > 0.001:
			var forward := -camera.global_basis.z
			var ahead := Vector2(forward.x, forward.z).normalized()
			var direction := flat.normalized()
			bearing_rad = atan2(ahead.cross(direction), ahead.dot(direction))
		var touch: bool = receiver.holding_touch
		var pressed := (Input.is_action_pressed("interact") if InputMap.has_action("interact") else false) or touch
		if not pressed:
			wait_release = false
		if stage < 4 and near_station and pressed and not wait_release and _ui_mode:
			holding += delta / TIMES[stage]
			if holding >= 1:
				_advance()
		elif replay_target >= 0 and pressed and not wait_release and _ui_mode:
			holding += delta / 1.15
			if holding >= 1.0:
				wait_release = true
				holding = 0.0
				if replay_target == 0:
					begin_new_shift()
				else:
					play_station(3)
					message_line = MESSAGES[3]
					message_time = 5.8
					replay_cooldown = 5.8
		else:
			holding = 0.0
		for i in range(instruments.size()):
			if i == stage and stage < 4: instruments[i].set_capture(holding)
	if receiver.visible: receiver.queue_redraw()

func _advance() -> void:
	if stage < 0 or stage >= 4: return
	var finished := stage
	stage += 1
	holding = 0.0
	wait_release = true
	message_line = MESSAGES[finished]
	message_time = 5.3 if stage < 4 else 8.5
	play_station(finished)
	_update_lamps()
	_store_checkpoint()
	station_recorded.emit(finished)
	if stage == 4:
		farewelled = true
		end_elapsed = 0.0
		voyage_complete.emit()

func begin_new_shift() -> void:
	stage = 0
	farewelled = false
	end_elapsed = -1.0
	replay_target = -1
	holding = 0.0
	message_line = "一張空白值班卡。從鐘上打第一個戳記。"
	message_time = 3.6
	_store_checkpoint()
	_update_lamps()

func _store_checkpoint() -> void:
	if remember_route:
		var cfg := ConfigFile.new()
		cfg.set_value("route", "completed_stations", stage)
		cfg.save(STORE)

func play_station(index: int) -> void:
	if index < 0 or index > 3: return
	voice.stream = SOUNDS[index]
	voice.play()

func _update_lamps() -> void:
	for i in range(instruments.size()):
		instruments[i].set_state(2 if i < stage else (1 if i == stage else 0))

## Called by shell photo mode, if used. Route and saves remain available.
func set_display_enabled(on: bool) -> void:
	_ui_mode = on
	if receiver != null:
		receiver.visible = on
		receiver.holding_touch = false
	holding = 0.0
