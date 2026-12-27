class_name Updraft extends Node2D
@warning_ignore_start("integer_division")
## Wind going up the mountain: it carries the cadet. This node: the middle of its bottom. At the top it holds them there.

@export var size := Vector2(220, 830)
@export var lift := 680.0
@export var mouth := true                # comes out of a carved stone in the ground

var player: Player
var clock := 0.0
var inside := false
var sound: AudioStreamPlayer

func _ready() -> void:
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	sound = AudioStreamPlayer.new()
	sound.stream = Sfx.looped("wind")
	sound.volume_db = -60.0
	sound.pitch_scale = 1.5
	sound.bus = Sfx.nature_bus()
	add_child(sound)

func _physics_process(delta: float) -> void:
	clock += delta
	if player == null: return
	var me := player.global_position - global_position
	inside = player.can_move and not player.is_dead and absf(me.x) < size.x / 2.0 and me.y < 6.0 and me.y > -size.y - 60.0
	if inside:
		var want := -clampf((me.y + size.y) * 3.0, -120.0, lift)       # softer near the top, and there it holds
		player.velocity.y = move_toward(player.velocity.y, want, delta * (3200.0 + player.gravity * player.gravity_multiplier))
		player.jumps = maxi(player.jumps, player.max_jumps - 1)
	var loud := -19.0 if inside else -60.0
	sound.volume_db = move_toward(sound.volume_db, loud, delta * (120.0 if inside else 40.0))
	if inside and not sound.playing: sound.play()
	elif sound.volume_db <= -59.0 and sound.playing: sound.stop()
	if me.length() < size.y + 1300.0: queue_redraw()

func _draw() -> void:
	var half := size.x / 2.0
	for i in 5: draw_rect(Rect2(-half + i * 10, -size.y * (1.0 - i * 0.05), size.x - i * 20, size.y * (1.0 - i * 0.05)), Color(0.86, 0.96, 1.0, 0.022))
	for i in 34:
		var a := fposmod(i * 0.61803, 1.0)
		var speed := 0.35 + 0.35 * fposmod(i * 0.377, 1.0)
		var u := fposmod(clock * speed + i * 0.171, 1.0)
		var x := roundf((lerpf(-half + 8.0, half - 8.0, a) + sin(u * 7.0 + i) * 10.0) / 2.0) * 2.0
		var y := roundf(-u * size.y / 2.0) * 2.0
		var fade := sin(PI * u)
		if i % 4 == 0:                                                  # leaves, and petals from the market
			var c: Color = [Color8(196, 208, 118), Color8(236, 96, 130), Color8(255, 212, 108)][i / 4 % 3]
			draw_rect(Rect2(x, y, 6, 4) if int(clock * 8.0 + i) % 2 else Rect2(x, y, 4, 6), Color(c, fade))
		else: draw_rect(Rect2(x, y, 2, 24.0 + 40.0 * speed), Color(1, 1, 1, 0.42 * fade))
	if not mouth: return
	draw_rect(Rect2(-half - 12, -12, size.x + 24, 14), Color8(134, 124, 130))
	draw_rect(Rect2(-half - 12, -12, size.x + 24, 4), Color8(222, 210, 192))
	for i in int(size.x / 24.0): draw_rect(Rect2(-half + 6 + i * 24, -8, 12, 8), Color8(48, 160, 164) if (int(clock * 5.0) + i) % 4 else Color8(190, 250, 244))
