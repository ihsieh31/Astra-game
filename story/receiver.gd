extends Control
## Compact field receiver. No full-screen panels during play. A phone/touch user
## can hold the same prompt as a physical E key without intercepting camera drags.
const F = preload("res://story/type/HarborLog.otf")
const INK := Color("#0c1b23ed")
const PAPER := Color("#e3e5d7")
const MINT := Color("#95d9c5")
const AMBER := Color("#e5b673")
const MUTED := Color("#9baea8")
var route
var holding_touch := false
var finger := -1
var touch_rect := Rect2()
var hold_glyph := "E"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		hold_glyph = "X"
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.45:
		hold_glyph = "X"
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		hold_glyph = "E"
	if not is_visible_in_tree():
		holding_touch = false
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger < 0 and touch_rect.has_point(event.position):
			finger = event.index
			holding_touch = true
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == finger:
			finger = -1
			holding_touch = false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		holding_touch = touch_rect.has_point(event.position)
		get_viewport().set_input_as_handled()

func _word(pos: Vector2, value: String, px: int, col: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(F, pos, value, align, width, px, col)

func _draw() -> void:
	if not route: return
	var s := clampf(minf(size.x / 1120.0, size.y / 680.0), 0.60, 1.12)
	var logical := size / s
	var margin := 20.0
	draw_set_transform(Vector2(margin, margin)*s, 0, Vector2.ONE*s)
	if route.stage < 4 or route.end_elapsed >= 0:
		_panel_wide()
	else:
		draw_rect(Rect2(0,0,146,26), INK)
		draw_rect(Rect2(0,0,2,26), MINT)
		_word(Vector2(12,18), "港務聲紋簿   04 / 04", 12, PAPER)
	touch_rect = Rect2()
	if (route.near_station and route.stage < 4) or route.replay_target >= 0:
		var ww := 250.0
		var origin := Vector2((logical.x-ww)*0.5, logical.y-105.0)
		touch_rect = Rect2(origin*s, Vector2(ww,53)*s)
		draw_set_transform(origin*s, 0.0, Vector2.ONE*s)
		draw_rect(Rect2(0,0,ww,51), INK)
		draw_rect(Rect2(0,0,ww,1), Color("#648b86"))
		draw_rect(Rect2(0,49,ww,2), Color("#385052"))
		draw_rect(Rect2(0,49,ww*route.holding,2), AMBER)
		draw_rect(Rect2(12,10,31,31), Color("#25393c"))
		draw_rect(Rect2(12,10,31,31), Color("#77978e"), false, 1)
		_word(Vector2(12,32), hold_glyph, 18, MINT,31,HORIZONTAL_ALIGNMENT_CENTER)
		_word(Vector2(56,21), "按住  /  HOLD", 11, MUTED)
		var action: String = route.ACTIONS[route.stage] if route.stage < 4 else ("領一張新值班卡" if route.replay_target == 0 else "再聽一次船笛")
		_word(Vector2(56,41), action, 16, PAPER)
	elif route.message_time > 0 and route.message_line != "":
		var lines = _wrap(route.message_line, minf(410.0,logical.x-68), 16)
		var ww := 0.0
		for line in lines: ww = maxf(ww,F.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
		ww+=38
		var hh:float=25.0*lines.size()+22
		var origin:=Vector2((logical.x-ww)*0.5,logical.y-52-hh)
		draw_set_transform(origin*s,0,Vector2.ONE*s)
		var alpha:float=clampf(route.message_time*1.7,0,1)
		draw_rect(Rect2(0,0,ww,hh), Color(INK,INK.a*alpha))
		draw_rect(Rect2(0,0,2,hh),Color(AMBER,alpha))
		for i in range(lines.size()):
			_word(Vector2(18,27+i*25),lines[i],16,Color(PAPER,alpha))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _panel_wide() -> void:
	var w := 232.0
	draw_rect(Rect2(0,0,w,91), INK)
	draw_rect(Rect2(0,0,2,91),MINT)
	draw_rect(Rect2(2,0,w-2,1), Color("#53716d"))
	_word(Vector2(12,18),"WUGANG   /   FIELD LOG",11,MINT)
	var idx: int=mini(route.stage,3)
	var count_text := "%02d / 04" % route.stage
	_word(Vector2(166,18),count_text,11,MUTED,54,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(12,25),Vector2(220,25),Color("#344747"))
	_word(Vector2(12,49),route.STATIONS[idx] if route.stage<4 else "末班船已回音",21,PAPER)
	if route.stage<4 and is_instance_valid(route.player):
		_word(Vector2(145,48),"%d m" % int(round(route.distance_m)),14,PAPER,55,HORIZONTAL_ALIGNMENT_RIGHT)
		var v := Vector2(0,-1).rotated(route.bearing_rad)
		var anchor := Vector2(212,42)
		var side := v.orthogonal().normalized()
		draw_colored_polygon(PackedVector2Array([anchor+v*7.5,anchor-v*5+side*3.7,anchor-v*3.3,anchor-v*5-side*3.7]),AMBER)
	_word(Vector2(12,68),("末班潮音   ·   "+route.CODES[idx]) if route.stage<4 else "霧港通訊簿   ·   COMPLETE",12,MUTED)
	for i in range(4):
		var state_col := MINT if i<route.stage else (AMBER if i == route.stage else Color("#3b5153"))
		draw_rect(Rect2(12+i*53,80,48,2),state_col)

func _wrap(line: String, max_width: float, font_px: int) -> PackedStringArray:
	var lines:=PackedStringArray()
	var cur:=""
	for c in line:
		if cur!="" and F.get_string_size(cur+c,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x>max_width:
			lines.append(cur)
			cur=""
		cur+=c
	if cur!="":lines.append(cur)
	return lines
