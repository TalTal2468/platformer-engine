class_name ShipSfx
## The ship's own sounds, made in code: a blip for the map, a low buzz for "no", and the warp drive winding up.

const RATE := 22050
static var made := {}

static func blip(f := 880.0) -> AudioStreamWAV:
	return tone("blip%d" % int(f), 0.07, func(t: float) -> float: return (0.35 if sin(TAU * f * t) > 0.0 else -0.35) * exp(-t * 45.0))

static func deny() -> AudioStreamWAV:
	return tone("deny", 0.28, func(t: float) -> float:
		return (0.4 if sin(TAU * (150.0 if t < 0.12 else 110.0) * t) > 0.0 else -0.4) * (1.0 if fmod(t, 0.14) < 0.1 else 0.0) * (1.0 - t / 0.28))

## Climbs for 2 seconds, then breaks into a long falling whoosh.
static func warp() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var s := {"p": 0.0, "low": 0.0}
	return tone("warp", 5.0, func(t: float) -> float:
		var up := clampf(t / 2.0, 0.0, 1.0)
		var f := lerpf(50.0, 420.0, up * up) if t < 2.0 else 40.0 + 90.0 * exp(-(t - 2.0) * 2.0)
		s.p += TAU * f / RATE
		s.low += (r.randf_range(-1.0, 1.0) - s.low) * (0.05 + 0.2 * up * (1.0 if t < 2.0 else exp(-(t - 2.0))))
		var env := up * 0.6 if t < 2.0 else 1.0 * exp(-(t - 2.0) * 1.1)
		return (sin(s.p) * 0.5 + sin(s.p * 1.5) * 0.2 + s.low * 1.6) * env)

static func tone(key: String, seconds: float, wave: Callable) -> AudioStreamWAV:
	if made.has(key): return made[key]
	var out := PackedFloat32Array()
	out.resize(int(RATE * seconds))
	for i in out.size(): out[i] = wave.call(float(i) / RATE)
	made[key] = Sfx.to_wav(out)
	return made[key]
