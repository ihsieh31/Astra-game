extends Node3D
## Rain drift and impact quads are GPU-animated from deterministic seeds.
## One MultiMesh draw each, with no per-drop scene nodes, collision, or CPU updates.

const RAIN_SHADER := preload("res://weather/rainfall.gdshader")
const RIPPLE_SHADER := preload("res://weather/ripples.gdshader")
const RAIN_LOOP := preload("res://weather/harbor_rain.ogg")

const ROOF_MAP := preload("res://weather/roof_height.png")
const ATLAS := Rect2(-48,-152,144,204)
const HEIGHT_LIMIT := 20.0

@export_range(0.0, 1.0, 0.01) var rain_intensity := 0.71:
	set(value):
		rain_intensity = clampf(value, 0.0, 1.0)
		_update_weather()

@export_range(0.0, 1.0, 0.01) var ambient_audio_gain := 0.62:
	set(value):
		ambient_audio_gain = clampf(value, 0.0, 1.0)
		_update_weather()

## Mark a little above the collision plane; keep in sync if the road crown changes.
@export var ripple_surface_height: float = 0.013
## South end of the exposed central lane, before the return-yard wall.
@export var road_end_z: float = 46.7

var _rain: MultiMeshInstance3D
var _ripples: MultiMeshInstance3D
var _rain_material: ShaderMaterial
var _ripple_material: ShaderMaterial
var _audio: AudioStreamPlayer

var _roof_data: Image
var _listener: Node3D
var _sample_in := 0.0
var _shelter := 0.0
var _target := 0.0

func _ready() -> void:
	_rain_material = ShaderMaterial.new()
	_rain_material.shader = RAIN_SHADER
	_rain_material.render_priority = 1
	_rain_material.set_shader_parameter("roof_heights", ROOF_MAP)
	_rain_material.set_shader_parameter("atlas_bounds", Vector4(ATLAS.position.x, ATLAS.position.y, ATLAS.size.x, ATLAS.size.y))
	_rain_material.set_shader_parameter("atlas_height", HEIGHT_LIMIT)
	_roof_data = ROOF_MAP.get_image()
	_ripple_material = ShaderMaterial.new()
	_ripple_material.shader = RIPPLE_SHADER
	_ripple_material.set_shader_parameter("road_y", ripple_surface_height)
	_ripple_material.set_shader_parameter("road_end", road_end_z)
	_rain = _build_field(&"RainStreaks", _rain_material, 2200, 9431)
	_ripples = _build_field(&"WetRoadImpacts", _ripple_material, 1350, 4161)
	_audio = AudioStreamPlayer.new()
	_audio.name = &"HarborRainLoop"
	var loop := RAIN_LOOP.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	_audio.stream = loop
	add_child(_audio)
	_update_weather()
	if AudioServer.get_driver_name() != "Dummy":
		_audio.play()

# Use the actor's ear, not the orbit camera: panning should never turn the
# storm off. Sample a small neighbourhood for partial shelter at thresholds.
func roof_height_at(xz: Vector2) -> float:
	if not _roof_data or not ATLAS.has_point(xz): return 0.0
	var uv := (xz - ATLAS.position) / ATLAS.size
	var pixel := Vector2i(uv * Vector2(_roof_data.get_size()))
	return _roof_data.get_pixelv(pixel).r * HEIGHT_LIMIT

func shelter_at(ear: Vector3) -> float:
	var xz := Vector2(ear.x, ear.z)
	var shelter := 0.0
	for offset: Vector2 in [Vector2.ZERO, Vector2(.85,0), Vector2(-.85,0), Vector2(0,.85), Vector2(0,-.85), Vector2(1.5,1.5), Vector2(-1.5,-1.5), Vector2(1.5,-1.5), Vector2(-1.5,1.5)]:
		var weight := .20 if offset==Vector2.ZERO else .10
		shelter += weight*smoothstep(.06,.36,roof_height_at(xz + offset)-ear.y)
	return clampf(shelter,0.0,1.0)

func _physics_process(delta: float) -> void:
	_sample_in -= delta
	if _sample_in <= 0.0:
		_sample_in = .10
		if not is_instance_valid(_listener): _listener = get_tree().get_first_node_in_group(&"player") as Node3D
		if _listener: _target = shelter_at(_listener.global_position + Vector3.UP * 1.58)
	if absf(_shelter - _target) > .0001:
		_shelter = lerpf(_shelter, _target, 1.0-exp(-delta*3.8))
		_mix_rain()

func set_rain_intensity(amount: float) -> void:
	rain_intensity = amount

func _update_weather() -> void:
	if _rain_material == null:
		return
	_rain_material.set_shader_parameter("intensity", rain_intensity)
	_ripple_material.set_shader_parameter("intensity", rain_intensity)
	RenderingServer.global_shader_parameter_set(&"harbor_rain_amount", rain_intensity)
	if is_instance_valid(_rain):
		_rain.visible = rain_intensity > 0.002
		_ripples.visible = rain_intensity > 0.002
	_mix_rain()

func _mix_rain() -> void:
	if is_instance_valid(_audio):
		_audio.volume_db = linear_to_db(maxf(0.0001, ambient_audio_gain * (0.13 + rain_intensity * 0.87))) - _shelter*7.0

func _build_field(label: StringName, material: ShaderMaterial, count: int, seed_value: int) -> MultiMeshInstance3D:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = count
	mesh.custom_aabb = AABB(Vector3(-67.0, -3.0, -173.0), Vector3(186.0, 35.0, 244.0))
	for index in range(count):
		mesh.set_instance_transform(index, Transform3D.IDENTITY)
		mesh.set_instance_custom_data(index, Color(random.randf(), random.randf(), random.randf(), random.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance
