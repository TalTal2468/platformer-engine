class_name CitySound extends Node
## What each city of TERRA sounds like: a bed or two under everything (they run into themselves without a seam), and now and
## then something far away. CityDay puts one in every city. All of it goes through the Nature bus, so films hush it.

## city: [[sound, dB, how much quieter by night, how much quieter up high]]
const BEDS := {
	CityDay.City.RETRANIA: [["city_traffic", -25.0, 3.0, 12.0]], CityDay.City.CAPE: [["city_traffic", -37.0, 5.0, 8.0]],
	CityDay.City.CUSCO: [["winter_wind", -38.0, -3.0, -8.0]], CityDay.City.NORDHAVN: [["harbor", -11.0, 2.0, 6.0], ["winter_wind", -34.0, -3.0, -6.0]],
	CityDay.City.SOLHARA: [["city_traffic", -34.0, 4.0, 10.0]]}
## city: [[sound, dB, pitch from, pitch to, seconds between them from, to]]
const CALLS := {
	CityDay.City.RETRANIA: [["train_screech", -40.0, 0.8, 0.95, 50.0, 110.0]], CityDay.City.CAPE: [["ship_horn", -33.0, 0.7, 0.85, 60.0, 130.0]],
	CityDay.City.CUSCO: [["condor_call", -25.0, 0.8, 0.95, 24.0, 60.0]], CityDay.City.NORDHAVN: [["ship_horn", -27.0, 0.62, 0.8, 38.0, 90.0], ["diesel_horn", -34.0, 0.8, 1.0, 45.0, 120.0]],
	CityDay.City.SOLHARA: [["eagle", -24.0, 0.85, 1.05, 26.0, 70.0]]}
const SEAM := 3.0

var city := CityDay.City.RETRANIA
var beds := []             # [player now, player before, its row]
var waits := []

## Far off: dull, and it hangs in the air a while.
static func far_bus() -> StringName:
	if AudioServer.get_bus_index(&"Far") == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, &"Far")
		AudioServer.set_bus_send(i, Sfx.nature_bus())
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 1100.0
		AudioServer.add_bus_effect(i, low)
		var room := AudioEffectReverb.new()
		room.room_size = 0.85
		room.damping = 0.7
		room.wet = 0.35
		AudioServer.add_bus_effect(i, room)
	return &"Far"

func _ready() -> void:
	for row: Array in BEDS[city]: beds.append([start(row, 0.0), null, row])
	for row: Array in CALLS[city]: waits.append(randf_range(row[4] * 0.3, row[5] * 0.6))

func start(row: Array, from: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.file(row[0])
	p.volume_db = -70.0
	p.bus = Sfx.nature_bus()
	add_child(p)
	p.play(from)
	return p

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var up := clampf((-250.0 - cam.get_screen_center_position().y) / 1500.0, 0.0, 1.0) if cam else 0.0
	for b: Array in beds:
		var row: Array = b[2]
		var p: AudioStreamPlayer = b[0]
		if not p.playing or p.get_playback_position() > p.stream.get_length() - SEAM:
			if b[1] != null: (b[1] as Node).queue_free()
			b[1] = p
			b[0] = start(row, 0.0)
		var loud: float = row[1] - row[2] * CityDay.amount(CityDay.NIGHT) - row[3] * up
		b[0].volume_db = move_toward(b[0].volume_db, loud, delta * (40.0 if b[0].volume_db < loud else 6.0) / SEAM * 2.0)
		if b[1] != null: b[1].volume_db = move_toward(b[1].volume_db, -70.0, delta * 30.0 / SEAM)
	if Letterbox.cutscene(self): return
	for i in waits.size():
		waits[i] -= delta
		if waits[i] > 0.0: continue
		var row: Array = CALLS[city][i]
		waits[i] = randf_range(row[4], row[5])
		Sfx.play_part(self, row[0], row[1], 0.0, 0.0, randf_range(row[2], row[3]), far_bus())
