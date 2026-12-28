extends Node2D
## Optional service relays. The original story puzzles and exits are unchanged.
## Any future planet can provide a DroneFlight subclass with its own shaft layout.
@export_enum("ARCADIA", "TRITUS") var planet:int=0
const CONSOLE=preload("res://Assets/Planet1/peak_console.png")
var flight:DroneFlight
var player:Player
var sign:WallSign

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	player=get_tree().get_first_node_in_group("player") as Player
	flight=preload("res://Field/relay_flight.gd").new()
	flight.name="RemoteFlight"
	add_child(flight)
	flight.completed.connect(service_complete)
	sign=WallSign.new()
	sign.text="Q  /  " + ("RELAY SURVEY" if planet==0 else "DIVE RELAY")
	sign.position=Vector2(-76,-100)
	sign.font_size=20
	add_child(sign)
	queue_redraw()

func _draw():
	draw_texture_rect(CONSOLE,Rect2(-16,-52,32,52),false)
	draw_rect(Rect2(-12,-36,24,5),Color("85e2df"))

func _unhandled_key_input(event:InputEvent):
	if not (event is InputEventKey) or not event.pressed or event.echo or event.ctrl_pressed or event.physical_keycode!=KEY_Q:return
	if player==null or player.is_dead or player.has_flashed_red or not player.can_move or Letterbox.busy(self) or get_tree().paused:return
	if player.global_position.distance_to(global_position)>132:return
	if flight.launch(planet):get_viewport().set_input_as_handled()

func service_complete(_id:int,reward:int):
	if GameState.take(self):
		GameState.add_coins(reward)
		Field.train(Field.active,4)
		Field.train(Field.support,2)
		Field.notice.emit("RELAY RESTORED   /   +%d COINS"%reward)
	Field.power=Field.max_power()
	Field.suit_refill(.5)
	sign.text="RELAY ONLINE"
