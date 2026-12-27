# generate_circles_assets.gd:
# generates circular .png s to be used in snake _draw()

@tool
extends EditorScript

# both inclusive
var radius_from: int = 1
var radius_to: int = 6

func _run() -> void:
	for radius in range(radius_from, radius_to + 1):
		var size: int = radius * 2
		var radius_sq: int = radius ** 2
		var center := Vector2(radius, radius)
		
		var image := Image.create_empty(size, size, false, Image.Format.FORMAT_RGBA8)
		var outline := Image.create_empty(size + 2, size + 2, false, Image.Format.FORMAT_RGBA8)
		var white := Image.create_empty(size, size, false, Image.Format.FORMAT_RGBA8)
		
		for x in range(size):
			for y in range(size):
				if center.distance_squared_to(Vector2(x + 0.5, y + 0.5)) > radius_sq:
					continue
				
				image.set_pixel(x, y, Color.LAWN_GREEN)
		
		# left outline
		for y in range(size):
			for x in range(size):
				if image.get_pixel(x, y) == Color.LAWN_GREEN:
					outline.set_pixel(x, y + 1, Color.WHITE)
					break
		
		# right outline
		for y in range(size):
			for x in range(size - 1, 0, -1):
				if image.get_pixel(x, y) == Color.LAWN_GREEN:
					outline.set_pixel(x + 2, y + 1, Color.WHITE)
					break
		
		# top outline
		for x in range(size):
			for y in range(size):
				if image.get_pixel(x, y) == Color.LAWN_GREEN:
					outline.set_pixel(x + 1, y, Color.WHITE)
					break
		
		# bottom outline
		for x in range(size):
			for y in range(size - 1, 0, -1):
				if image.get_pixel(x, y) == Color.LAWN_GREEN:
					outline.set_pixel(x + 1, y + 2, Color.WHITE)
					break
		
		for x in range(size):
			for y in range(size):
				if image.get_pixel(x, y) != Color.LAWN_GREEN:
					continue
				
				white.set_pixel(x, y, Color.WHITE)
		
		image.save_png("graphics/dynamic/circle_%s.png" % radius)
		outline.save_png("graphics/dynamic/circle_outline_%s.png" % radius)
		white.save_png("graphics/dynamic/circle_white_%s.png" % radius)
	
	EditorInterface.get_resource_filesystem().scan()
