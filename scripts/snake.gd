extends Node2D
class_name Snake

static func instantiate() -> Snake:
	return preload("res://scenes/snake.tscn").instantiate() as Snake

@export var id: int

var segment_pos: Array[Vector2]
var segment_angle: Array[float]

var dir_angle: float = 0
var turn_speed: float = 3.5
var speed: float = 65

# not the actual snake direction but the bound placement
var slide_mode := Vector2i.ZERO

var length: int = 80
const MAX_LENGTH: int = 200

var max_health: float = 100
var health: float
@export var healthbar: Healthbar

@onready var hit_timer: Timer = $HitTimer

var player_id: int
@export var input_mode: Global.InputMode

@onready var collider: Area2D = $Collider
var CollisionSegment: PackedScene = preload("res://scenes/snake_collision_segment.tscn")
var collision_segments: Array[CollisionShape2D]

@onready var attachment_root: Node = $AttachmentRoot
@onready var cupcake_spawner: CupcakeSpawner = get_tree().get_first_node_in_group("cupcake_spawner")

var ai: AI

signal death

var textures: Dictionary[StringName, Texture2D] = {
	"eyes": preload("res://graphics/snake_eyes.png")
}

var tongue_anim: Array[float] = [0, 0]

const HANDLE_PLACEMENT: Array[int] = [
	20, 40, 60, 80, 100, 120
]

func _ready() -> void:
	for i in range(MAX_LENGTH):
		var segment := CollisionSegment.instantiate()
		segment.disabled = i > length
		collision_segments.append(segment)
		collider.add_child(segment)
	
	health = max_health

func setup() -> void:
	if not Global.player_items.has(input_mode):
		return
	
	for item in Global.player_items[input_mode]:
		if item.handle == -1:
			continue
		
		var attachment: Attachment
		
		match item.id:
			0:
				attachment = AttachmentTurret.instantiate()
			1:
				attachment = AttachmentSaw.instantiate()
			2:
				attachment = AttachmentLaser.instantiate()
				attachment.snake_collider = collider
			3:
				attachment = AttachmentField.instantiate()
		
		attachment.snake = self
		attachment.placement = HANDLE_PLACEMENT[item.handle % 6]
		attachment.is_left_side = item.handle < 6
		
		if item.id == 1:
			call_deferred("saw_attachment_init", attachment)
		else:
			attachment.get_node("OutlineSprite").set_color(Global.PLAYER_COLORS[player_id])
		
		attachment_root.add_child(attachment)

func saw_attachment_init(attachment: AttachmentSaw) -> void:
	for segment in attachment.segments:
		segment.get_node("OutlineSprite").set_color(Global.PLAYER_COLORS[player_id])

func get_circle_radius(i: int) -> int:
	var t := float(i) / float(max(length - 1, 1))
	
	const SEG_A: float = 0.1
	const SEG_B: float = 0.3
	const SEG_C: float = 0.6
	
	var thickness: float
	if t < SEG_A:
		thickness = lerpf(1.0, 0.6, t / SEG_A)
	elif t < SEG_B:
		thickness = lerpf(0.8, 1.0, (t - SEG_A) / SEG_B)
	else:
		thickness = lerpf(1.0, 0.0, (t - SEG_A - SEG_B) / SEG_C)
	
	return clampi(roundi(lerpf(1.0, 6.0, thickness)), 1, 6)

func _draw() -> void:
	var tounge_start := Vector2(6, 0).rotated(dir_angle)
	
	var tounge_point_a := Vector2(8, 0).rotated(
		dir_angle + sin(tongue_anim[0]) * PI / 12
	)
	var tounge_point_b := Vector2(4, 0).rotated(
		dir_angle + sin(tongue_anim[1]) * PI / 4
	) + tounge_point_a
	
	for offset in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		draw_set_transform(offset)
		draw_line(tounge_start, tounge_point_a, Global.PLAYER_COLORS[player_id], 2)
		draw_line(tounge_point_a, tounge_point_b, Global.PLAYER_COLORS[player_id], 1)
	
	draw_set_transform(Vector2.ZERO)
	
	var i: int = 0
	for pos in segment_pos:
		var radius: int = get_circle_radius(i)
		draw_texture(Global.circle_outline_textures[radius], pos - global_position - Vector2(radius + 1, radius + 1), Global.PLAYER_COLORS[player_id])
		i += 1
	
	draw_line(tounge_start, tounge_point_a, Color.ORANGE_RED if hit_timer.is_stopped() else Color.WHITE, 2)
	draw_line(tounge_point_a, tounge_point_b, Color.ORANGE_RED if hit_timer.is_stopped() else Color.WHITE, 1)
	
	i = 0
	for pos in segment_pos:
		var radius: int = get_circle_radius(i)
		draw_texture(
			Global.circle_textures[radius] if hit_timer.is_stopped() else Global.circle_white_textures[radius], 
			pos - global_position - Vector2(radius, radius)
		)
		i += 1
	
	if hit_timer.is_stopped():
		draw_set_transform(Vector2.ZERO, dir_angle + PI / 2)
		draw_texture(textures.eyes, -Vector2(6, 6))
		draw_set_transform(Vector2.ZERO, 0)

