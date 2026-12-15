extends SceneTree
## godot --headless --fixed-fps 60 --script tests/peaceful.gd

const LEVEL := "res://scenes/field_prologue.tscn"
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	if change_scene_to_file(LEVEL) != OK:
		quit(1)
		return
	await scene_changed
	await _ticks(4)
	var field = current_scene
	var hero := field.get_node("Hero") as CharacterBody2D
	var start := hero.position
	_check(not field.combat_enabled and field.get_node("Enemies").get_child_count() == 0,
		"No enemy encounters on the road")
	_check(field.gate_shape == null and field.enemy_label == null and field.hp_fill == null,
		"No gate or combat HUD")
	_check(not field.hint.text.contains("удар"), "No combat instructions")
	_check(field.get_children().all(func(child): return not child is Area2D),
		"No health pickups on the peaceful route")

	_key(KEY_D, true)
	await _ticks(320)
	_check(field.hint.modulate.a < 0.01 and not field.finished, "Opening hints fade before arrival")
	await _ticks(90)
	_key(KEY_D, false)
	await _ticks(3)
	_check(hero.position.x >= field.EXIT_X and field.finished, "Reach the village without fighting")
	_check(hero.health == hero.max_health, "Walk through safely")
	_check(field.hint.modulate.a == 1.0 and field.hint.text.contains("Esc"), "Arrival offers replay and menu")
	_key(KEY_A, true)
	await _ticks(60)
	_key(KEY_A, false)
	_check(not field.finished, "Walking back leaves the village")
	_key(KEY_D, true)
	await _ticks(65)
	_key(KEY_D, false)
	_check(field.finished, "Arrival works on a second visit")

	_key(KEY_R, true)
	_key(KEY_R, false)
	await _ticks(10)
	_check(current_scene != null and current_scene.scene_file_path == LEVEL and
		not current_scene.finished and current_scene.get_node("Hero").position.is_equal_approx(start),
		"Replay returns to the start")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _ticks(10)
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn",
		"Escape returns to menu")

	var legacy = load(LEVEL).instantiate()
	legacy.combat_enabled = true
	root.add_child(legacy)
	_check(legacy.get_node("Enemies").get_child_count() == 4 and legacy.gate_shape != null
		and legacy.enemy_label != null, "Optional combat mode remains available")
	legacy.queue_free()
	await process_frame
	print("Peaceful road: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
