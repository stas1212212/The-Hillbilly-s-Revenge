extends CharacterBody2D

const FIELD = Rect2(26, 86, 1100, 498)
var facing := Vector2.RIGHT
var cooldown := 0.0
var flash := 0.0
var swing := 0.0
var radius := 16.0
var tint := Color("66f1da")

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	var hitbox := CollisionShape2D.new()
	hitbox.shape = CircleShape2D.new()
	hitbox.shape.radius = radius
	add_child(hitbox)

func step(delta: float, motion: Vector2):
	cooldown = maxf(0, cooldown - delta)
	flash = maxf(0, flash - delta)
	swing = maxf(0, swing - delta)
	velocity = motion
	move_and_slide()
	position = position.clamp(FIELD.position, FIELD.end)
	queue_redraw()

func _draw():
	draw_circle(Vector2.ZERO, radius + 3, Color("100e1e"))
	draw_circle(Vector2.ZERO, radius, Color.WHITE if flash > 0 else tint)
	draw_line(Vector2.ZERO, facing * radius, Color("161327"), 5)
