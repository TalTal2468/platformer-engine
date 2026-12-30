extends CanvasLayer
## The upgrade shop. A shop on TERRA opens it to buy (open_category); Tab opens it anywhere, as a catalogue to look through.
## The game waits while it is open, the city goes on. What it looks like, and who is behind the counter: ShopScreen.

const SHOP_ACTION := "shop"

var is_open := false
var paused_by_shop := false
var can_shop := false            # true only in a shop
var filter_category := ""        # the shop it was opened in ("": the catalogue)
var screen: ShopScreen


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("upgrade_shop")
	screen = ShopScreen.new()
	screen.hide()
	add_child(screen)
	screen.leave.connect(_close)
	Upgrades.changed.connect(screen.refresh)


func _exit_tree() -> void:
	if paused_by_shop:
		Alive.resume(get_tree())
		paused_by_shop = false


func _input(event: InputEvent) -> void:
	if not is_open and get_tree().paused: return
	if event.is_action_pressed(SHOP_ACTION):
		# never opens over a cutscene or another screen (closing always works)
		if not is_open and Letterbox.busy(self): return
		_toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and screen.key(event):
		get_viewport().set_input_as_handled()


func _toggle() -> void:
	if is_open: _close()
	else:
		can_shop = false
		filter_category = ""
		_open()


## Step up to the counter of that shop.
func open_category(category: String) -> void:
	can_shop = true
	filter_category = category
	_open()


func _open() -> void:
	is_open = true
	screen.show()
	if not get_tree().paused:
		Alive.pause(get_tree())
		paused_by_shop = true
	screen.open(filter_category, can_shop)


func _close() -> void:
	if not is_open: return
	is_open = false
	screen.hush()
	screen.hide()
	if paused_by_shop:
		Alive.resume(get_tree())
		paused_by_shop = false
