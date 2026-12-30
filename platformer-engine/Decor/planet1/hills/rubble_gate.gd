class_name RubbleGate extends Node2D
## ARCADIA, on top of the falls, behind the warning stone: a heap of rocks lies across the way up into the foothills (hills.tscn).
## Whoever joins the stars in the bowl by the dial (Illari's quest) sets off a storm that throws them off the cliff. In a save where the
## stars were joined long ago, it comes the next time the cadet is near the dial. A node in planet_1.tscn, on the ground of the mesa.

static var arriving := false                    ## the cadet comes down from the hills, instead of landing

@export var intro: NodePath
@export var walls: Array[NodePath] = []          ## what stops the cadet at the edge until the rocks are gone (collision shapes)
@export var bowl := Vector2(19128, -991)         ## near here the storm starts (world)
@export var ground := Rect2(-30, 0, 520, 60)     ## what one can walk on back there
const ROCKS := preload("res://Assets/Planet1/hills/rubble.png")
const LONG := 15.5

var gone := false
var film := -1.0                                 # seconds into the storm; under 0: there is none
var wait := 0.0
var rocks: Array[Dictionary] = []
var player: Player
var prompt: WallSign
var before := true
var leaving := false
var clock := 0.0
var struck := false
var rng := RandomNumberGenerator.new()

func _enter_tree() -> void:
	gone = Quests.flags.has("storm_gone")
	if not arriving: return
	var f := get_node_or_null(intro)
	if f: f.set("play_on_start", false)
	(owner.get_node("Player") as Node2D).position = global_position + Vector2(210, -2)

func _ready() -> void:
	arriving = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt = MiningState.prompt(self, "F - UP INTO THE HILLS", NodePath(), GroveKit.GLOW)
	rng.seed = 7
	var rows := [6, 5, 4, 2]
	for r in rows.size(): for i: int in rows[r]:
		rocks.append({"kind": rng.randi() % 6, "at": Vector2(150 + (i - (rows[r] - 1) / 2.0) * 62.0 + rng.randf_range(-7, 7), 6 - r * 46.0 + rng.randf_range(-3, 3)), "flip": rng.randf() < 0.5, "t": 7.4 + (rows.size() - r) * 0.42 + rng.randf() * 0.5, "spin": 0.0, "go": Vector2(rng.randf_range(-1000, -620), rng.randf_range(-560, -300))})
	floor_box(Rect2(ground))
	floor_box(Rect2(ground.end.x - 20, -3400, 60, 3400))
	if gone: clear_way()

func floor_box(r: Rect2) -> void:
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	body.add_child(c)
	add_child(body)

func clear_way() -> void:
	gone = true
	for w in walls: (get_node(w) as CollisionShape2D).set_deferred("disabled", true)

func due() -> bool: return not gone and Quests.lock_ok({"done": "blink", "found": true})

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	if film >= 0.0:
		play(delta)
		return
	var d := player.global_position - global_position
	if due():
		var free := player.can_move and player.is_on_floor() and not player.is_dead and not Letterbox.cutscene(self) and player.global_position.distance_to(bowl) < 2600.0
		wait = wait + delta if free else 0.0
		if wait > 1.6: start()
		return
	if absf(d.x) > 1800.0: return
	queue_redraw()
	var near := gone and player.can_move and not leaving and d.x > 120.0 and absf(d.y) < 120.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before: go_up()
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (Vector2(player.global_position.x - 110, global_position.y - 170)).round()

func go_up() -> void:
	if not Quests.done("climb") and not Quests.active("climb"):
		if not Quests.locked("climb"):
			MiningState.say(self, "It goes on up from here, into the hills. Not today. I've got things to finish down there first.", true)
			return
		for l: Dictionary in Quests.LIST.climb.locks:
			if Quests.lock_ok(l): continue
			MiningState.say(self, l.say, true)
			return
	if Suits.worn != "hook" and Suits.packed != "hook":
		MiningState.say(self, "Those cliffs need a grappling hook. The Hook Suit's in the wardrobe, on the ship.", true)
		return
	leaving = true
	FallsDoor.fade_to(self, "res://hills.tscn")

# ---------------------------------------------------------------- the storm
func rain() -> Rain: return owner.get_node_or_null("Decor/Rain") as Rain

