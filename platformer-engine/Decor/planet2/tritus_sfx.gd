class_name TritusSfx
## Sounds of the deep, made in code: a bite, a sting, the great ray's song and the thing in the drop.

static var made := {}

static func make(key: String, seconds: float, wave: Callable) -> AudioStreamWAV:
	if made.has(key): return made[key]
	var out := PackedFloat32Array()
	out.resize(int(Sfx.RATE * seconds))
	for i in out.size(): out[i] = wave.call(float(i) / Sfx.RATE)
	made[key] = Sfx.to_wav(out)
	return made[key]

## Jaws snapping shut, dulled by the water.
static func bite() -> AudioStreamWAV:
	return make("bite", 0.35, func(t: float) -> float: return sin(TAU * (150.0 - 220.0 * t) * t) * exp(-t * 16.0) + 0.4 * sin(t * 9100.0 + sin(t * 5300.0) * 4.0) * exp(-t * 60.0))

## A jelly's sting: a short fizz of current.
static func sting() -> AudioStreamWAV:
	return make("sting", 0.4, func(t: float) -> float: return signf(sin(TAU * 62.0 * t)) * sin(TAU * 1300.0 * t + 6.0 * sin(TAU * 90.0 * t)) * exp(-t * 9.0) * 0.6)

## The great ray's song: two long notes sliding into each other.
static func song() -> AudioStreamWAV:
	var phase := [0.0]
	return make("song", 4.0, func(t: float) -> float:
		var f := 196.0 + 60.0 * smoothstep(0.4, 1.6, t) - 95.0 * smoothstep(2.0, 3.6, t) + 3.0 * sin(TAU * 4.5 * t)
		phase[0] += TAU * f / Sfx.RATE
		return (sin(phase[0]) + 0.3 * sin(phase[0] * 2.0) + 0.12 * sin(phase[0] * 3.01)) * sin(clampf(t / 4.0, 0.0, 1.0) * PI))

## Something enormous, a long way down.
static func groan() -> AudioStreamWAV:
	var phase := [0.0]
	return make("groan", 4.5, func(t: float) -> float:
		var f := 58.0 - 22.0 * smoothstep(0.5, 4.0, t) + 4.0 * sin(TAU * 2.1 * t)
		phase[0] += TAU * f / Sfx.RATE
		var s := sin(phase[0]) + 0.6 * sin(phase[0] * 2.0 + sin(TAU * 11.0 * t) * 0.8) + 0.35 * sin(phase[0] * 3.0)
		return s * (0.75 + 0.25 * sin(TAU * 17.0 * t)) * sin(pow(clampf(t / 4.5, 0.0, 1.0), 0.7) * PI))

