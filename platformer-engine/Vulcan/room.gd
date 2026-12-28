class_name VulcanRoom extends Node2D
## A hand-built room of the glass city: one machine, one idea, solved on foot.
## The caldera calls tick() every frame; the room answers the F key itself and
## writes its prompt into world.prompt. Ojos reads it through PuzzleEye.

const ART = preload("res://Vulcan/engraving.gd")

var world
var kind := 0
var phase := 0
var solved := false
var parked := false
var flying := false
var age := 0.0
var clock := 0.0
var me := Vector2.ZERO
var glow: Node2D
var art
var illustration
var down := false
var was_down := true
var redraw := 0.0

func bind_room(level):
	world = level

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.z_index = 2
	glow.z_as_relative = false
	glow.material = mat
	glow.draw.connect(draw_glow)
	add_child(glow)
	art = ART.new()
	art.c = self
	art.m = self
	illustration = self
	build()

## Subclasses: set their own state up here.
func build() -> void: pass
## Subclasses: read the cadet and answer the F key.
func think(dt: float, p: Node) -> void: pass
## Subclasses: draw the lit and moving parts on the glow layer.
func draw_glow() -> void: pass
## Subclasses: the room's name and one line of state for the HUD.
func title() -> String: return ""
func status() -> String: return ""

func tick(dt, p, use):
	age += dt
	clock += dt
	me = p.position + Vector2(0, -25)
	down = use
	if not solved:
		think(dt, p)
	redraw -= dt
	if redraw <= 0.0:
		redraw = 1.0 / 30.0
		glow.queue_redraw()
	was_down = down

## Offers something at at (within r of the cadet). True on the frame F goes down.
func ask(words: String, at: Vector2, r := 70.0) -> bool:
	if world.prompt != "" or me.distance_to(to_global(at)) > r:
		return false
	world.prompt = words
	return down and not was_down

func solve(notice: String):
	if solved: return
	solved = true
	phase = 0
	world.story.latched(self)
	world.tell(notice, 2.8)
	Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -12)
	if GameState.take(self):
		GameState.add_coins(5 + int(Field.flight_stat("salvage")))
		Field.train(Field.active, 4)
		Field.train(Field.support, 2)
	Field.power = Field.max_power()

## The HUD panel the caldera draws over a room the cadet is standing in.
func hud(m, canvas, size):
	var t = title()
	if t == "": return
	var w = ART.FONT.get_string_size(t, 0, -1, 20).x
	canvas.draw_string(ART.FONT, Vector2(round((size.x - w) / 2), 40), t, 0, -1, 20, Color("ffe09b"))
	var s = status()
	if s != "":
		var w2 = ART.FONT.get_string_size(s, 0, -1, 18).x
		canvas.draw_string(ART.FONT, Vector2(round((size.x - w2) / 2), 64), s, 0, -1, 18, Color("80f6e0"))
