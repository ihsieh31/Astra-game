extends Node
## Private facial motion clock. No animation nodes, render pass, AI, audio,
## locomotion input or use of the world's procedural random stream.
const SHAPES:= [&"left_blink_half",&"left_blink_closed",&"right_blink_half",&"right_blink_closed"]
const EXIT_DISTANCE_SQ := 5.40 * 5.40
const ENTER_DISTANCE_SQ := 4.95 * 4.95
var portrait:MeshInstance3D
var _indices:=PackedInt32Array()
var _last:=Vector4.ZERO
var _near:=false
var _elapsed:=0.
var _until:=1.9
var _half_cycle:=Vector3(.084,.045,.132)
var _eye_delay:=.009
var _rng:=RandomNumberGenerator.new()

func _init(mesh_node:MeshInstance3D)->void:
	portrait=mesh_node
	name="CourierBlink"
	_rng.seed=0x7bc29
	for key:StringName in SHAPES:
		var i:=portrait.find_blend_shape_by_name(key)
		if i<0:
			_indices.clear()
			set_process(false)
			return
		_indices.append(i)

func _process(delta:float)->void:
	var camera:=portrait.get_viewport().get_camera_3d()
	if not camera:
		_clear()
		return
	var distance:=portrait.global_position.distance_squared_to(camera.global_position)
	var near:=distance< (EXIT_DISTANCE_SQ if _near else ENTER_DISTANCE_SQ)
	_near=near
	if not near:
		_clear()
		_until=minf(_until,.90)
		return
	_until-=delta
	if _until>0 and _elapsed==0.:
		return
	_elapsed+=delta
	var left:=maxf(_eye_delay,0.)
	var right:=maxf(-_eye_delay,0.)
	apply_closure(Vector2(curve(_elapsed-left,_half_cycle),curve(_elapsed-right,_half_cycle)))
	if _elapsed> _half_cycle.x + _half_cycle.y + _half_cycle.z + absf(_eye_delay):
		_elapsed=0.
		_half_cycle=Vector3(_rng.randf_range(.069,.098),_rng.randf_range(.031,.047),_rng.randf_range(.112,.170))
		_eye_delay=_rng.randf_range(-.013,.013)
		_until=_rng.randf_range(2.6,5.7)
		if _rng.randf()<.097:
			_until=.29

static func curve(t:float,envelope:Vector3)->float:
	if t<=0.:return 0.
	if t<envelope.x:
		var travel:=t/envelope.x
		return smoothstep(.0,1.,travel)
	t-=envelope.x
	if t<envelope.y:return 1.
	return 1.-smoothstep(.0,1.,(t-envelope.y)/envelope.z)

func apply_closure(blink:Vector2)->void:
	if _indices.size()!=4:return
	var m:=blink.clamp(Vector2.ZERO,Vector2.ONE)*2.
	var weights:=Vector4(1.-absf(m.x-1.),maxf(0.,m.x-1.),1.-absf(m.y-1.),maxf(0.,m.y-1.))
	for i in 4:
		if not is_equal_approx(weights[i],_last[i]):
			portrait.set_blend_shape_value(_indices[i],weights[i])
	_last=weights

func _clear()->void:
	if _last!=Vector4.ZERO:apply_closure(Vector2.ZERO)
	_elapsed=0.
