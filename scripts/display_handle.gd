extends Control
class_name DisplayHandle

@onready var attachment_sprite: Sprite2D = $AttachmentSprite

func _ready() -> void:
	if get_parent().is_in_group("flip"):
		attachment_sprite.flip_h = true

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("mouse_click") and is_mouse_on:
		clicked.emit()

signal clicked
var is_mouse_on: bool = false
func _on_mouse_entered() -> void: is_mouse_on = true
func _on_mouse_exited() -> void: is_mouse_on = false
