extends SceneTree
## After importing the project: godot --headless --fixed-fps 60 --script tests/hero_motion.gd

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


func _check_cycle(art: AnimatedSprite2D, state: StringName) -> void:
	var frames := art.sprite_frames
	_check(art.animation == state, "Expected %s, got %s" % [state, art.animation])
	_check(frames.get_animation_loop(state), "%s should loop" % state)
	var seen := {}
	for i in 32:
		await physics_frame
		if art.animation == state:
			seen[art.frame] = true
	_check(seen.size() > 5, "%s only displayed %d distinct frames" % [state, seen.size()])


func _run() -> void:
	if change_scene_to_file("res://scenes/field_prologue.tscn") != OK:
		quit(1)
		return
	await scene_changed
	# Keep the real field physics but prevent a random hit during a gait cycle.
	current_scene.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var hero := current_scene.get_node("Hero") as CharacterBody2D
	var art := hero.get_node("AnimatedSprite2D") as AnimatedSprite2D
	await _ticks(6)
	_check(hero.is_on_floor() and art.animation == &"idle", "Spawn into idle")
	_check(art.sprite_frames.get_frame_count(&"walk") == 42, "Full walk sheet")
	_check(art.sprite_frames.get_frame_count(&"run") == 36, "Full sprint sheet")
	_check(art.offset.y == -144.0, "Foot row anchored on the road")
	var origin := hero.position

	_key(KEY_A, true)
	await _ticks(4)
	await _check_cycle(art, &"walk")
	var walk_speed := absf(hero.velocity.x)
	_check(hero.position.x < origin.x and art.flip_h, "Walk and face left")

	var walk_phase := (art.frame + art.frame_progress) / 42.0
	_key(KEY_SHIFT, true)
	await _ticks(1)
	var run_phase := (art.frame + art.frame_progress) / 36.0
	_check(absf(fposmod(run_phase - walk_phase, 1.0) - 1.0 / 36.0) < 0.001,
		"Shift preserves the support leg and advances one sprint frame")
	await _ticks(3)
	await _check_cycle(art, &"run")
	_check(hero.velocity.x < -walk_speed and art.flip_h, "Shift speeds up leftward motion")
	_key(KEY_A, false)
	_key(KEY_D, true)
	await _ticks(4)
	_check(hero.velocity.x > walk_speed and not art.flip_h and art.animation == &"run", "Turn in sprint")
	_key(KEY_SHIFT, false)
	await _ticks(4)
	_check(art.animation == &"walk" and is_equal_approx(hero.velocity.x, walk_speed), "Run to walk")

	_key(KEY_W, true)
	await _ticks(4)
	_key(KEY_W, false)
	_check(art.animation == &"jump" and hero.velocity.y < 0.0, "Takeoff")
	await _ticks(28)
	_check(art.animation == &"fall" and hero.velocity.y > 0.0, "Descending")
	await _ticks(28)
	_check(hero.is_on_floor() and art.animation == &"walk", "Resume walking on landing")
	_check(absf(hero.position.y - origin.y) < 0.5, "Return to the original ground height")
	_key(KEY_D, false)
	await _ticks(12)
	_check(art.animation == &"idle" and is_zero_approx(hero.velocity.x), "Stop and idle")

	_key(KEY_W, true)
	await _ticks(3)
	_key(KEY_W, false)
	await _ticks(50)
	_check(art.animation == &"land", "Jump in place absorbs the landing")
	await _ticks(14)
	_check(art.animation == &"idle" and art.is_playing(), "Idle after landing")
	_key(KEY_SHIFT, true)
	_key(KEY_D, true)
	await _ticks(16)
	_key(KEY_D, false)
	await _ticks(3)
	_check(art.animation == &"brake" and is_zero_approx(hero.velocity.x), "Coat settles without sliding")
	_key(KEY_SHIFT, false)
	_key(KEY_D, true)
	await _ticks(3)
	_check(art.animation == &"walk", "New input interrupts stop animation")
	_key(KEY_D, false)
	_key(KEY_F, true)
	_key(KEY_F, false)
	_key(KEY_D, true)
	await _ticks(6)
	_check(hero.get_node("DemonFormVisual").active and art.animation == &"walk", "Spectral walk")
	_key(KEY_J, true)
	await _ticks(3)
	_key(KEY_J, false)
	_check(art.animation == &"attack_1", "Attack overrides walk")
	hero.receive_hit(1, Vector2.ZERO)
	await _ticks(3)
	_check(art.animation == &"hurt", "Hurt interrupts attack")
	await _ticks(20)
	_check(art.animation == &"walk", "Resume walking after hit")
	_key(KEY_D, false)
	await _ticks(22)
	hero.receive_hit(999, Vector2.ZERO)
	await _ticks(4)
	_check(art.animation == &"death" and hero.is_dead(), "Death overrides idle")

	await _ticks(52)
	_check(art.frame == 29 and not art.is_playing(), "Final pose holds")
	print("Hero motion: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