# ---------------------------------------------------------------- the laboratory
## [seconds, the wave] of each sound of the lab, by name. Played with sound(); warm() bakes them all beforehand, off the
## main thread, so nothing hitches when one is first heard.
static func recipe(key: String) -> Array:
	match key:
		"bell0", "bell1", "bell2":                        # the three signal towers' notes
			var f: float = [293.7, 392.0, 523.3][int(key.right(1))]
			return [1.6, func(t: float) -> float: return (sin(TAU * f * t) + 0.45 * sin(TAU * f * 2.01 * t) * exp(-t * 3.0) + 0.2 * sin(TAU * f * 3.9 * t) * exp(-t * 9.0)) * minf(t * 90.0, 1.0) * exp(-t * 2.6)]
		"wrong": return [0.7, func(t: float) -> float: return (sin(TAU * 92.0 * t) + sin(TAU * 98.5 * t) + 0.4 * signf(sin(TAU * 46.0 * t))) * exp(-t * 4.0) * minf(t * 60.0, 1.0)]
		"crank": return [0.5, func(t: float) -> float: return sin(t * 7400.0 + sin(t * 3100.0) * 5.0) * pow(absf(sin(TAU * 7.0 * t)), 14.0) * 0.6 + sin(TAU * 120.0 * t) * exp(-fmod(t, 0.0714) * 70.0) * 0.8 * exp(-t * 2.0)]
		"drone":                                          # loops: every part of it comes round in 8 s
			return [8.0, func(t: float) -> float: return sin(TAU * 41.25 * t) + 0.8 * sin(TAU * 43.5 * t) + 0.35 * sin(TAU * 61.875 * t + sin(TAU * 0.25 * t) * 2.0) + 0.16 * sin(TAU * 165.0 * t + sin(TAU * 0.125 * t) * 6.0) * (0.5 + 0.5 * sin(TAU * 0.25 * t))]
		"creak":                                          # the hull giving, a little at a time
			var phase := [0.0, 0.0]
			return [2.6, func(t: float) -> float:
				phase[0] += (26.0 + 34.0 * sin(t * 2.3) * sin(t * 2.3)) / Sfx.RATE
				phase[1] += TAU * (190.0 + 70.0 * sin(t * 1.9) + 24.0 * sin(t * 7.0)) / Sfx.RATE
				var grip := exp(-fmod(phase[0], 1.0) * 7.0)
				return (sin(phase[1]) + 0.6 * sin(phase[1] * 2.7) + 0.3 * sin(phase[1] * 5.3)) * grip * sin(clampf(t / 2.6, 0.0, 1.0) * PI)]
		"knock":                                          # three, unhurried, on the other side of something thick
			return [2.2, func(t: float) -> float:
				var u := fmod(t, 0.62)
				return (sin(TAU * (74.0 - 30.0 * u) * u) * exp(-u * 13.0) + 0.3 * sin(TAU * 410.0 * u) * exp(-u * 45.0)) if t < 1.86 else 0.0]
		"warden":                                         # a horn blown at the bottom of a well, and something wet in it
			var phase := [0.0]
			return [3.0, func(t: float) -> float:
				phase[0] += TAU * (44.0 + 26.0 * smoothstep(0.0, 0.5, t) - 34.0 * smoothstep(0.9, 2.8, t)) / Sfx.RATE
				var s := sin(phase[0]) + 0.7 * sin(phase[0] * 1.5 + 2.0 * sin(TAU * 27.0 * t)) + 0.5 * signf(sin(phase[0] * 2.0)) * (0.5 + 0.5 * sin(TAU * 13.0 * t))
				return s * sin(pow(clampf(t / 3.0, 0.0, 1.0), 0.6) * PI)]
		"ping":                                           # its call: a clean note going out, and the cave giving it back
			return [2.2, func(t: float) -> float:
				var s := 0.0
				for k in 4:
					var u := t - k * 0.34
					if u > 0.0: s += sin(TAU * (720.0 - 150.0 * u) * u) * exp(-u * 5.0) * minf(u * 60.0, 1.0) * pow(0.5, k)
				return s]
		"scream":                                         # rising out of a growl, tearing, and dropping back into it
			var phase := [0.0]
			return [2.3, func(t: float) -> float:
				phase[0] += TAU * (70.0 + 620.0 * smoothstep(0.15, 0.6, t) - 520.0 * smoothstep(1.0, 2.1, t) + 40.0 * sin(TAU * 23.0 * t)) / Sfx.RATE
				var s := sin(phase[0] + 3.0 * sin(phase[0] * 0.5)) + 0.6 * sin(phase[0] * 0.25) + 0.4 * signf(sin(phase[0] * 0.5)) * (0.5 + 0.5 * sin(TAU * 31.0 * t))
				return s * minf(t * 12.0, 1.0) * exp(-maxf(t - 1.1, 0.0) * 2.6) * 0.8]
		"gong":                                           # a horn the size of a house
			var phase := [0.0]
			return [3.2, func(t: float) -> float:
				phase[0] += TAU * (98.0 + 1.5 * sin(TAU * 5.0 * t)) / Sfx.RATE
				return (sin(phase[0]) + 0.6 * sin(phase[0] * 2.0) + 0.45 * sin(phase[0] * 3.0) + 0.25 * sin(phase[0] * 4.02)) * minf(t * 6.0, 1.0) * exp(-maxf(t - 1.6, 0.0) * 2.4)]
		"squeal":                                         # the pink ones, startled
			return [1.3, func(t: float) -> float: return (sin(TAU * 1250.0 * t + 9.0 * sin(TAU * 19.0 * t)) + 0.5 * sin(TAU * 1880.0 * t + 5.0 * sin(TAU * 31.0 * t))) * exp(-t * 2.4) * minf(t * 50.0, 1.0) * 0.6]
		"shriek":
			var phase := [0.0]
			return [1.4, func(t: float) -> float:
				phase[0] += TAU * (560.0 - 330.0 * t + 90.0 * sin(TAU * 11.0 * t)) / Sfx.RATE
				return (sin(phase[0] + 2.4 * sin(phase[0] * 0.51)) + 0.5 * sin(phase[0] * 0.25)) * exp(-t * 2.2) * minf(t * 30.0, 1.0)]
		"tick": return [0.12, func(t: float) -> float: return sin(TAU * 1900.0 * t) * exp(-t * 90.0) + 0.5 * sin(TAU * 240.0 * t) * exp(-t * 40.0)]
	return [0.1, func(_t: float) -> float: return 0.0]

const LAB := ["bell0", "bell1", "bell2", "wrong", "crank", "drone", "creak", "knock", "tick", "warden", "shriek", "ping", "scream", "gong", "squeal"]

static func bake(key: String) -> AudioStreamWAV:
	var r := recipe(key)
	var wave: Callable = r[1]
	var out := PackedFloat32Array()
	out.resize(int(Sfx.RATE * float(r[0])))
	for i in out.size(): out[i] = wave.call(float(i) / Sfx.RATE)
	var w := Sfx.to_wav(out)
	if key == "drone":
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = out.size()
	return w

static func sound(key: String) -> AudioStreamWAV:
	if not made.has(key): made[key] = bake(key)
	return made[key]

static func bake_all() -> Dictionary:
	var out := {}
	for key: String in LAB: out[key] = bake(key)
	return out

## Starts baking them. Keep the thread, and hand it to warmed() once it is no longer alive (or the scene is closing).
static func warm() -> Thread:
	for early: Callable in [bite, sting, song, groan, Sfx.boom, Sfx.knock, Sfx.alien]: early.call()     # made once, while the level loads: half a second that would be a hitch later
	if made.has(LAB[0]): return null
	var t := Thread.new()
	t.start(TritusSfx.bake_all)
	return t

static func warmed(t: Thread) -> void:
	made.merge(t.wait_to_finish())
