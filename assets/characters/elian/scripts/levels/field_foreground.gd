extends MeshInstance2D
## Near bank of the road. A single mesh holds every cluster. Wind
## displaces only the upper vertices, so the roots stay in the soil.

# (centre, spread, height), intentionally leaving open stretches of path.
const BANK := [
	Vector3(-65, 143, 68), Vector3(172, 60, 46), Vector3(480, 96, 53),
	Vector3(837, 129, 63), Vector3(1144, 105, 65), Vector3(1448, 62, 39),
	Vector3(1670, 91, 54), Vector3(2078, 168, 68)
]
const ROOT := 728.0
const INK := Color("#170f0e")
const UMBER := Color("#59351b")
const HONEY := Color("#efac4c")

var _rng := RandomNumberGenerator.new()
var _vertices := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _ready() -> void:
	var wind := Shader.new()
	wind.code = """
		shader_type canvas_item;
		render_mode unshaded;
		void vertex() {
			float t = TIME * 1.85 - VERTEX.x * 0.018;
			float stem = clamp((728.0 - VERTEX.y) / 72.0, 0.0, 1.0);
			VERTEX.x += stem * stem * (5.0 * sin(t) + 1.6 * sin(2.7 * t));
		}
	"""
	var breeze := ShaderMaterial.new()
	breeze.shader = wind
	material = breeze
	_bake_bank()


func _process(_delta: float) -> void:
	# Follow the actual viewport transform, including camera smoothing and limits.
	var camera := get_viewport().get_camera_2d()
	if camera:
		position.x = (1000.0 - camera.get_screen_center_position().x) * 0.34


func _bake_bank() -> void:
	_rng.seed = 739
	for bank: Vector3 in BANK:
		for i in 14:
			var offset := _rng.randf_range(-1.0, 1.0)
			var size := bank.z * (1.0 - absf(offset) * 0.42)
			var root := Vector2(bank.x + bank.y * offset, ROOT)
			if i % 3 == 0:
				_ear(root, size * 0.88)
			for j in 4:
				_leaf(root, size * _rng.randf_range(0.38, 0.94))
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = _vertices
	buffers[Mesh.ARRAY_COLOR] = _colors
	buffers[Mesh.ARRAY_INDEX] = _indices
	var bank_mesh := ArrayMesh.new()
	bank_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, buffers)
	mesh = bank_mesh
	_vertices.clear()
	_colors.clear()
	_indices.clear()


func _strip(points: PackedVector2Array, shades: PackedColorArray) -> void:
	# Alternate left/right edges along each blade.
	var start := _vertices.size()
	_vertices.append_array(points)
	_colors.append_array(shades)
	for i in range(start + 2, _vertices.size()):
		_indices.append_array([i - 2, i - 1, i])


func _leaf(root: Vector2, height: float) -> void:
	var reach := height * _rng.randf_range(-1.05, 1.05)
	var tip := root + Vector2(reach, -height + absf(reach) * 0.34)
	var arc := root + Vector2(reach * 0.16, -height * _rng.randf_range(0.6, 1.1))
	var span := (tip - root).normalized().rotated(PI / 2.0) * height * 0.058
	var ridge := root.lerp(tip, 0.5).lerp(arc, 0.5)
	var bend := root.lerp(arc, 0.78).lerp(arc.lerp(tip, 0.78), 0.78)
	var base := INK.lerp(UMBER, _rng.randf_range(0.0, 0.44))
	var rim := base.lerp(HONEY, _rng.randf_range(0.12, 0.67))
	_strip([root - span * 0.4, root + span * 0.4, ridge - span, ridge + span,
			bend - span * 0.58, bend + span * 0.58, tip],
		[INK, INK, base, base, base, rim, rim])
	_strip([ridge + span, bend + span * 0.8, bend + span * 0.58, tip], [base, rim, rim, rim])


func _ear(root: Vector2, height: float) -> void:
	var axis := Vector2.UP.rotated(_rng.randf_range(-0.65, 0.56))
	var tip := root + axis * height
	var width := axis.rotated(PI / 2.0)
	_strip([root - width, root + width, tip - width, tip + width], [INK, INK, INK, UMBER])
	for i in 9:
		var p := tip - axis * i * 2.5
		var side := -1.0 if i % 2 else 1.0
		var wing := axis.rotated(side * 0.52)
		var point := p + wing * _rng.randf_range(8.0, 12.0)
		var edge := p + wing.rotated(side * 0.42) * 6.0
		var glow := HONEY if side > 0.0 else UMBER
		_strip([p, edge, p + axis * 4.0, point, point + wing * 4.0],
			[INK, INK, UMBER, glow, Color(glow, 0.3)])
