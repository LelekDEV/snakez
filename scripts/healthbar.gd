extends Node2D
class_name Healthbar

var max_health: float
var health: float

# TODO: better health init
var state_health: float = 100

var shake_val: float = 0
var origin_pos: Vector2

@export var player_id: int

func _ready() -> void:
	SignalBus.start_round.connect(update_state.bind(100, 100, 0))
	origin_pos = Vector2(global_position)

func _draw() -> void:
	var width: float = health / max_health * 120
	var white_width: float = state_health / max_health * 120
	
	draw_rect(Rect2(-1, -1, 122, 18), Global.PLAYER_COLORS[player_id])
	draw_rect(Rect2(15, 17, 90, 3), Global.PLAYER_COLORS[player_id])
	
	draw_rect(Rect2(0, 0, 120, 16), Color("#222"))
	
	draw_rect(Rect2(0, 0, white_width, 16), Color.WHITE)
	draw_rect(Rect2(0, 0, width, 16), Color.LAWN_GREEN)
	draw_rect(Rect2(0, 15, width, 1), Color.from_hsv(0.271, 1.0, 0.848, 1.0))

func _physics_process(delta: float) -> void:
	state_health = Global.fixed_lerp(state_health, health, 0.2)
	queue_redraw()
	
	# NOTE: technically not framerate consistent
	# but I think shake should be implemented this way
	shake_val = max(shake_val - delta * 3, 0)
	global_position = origin_pos + Vector2(shake_val, 0).rotated(randf_range(0, TAU))

func update_state(max_health_: float, health_: float, shake_val_: float) -> void:
	max_health = max_health_
	health = max(health_, 0)
	shake_val = shake_val_
