extends Node3D
## Mounts independently testable modules and owns only run/pause state.
const SPAWN := Vector3(0.0, 0.15, 20.0)
const SCENES := {
	"district": "res://district/district.tscn",
	"weather": "res://weather/weather.tscn",
	"player": "res://player/player.tscn",
	"foley": "res://foley/foley.tscn",
	"story": "res://story/story.tscn",
	"life": "res://life/life.tscn",
	"neighbors": "res://neighbors/neighbors.tscn",
	"market": "res://market/market.tscn",
	"crossing": "res://crossing/crossing.tscn",
	"landmark": "res://landmark/landmark.tscn",
	"soundscape": "res://soundscape/soundscape.tscn",
	"workpier": "res://workpier/workpier.tscn",
}
const TITLE_SCRIPT := preload("res://shell/title.gd")
const PREFS := preload("res://shell/preferences.gd")
const PLAY_HUD := &"wugang_play_hud"
const HARBOR_LOOK := preload("res://renderlab/look.gd")
var player: CharacterBody3D
var title: CanvasLayer
var entered := false
var automated := false
var preferences: Dictionary
var _loading := false
var _loading_viewport: Viewport
var _previous_disable_3d := false

func _ready() -> void:
	automated = OS.get_cmdline_user_args().has("--wugang-smoke")
	preferences = PREFS.read()
	title = TITLE_SCRIPT.new()
	title.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(title)
	title.enter_requested.connect(_enter)
	title.quit_requested.connect(get_tree().quit)
	title.preferences_requested.connect(_write_preferences)
	_apply_preferences()
	if automated:
		# Smoke fixtures expect a real, complete running world at scene_changed.
		# Use exactly the same module loader and ordering as the retail path.
		for key: String in SCENES:
			if not _mount_scene(key):
				return
		_prepare_world()
		_play()
	else:
		_pause()

func _mount_scene(key: String) -> bool:
	var path: String = SCENES[key]
	if not ResourceLoader.exists(path, "PackedScene"):
		push_error("Missing required scene: " + path)
		get_tree().quit(1)
		return false
	var resource := load(path) as PackedScene
	if not resource or not resource.can_instantiate():
		push_error("Cannot instantiate: " + path)
		get_tree().quit(2)
		return false
	var instance := resource.instantiate()
	if not instance:
		push_error("Cannot mount required scene: " + path)
		get_tree().quit(2)
		return false
	if key == "player":
		player = instance as CharacterBody3D
		if not player:
			instance.free()
			push_error("Player root is not CharacterBody3D")
			get_tree().quit(3)
			return false
		player.position = SPAWN
		if not player.is_in_group("player"):
			player.add_to_group("player")
	add_child(instance)
	return true

func _enter() -> void:
	if entered:
		_resume()
		return
	if _loading:
		return
	_loading = true
	title.show_loading()
	await _wait_for_present()
	# Rendering an incomplete district triggers expensive material work and
	# flashes a partial world. Keep rendering the actual 2D loading screen.
	_loading_viewport = get_viewport()
	_previous_disable_3d = _loading_viewport.disable_3d
	_loading_viewport.disable_3d = true
	for key: String in SCENES:
		if not _mount_scene(key):
			_restore_viewport()
			return
		# All Node operations stay on the main thread. World processing is
		# paused, so letting a frame present cannot change a simulation seed.
		get_tree().set_group(PLAY_HUD, &"visible", false)
		await get_tree().process_frame
	_restore_viewport()
	_prepare_world()
	# Prime the first actual harbor picture, but do not let a held input
	# move the actor before that frame is presented. The last loading
	# picture stays in the window while first-use rendering is expensive.
	_show_gameplay()
	await _wait_for_present()
	_play()

func _wait_for_present() -> void:
	if DisplayServer.get_name() == "headless" or not RenderingServer.render_loop_enabled:
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func _restore_viewport() -> void:
	if is_instance_valid(_loading_viewport):
		_loading_viewport.disable_3d = _previous_disable_3d
	_loading_viewport = null

func _exit_tree() -> void:
	_restore_viewport()

func _prepare_world() -> void:
	if OS.get_cmdline_user_args().has("--harbor-look"):
		HARBOR_LOOK.apply(self)
	_apply_preferences()

func _play() -> void:
	_loading = false
	entered = true
	_resume()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game") and entered and not automated:
		get_viewport().set_input_as_handled()
		_pause()

func _physics_process(_delta: float) -> void:
	if player and player.global_position.y < -8.0:
		player.global_position = SPAWN
		player.call("set_carried", false)
		player.call("clear_motion")

func _pause() -> void:
	get_tree().set_group(PLAY_HUD, &"visible", false)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title.show_menu(entered)

func _show_gameplay() -> void:
	title.hide_menu()
	get_tree().set_group(PLAY_HUD, &"visible", true)

func _resume() -> void:
	_show_gameplay()
	get_tree().paused = false
	if not automated:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _apply_preferences() -> void:
	var master := AudioServer.get_bus_index(&"Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, preferences.volume == 0.0)
		AudioServer.set_bus_volume_db(master, linear_to_db(maxf(0.001, preferences.volume)))
	if is_instance_valid(player):
		player.call("apply_comfort", preferences.sensitivity, preferences.invert_y, preferences.fixed_fov)
	title.load_preferences(preferences)

func _write_preferences(values: Dictionary) -> void:
	var updated := PREFS.normalize(values)
	if PREFS.write(updated) != OK:
		title.preferences_failed()
		return
	preferences = updated
	_apply_preferences()
	title.close_preferences()
