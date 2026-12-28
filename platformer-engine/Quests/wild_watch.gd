class_name WildWatch extends Node2D
## Keeps an eye on TRITUS's animals: the first time one comes near, it goes into the log (Wildlife.meet). And for LIFE ON
## TRITUS the suit's camera: brackets close round the nearest one, F takes the picture, and only the right moment counts.

const QUEST := "guide"
const FAR := {"shoal": 470.0, "snapjaw": 460.0, "ray": 330.0, "jelly": 400.0, "deep": 1000.0}
const FRAME := {"shoal": Vector2(170, 116), "snapjaw": Vector2(190, 128), "ray": Vector2(220, 156), "jelly": Vector2(150, 156), "deep": Vector2(320, 214)}
var animals: Array = []             # [node, what it is]
var player: Player
var clock := 0.0
var look := 0.0
var on: Array = []                  # the one in the viewfinder
var ready_now := false
var tip := ""
var shut := 0.0                     # the brackets close
var was_down := true
var layer: CanvasLayer
var view: Control
var picture: ImageTexture
var label := ""
var shown := 99.0
var taking := false

func _ready() -> void:
	z_index = 9
	z_as_relative = false
	material = SideRoom.unshaded()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	layer = CanvasLayer.new()
	layer.layer = 14
	add_child(layer)
	view = Control.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.draw.connect(draw_photo)
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	search.call_deferred(get_tree().current_scene)

func search(n: Node) -> void:
	if n == null: return
	for c in n.get_children():
		if c is Snapjaw: animals.append([c, "snapjaw"])
		elif c is Stingray: animals.append([c, "ray"])
		elif c is Jelly: animals.append([c, "jelly"])
		elif c is Shoal: animals.append([c, "shoal"])
		elif c is DeepOne: animals.append([c, "deep"])
		elif c is RatliaShrimp: animals.append([c, "shrimp"])
		elif c is FishSchool: animals.append([c, "minnow"])
		elif c is Warden: animals.append([c, "keeper"])
		search(c)

static func place(a: Array) -> Vector2: return (a[0] as DeepOne).spine[0] if a[1] == "deep" else (a[0] as Node2D).global_position

## Whether now is the moment, and what to wait for if not.
static func moment(a: Array, from: Vector2) -> Array:
	match a[1]:
		"snapjaw":
			var s := a[0] as Snapjaw
			return [s.state == Snapjaw.WARN or s.state == Snapjaw.LUNGE, "WAIT UNTIL ITS JAWS OPEN"]
		"ray":
			var r := a[0] as Stingray
			return [r.state == Stingray.WIND or r.state == Stingray.STRIKE, "SWIM LOW, THEN WAIT FOR ITS TAIL"]
		"jelly":
			var j := a[0] as Jelly
			return [j.position.y < j.home.y - j.travel * 0.5, "WAIT UNTIL IT IS AT THE TOP"]
		"shoal":
			var h := a[0] as Shoal
			return [h.gone() or (h.fright <= 0.0 and h.speed.length() < 80.0 and from.distance_to(h.global_position) > Shoal.FEELS), "NOT SO CLOSE.  KEEP STILL"]
	return [true, ""]

func _process(delta: float) -> void:
	if player == null: return
	clock += delta
	shown += delta
	if shown < 3.2: view.queue_redraw()
	look -= delta
	var me := player.global_position + Vector2(0, -25)
	if look <= 0.0:
		look = 0.2
		for a: Array in animals:
			if not is_instance_valid(a[0]) or Wildlife.knows("seen", a[1]): continue
			if a[1] == "keeper":                              # (met from the boat, so not by how near the cadet is)
				if (a[0] as Warden).state != Warden.ASLEEP: Wildlife.meet("keeper")
				continue
			if player.can_move and place(a).distance_to(me) < (700.0 if a[1] == "deep" else 300.0) and not (a[1] == "ray" and (a[0] as Stingray).state == Stingray.BURIED): Wildlife.meet(a[1])
		if Quests.done("shrimp") and not Wildlife.friend("shrimp"): Wildlife.befriend("shrimp")
	var was: Variant = on[0] if not on.is_empty() else null
	on = []
	var down := Input.is_action_pressed("interact")
	if Quests.active(QUEST) and player.can_move and not player.is_dead and player.in_water and not taking and shown > 1.0 and not Letterbox.busy(self):
		var best := INF
		for a: Array in animals:
			if not is_instance_valid(a[0]) or not FAR.has(a[1]) or Quests.has(QUEST, a[1]): continue
			var d := place(a).distance_to(me)
			if d < FAR[a[1]] and d < best:
				best = d
				on = a
		if not on.is_empty() and get_tree().get_nodes_in_group("quest_things").any(func(q: QuestThing) -> bool: return q.wanted() and q.near()): on = []
	if not on.is_empty():
		if on[0] != was: shut = 0.0
		shut = move_toward(shut, 1.0, delta * 4.0)
		var m := moment(on, me)
		if m[0] and not ready_now: Sfx.play(self, ShipSfx.blip(880.0), -24.0)
		ready_now = m[0]
		tip = m[1]
		if down and not was_down:
			if ready_now: snap()
			else: Sfx.play(self, ShipSfx.blip(240.0), -18.0)
	else: ready_now = false
	was_down = down
	queue_redraw()

