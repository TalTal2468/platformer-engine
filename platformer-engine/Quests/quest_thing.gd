class_name QuestThing extends Node2D
## Something a side quest asks for, standing in a planet (see Quests.LIST). Landmarks and animals are always there,
## small things (shy) only once the quest is taken; only with the quest can the cadet do something with it. Subclasses: what it looks like, and use().

const ART := preload("res://Quests/quest_art.png")

@export var quest := ""
@export var words := "F - LOOK"
@export var reach := 70.0
## Where the prompt goes (the caves' glow layer, so the dark doesn't swallow it), and how high over the thing.
@export var prompt_layer: NodePath
@export var prompt_height := 100.0
## What the cadet thinks of it without the quest.
@export_multiline var puzzled := ""

var prompt: WallSign
var player: Player
var clock := 0.0
var key_was_down := true
var busy := false
var grumbled := 0.0
var pointer: Node2D
var pointing := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	z_as_relative = false
	add_to_group("quest_things")
	prompt = MiningState.prompt(self, words, prompt_layer, Color(0.45, 0.95, 0.85))
	player = get_tree().get_first_node_in_group("player") as Player
	pointer = Node2D.new()                      # the gold arrow over what a quest wants, close by
	pointer.material = SideRoom.unshaded()
	pointer.z_index = 8
	pointer.z_as_relative = false
	pointer.draw.connect(func() -> void: if pointing > 0.0: Hillback.mark(pointer, Vector2(0, -prompt_height + 10.0), clock))
	add_child(pointer)

## How near the cadet has to be for it to do anything at all.
func awake() -> float: return 1400.0
func gone() -> bool: return Quests.has(quest, name)            # done with this one
## Not to be seen until the quest is taken.
func shy() -> bool: return false
## Whether the gold arrow may show where it is.
func pointed() -> bool: return true
func wanted() -> bool: return Quests.active(quest) and not gone()
func near() -> bool: return player != null and not player.is_dead and player.global_position.distance_to(global_position) < reach

func _process(delta: float) -> void:
	if shy():
		visible = Quests.active(quest) or Quests.done(quest)
		if not visible:
			prompt.modulate.a = 0.0
			key_was_down = true
			return
	if player == null or absf(player.global_position.x - global_position.x) > awake():
		prompt.modulate.a = 0.0
		return
	clock += delta
	grumbled -= delta
	if busy and player.is_dead:                  # the cold, or something else, got them in the middle of it
		busy = false
		player.player_respawned.connect(func() -> void: player.can_move = true, CONNECT_ONE_SHOT)      # (it remembers them standing still)
		dropped()
	var down := Input.is_action_pressed("interact")
	var here := near() and player.can_move and not gone() and not busy
	if here and down and not key_was_down:
		if wanted(): use()
		elif puzzled != "" and grumbled <= 0.0:
			grumbled = 6.0
			MiningState.say(self, puzzled)
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if here and (wanted() or puzzled != "") else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-PixelUI.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, prompt.font_size).x / 2.0 - 10.0, -prompt_height)).round()
	pointing = move_toward(pointing, 1.0 if wanted() and pointed() and not here and not busy and player.global_position.distance_to(global_position) < 300.0 else 0.0, delta * 5.0)
	pointer.modulate.a = pointing
	if pointing > 0.0: pointer.queue_redraw()
	live(delta)
	queue_redraw()

func use() -> void: pass
func live(_delta: float) -> void: pass
## The cadet died in the middle of it.
func dropped() -> void: pass

## The cadet stands still while a small game is on.
func hold(on: bool) -> void:
	busy = on
	player.can_move = not on
	player.velocity = Vector2.ZERO

func part(at: Vector2, area: Rect2, flip := false, tint := Color.WHITE, big := 2.0) -> void:
	var size := area.size * big
	draw_texture_rect_region(ART, Rect2(at, Vector2(-size.x if flip else size.x, size.y)), area, tint)
