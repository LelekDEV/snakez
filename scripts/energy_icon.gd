@tool
extends Control
class_name EnergyIcon

var sprite_anim: float = 0
var label_anim: float = 0
var shake_val: float = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label

func _process(delta: float) -> void:
	sprite_anim = fmod(sprite_anim + 5 * delta, TAU)
	sprite.scale = Vector2(
		sin(sprite_anim) * 0.15 + 1,
		cos(sprite_anim) * 0.15 + 1
	)
	
	label_anim = fmod(label_anim + 10 * delta, TAU)
	label.offset_transform_position = Vector2(6, sin(label_anim) + 5)
	label.offset_top = 0
	
	shake_val = max(shake_val - delta * 3, 0)
	label.offset_transform_position += Vector2(shake_val * 2, 0).rotated(randf_range(0, TAU))
	label.add_theme_color_override("font_color", Color(1, 1 - shake_val, 1 - shake_val))
