extends SceneTree
## Requires a graphical renderer. Run godot --fixed-fps 60 --script tests/scenery.gd

const SIZE := Vector2i(1280, 720)
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Scenery requires rendered frames. Run without --headless.")
		quit(2)
		return
	# The project's display may be scaled by the desktop. Match one world unit
	# to one pixel in a separate viewport, using the actual field background.
	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var field := preload("res://scenes/field_prologue.tscn").instantiate()
	var backdrop := field.get_node("Background") as Sprite2D
	field.remove_child(backdrop)
	field.free()
	view.add_child(backdrop)
	backdrop.set_process(false)
	backdrop.set_physics_process(false)
	# Isolate the painted scenery from drifting particles and wind in the grass.
	for child in backdrop.get_children():
		if child is CanvasItem:
			child.hide()
	var camera := Camera2D.new()
	view.add_child(camera)
	camera.make_current()
	var shots := {}
	for x in [32, 144, 464, 688]:
		camera.position = Vector2(x + SIZE.x / 2, SIZE.y / 2)
		camera.force_update_scroll()
		backdrop._process(0.0) # Refresh the camera uniforms with a frozen clock.
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		if image == null or image.get_size() != SIZE or camera.get_screen_center_position() != camera.position:
			push_error("Unable to capture a pixel-aligned viewport")
			quit(2)
			return
		shots[x] = image
	# These rectangles are in world coordinates, not screen coordinates.
	_compare("barn", Rect2i(164, 284, 137, 181), shots, 32, 144)
	_compare("mill", Rect2i(712, 130, 90, 112), shots, 32, 464)
	_compare("fence", Rect2i(1120, 498, 117, 104), shots, 32, 464)
	_compare("chickens", Rect2i(1415, 565, 204, 71), shots, 464, 688)
	_compare("village", Rect2i(1370, 274, 215, 51), shots, 464, 688)
	_compare("tower", Rect2i(1642, 139, 63, 124), shots, 464, 688)
	_compare("road", Rect2i(920, 649, 302, 30), shots, 32, 688)
	_compare("distant sky", Rect2i(1060, 40, 210, 67), shots, 32, 688, true)
	print("Scenery failures: ", failures)
	quit(1 if failures else 0)


func _compare(label: String, area: Rect2i, shots: Dictionary, left: int, right: int, moving := false) -> void:
	var a: Image = shots[left]
	var b: Image = shots[right]
	var error := 0.0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var delta := a.get_pixel(x - left, y) - b.get_pixel(x - right, y)
			error += absf(delta.r) + absf(delta.g) + absf(delta.b)
	# Mean absolute channel error in 8-bit units tolerates raster rounding.
	error *= 255.0 / (3 * area.get_area())
	print("%s: %.3f" % [label, error])
	if (moving and error < 1.0) or (not moving and error > 0.5):
		failures += 1
		push_error("%s should %s" % [label, "show parallax" if moving else "stay fixed in world space"])
