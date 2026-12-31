extends ColorRect
class_name PlayerContainer

@export var player_id: int
var id: int # TODO: rename to input_id
var order: int

@onready var snake_root: Control = $SnakeRoot
@onready var handle_root: HBoxContainer = $SnakeRoot/HandleRoot
@onready var item_container: HBoxContainer = $ColorRect/ItemContainer
@onready var handles: Array[DisplayHandle] = []

@onready var hold_inputs: Dictionary[StringName, HoldInput] = {
	"ready": $MarginContainer/RightContainer/ReadyContainer/HoldInput,
	"crate": $MarginContainer/RightContainer/CrateContainer/HoldInput
}
@onready var labels: Dictionary[StringName, Label] = {
	"ready": $MarginContainer/RightContainer/ReadyContainer/Label,
	"points": $MarginContainer/PointsContainer/Label,
	"round": $SnakeRoot/RoundLabel
}
@onready var containers: Dictionary[StringName, HoverContainer] = {
	"ready": $MarginContainer/RightContainer/ReadyContainer,
	"crate": $MarginContainer/RightContainer/CrateContainer
}

var selected_item: int = 0
var selected_handle: int = 0

var is_ready: bool = false

const ITEM_ENERGY: Array[int] = [4, 3, 3, 4]
const MAX_ENERGY: Array[int] = [5, 10, 15]
var used_energy: Array[int] = [0, 0, 0]
@onready var energy_icons: Array[EnergyIcon] = [
	$SnakeRoot/EnergyIcons/Icon0,
	$SnakeRoot/EnergyIcons/Icon1,
	$SnakeRoot/EnergyIcons/Icon2
]

signal became_ready

func _ready() -> void:
	handles.assign(handle_root.find_children("Handle*", "DisplayHandle", true))
	
	for handle in handles:
		handle.clicked.connect(handle_clicked.bind(handle))
	
	hold_inputs.ready.filled.connect(toggle_ready)
	hold_inputs.crate.filled.connect(buy_crate)
	
	SignalBus.update_round.connect(func():
		labels.round.text = "Round %s/%s" % [Global.round_now, Global.round_total]
	)
	
	SignalBus.end_game.connect(func():
		if not visible:
			return
		
		snake_root.offset_transform_position.y = 270
		containers.ready.visible = false
		containers.crate.visible = false
		
		var points_sorted = Global.points.duplicate()
		points_sorted.sort()
		points_sorted.reverse()
		
		var this_p: int = Global.points[player_id]
		
		var place: int = 1
		var last_p: int = -1
		
		for p in points_sorted:
			if p == this_p:
				break
			
			if p == last_p:
				continue
			
			last_p = p
			place += 1
		
		var text: String = "#%s Place" % [place]
		
		if Global.points.count(this_p) >= 2:
			text += " (tied)"
		
		labels.round.text = text
	)

func setup(new_id: Global.InputMode) -> void:
	id = new_id
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	
	for hold_input in hold_inputs.values():
		hold_input.input_mode = new_id
	
	if new_id == Global.InputMode.DUMMY:
		is_ready = true
		labels.ready.text = "Ready (dummy)"
	
	Global.player_items[id] = []
	for i in range(3):
		add_random_item()
	
	update_items()
	update_handles()

func buy_crate() -> void:
	if Global.points[player_id] < 5:
		return
	
	Global.points[player_id] -= 5
	update_points_label()
	add_random_item()
	update_items()

func add_random_item() -> void:
	var item := Global.AttachmentItem.new()
	
	item.id = randi_range(0, 3)
	item.base_energy = ITEM_ENERGY[item.id]
	
	var roll: float = randf_range(0, 100)
	var discounted: int = item.base_energy
	if roll < 5: discounted -= 2
	elif roll < 15: discounted -= 1
	item.discount_energy = discounted
	
	Global.player_items[id].append(item)
	
	var display_item := DisplayItem.instantiate()
	display_item.item = item
	
	if id == Global.InputMode.MOUSE:
		display_item.clicked.connect(item_clicked.bind(display_item))
	
	item_container.add_child(display_item)