func _physics_process(delta: float) -> void:
	if input_mode == Global.InputMode.KEYS:
		var input: float = Input.get_axis("turn_left", "turn_right")
		dir_angle += input * turn_speed * delta
	
	elif input_mode == Global.InputMode.MOUSE:
		var dot: float = Vector2.DOWN.rotated(dir_angle).dot(get_local_mouse_position().normalized())
		
		if abs(dot) > 0.05:
			var input: float = sign(dot)
			dir_angle += input * turn_speed * delta
	
	elif input_mode <= Global.InputMode.JOY4:
		#var input: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		var input_vector := Vector2(
			Input.get_joy_axis(input_mode, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(input_mode, JOY_AXIS_LEFT_Y)
		)
		
		if input_vector.length() > 0.2:
			var dot: float = Vector2.DOWN.rotated(dir_angle).dot(input_vector.normalized())
			
			if abs(dot) > 0.05:
				var input: float = sign(dot)
				dir_angle += input * turn_speed * delta
	
	elif ai:
		var dot: float = Vector2.DOWN.rotated(dir_angle).dot(ai.get_input_pos().normalized())
		
		if abs(dot) > 0.05:
			var input: float = sign(dot)
			dir_angle += input * turn_speed * delta
	
	var move_vector := Vector2.RIGHT.rotated(dir_angle)
	
	if slide_mode == Vector2i.ZERO:
		if   global_position.x > 233:  slide_mode = Vector2i.RIGHT
		elif global_position.x < -233: slide_mode = Vector2i.LEFT
		if   global_position.y > 128:  slide_mode = Vector2i.DOWN
		elif global_position.y < -128: slide_mode = Vector2i.UP
	
	if slide_mode == Vector2i.RIGHT:
		if global_position.y > 128:
			slide_mode = Vector2i.DOWN
			move_vector = Vector2.LEFT
			dir_angle = PI
		elif global_position.y < -128:
			slide_mode = Vector2i.UP
			move_vector = Vector2.LEFT
			dir_angle = PI
		else:
			if global_position.x > 233:
				move_vector.x = min(move_vector.x, 0)
				move_vector = move_vector.normalized()
				dir_angle = -PI / 2 if move_vector.y < 0 else PI / 2
			else:
				slide_mode = Vector2i.ZERO
	
	if slide_mode == Vector2i.LEFT:
		if global_position.y > 128:
			slide_mode = Vector2i.DOWN
			move_vector = Vector2.RIGHT
			dir_angle = 0
		elif global_position.y < -128:
			slide_mode = Vector2i.UP
			move_vector = Vector2.RIGHT
			dir_angle = 0
		else:
			if global_position.x < -233:
				move_vector.x = max(move_vector.x, 0)
				move_vector = move_vector.normalized()
				dir_angle = -PI / 2 if move_vector.y < 0 else PI / 2
			else:
				slide_mode = Vector2i.ZERO
	
	if slide_mode == Vector2i.DOWN:
		if global_position.x > 233:
			slide_mode = Vector2i.RIGHT
			move_vector = Vector2.UP
			dir_angle = -PI / 2
		elif global_position.x < -233:
			slide_mode = Vector2i.LEFT
			move_vector = Vector2.UP
			dir_angle = -PI / 2
		else:
			if global_position.y > 128:
				move_vector.y = min(move_vector.y, 0)
				move_vector = move_vector.normalized()
				dir_angle = PI if move_vector.x < 0 else 0.0
			else:
				slide_mode = Vector2i.ZERO
	
	if slide_mode == Vector2i.UP:
		if global_position.x > 233:
			slide_mode = Vector2i.RIGHT
			move_vector = Vector2.DOWN
			dir_angle = PI / 2
		elif global_position.x < -233:
			slide_mode = Vector2i.LEFT
			move_vector = Vector2.DOWN
			dir_angle = PI / 2
		else:
			if global_position.y < -128:
				move_vector.y = max(move_vector.y, 0)
				move_vector = move_vector.normalized()
				dir_angle = PI if move_vector.x < 0 else 0.0
			else:
				slide_mode = Vector2i.ZERO
	
	global_position += move_vector * speed * delta
	
	segment_pos.push_front(global_position)
	segment_angle.push_front(dir_angle)
	
	if segment_pos.size() > length:
		segment_pos.pop_back()
		segment_angle.pop_back()
	
	var i: int = 0
	for pos in segment_pos:
		collision_segments[i].global_position = pos
		i += 1
	
	tongue_anim[0] = fmod(tongue_anim[0] + 10 * delta, TAU)
	tongue_anim[1] = fmod(tongue_anim[1] + 30 * delta, TAU)
	
	queue_redraw()

func take_damage(amount: float) -> void:
	health -= amount
	
	if healthbar:
		healthbar.update_state(max_health, health, 1)
	
	hit_timer.start()
	
	if health <= 0:
		if not Global.round_ranking.has(player_id):
			Global.round_ranking.append(player_id)
		
		if not is_queued_for_deletion():
			death.emit()
			queue_free()

func _on_collider_body_entered(body: Node2D) -> void:
	if body is FireProjectile:
		if body.parent_snake == self:
			return
		
		take_damage(body.damage)
		body.queue_free()

func _on_cupcake_collect_area_entered(area: Area2D) -> void:
	if not area.is_in_group("cupcake"):
		return
	
	if length < MAX_LENGTH:
		for i in range(20):
			collision_segments[i + length].set_deferred("disabled", false)
		length += 20
	
	area.queue_free()
	cupcake_spawner.spawn_cupcake()
