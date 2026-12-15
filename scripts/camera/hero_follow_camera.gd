extends Camera2D
## Side-scrolling camera. The scene sets drag, smoothing and optional look-ahead.
## Camera2D's level limits keep the view inside the painted background.

@export var look_ahead_distance: float = 130.0
@export var look_ahead_response: float = 4.0
@export var movement_deadzone: float = 12.0

@onready var hero: CharacterBody2D = get_parent() as CharacterBody2D

var target_look_ahead: float = 0.0

func _ready() -> void:
    # With drag margins the camera waits for the actor to cross the margin.
    # Nothing keeps panning after the player releases the direction key.
    set_physics_process(look_ahead_distance > 0.0)
    make_current()
    # Clamp the first frame to the edge of the level.
    reset_smoothing()
    force_update_scroll()

func _physics_process(delta: float) -> void:
    if hero == null:
        return

    if hero.velocity.x > movement_deadzone:
        target_look_ahead = look_ahead_distance
    elif hero.velocity.x < -movement_deadzone:
        target_look_ahead = -look_ahead_distance

    # Exponential smoothing behaves consistently at different frame rates.
    var amount: float = 1.0 - exp(-look_ahead_response * delta)
    position.x = lerpf(position.x, target_look_ahead, amount)