func snap() -> void:
	taking = true
	var a := on
	var c := place(a)
	var what: String = a[1]
	on = []
	queue_redraw()
	Sfx.play_part(self, "activate", -12.0, 0.0, 0.4, 1.8)
	for i in 2: await get_tree().process_frame
	picture = null
	var shot := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if shot and not shot.is_empty():
		var big := get_viewport().get_visible_rect().size
		var k := Vector2(shot.get_size()) / big
		var half: Vector2 = FRAME[what] * get_canvas_transform().get_scale()
		var r := Rect2(get_canvas_transform() * c - half / 2.0, half)
		r.position = r.position.clamp(Vector2.ZERO, big - half)
		picture = ImageTexture.create_from_image(shot.get_region(Rect2i(Rect2(r.position * k, r.size * k))))
	label = Wildlife.LIST[what].name
	shown = 0.0
	taking = false
	Wildlife.meet(what)
	Quests.flag("photo:" + what)
	Quests.collect(QUEST, what)

func _draw() -> void:
	if on.is_empty(): return
	var c := (place(on) - global_position).round()
	var half: Vector2 = FRAME[on[1]] / 2.0 * (1.35 - 0.35 * smoothstep(0.0, 1.0, shut))
	var tint := PixelUI.GOOD if ready_now else PixelUI.TEXT
	for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]:
		var p := (c + half * Vector2(sx, sy)).round()
		for q: Vector2 in [Vector2(28, 4), Vector2(4, 28)]:
			draw_rect(Rect2(p + Vector2(2, 2), Vector2.ZERO).expand(p + Vector2(2, 2) - q * Vector2(sx, sy)), Color(0, 0, 0, 0.4))
			draw_rect(Rect2(p, Vector2.ZERO).expand(p - q * Vector2(sx, sy)), tint)
	var said := "TAKE IT" if ready_now else tip
	var w := TalkBox.wide_of(said, 10 if not ready_now else 20) + (54.0 if ready_now else 24.0)
	var at := (c + Vector2(-w / 2.0, half.y + 10.0)).round()
	draw_rect(Rect2(at, Vector2(w, 34 if ready_now else 22)), PixelUI.BG)
	draw_rect(Rect2(at, Vector2(4, 34 if ready_now else 22)), tint)
	if ready_now:
		QuestLook.key(self, at + Vector2(12, 5), "F")
		draw_string(PixelUI.font(), at + Vector2(42, 24), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint)
	else: draw_string(PixelUI.font(), at + Vector2(14, 15), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tint)

## The picture, held up in the corner for a moment.
func draw_photo() -> void:
	if shown > 3.0: return
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(1, 1, 1, clampf(0.8 - shown * 4.0, 0.0, 1.0)))
	var up := roundf((smoothstep(0.0, 0.35, shown) - smoothstep(2.6, 3.0, shown)) * 130.0) * 2.0
	var r := Rect2(view.size + Vector2(-276, 24 - up), Vector2(248, 210))
	view.draw_rect(Rect2(r.position + Vector2(6, 6), r.size), Color(0, 0, 0, 0.35))
	view.draw_rect(r, Color8(246, 240, 226))
	view.draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(228, 154)), Color8(30, 60, 84))
	if picture:
		var s := Vector2(picture.get_size())
		var k := maxf(228.0 / s.x, 154.0 / s.y)
		var part := Vector2(228, 154) / k
		view.draw_texture_rect_region(picture, Rect2(r.position + Vector2(10, 10), Vector2(228, 154)), Rect2((s - part) / 2.0, part))
	view.draw_string(PixelUI.font(), r.position + Vector2(12, 192), label, HORIZONTAL_ALIGNMENT_LEFT, 226, 20, Color8(60, 56, 80))
