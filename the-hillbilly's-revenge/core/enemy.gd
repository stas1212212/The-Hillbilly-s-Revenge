extends "res://core/actor.gd"

enum State { PATROL, CHASE, WINDUP, RECOVER }
var state := State.PATROL
var heavy: bool
var hp: int
var maximum: int
var target := Vector2.ZERO
var patrol := Vector2.ZERO
var reach: float

func _init(big: bool):
	heavy = big
	maximum = 112 if big else 48
	hp = maximum
	radius = 21 if big else 13
	reach = 85 if big else 58
	tint = Color("ff9957") if big else Color("f04a70")

func tick(dt: float, player):
	var offset: Vector2 = player.position - position
	var distance := offset.length()
	var motion := Vector2.ZERO
	match state:
		State.PATROL:
			if distance < 360 or hp < maximum or (patrol != Vector2.ZERO and cooldown <= 0):
				state = State.CHASE
			elif patrol == Vector2.ZERO:
				patrol = Vector2(576,324) + Vector2(randf_range(-100,100),randf_range(-90,90))
				cooldown = 6
			else:
				if position.distance_to(patrol) > 10:
					motion = position.direction_to(patrol) * 68
		State.CHASE:
			facing = offset.normalized()
			if distance < reach:
				state = State.WINDUP
				target = position + facing * reach * 0.68
				cooldown = 0.76 if heavy else 0.48
			else:
				motion = facing * (84 if heavy else 128)
		State.WINDUP:
			if cooldown <= 0:
				if target.distance_to(player.position) <= reach * 0.72:
					player.hit(26 if heavy else 12)
				state = State.RECOVER
				cooldown = 0.82
		State.RECOVER:
			if cooldown <= 0:
				state = State.CHASE
	step(dt, motion)

func _draw():
	if state == State.WINDUP:
		draw_circle(target-position, reach*0.72, Color(1,0.12,0.1,0.35))
		draw_arc(target-position, reach*0.72, 0, TAU, 32, tint, 2)
	super()
	draw_rect(Rect2(-20,-radius-10,40,4), Color.BLACK)
	draw_rect(Rect2(-20,-radius-10,40.0*hp/maximum,4), tint)
