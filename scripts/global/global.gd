extends Node

const MAX_JOYS: int = 4
const MAX_PLAYERS: int = 4

const PLAYER_COLORS: Array[Color] = [
	Color("#D92B2B"),
	Color("#1E60D5"),
	Color("#e59203"),
	Color("#7B3FE4")
]

var points: Array[int] = []
var round_ranking: Array[InputMode] = []

var round_now: int = 1
var round_total: int = 3
var is_round_on: bool = false

const JOY_TRIGGER_TRESHOLD: float = 0.1

enum InputMode {JOY1, JOY2, JOY3, JOY4, KEYS, MOUSE, DUMMY}
var player_input_modes: Array[InputMode] = []

var last_joy_buttons: Dictionary[int, Dictionary]
var last_joy_lt_values: Dictionary[int, float]
var last_joy_rt_values: Dictionary[int, float]

func is_joy_button_just_pressed(device: int, button: JoyButton) -> bool:
	var is_pressed: bool = Input.is_joy_button_pressed(device, button)
	
	if not last_joy_buttons.has(device):
		last_joy_buttons[device] = {}
		last_joy_buttons[device][button] = is_pressed
		if is_pressed: return true
	
	if not last_joy_buttons[device].has(button) or not last_joy_buttons[device][button]:
		last_joy_buttons[device][button] = is_pressed
		return is_pressed
	
	last_joy_buttons[device][button] = is_pressed
	return false

func is_joy_trigger_just_pressed(device: int, is_right: bool) -> bool:
	var value: float = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT + int(is_right))
	
	if is_right:
		if not last_joy_rt_values.has(device):
			last_joy_rt_values[device] = 0
		
		if value >= JOY_TRIGGER_TRESHOLD and last_joy_rt_values[device] < JOY_TRIGGER_TRESHOLD:
			last_joy_rt_values[device] = value
			return true
		
		last_joy_rt_values[device] = value
	else:
		if not last_joy_lt_values.has(device):
			last_joy_lt_values[device] = 0
		
		if value >= JOY_TRIGGER_TRESHOLD and last_joy_lt_values[device] < JOY_TRIGGER_TRESHOLD:
			last_joy_lt_values[device] = value
			return true
		
		last_joy_lt_values[device] = value
	
	return false

class AttachmentItem:
	var handle: int = -1
	var id: int
	
	var base_energy: int
	var discount_energy: int

var player_items: Dictionary[int, Array]

# on a side note...
# TODO: make the game consistent across any framerate (snake length is broken)
func fixed_lerp(from: Variant, to: Variant, weight: Variant) -> Variant:
	return lerp(from, to, 1 - exp(60 * log(1 - weight) * get_physics_process_delta_time()))

# texture loading
var circle_textures: Dictionary[int, Texture2D]
var circle_outline_textures: Dictionary[int, Texture2D]
var circle_white_textures: Dictionary[int, Texture2D]

func _ready() -> void:
	const PATH: String = "graphics/dynamic/"
	var dir = DirAccess.open(PATH)
	dir.list_dir_begin()
	
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.split(".")[-1] != "png":
			file_name = dir.get_next()
			continue
		
		var key := int(file_name.split("_")[-1].split(".")[0])
		if file_name.contains("outline"):
			circle_outline_textures[key] = load(PATH + file_name)
		elif file_name.contains("white"):
			circle_white_textures[key] = load(PATH + file_name)
		else:
			circle_textures[key] = load(PATH + file_name)
		
		file_name = dir.get_next()
