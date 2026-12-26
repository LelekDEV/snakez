extends Sprite2D
class_name OutlineSprite

@export var ref_sprite: Sprite2D

func _ready() -> void:
	call_deferred("sync_init")

func sync_init() -> void:
	texture = ref_sprite.texture
	
	scale = ref_sprite.scale
	
	hframes = ref_sprite.hframes
	vframes = ref_sprite.vframes

func _physics_process(_delta: float) -> void:
	# NOTE: If needed, sync more properties
	global_position = ref_sprite.global_position
	global_rotation = ref_sprite.global_rotation
	
	frame_coords = ref_sprite.frame_coords
	
	visible = ref_sprite.visible

func set_color(color: Color) -> void:
	material.set_shader_parameter("outline_color", color)
