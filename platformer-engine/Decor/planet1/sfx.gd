class_name Sfx
## Sounds made in code (the game has no sound files for these): a deep thud, and the roar of rushing water.

const RATE := 22050

static var _boom: AudioStreamWAV
static var _rush: AudioStreamWAV

## A big, deep thud: a low boom dropping in pitch, with a crack of noise at the start.
static func boom() -> AudioStreamWAV:
	if _boom: return _boom
	var n := int(RATE * 2.2)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var brown := 0.0
	var low := 0.0
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in n:
		var t := float(i) / RATE
		var attack := 1.0 - exp(-t * 400.0)
		var f := 34.0 + 70.0 * exp(-t * 7.0)
		phase += TAU * f / RATE
		brown = clampf(brown + r.randf_range(-1.0, 1.0) * 0.08, -1.0, 1.0) * 0.995
		low += (brown - low) * 0.08
		var body := sin(phase) * exp(-t * 2.4) * attack
		var sub := sin(phase * 0.5) * exp(-t * 1.6) * attack * 0.6
		var crack := r.randf_range(-1.0, 1.0) * exp(-t * 30.0) * 0.35
		var tail := low * exp(-t * 1.3) * 1.6
		out[i] = body * 0.75 + sub + crack + tail
	_boom = to_wav(out)
	return _boom

## Water roaring away: a deep rushing noise that swells over `seconds` and cuts off.
static func rush(seconds: float) -> AudioStreamWAV:
	if _rush: return _rush
	var n := int(RATE * seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var brown := 0.0
	var a := 0.0
	var b := 0.0
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in n:
		var t := float(i) / n
		var white := r.randf_range(-1.0, 1.0)
		brown = clampf(brown + white * 0.06, -1.0, 1.0) * 0.996
		a += (white - a) * 0.18                # the hiss of the water
		b += (a - b) * 0.25
		var swell := pow(t, 1.6) * minf(1.0, (1.0 - t) * 30.0)
		out[i] = (brown * 1.4 + b * 0.5) * (0.15 + 0.85 * swell)
	_rush = to_wav(out)
	return _rush

static func to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.001
	for s in samples: peak = maxf(peak, absf(s))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] / peak, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

