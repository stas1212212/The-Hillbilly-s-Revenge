extends "res://core/actor.gd"

var stats := preload("res://core/hero.gd").new()
var dash := 0.0
var dash_dir := Vector2.ZERO
var immunity := 0.0
var aim := Vector2.RIGHT

func tick(dt: float, foes: Array):
	var direction := Input.get_vector("left", "right", "up", "down")
	immunity = maxf(0, immunity - dt)
	dash = maxf(0, dash - dt)
	stats.energy = minf(100, stats.energy + dt * 19)
	if direction != Vector2.ZERO:
		facing = direction
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		facing = position.direction_to(get_global_mouse_position())
		if facing == Vector2.ZERO:
			facing = Vector2.RIGHT
	if Input.is_action_just_pressed("dash") and dash <= 0 and stats.energy >= 32:
		stats.energy -= 32
		dash_dir = direction if direction != Vector2.ZERO else facing
		dash = 0.16
		immunity = 0.24
	step(dt, dash_dir * 590 if dash > 0 else direction * 208)
	if Input.is_action_pressed("strike") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		strike(foes)

func strike(foes: Array):
	if cooldown > 0 or dash > 0 or stats.energy < 7:
		return
	stats.energy -= 7
	cooldown = 0.34
	swing = 0.16
	aim = facing
	for foe in foes:
		var offset = foe.position - position
		if offset.length() <= 84 + foe.radius and aim.dot(offset.normalized()) >= cos(1.2):
			foe.hp -= stats.power
			foe.flash = 0.12

func hit(amount: int):
	if immunity <= 0:
		stats.hurt(amount)
		immunity = 0.55
		flash = 0.16

func _draw():
	super()
	if immunity > 0 or stats.shield > 0:
		draw_arc(Vector2.ZERO, 22, 0, TAU, 36, Color.SKY_BLUE, 2)
	if swing > 0:
		draw_arc(Vector2.ZERO, 84, aim.angle()-1.2, aim.angle()+1.2, 30, tint, 5)
