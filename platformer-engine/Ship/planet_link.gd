class_name PlanetLink extends CanvasLayer
## Ties a planet's level to the star map. When the ship leaves at the end, the planet's story is done and the map
## opens. The cadet can call the ship from anywhere on the way, too: hold M.

const MAP_SCENE := "res://Ship/ship.tscn"
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const HOLD := 1.0

@export var planet := "arcadia"
@export var pickup: NodePath
## The way back to the ship is open from the first visit on. Off: only once the planet's story is done.
@export var always := true
@export var always_open := false   # no story to finish first (Terra): the ship can be called on any visit

var held := 0.0
var leaving := false
var revisit := false
var hint: Node2D

func _ready() -> void:
	layer = 12
	GameState.reach_planet(planet)
	var ship := get_node_or_null(pickup)
	if ship: ship.connect("departed", func() -> void:
		GameState.finish_planet(planet)
		leave())
	revisit = always_open or GameState.planets_done.has(planet)
	set_process(revisit or always)
	if not (revisit or always): return
	hint = Node2D.new()
	hint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hint.draw.connect(draw_hint)
	add_child(hint)

func _process(delta: float) -> void:
	var boat := get_tree().get_first_node_in_group("sea_sub")
	var aboard: bool = boat != null and boat.get("piloted") and not Letterbox.cutscene(self)      # (at the wheel of TRITUS's boat the cadet can still call the ship)
	var busy := (Letterbox.busy(self) and not aboard) or leaving
	hint.visible = not busy
	held = held + delta if Input.is_physical_key_pressed(KEY_M) and not busy else 0.0
	hint.queue_redraw()
	if held >= HOLD:
		var cover := ColorRect.new()
		cover.color = Color(0, 0, 0, 0)
		cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(cover)
		leaving = true
		var t := create_tween()
		t.tween_property(cover, "color:a", 1.0, 0.6)
		t.tween_callback(leave)

func leave() -> void:
	leaving = true
	get_tree().change_scene_to_file.call_deferred(MAP_SCENE)

func draw_hint() -> void:
	var size := get_viewport().get_visible_rect().size
	var text := "HOLD M - BACK TO THE SHIP"
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var at := Vector2(size.x - w - 16.0, size.y - 16.0 - (18.0 if OS.is_debug_build() else 0.0)).round()        # (clear of the playtesting line)
	hint.draw_string(FONT, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.7))
	hint.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.9, 0.95, 1.0, 0.85))
	var menu := "ESC - MENU"
	var left := at - Vector2(FONT.get_string_size(menu, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 20.0, 0)
	hint.draw_string(FONT, left + Vector2(1, 1), menu, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.7))
	hint.draw_string(FONT, left, menu, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.9, 0.95, 1.0, 0.85))
	if held > 0.0: hint.draw_rect(Rect2(at.x, at.y + 5.0, roundf(w * held / HOLD), 2.0), Color(1.0, 0.62, 0.3))