## Plays a sound once from `parent` (the player is freed when it ends).
static func play(parent: Node, stream: AudioStream, volume_db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	parent.add_child(p, false, Node.INTERNAL_MODE_FRONT)
	p.finished.connect(p.queue_free)
	p.play()

static var _roar: AudioStreamWAV

## The steady roar of a waterfall, looping without a seam.
static func roar() -> AudioStreamWAV:
	if _roar: return _roar
	var n := RATE * 3
	@warning_ignore("integer_division")
	var m := RATE / 2                              # the overlap faded across the loop point
	var raw := PackedFloat32Array()
	raw.resize(n + m)
	var brown := 0.0
	var a := 0.0
	var b := 0.0
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in n + m:
		var white := r.randf_range(-1.0, 1.0)
		brown = clampf(brown + white * 0.05, -1.0, 1.0) * 0.997
		a += (white - a) * 0.3
		b += (a - b) * 0.3
		raw[i] = brown * 1.2 + b * 0.6 + sin(i * 0.004) * 0.05
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = raw[i]
		if i < m:
			var k := float(i) / m
			out[i] = raw[i] * k + raw[n + i] * (1.0 - k)
	_roar = to_wav(out)
	_roar.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_roar.loop_begin = 0
	_roar.loop_end = n
	return _roar

static var _knock: AudioStreamWAV

## A board knocked into place: two quick dull taps of wood on wood.
static func knock() -> AudioStreamWAV:
	if _knock: return _knock
	var out := PackedFloat32Array()
	out.resize(int(RATE * 0.26))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var soft := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for tap: Vector2 in [Vector2(0.0, 0.7), Vector2(0.1, 1.0)]:      # when, how hard
			var u := t - tap.x
			if u < 0.0: continue
			v += tap.y * (sin(u * TAU * 210.0) * exp(-u * 38.0) + 0.5 * sin(u * TAU * 540.0) * exp(-u * 70.0))
			soft += (r.randf_range(-1.0, 1.0) - soft) * 0.35
			v += tap.y * soft * 0.7 * exp(-u * 120.0)
		out[i] = v
	_knock = to_wav(out)
	return _knock

# ---------------------------------------------------------------- recorded sounds (Assets/Sounds)
const SOUNDS := "res://Assets/Sounds/%s.mp3"

static func file(n: String) -> AudioStream:
	return load(SOUNDS % n)

## A recorded sound set to loop (its own copy, so the one-shot version stays one-shot).
static func looped(n: String) -> AudioStream:
	var s := (load(SOUNDS % n) as AudioStreamMP3).duplicate() as AudioStreamMP3
	s.loop = true
	return s

## Plays (part of) a recorded sound once: from `from` seconds, for `length` seconds (0: to the end, else faded out).
static func play_part(parent: Node, n: String, volume_db := 0.0, from := 0.0, length := 0.0, pitch := 1.0, bus := &"Master") -> void:
	if parent == null or not parent.is_inside_tree(): return
	var p := AudioStreamPlayer.new()
	p.stream = file(n)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.bus = bus
	parent.add_child(p, false, Node.INTERNAL_MODE_FRONT)
	p.finished.connect(p.queue_free)
	p.play(from)
	if length > 0.0:
		var t := p.create_tween()
		t.tween_interval(maxf(length - 0.4, 0.0))
		t.tween_property(p, "volume_db", -60.0, 0.4)
		t.tween_callback(p.queue_free)

static var _alien: AudioStreamWAV

## Builder machinery waking: not a beep but a glassy chord that blooms in, its notes sliding together, shimmering,
## with a low hum under it - nothing a human console would make.
static func alien() -> AudioStreamWAV:
	if _alien: return _alien
	var secs := 2.4
	var n := int(RATE * secs)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes := [[220.0, 1.0], [277.2, 0.8], [329.6, 0.7], [415.3, 0.5], [554.4, 0.3]]   # an odd, open chord
	var phases := PackedFloat32Array([0, 0, 0, 0, 0])
	var hum := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := (1.0 - exp(-t * 3.0)) * exp(-maxf(t - 0.9, 0.0) * 2.2)
		var s := 0.0
		for k in notes.size():
			var slide := 1.0 + 0.06 * exp(-t * 4.0) * (1.0 if k % 2 == 0 else -1.0)      # notes slide into tune
			var f: float = notes[k][0] * slide * (1.0 + 0.004 * sin(TAU * (5.0 + k) * t))
			phases[k] += TAU * f / RATE
			var tri := asin(sin(phases[k])) * 0.64                                       # soft, glassy
			s += tri * notes[k][1] * (0.6 + 0.4 * sin(TAU * (0.7 + k * 0.3) * t + k))    # each shimmering on its own
		hum += TAU * 55.0 / RATE
		s += sin(hum) * 0.5 * (1.0 - exp(-t * 2.0)) * exp(-t * 0.8)
		out[i] = s * env
	_alien = to_wav(out)
	return _alien

# ---------------------------------------------------------------- buses and engines
const NATURE := &"Nature"

## The bus the world's own sounds go through (birds, water, wind, thunder), so cutscenes can hush them.
static func nature_bus() -> StringName:
	if AudioServer.get_bus_index(NATURE) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, NATURE)
		AudioServer.set_bus_send(i, &"Master")
	return NATURE

## A ship's engine: the rocket rumble looping, silent until its owner turns it up (see engine_to).
static func engine(parent: Node) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = looped("rocket_rumble")
	p.volume_db = -60.0
	parent.add_child(p, false, Node.INTERNAL_MODE_FRONT)
	p.play()
	return p

## Eases an engine towards a thrust (0 off .. 1 full burn): louder and a little higher as it burns harder.
static func engine_to(p: AudioStreamPlayer, thrust: float, delta: float, loud_db := -16.0) -> void:
	if p == null or not p.is_inside_tree(): return
	var target := -60.0 if thrust <= 0.01 else lerpf(loud_db - 18.0, loud_db, clampf(thrust, 0.0, 1.0))
	# under the narrator: dip right down while anyone's talking
	var n := p.get_tree().get_first_node_in_group("narrator") as AudioStreamPlayer
	if n and n.playing and target > -60.0: target -= 10.0
	p.volume_db = move_toward(p.volume_db, target, delta * 30.0)
	p.pitch_scale = move_toward(p.pitch_scale, 0.85 + 0.25 * clampf(thrust, 0.0, 1.0), delta)