func start() -> void:
	film = 0.0
	struck = false
	player.freeze_player()
	Letterbox.set_on(self, true)
	if rain(): rain().hold(1.7, 2.5)
	Sfx.play_part(self, "thunder", -10.0, 0.0, 5.0)
	MiningState.say(self, "What did I do?", true)

func _unhandled_input(event: InputEvent) -> void:
	if film >= 0.0 and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop()

func play(delta: float) -> void:
	var was := film
	film += delta
	var to := smoothstep(2.2, 4.8, film) * (1.0 - smoothstep(LONG - 2.4, LONG - 0.2, film))
	var want := global_position + Vector2(40, -150) - player.global_position
	var shake := Vector2.ZERO
	if film > 5.8 and film < 11.0: shake = Vector2(rng.randi_range(-2, 2), rng.randi_range(-2, 2)) * 2.0
	player.camera.offset = want * to + shake
	if film > 5.4 and not struck:
		struck = true
		var l := owner.get_node_or_null("Decor/Lightning") as Lightning
		if l: l.strike_next(global_position + Vector2(150, -190), null, true)
		Sfx.play_part(self, "thunder_loud", -9.0, 0.0, 4.0)
		Sfx.play_part(self, "wind", -10.0, 0.0, 7.0, 0.8)
	if was < 7.2 and film >= 7.2: Sfx.play_part(self, "stones_falling", -8.0, 0.0, 3.5, 0.8)
	for r in rocks:
		var u: float = film - r.t
		if u <= 0.0 or u - delta > 0.0: continue
		Puff.burst(self, r.at, Vector2(26, 6), 8, Color8(184, 172, 154), 0.8, Vector2(60, 220), 60.0, 300.0, Vector2(2, 6), 0.8, Vector2(-0.8, -0.6))
	if was < 11.2 and film >= 11.2:
		if rain(): rain().release(3.0)
		MiningState.say(self, "Those were rocks. *Rocks.* Where did they go?".replace("*", ""), true)
	queue_redraw()
	if film >= LONG: stop()

func stop() -> void:
	film = -1.0
	wait = 0.0
	player.camera.offset = Vector2.ZERO
	player.can_move = true
	Letterbox.set_on(self, false)
	if rain(): rain().release(3.0)
	clear_way()
	Quests.flag("storm_gone")
	Progress.touch()
	queue_redraw()

func _draw() -> void:
	if gone:                                      # what is left of them: grit, and the hollow they lay in
		for i in 14: draw_rect(Rect2(20 + i * 19 + (i * 7) % 5 * 2, -4 - (i * 5) % 3 * 2, 6 + (i * 3) % 4 * 2, 4 + (i * 5) % 3 * 2), Color8(150, 137, 122) if i % 3 else Color8(184, 172, 154))
		return
	for r in rocks:
		var at: Vector2 = r.at
		var turn := 0.0
		if film >= 0.0:
			var u: float = film - r.t
			if u > 0.0:
				var g: Vector2 = r.go
				at += Vector2(g.x * u * minf(u, 1.4) * 0.8, g.y * u * minf(u * 1.1, 1.6) * 0.7)
				turn = roundf(u * 6.0) * PI / 8.0 * (-1.0 if r.flip else 1.0)
				if u > 3.4: continue
			elif film > 5.8: at += Vector2(2.0 * signf(sin(clock * 50.0 + r.t * 40.0)), 0)
		draw_set_transform(at.snapped(Vector2(2, 2)) + Vector2(0, -36), turn, Vector2(-1 if r.flip else 1, 1))
		draw_texture_rect_region(ROCKS, Rect2(-64, -56, 128, 112), Rect2(r.kind * 64, 0, 64, 56))
	draw_set_transform(Vector2.ZERO)
	if film > 5.0 and film < 11.5: for i in 40:       # the wind, seen
		var x := fposmod(i * 131.0 - film * (1500.0 + i % 7 * 160.0), 2200.0) - 1000.0
		draw_rect(Rect2(snappedf(x, 2.0), -620.0 + i * 17.0 + 10.0 * sin(film * 3.0 + i), 50 + i % 5 * 22, 2), Color(0.9, 0.97, 1.0, 0.45))
