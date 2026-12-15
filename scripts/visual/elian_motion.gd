extends RefCounted
## Full-body cels. The horizontal distance of a cycle comes from the stance
## curve in tools/elian/poses.cjs, measured before the actor's uniform scale.

const TILE := Vector2i(384, 320)
const FOOT_ROW := 304.0
const COLUMNS := 6
const STRIDE := {&"walk": 210.0, &"run": 255.0}
const SHEETS := {
	&"idle": [48, 24.0], &"walk": [42, 58.75], &"run": [36, 60.0],
	&"jump": [24, 58.0], &"fall": [24, 58.0], &"land": [12, 60.0],
	&"attack_1": [18, 68.0], &"attack_2": [18, 60.0], &"attack_3": [18, 54.0],
	&"brake": [12, 60.0], &"hurt": [18, 64.0], &"death": [30, 42.0],
}

var sprite: AnimatedSprite2D
var phase := 0.0


func install(target: AnimatedSprite2D) -> bool:
	var frames := _load_sheets("res://assets/characters/hero/motion_gothic/", ".svg")
	if frames == null:
		frames = _load_sheets("res://assets/characters/hero/motion/", ".png")
	if frames == null:
		return false
	sprite = target
	sprite.sprite_frames = frames
	sprite.offset = Vector2(0.0, TILE.y * 0.5 - FOOT_ROW)
	sprite.play(&"idle")
	return true


func _load_sheets(directory: String, extension: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for key: StringName in SHEETS:
		var source := directory + String(key) + extension
		if not ResourceLoader.exists(source):
			return null
		var texture := load(source) as Texture2D
		var count: int = SHEETS[key][0]
		var rows := ceili(float(count) / COLUMNS)
		if texture == null or texture.get_size() != Vector2(COLUMNS * TILE.x, rows * TILE.y):
			push_warning("Invalid Elian sheet: " + source)
			return null
		frames.add_animation(key)
		frames.set_animation_speed(key, SHEETS[key][1])
		frames.set_animation_loop(key, key == &"idle" or STRIDE.has(key))
		for i in count:
			var tile := AtlasTexture.new()
			tile.atlas = texture
			var cell := Vector2i(i % COLUMNS, floori(float(i) / COLUMNS))
			tile.region = Rect2(cell * TILE, TILE)
			tile.filter_clip = true
			frames.add_frame(key, tile)
	return frames


func update(state: StringName, travel: float, vertical: float, takeoff_speed: float) -> void:
	var previous := sprite.animation
	# Moving landings go straight to a planted foot. A stationary landing
	# takes up the impact, but never locks input or delays a second jump.
	if state == &"idle":
		if previous == &"fall":
			state = &"land"
		elif previous == &"run":
			state = &"brake"
		elif previous in [&"brake", &"land"] and sprite.is_playing():
			state = previous
	if state != previous:
		sprite.play(state)

	if STRIDE.has(state):
		if not STRIDE.has(previous):
			phase = 0.0
		else:
			phase = fposmod(phase + absf(travel) / (STRIDE[state] * sprite.scale.x), 1.0)
		_seek(phase)
	elif state == &"jump" or state == &"fall":
		var speed := clampf(absf(vertical) / maxf(1.0, absf(takeoff_speed)), 0.0, 1.0)
		_seek(1.0 - speed if state == &"jump" else speed)


func _seek(fraction: float) -> void:
	# Disable automatic time-based advance for poses sampled from physics.
	sprite.pause()
	var count := sprite.sprite_frames.get_frame_count(sprite.animation)
	var cursor := minf(count - 0.001, fraction * count)
	sprite.set_frame_and_progress(floori(cursor), fposmod(cursor, 1.0))
