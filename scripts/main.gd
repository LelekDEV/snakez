extends Node2D

@onready var game: Game = $Game
@onready var gear_select: Node2D = $GearSelect

var ready_id: Array[Global.InputMode] = []

func _ready() -> void:
	SignalBus.start_round.connect(start_round)
	SignalBus.end_round.connect(end_round)
	
	game.set_deferred("process_mode", PROCESS_MODE_DISABLED)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		Global.points.clear()
		Global.player_input_modes.clear()
		Global.player_items.clear()
		
		Global.round_now = 1
		Global.round_total = 5
		Global.is_round_on = false
		
		get_tree().reload_current_scene()
	
	if Global.round_now == 1 and not Global.is_round_on:
		if Input.is_action_just_pressed("increment_rounds"):
			Global.round_total = min(Global.round_total + 1, 20)
			SignalBus.update_round.emit()
		
		if Input.is_action_just_pressed("decrement_rounds"):
			Global.round_total = max(Global.round_total - 1, 1)
			SignalBus.update_round.emit()

func start_round() -> void:
	Global.is_round_on = true
	
	gear_select.visible = false
	gear_select.process_mode = PROCESS_MODE_DISABLED
	
	game.setup()
	game.visible = true
	game.process_mode = PROCESS_MODE_INHERIT

func end_round() -> void:
	Global.is_round_on = false
	
	if Global.round_now == Global.round_total:
		SignalBus.end_game.emit()
	else:
		Global.round_now += 1
		SignalBus.update_round.emit()
		
		gear_select.process_mode = PROCESS_MODE_INHERIT
	
	gear_select.visible = true
	
	game.clear()
	game.visible = false
	game.process_mode = PROCESS_MODE_DISABLED
