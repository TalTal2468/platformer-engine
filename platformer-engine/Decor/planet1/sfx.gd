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
