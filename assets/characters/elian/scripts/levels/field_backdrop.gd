extends Sprite2D
## The far plate and the road share the same panorama. The bank, wind-
## blown pollen and passing birds have their own depths in front of it.

const VALLEY := preload("res://assets/shaders/valley.gdshader")
const BANK := preload("res://scripts/levels/field_foreground.gd")
const PLATE_SCALE := 0.975
const FAR_TRAVEL := 0.38
const SUNSET := Color(1.0, 0.8, 0.38)
const BIRDS := [Vector2(-64, 11), Vector2(-36, 23), Vector2.ZERO,
	Vector2(17, 12), Vector2(44, 22), Vector2(63, 16)]
var _sky := ShaderMaterial.new()
var _time := 0.0
var _origin := Vector2.ZERO
var _camera_x := 1000.0
var _air := Node2D.new()
var _step_dust: Array[Vector4] = []
var _mist := GradientTexture2D.new()
@onready var _hero := get_node_or_null("../Hero") as CharacterBody2D
@onready var _sprite := get_node_or_null("../Hero/AnimatedSprite2D") as AnimatedSprite2D
var _descending := false
var _step := -1


func _ready() -> void:
	_sky.shader = VALLEY
	_sky.set_shader_parameter("canvas_scale", scale.x)
	_sky.set_shader_parameter("canvas_origin", position)
	_sky.set_shader_parameter("valley_scale", PLATE_SCALE)
	material = _sky

	_air.name = "SwallowsAndPollen"
	_air.top_level = true
	_air.draw.connect(_draw_air)
	add_child(_air)
	var grass := BANK.new()
	grass.name = "Roadside"
	grass.top_level = true
	grass.z_index = 4
	add_child(grass)
	_mist.fill = GradientTexture2D.FILL_RADIAL
	_mist.fill_from = Vector2(0.5, 0.5)
	_mist.fill_to = Vector2(0.5, 1.0)
	_mist.gradient = Gradient.new()
	_mist.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_2d()
	if camera:
		_camera_x = camera.get_screen_center_position().x
	var x := 1000.0 - texture.get_width() * PLATE_SCALE * 0.5
	x += (_camera_x - 1000.0) * (1.0 - FAR_TRAVEL)
	_origin = Vector2(x, 629.0 - 739.0 * PLATE_SCALE)
	_sky.set_shader_parameter("valley_origin", _origin)
	_sky.set_shader_parameter("clock_s", _time)
	while not _step_dust.is_empty() and _time - _step_dust.front().y >= 0.45:
		_step_dust.pop_front()
	_air.queue_redraw()


func _draw_air() -> void:
	var flight := Vector2(821.0 + fposmod(23.0 + 26.0 * _time, 880.0), 188.0)
	for i in BIRDS.size():
		var center: Vector2 = _origin + (flight + BIRDS[i]) * PLATE_SCALE
		center.y += 12.0 * sin(_time * 0.85 - i * 0.4)
		var beat := sin(_time * 9.8 + i * 1.2)
		var wing := Vector2(7.2, -5.0 * beat)
		var fade := smoothstep(770.0, 890.0, flight.x + BIRDS[i].x) * (1.0 - smoothstep(1530.0, 1620.0, flight.x + BIRDS[i].x))
		var silhouette := Color(0.17, 0.12, 0.14, 0.8 * fade)
		for side in [-1, 1]:
			var tip := center + wing * Vector2(side, 1)
			var bow := center.lerp(tip, 0.52) + Vector2(0, -1.9)
			_air.draw_polyline_colors([center, bow, tip], [silhouette, silhouette, Color(silhouette, 0.3 * fade)], 1.5, true)

	for i in 65:
		var phase := i * 62.87 + _time
		var x := fposmod(i * 392.1 + _time * (8 + i % 10), 2520.0) - 260.0
		var y := 508.0 - fposmod(i * 52.0, 280.0) + 21.0 * sin(phase)
		var center := Vector2(x + (_camera_x - 1000.0) * 0.25, y)
		var intensity := pow(maxf(0.0, sin(phase * 0.85 + i)), 2.0)
		_air.draw_circle(center, 3.5, Color(SUNSET, 0.12 * intensity))
		_air.draw_circle(center, 1.25, Color(1, 0.92, 0.65, 0.92 * intensity))

	for puff in _step_dust:
		var age := (_time - puff.y) / 0.45
		var center := Vector2(puff.x + puff.z * (13.0 + 37.0 * age), puff.w - 3.0 - 16.0 * age)
		var size := Vector2(46.0, 27.0) * (0.5 + age)
		_air.draw_texture_rect(_mist, Rect2(center - size * 0.5, size), false,
				Color(1.0, 0.79, 0.48, 0.58 * (1.0 - age)))


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_hero) or not is_instance_valid(_sprite):
		return
	if not _hero.is_on_floor():
		_descending = _hero.velocity.y > 0
		_step = -1
		return
	var foot := _sprite.global_position
	if _descending:
		for side in [-1, 1]:
			_step_dust.append(Vector4(foot.x, _time, side, foot.y))
	_descending = false
	if _sprite.animation != &"run":
		_step = -1
		return
	# Toe-off at one third of each full stride, once per foot.
	var frames := _sprite.sprite_frames.get_frame_count(&"run")
	var half := 2.0 * _sprite.frame / frames
	var step := floori(half)
	if step != _step and half - step >= 0.65:
		_step_dust.append(Vector4(foot.x, _time, -signf(_hero.velocity.x), foot.y))
		_step = step
