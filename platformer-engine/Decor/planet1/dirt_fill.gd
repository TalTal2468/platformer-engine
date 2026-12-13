class_name DirtFill extends Node2D
## Deep earth (the terrain's own dirt tile, laid on the world grid) over a rect: under places the camera can see
## below the ground's usual bottom, so it's never sky down there. Rect in world px; the node sits at 0,0.

const ATLAS := preload("res://Assets/Planet1/terrain.png")
@export var rect := Rect2()

func _draw() -> void:
	for ty in range(floori(rect.position.y / 32.0), ceili(rect.end.y / 32.0)):
		for tx in range(floori(rect.position.x / 32.0), ceili(rect.end.x / 32.0)):
			var cell := Rect2(tx * 32, ty * 32, 32, 32).intersection(rect)
			if cell.size.x <= 0.0 or cell.size.y <= 0.0: continue
			var src := Rect2(posmod(tx, 2) * 32 + cell.position.x - tx * 32, 96 + cell.position.y - ty * 32, cell.size.x, cell.size.y)
			draw_texture_rect_region(ATLAS, cell, src)
	# darker the deeper
	for k in 8:
		var y := rect.position.y + 64.0 + k * 48.0
		if y > rect.end.y: break
		draw_rect(Rect2(rect.position.x, y, rect.size.x, rect.end.y - y), Color(0.05, 0.03, 0.03, 0.12))
