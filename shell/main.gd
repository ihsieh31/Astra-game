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

func _ready() -> void:
	automated = OS.get_cmdline_user_args().has("--wugang-smoke")
	for key: String in SCENES:
		var path: String = SCENES[key]
		if not ResourceLoader.exists(path, "PackedScene"):
			push_error("Missing required scene: " + path)
			get_tree().quit(1)
			return
		var resource := load(path) as PackedScene
		if not resource or not resource.can_instantiate():
			push_error("Cannot instantiate: " + path)
			get_tree().quit(2)
			return
		var instance := resource.instantiate()
		if key == "player":
			player = instance as CharacterBody3D
			if not player:
				push_error("Player root is not CharacterBody3D")
				get_tree().quit(3)
				return
			player.position = SPAWN
			if not player.is_in_group("player"):
				player.add_to_group("player")
		add_child(instance)
	if OS.get_cmdline_user_args().has("--harbor-look"):
		HARBOR_LOOK.apply(self)
	title = TITLE_SCRIPT.new()
	title.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(title)
	title.enter_requested.connect(_enter)
	title.quit_requested.connect(get_tree().quit)
	title.preferences_requested.connect(_write_preferences)
	preferences = PREFS.read()
	_apply_preferences()
	if automated:
		_enter()
	else:
		_pause()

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

func _enter() -> void:
	entered = true
	title.hide_menu()
	get_tree().set_group(PLAY_HUD, &"visible", true)
	get_tree().paused = false
	if not automated:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _apply_preferences() -> void:
	var master := AudioServer.get_bus_index(&"Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, preferences.volume == 0.0)
		AudioServer.set_bus_volume_db(master, linear_to_db(maxf(0.001, preferences.volume)))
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
