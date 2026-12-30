class_name HillCamp extends GroveCamp
## A camp of ASTRA-4's: the tent, a fire, their crates and a flag, always set up the same way. Passed once, the lamp in the tent and
## the fire burn: the cadet comes back here, and starts here on the next visit.
@export var bare := false                       ## only the tent and the fire: there is no room for more
const SMOKE := 6
var fire := Node2D.new()                        # what burns: as bright at night as by day
var lamps := []                                 # and what it lights up round it
var tint: CanvasModulate
func _init() -> void:
	slot = "hill_camp"
	reach = 130.0
	z_index = 1
	fire.draw.connect(burn)
	add_child(fire)

func dark() -> float:                           # 0 by day .. 1 at night
	if tint == null or not is_instance_valid(tint): tint = get_tree().current_scene.get_node_or_null("Tint") as CanvasModulate if get_tree().current_scene else null
	return clampf((0.9 - tint.color.r) / 0.5, 0.0, 1.0) if tint else 0.0

func light_up() -> void:
	if lamps.is_empty() and glow > 0.0:
		for q: Array in [[Vector2(-10, -60), Color(1.0, 0.8, 0.5), 7.0], [Vector2(184, -20), Color(1.0, 0.62, 0.3), 9.0]]:
			var l := PointLight2D.new()
			var g := Gradient.new()
			g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
			g.colors = PackedColorArray([Color(0.9, 0.9, 0.9), Color(0.62, 0.62, 0.62), Color(0.38, 0.38, 0.38), Color(0.2, 0.2, 0.2), Color(0.08, 0.08, 0.08), Color.BLACK])
			var t := GradientTexture2D.new()
			t.gradient = g
			t.fill = GradientTexture2D.FILL_RADIAL
			t.fill_from = Vector2(0.5, 0.5)
			t.fill_to = Vector2(1.0, 0.5)
			t.width = 64
			t.height = 64
			l.texture = t
			l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			l.texture_scale = q[2]
			l.color = q[1]
			l.position = q[0]
			l.range_z_min = -5
			add_child(l)
			lamps.append(l)
	var night := dark()
	for l: PointLight2D in lamps:
		l.enabled = night > 0.02 and glow > 0.0
		l.energy = 0.95 * night * glow * (0.92 + 0.08 * sin(clock * 7.0) * sin(clock * 3.1))
	fire.modulate = Color(1.0 / maxf(tint.color.r, 0.2), 1.0 / maxf(tint.color.g, 0.2), 1.0 / maxf(tint.color.b, 0.2)) if tint else Color.WHITE
	fire.queue_redraw()

func _draw() -> void:
	light_up()
	if not bare:
		HillsKit.camp(self, HillsKit.FLAGS[int(clock * 6.0) % 3], Vector2(-222, 2))
		HillsKit.camp(self, HillsKit.CRATES, Vector2(-172, 2))
	HillsKit.camp(self, HillsKit.TENT, Vector2(-6, 2))
	HillsKit.camp(self, HillsKit.PACK, Vector2(112, 2))
	HillsKit.camp(self, HillsKit.FIRE, Vector2(184, 4))

func burn() -> void:
	if glow <= 0.0: return
	var c := fire
	var f := 0.85 + 0.15 * sin(clock * 7.0) * sin(clock * 3.1)
	HillsKit.camp(c, HillsKit.TENT_LIT, Vector2(-6, 2), Color(1, 1, 1, glow))
	if glow > 0.5: HillsKit.camp(c, HillsKit.FIRE_LIT, Vector2(184, 4))
	for k in 7:                                                        # the flames, and what they send up
		var h := (10.0 + 18.0 * absf(sin(clock * (4.0 + k * 0.7) + k * 1.9))) * (1.0 - absf(k - 3.0) * 0.17) * glow
		c.draw_rect(Rect2(170 + k * 4, roundf((-14.0 - h) / 2.0) * 2.0, 4, h), Color8(238, 112, 48))
		if h > 12.0: c.draw_rect(Rect2(170 + k * 4, roundf((-14.0 - h * 0.55) / 2.0) * 2.0, 4, h * 0.55), Color8(255, 214, 116))
	for k in SMOKE:
		var u := fposmod(clock * 0.22 + k / float(SMOKE), 1.0)
		var s := 6.0 + 12.0 * u
		c.draw_rect(Rect2(Vector2(184 + sin(clock + k * 2.0) * 6.0 + u * 34.0 - s / 2.0, -40.0 - u * 130.0).snapped(Vector2(2, 2)), Vector2(s, s)), Color(0.92, 0.94, 0.94, 0.3 * (1.0 - u) * glow))
	for r: float in [34.0, 62.0, 96.0]:
		c.draw_rect(Rect2(184 - r, -20 - r * 0.7, r * 2, r * 1.2), Color(1.0, 0.72, 0.36, 0.06 * glow * f))
		c.draw_rect(Rect2(-54 - r, -50 - r * 0.7, r * 2, r * 1.4), Color(1.0, 0.82, 0.46, 0.055 * glow * f))
