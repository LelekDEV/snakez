@tool
extends Control

var anim: float = 0

var color := Color("#969696")
var width: float = 30
var height: float = 3
var space: float = 40

func _draw() -> void:
	for x in range(anim * space, size.x - space, space):
		draw_rect(Rect2(x, 0, width, height), color)
	
	if anim > 0.2:
		draw_rect(Rect2(0, 0, anim * space - space + width, height), color)
	
	draw_rect(Rect2(size.x - space + anim * space, 0, min(width, (1 - anim) * space), height), color)

func _process(delta: float) -> void:
	anim = fmod(anim + delta, 1)
	queue_redraw()
