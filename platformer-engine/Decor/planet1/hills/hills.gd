class_name Hills extends Node2D
## THE FOOTHILLS: the first part of ARCADIA's third path, up past the warning stone (RubbleGate). Everything in here is built for the Hook
## Suit: ravines nobody can jump, and rings to get over them. What is solved, and the last camp, are kept in GameState.grove, as the wood's.
@export var title := "THE FOOTHILLS"
@export var slot := "hill_camp"                ## which camp the cadet slept at last (see GroveCamp)
@export var known := "hills"                   ## under which name the first visit is kept
@export var hello := "So that's the mountain. And somebody was here before me: those are ASTRA-4's rings."
@export var cold := false                      ## snow underfoot
@export var deep := 500.0                     ## fallen down a ravine
@export var pass_x := 11900.0                  ## past this the hills are crossed
@export var gorge := 14600.0                    ## past this there is only fog, for now
var player: Player
var paper: Node2D
var title_t := -0.6
var step := 0.0
var wind: AudioStreamPlayer
var birds: AudioStreamPlayer

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	var camp := get_node_or_null(NodePath(str(GameState.grove.get(slot, "")))) as HillCamp
	if camp:
		player.global_position = camp.global_position + Vector2(0, -2)
		player.get_node("PlayerSpawnPoint").global_position = player.global_position
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	paper = Node2D.new()
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.draw.connect(draw_title)
	layer.add_child(paper)
	wind = loop("wind", -27.0)
	birds = loop("birds_forest", -27.0)
	Quests.flag("climb_in")
	if not GameState.grove.get("seen", {}).has(known):
		GroveKit.keep("seen", known)
		get_tree().create_timer(4.2).timeout.connect(func() -> void: MiningState.say(self, hello))

func loop(n: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.looped(n)
	p.bus = Sfx.nature_bus()
	p.volume_db = db
	add_child(p)
	p.play()
	return p

func _physics_process(delta: float) -> void:
	if player == null: return
	var p := player.global_position
	if (p.y > deep or p.x > gorge and p.y > -2300.0) and not player.is_dead and player.can_die:
		player.has_flashed_red = true
		player.die()
	if p.x > pass_x and player.is_on_floor(): Quests.flag("climb_hills")
	step -= delta
	if step <= 0.0 and player.can_move and player.is_on_floor() and absf(player.velocity.x) > 60.0:
		step = 0.34
		Sfx.play_part(self, "walk_grass" if not cold else "sand", -24.0 if not cold else -27.0, randf_range(0.0, 0.6), 0.24, randf_range(0.9, 1.1))

func _process(delta: float) -> void:
	title_t += delta
	if title_t < 5.0: paper.queue_redraw()

func draw_title() -> void:
	if title_t > 4.6: return
	var a := smoothstep(0.3, 1.1, title_t) * (1.0 - smoothstep(3.6, 4.5, title_t))
	var size := paper.get_viewport_rect().size
	GroveKit.text(paper, title, Vector2(size.x / 2.0, size.y * 0.27), Color(GroveKit.PALE, a), 40)
	var w := roundf(170.0 * smoothstep(0.4, 1.6, title_t))
	paper.draw_rect(Rect2(roundf(size.x / 2.0) - w, roundf(size.y * 0.27) + 16, w * 2.0, 2), Color(GroveKit.PALE, a * 0.8))