func use_item_on_handle(items: Array[Global.AttachmentItem]) -> void:
	for item in Global.player_items[id]:
		if item.handle == selected_handle:
			# free energy
			var section_id := int((selected_handle % 6) / 2.0)
			used_energy[section_id] -= item.discount_energy
			energy_icons[section_id].label.text = "%s/%s" % [used_energy[section_id], MAX_ENERGY[section_id]]
			
			if not items:
				selected_item = 0
			
			item.handle = -1
			
			var display_item := DisplayItem.instantiate()
			display_item.item = item
			
			if id == Global.InputMode.MOUSE:
				display_item.clicked.connect(item_clicked.bind(display_item))
			
			item_container.add_child(display_item)
			
			update_items()
			update_handles()
			
			return
	
	if not items:
		return
	
	# use energy
	var section_id := int((selected_handle % 6) / 2.0)
	
	if used_energy[section_id] + items[selected_item].discount_energy > MAX_ENERGY[section_id]:
		energy_icons[section_id].shake_val = 1
		return
	
	used_energy[section_id] += items[selected_item].discount_energy
	energy_icons[section_id].label.text = "%s/%s" % [used_energy[section_id], MAX_ENERGY[section_id]]
	
	item_container.get_child(selected_item).queue_free()
	items[selected_item].handle = selected_handle
	if selected_item >= items.size() - 1: selected_item = items.size() - 2
	
	update_items()
	update_handles()

func _process(delta: float) -> void:
	if not Global.player_input_modes.has(id):
		return
	
	hold_inputs.crate.is_active = Global.points[player_id] >= 5
	
	if id == Global.InputMode.MOUSE:
		mouse_process(delta)
	elif id <= Global.InputMode.JOY4:
		joy_process(delta)

func update_points_label() -> void:
	labels.points.text = "Points:\n%s" % Global.points[player_id]

# TODO: find a nice and intuitive way for mouse input ui
# so it's already nice but I have to do sth with the `keyboard` input
# either remove it or separate properly
func toggle_ready() -> void:
	is_ready = not is_ready
	
	if is_ready:
		labels.ready.text = "Ready"
		became_ready.emit()
	else:
		labels.ready.text = "Not ready"

func handle_clicked(handle: DisplayHandle) -> void:
	var items: Array[Global.AttachmentItem]
	for display_item in item_container.get_children():
		items.append(display_item.item)
	
	selected_handle = handles.find(handle)
	
	use_item_on_handle(items)

func item_clicked(item: DisplayItem) -> void:
	var items: Array[Global.AttachmentItem]
	for display_item in item_container.get_children():
		items.append(display_item.item)
	
	selected_item = items.find(item.item)
	update_items()

func mouse_process(delta: float) -> void:
	var scroll_y: float = Input.get_axis("scroll_up", "scroll_down")
	var scroll_x: float = Input.get_axis("scroll_left", "scroll_right")
	
	snake_root.offset_transform_position.y -= scroll_y * delta * 200
	item_container.offset_transform_position.x -= scroll_x * delta * 100
	
	hold_inputs.ready.is_active = containers.ready.is_mouse_on
	if hold_inputs.crate.is_active:
		hold_inputs.crate.is_active = containers.crate.is_mouse_on

func joy_process(delta: float) -> void:
	var scroll_y: float = Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)
	if abs(scroll_y) < 0.1: scroll_y = 0
	
	snake_root.offset_transform_position.y -= scroll_y * delta * 200
	
	var items: Array[Global.AttachmentItem]
	for display_item in item_container.get_children():
		items.append(display_item.item)
	
	# item next
	if Global.is_joy_button_just_pressed(id, JOY_BUTTON_RIGHT_SHOULDER) and items:
		selected_item = (selected_item + 1) % items.size()
		update_items()
	
	# item prev
	if Global.is_joy_button_just_pressed(id, JOY_BUTTON_LEFT_SHOULDER) and items:
		selected_item = selected_item - 1 + items.size() * int(selected_item == 0)
		update_items()
	
	# handle next
	if Global.is_joy_trigger_just_pressed(id, true):
		selected_handle = (selected_handle + 1) % 12
		update_handles()
	
	# handle prev
	if Global.is_joy_trigger_just_pressed(id, false):
		selected_handle = selected_handle - 1 + 12 * int(selected_handle == 0)
		update_handles()
	
	# place / remove attachment
	if Global.is_joy_button_just_pressed(id, JOY_BUTTON_A):
		use_item_on_handle(items)

func update_items() -> void:
	var i: int = 0
	for item: DisplayItem in item_container.get_children():
		if item.is_queued_for_deletion():
			continue
		
		item.select_outline_draw.is_on = i == selected_item
		item.update_energy_labels(item.item.base_energy, item.item.discount_energy)
		i += 1

func update_handles() -> void:
	var i: int = 0
	for handle in handles:
		handle.get_node("SelectOutlineDraw").is_on = i == selected_handle
		handle.get_node("AttachmentSprite").visible = false
		
		for item in Global.player_items[id]:
			if item.handle == i:
				handle.get_node("AttachmentSprite").frame = item.id
				handle.get_node("AttachmentSprite").visible = true
		
		i += 1
