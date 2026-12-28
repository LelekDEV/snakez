extends ColorRect
class_name DisplayItem

static func instantiate() -> DisplayItem:
	return preload("res://scenes/display_item.tscn").instantiate() as DisplayItem

var item: Global.AttachmentItem
@onready var sprite: Sprite2D = $Control/Sprite2D

@onready var select_outline_draw: Node2D = $SelectOutlineDraw
@onready var energy_label: Label = $EnergyLabel
@onready var base_energy_label: Label = $BaseEnergyLabel
@onready var cross: ColorRect = $Cross

func _ready() -> void:
	sprite.frame = item.id

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("mouse_click") and is_mouse_on:
		clicked.emit()

func update_energy_labels(base: int, discount: int) -> void:
	if base == discount:
		base_energy_label.visible = false
		cross.visible = false
		
		energy_label.text = str(discount)
	
	else:
		base_energy_label.visible = true
		cross.visible = true
		
		base_energy_label.text = str(base)
		energy_label.text = str(discount)

signal clicked
var is_mouse_on: bool = false
func _on_mouse_entered() -> void: is_mouse_on = true
func _on_mouse_exited() -> void: is_mouse_on = false
