@tool
extends Control

var sprite_anim: float = 0
var label_anim: float = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	sprite_anim = fmod(sprite_anim + 5 * delta, TAU)
	sprite.scale = Vector2(
		sin(sprite_anim) * 0.15 + 1,
		cos(sprite_anim) * 0.15 + 1
	)
	
	label_anim = fmod(label_anim + 10 * delta, TAU)
	label.offset_transform_position.y = sin(label_anim) + 5
	label.offset_top = 0
