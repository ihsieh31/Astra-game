extends CanvasLayer

signal enter_requested
signal quit_requested
signal preferences_requested(values: Dictionary)

const WARM := Color("#eed1a1")
const COOL := Color("#9ec1c5")
const BACKDROP := preload("res://shell/menu_backdrop.gdshader")
const FONT_PATH := "res://artwork/wugang-ui.otf"
var veil: Control
var primary: Button
var options_button: Button
var home: VBoxContainer
var loading: VBoxContainer
var options: VBoxContainer
var volume: HSlider
var sensitivity: HSlider
var invert_y: CheckButton
var fixed_fov: CheckButton
var notice: Label
var input_font: Font
var saved_preferences: Dictionary

func _ready() -> void:
	layer = 25
	veil = Control.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var cover := ColorRect.new()
	var backdrop := ShaderMaterial.new()
	backdrop.shader = BACKDROP
	cover.material = backdrop
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(cover)
	var stack := VBoxContainer.new()
	home = stack
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stack.offset_left = -192
	stack.offset_right = 192
	stack.offset_top = -244
	stack.add_theme_constant_override("separation", 16)
	veil.add_child(stack)
	var font := load(FONT_PATH) as Font
	input_font = font
	var mark := TextureRect.new()
	mark.texture = preload("res://artwork/icon.svg")
	mark.custom_minimum_size = Vector2(0, 66)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stack.add_child(mark)
	_label(stack, "W U G A N G   /   2 3 : 4 0", 15, COOL, font)
	_label(stack, "霧　港", 72, WARM, font)
	_label(stack, "末班潮音", 22, Color("#e0e8e6"), font)
	primary = _button(stack, "進入霧港", font)
	primary.pressed.connect(func() -> void: enter_requested.emit())
	options_button = _button(stack, "操作設定", font)
	options_button.name = &"PreferencesButton"
	options_button.pressed.connect(_open_preferences)
	var exit_game := _button(stack, "離開遊戲", font)
	exit_game.name = &"QuitButton"
	exit_game.pressed.connect(func() -> void: quit_requested.emit())
	_label(stack, "WASD  移動　Shift  跑步　E  互動　Esc  暫停", 14, COOL, font)
	_label(stack, "手把：左搖桿  移動　右搖桿  視角　X  互動", 14, COOL, font)
	_build_preferences()
	loading = VBoxContainer.new()
	loading.name = &"LoadingPanel"
	loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loading.offset_left = -192
	loading.offset_right = 192
	loading.offset_top = -60
	loading.add_theme_constant_override("separation", 16)
	veil.add_child(loading)
	_label(loading, "霧　港", 45, WARM, font)
	_label(loading, "正在準備港區…", 20, COOL, font)
	loading.hide()

func show_loading() -> void:
	veil.show()
	home.hide()
	options.hide()
	loading.show()

func show_menu(is_resume: bool) -> void:
	loading.hide()
	veil.show()
	home.show()
	options.hide()
	primary.text = "繼續探索" if is_resume else "進入霧港"
	primary.grab_focus()

func hide_menu() -> void:
	veil.hide()

func _unhandled_input(event: InputEvent) -> void:
	if not veil.visible or loading.visible or not event.is_action_pressed("pause_game"):
		return
	if options.visible:
		get_viewport().set_input_as_handled()
		close_preferences()
	elif primary.text == "繼續探索":
		get_viewport().set_input_as_handled()
		enter_requested.emit()

func _label(parent: Control, value: String, size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, font: Font) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(310, 44)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", WARM)
	button.add_theme_color_override("font_focus_color", Color("#fff0d3"))
	button.add_theme_color_override("font_hover_color", Color("#fff0d3"))
	button.add_theme_stylebox_override("normal", _button_style(Color("#122a35"), Color("#47616a")))
	button.add_theme_stylebox_override("hover", _button_style(Color("#24444e"), Color("#a2bac0")))
	button.add_theme_stylebox_override("focus", _button_style(Color(0, 0, 0, 0), WARM))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#284a55"), WARM))
	parent.add_child(button)
	return button

func _button_style(fill: Color, stroke: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = stroke
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	return box

func _build_preferences() -> void:
	options = VBoxContainer.new()
	options.name = &"PreferencesPanel"
	options.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	options.offset_left = -176
	options.offset_right = 176
	options.offset_top = -186
	options.add_theme_constant_override("separation", 12)
	veil.add_child(options)
	_label(options, "操 作 設 定", 33, WARM, input_font)
	volume = _slider("主音量", 0.0, 1.0, 0.01)
	volume.name = &"MasterVolume"
	sensitivity = _slider("視角靈敏度", 0.45, 1.75, 0.05)
	sensitivity.name = &"LookSensitivity"
	invert_y = _toggle("反轉垂直視角")
	invert_y.name = &"InvertY"
	fixed_fov = _toggle("固定視野，減少跑動晃動")
	fixed_fov.name = &"FixedFov"
	notice = _label(options, "", 15, Color("#f1ab85"), input_font)
	notice.hide()
	var save := _button(options, "套用設定", input_font)
	save.name = &"SavePreferences"
	save.pressed.connect(func() -> void:
		preferences_requested.emit({"volume": volume.value, "sensitivity": sensitivity.value,
			"invert_y": invert_y.button_pressed, "fixed_fov": fixed_fov.button_pressed}))
	var cancel := _button(options, "返回", input_font)
	cancel.name = &"CancelPreferences"
	cancel.pressed.connect(close_preferences)
	options.hide()

func _slider(caption: String, low: float, high: float, step: float) -> HSlider:
	_label(options, caption, 15, COOL, input_font)
	var slider := HSlider.new()
	slider.custom_minimum_size.y = 27
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	options.add_child(slider)
	return slider

func _toggle(caption: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = caption
	toggle.custom_minimum_size.y = 34
	toggle.add_theme_font_override("font", input_font)
	toggle.add_theme_font_size_override("font_size", 16)
	toggle.add_theme_color_override("font_color", WARM)
	options.add_child(toggle)
	return toggle

func load_preferences(values: Dictionary) -> void:
	saved_preferences = values.duplicate()
	volume.set_value_no_signal(values.volume)
	sensitivity.set_value_no_signal(values.sensitivity)
	invert_y.set_pressed_no_signal(values.invert_y)
	fixed_fov.set_pressed_no_signal(values.fixed_fov)

func _open_preferences() -> void:
	load_preferences(saved_preferences)
	notice.hide()
	home.hide()
	options.show()
	volume.grab_focus()

func close_preferences() -> void:
	options.hide()
	home.show()
	options_button.grab_focus()

func preferences_failed() -> void:
	notice.text = "設定無法儲存，原設定仍保留。"
	notice.show()
