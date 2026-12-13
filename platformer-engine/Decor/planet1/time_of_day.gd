class_name TimeOfDay extends Node
## The time of day: dawn, day, dusk or night, and the light that goes with it. The sky's colours change, the world
## is tinted (a CanvasModulate), and the stars and moon come out at night (NightSky). It stays put until turn()
## moves it on to the next time of day (the builders' Sundial), over a few seconds.
## Other things ask amount(k) how much it is that time now, to wake up, rise or appear.

## The weather (its sky colours are the ones changed, so a storm still darkens them), the tint over the world,
## and the sky gradient (used directly when there is no Rain).
@export var rain: NodePath
@export var tint: NodePath
@export var sky: NodePath
## 0 dawn, 1 day, 2 dusk, 3 night.
@export_range(0, 3) var phase := 1
@export var turn_seconds := 2.6

signal turned(phase: int)

const DAWN := 0
const DAY := 1
const DUSK := 2
const NIGHT := 3
const TOPS := [Color(0.5, 0.5, 0.74), Color(), Color(0.34, 0.25, 0.46), Color(0.04, 0.06, 0.15)]
const HORIZONS := [Color(0.98, 0.76, 0.64), Color(), Color(0.97, 0.5, 0.34), Color(0.1, 0.14, 0.28)]
const TINTS := [Color(0.9, 0.84, 0.9), Color(1, 1, 1), Color(1.0, 0.74, 0.62), Color(0.34, 0.4, 0.64)]

var pos := 1.0                   # where the day is: 0 dawn .. 3 night, between them while turning
var target := 1.0
var day_top := Color()
var day_horizon := Color()
var have_day := false

func _ready() -> void:
	add_to_group("time_of_day")
	pos = phase
	target = phase

func turning() -> bool:
	return absf(pos - target) > 0.001

## On to the next time of day.
func turn() -> void:
	if turning(): return
	target = pos + 1.0
	phase = posmod(int(roundf(target)), 4)
	var t := create_tween()
	t.tween_property(self, "pos", target, turn_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		pos = fposmod(target, 4.0)
		target = pos
		turned.emit(phase))

## Spun round by something that isn't the dial (the orrery): the sky races through `loops` whole days (night, day,
## night, day...) and lands right back where it was. Nothing changes; only the dial really moves the time.
func whirl(loops := 2, seconds := 4.4) -> void:
	if turning(): return
	var from := pos
	target = pos + 4.0 * loops
	var t := create_tween()
	t.tween_property(self, "pos", target, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		pos = from
		target = from)

## How much it is this time of day now (0..1): 1 when it is, fading in and out over a turn.
func amount(k: int) -> float:
	var d := absf(fposmod(pos - k + 2.0, 4.0) - 2.0)
	return clampf(1.0 - d, 0.0, 1.0)

func blend(list: Array) -> Color:
	var c := Color(0, 0, 0, 0)
	for k in 4:
		var w := amount(k)
		if w > 0.0: c += (list[k] as Color) * w
	return c

func _process(_delta: float) -> void:
	var r := get_node_or_null(rain) as Rain
	var s := get_node_or_null(sky) as CanvasItem
	var mat := s.material as ShaderMaterial if s else null
	if not have_day:                                  # the level's own sky is the day's
		have_day = true
		if r:
			day_top = r.sky_top
			day_horizon = r.sky_horizon
		elif mat:
			day_top = mat.get_shader_parameter("top_color")
			day_horizon = mat.get_shader_parameter("horizon_color")
	var tops := TOPS.duplicate()
	tops[DAY] = day_top
	var horizons := HORIZONS.duplicate()
	horizons[DAY] = day_horizon
	var top := blend(tops)
	var horizon := blend(horizons)
	if r:
		r.sky_top = top
		r.sky_horizon = horizon
	elif mat:
		mat.set_shader_parameter("top_color", top)
		mat.set_shader_parameter("horizon_color", horizon)
	var cm := get_node_or_null(tint) as CanvasModulate
	if cm: cm.color = blend(TINTS)

## A soft round light (for things that glow in the dark).
static func glow_light(color: Color, radius: float) -> PointLight2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0, 0, 0, 0))       # black as well as clear at the edge, or the light shows its square
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	var l := PointLight2D.new()
	l.texture = tex
	l.texture_scale = radius / 64.0
	l.color = color
	l.energy = 0.0
	l.range_z_min = -10           # the world, not the far backdrop (z -50)
	return l
