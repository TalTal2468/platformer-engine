extends CanvasLayer
## A shared, optional dialogue / journal / interior fitting UI, in the look of the shop.
const FITTING_NAMES := {"garden": "BOTANY RACK", "nook": "READING NOOK", "tank": "KELP FISH TANK"}
var mode := ""
var owns_pause := false
var page: Control
var box: VBoxContainer
var clock := 0.0
var talks := 0
var asked_ivo := false       # the archive was opened from a talk
var talk: TalkBox
var radio := false          # over the buoy on TRITUS, or a field radio on ARCADIA
var buoy: Node               # ... which one

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	clock += delta

func open(id: String) -> void:
	if get_tree().paused or Letterbox.busy(self): return
	mode = id
	asked_ivo = false
	owns_pause = true
	Alive.pause(get_tree())
	Sfx.play(self, ShipSfx.blip(), -18.0)
	rebuild()

func _exit_tree() -> void:
	if owns_pause: Alive.resume(get_tree())

func close() -> void:
	if not owns_pause: return
	owns_pause = false
	if is_instance_valid(page): page.queue_free()
	page = null
	Alive.resume(get_tree())

func _input(event: InputEvent) -> void:
	if owns_pause and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if back_to() != "": show_page(back_to())
		else: close()

## The page ESC goes back to ("": it closes).
func back_to() -> String:
	if mode.begins_with("entry:"): return "archive"
	if mode.get_slice(":", 0) in ["topics", "topic", "more"]: return mode.get_slice(":", 1)
	if ":" in mode: return Quests.LIST[mode.get_slice(":", 1)].from
	if radio and mode != "radio" and People.WHO.has(mode): return "radio"
	return "ivo" if mode == "archive" and asked_ivo else ""

func show_page(id: String) -> void:
	if id == "archive" and People.WHO.has(mode): asked_ivo = true
	mode = id
	rebuild()

func line(content: String, tint: Color = PixelUI.TEXT, font_size: int = 20, into: Container = null) -> Label:
	var label := PixelUI.label(content.to_upper(), font_size, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 4)
	(into if into else box).add_child(label)
	return label

func action(content: String, callback: Callable, disabled := false, into: Container = null) -> void:
	var btn := Button.new()
	btn.text = content
	btn.disabled = disabled
	btn.focus_mode = Control.FOCUS_NONE
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_override("font", PixelUI.font())
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", PixelUI.TEXT)
	btn.add_theme_color_override("font_disabled_color", PixelUI.TEXT_DIM)
	var looks := {"normal": PixelUI.BG_BTN, "hover": PixelUI.BG_BTN_HOVER, "pressed": PixelUI.BG_BTN_DOWN, "disabled": PixelUI.BG_ROW}
	for look: String in looks:
		var style := PixelUI.box(looks[look], PixelUI.BORDER if look == "hover" else PixelUI.BORDER_DIM, 2, 7)
		style.border_width_left = 4
		style.content_margin_left = 12
		btn.add_theme_stylebox_override(look, style)
	btn.pressed.connect(func() -> void:
		Sfx.play(self, ShipSfx.blip(660.0), -18.0)
		callback.call())
	(into if into else box).add_child(btn)

func rebuild() -> void:
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	var screen := get_viewport().get_visible_rect().size
	page = Control.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if converse(): return
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	page.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	page.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf((860 if shelves().size() < 3 else 1080) if mode == "archive" else 740, screen.x - 32), 0)
	var frame := PixelUI.box(Color(0.04, 0.05, 0.09, 0.97), PixelUI.BORDER, 2, 22)
	frame.border_width_left = 5
	panel.add_theme_stylebox_override("panel", frame)
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	panel.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE      # (a bar that comes and goes would wrap the words anew for ever)
	outer.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	box.minimum_size_changed.connect(func() -> void:            # as high as what is in it, up to the screen's edge
		scroll.custom_minimum_size.y = minf(box.get_combined_minimum_size().y, screen.y - 150.0))
	scroll.add_child(box)
	match mode:
		"archive": archive_page()
		"outfit": outfit_page()
		_: entry_page(mode.trim_prefix("entry:"))
	action("ESC  -  BACK" if back_to() != "" else "ESC  -  CLOSE", show_page.bind(back_to()) if back_to() != "" else close, false, outer)

## The planets in the archive: VULCAN once the cadet has been there.
func shelves() -> Array: return ["arcadia", "tritus"] + (["vulcan"] if GameState.planets_reached.has("vulcan") or Crew.found("vulcan") > 0 else [])

func archive_page() -> void:
	line("EXPEDITION ARCHIVE", PixelUI.TEAL, 30)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 20)
	box.add_child(pair)
	var planets := shelves()
	for planet: String in planets:
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.size_flags_stretch_ratio = 1.0
		side.custom_minimum_size.x = 380 if planets.size() < 3 else 290
		side.add_theme_constant_override("separation", 6)
		pair.add_child(side)
		var rows := Crew.on_planet(planet)
		line("%s   %d / %d" % [StarSystem.find(planet).name, Crew.found(planet), rows.size()], PixelUI.GOLD, 20, side)
		for row: Array in rows:
			if Crew.archive.has(row[0]): action(row[1], show_page.bind("entry:" + row[0]), false, side)
			else: action("?  " + row[2], Callable(), true, side)
		line(Crew.theory(planet), PixelUI.TEXT_DIM, 20, side)

func entry_page(id: String) -> void:
	for row: Array in Crew.EVIDENCE:
		if row[0] != id: continue
		line(row[1], PixelUI.TEAL, 30)
		var split := HBoxContainer.new()
		split.add_theme_constant_override("separation", 22)
		box.add_child(split)
		var tex: Texture2D = Crew.picture(row)
		var image := TextureRect.new()
		image.texture = tex
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.custom_minimum_size = tex.get_size() * 4.0
		image.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		split.add_child(image)
		line(Crew.archive.get(id, ""), PixelUI.TEXT, 20, split).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func outfit_page() -> void:
	line("SHIP FITTINGS", PixelUI.TEAL, 30)
	line("Make the place your own. None of it changes how you move.", PixelUI.TEXT_DIM)
	line("STYLE COINS: %d   (FROM QUESTS)" % GameState.style_coins, PixelUI.GOLD)
	action("HULL TRIM   -   " + ["ARRO ORANGE", "TEAL", "SILVER"][Crew.trim], func() -> void:
		Crew.cycle_trim()
		rebuild())
	for id: String in Crew.FITTINGS:
		var cost: int = Crew.FITTINGS[id]
		var state := "PUT AWAY" if Crew.installed.get(id, false) else "PUT OUT"
		if not Crew.owned.has(id): state = "%d STYLE COINS" % cost if Crew.can_fit(id) else "LAND ON %s FIRST" % StarSystem.find(Crew.NEEDS[id]).name
		action(FITTING_NAMES[id] + "   -   " + state, fit.bind(id), not Crew.owned.has(id) and (GameState.style_coins < cost or not Crew.can_fit(id)))

# ---------------------------------------------------------------- conversations (TalkBox)
## Whether this page is one; if so, it is set up.
func converse() -> bool:
	var what := mode.get_slice(":", 0)
	var about := mode.get_slice(":", 1) if ":" in mode else ""
	if People.WHO.has(mode): talk_page()
	elif mode == "radio": radio_page()
	elif what in ["quest", "ask", "wrong", "thanks", "again"]: quest_page(what, about)
	elif what == "topics": topics_page(about)
	elif what == "more": more_page(about)
	elif what == "topic": topic_page(about, int(mode.get_slice(":", 2)))
	else: return false
	return true

func speak(who: String, text: String, mood := "") -> void:
	talk = TalkBox.new()
	talk.who = who
	talk.radio = radio
	talk.mood = mood
	talk.say(text)
	page.add_child(talk)
	talk.on_end = func() -> void:
		if back_to() != "": show_page(back_to())
		else: close()

func talk_page() -> void:
	var who := mode
	var first := Crew.meet(who)
	var here: Array = People.WHO[who].get("arcadia", []) if radio and Quests.air == "arcadia" else []
	if who == "astrid" and not radio and Quests.gear_waits():
		Quests.flag("gear_got")
		Quests.toast.emit("CLIMBING GEAR", "FOUR ANCHORS, A HAMMER AND A LOT OF ROPE", PixelUI.GOLD)
		speak(who, "There you are. You thawed a works that froze before you were born, so you can be trusted with *this*. Four anchors, a hammer, rope. They were my mother's. Solid rock holds. Cracked rock lies. And ice only holds as long as the *sun* doesn't look at it.", "happy")
	elif who == "astrid" and Quests.gap_talk(radio) != "": gap_page(Quests.gap_talk(radio))
	elif who == "illari" and Quests.shade_talk(radio) != "": shade_page(Quests.shade_talk(radio))
	elif not here.is_empty() and (not first or not People.WHO[who].has("first") or People.WHO[who].has("first_call")):
		speak(who, People.WHO[who].first_call if first and People.WHO[who].has("first_call") else here[(Crew.calls.get(who, 0)) % here.size()], "happy")
		if not first: Crew.calls[who] = Crew.calls.get(who, 0) + 1
	elif People.WHO[who].has("first"):
		var chat: Array = People.WHO[who].chat
		speak(who, People.WHO[who].first if first else chat[talks % chat.size()], "happy")
		talks += int(not first)
	else: speak(who, mira_says(first) if who == "mira" else ivo_says(first), "happy")
	for id: String in Quests.of_person(who): if Quests.ready_to_hand_in(id): talk.add_choice(Quests.LIST[id].title, hand_in.bind(id), "?")
	var fresh := offers(who)
	for id: String in fresh.slice(0, 4): talk.add_choice(Quests.LIST[id].title, show_page.bind("quest:" + id), "!")
	for id: String in Quests.of_person(who): if Quests.active(id) and not Quests.ready_to_hand_in(id): talk.add_choice("ABOUT " + Quests.LIST[id].title, show_page.bind("again:" + id))
	if fresh.size() > 4: talk.add_choice("WHAT ELSE IS THERE TO DO?", show_page.bind("more:" + who), "!")
	if People.WHO[who].has("ask"): talk.add_choice("LET'S TALK", show_page.bind("topics:" + who))
	if who == "ivo" and not radio: talk.add_choice("OPEN THE ARCHIVE", show_page.bind("archive"))
	talk.add_choice("CALL SOMEBODY ELSE" if radio else "SEE YOU", show_page.bind("radio") if radio else close)

## Astrid and the gap in the gorge (SnowGap): she hears of it, hands over the charges, and comes along herself.
func gap_page(what: String) -> void:
	match what:
		"call":
			Quests.flag("gap_called")
			speak("astrid", "How wide? ... *How* wide? Then you don't climb over it, you *fill* it. You've got a mountain full of snow up there. I've got three charges here, for when the harbour freezes shut. I don't post those, so *come and get them*. And I need to know how deep the snow lies: ASTRA-4 will have left *stakes*, they always did. Read all three.", "wide")
		"charges":
			Quests.flag("gap_charges")
			Quests.toast.emit("THREE CHARGES", "FOR ICE IN THE HARBOUR. OR SNOW ON A MOUNTAIN", PixelUI.GOLD)
			speak("astrid", "Three. Count them. My mother opened this harbour with them every spring, and she had all ten fingers. *Nobody* fires them without me, you hear? When you're back at the gap and the snow is measured, *call me*. I'm coming up there myself.", "happy")
		"come":
			Quests.flag("gap_astrid")
			speak("astrid", "You have the charges, and the snow is measured? Good. Don't touch anything. *I'm on my way*. I've never been to another planet. Is it cold? ... That was a joke.", "happy")

## Illari and the ice above the clouds (ColdShade): the light board first, then the shadow cord, then in person.
func shade_page(what: String) -> void:
	match what:
		"call":
			Quests.flag("shade_called")
			speak("illari", "Ice that melts by day, and *sails* over it? Oh, that isn't ice, that's a *sundial* somebody walks on. I can help you. But first I need to know if you can read a shadow. The family's *light board* stands behind the wall gym, in Alto Cusco. Sixteen stones. Nobody but my grandfather ever set it. Come and try.", "wide")
		"board": speak("illari", "It's on the old table behind the wall gym. Sixteen stones, four heights. The little suns at the edge say how many stones they can *see*. Start where one sees only a single stone. And take your time, the sun does too.", "happy")
		"cord":
			Quests.flag("shade_cord")
			Quests.toast.emit("SHADOW CORD", "KNOTS FOR EVERY HOUR OF THE DAY", PixelUI.GOLD)
			speak("illari", "You set it. *You set it!* Forgive me, I need to sit down. ... Here, this is a *shadow cord*. One knot for every hour. Take it up there, tie it to the first pole, and call me. I have looked at your ARCADIA from down here all my life. I think it is time I looked *back*.", "happy")
		"come":
			Quests.flag("shade_illari")
			speak("illari", "The cord is tied? Then stay where you are and touch *nothing*. The shuttle leaves in an hour and I have been packed since you left. ... Yes, I'm bringing a coat. I live on a mountain.", "happy")

## What they have for the cadet, that of the planet they are on first.
func offers(who: String) -> Array:
	var fresh := Quests.of_person(who).filter(Quests.offered)
	var here := fresh.filter(func(id: String) -> bool: return Quests.air != "" and Quests.LIST[id].planet == Quests.air)
	return here + fresh.filter(func(id: String) -> bool: return id not in here)

## The rest of it, when it is more than fits.
func more_page(who: String) -> void:
	speak(who, "Oh, there is always more. Take your pick.", "happy")
	for id: String in offers(who).slice(4, 10): talk.add_choice(Quests.LIST[id].title, show_page.bind("quest:" + id), "!")
	talk.add_choice("BACK", show_page.bind(who))

func topics_page(who: String) -> void:
	speak(who, ["What do you want to know?", "Go on, then. Ask.", "I've got a minute. What is it?"][talks % 3])
	var all: Array = People.WHO[who].ask
	for i in all.size(): talk.add_choice(all[i][0], show_page.bind("topic:%s:%d" % [who, i]))
	talk.add_choice("NOTHING, REALLY", show_page.bind(who))

func topic_page(who: String, i: int) -> void:
	speak(who, People.WHO[who].ask[i][1])
	talk.add_choice("ASK SOMETHING ELSE", show_page.bind("topics:" + who))
	talk.add_choice("THANKS", show_page.bind(who))

## The buoy on TRITUS, and the field radios on ARCADIA: who answers, Quests.on_the_air.
func radio_page() -> void:
	speak(buoy.relay, buoy.hello)
	for who: String in Quests.on_the_air(): talk.add_choice("%s,  %s" % [People.name_of(who), People.WHO[who].job], show_page.bind(who), Quests.badge(who))
	if is_instance_valid(buoy) and buoy.sea() != null: talk.add_choice("REST HERE UNTIL " + ("MORNING" if buoy.dark() else "NIGHT"), func() -> void:
		close()
		buoy.sleep())
	talk.add_choice("HANG UP", close)

func mira_says(first: bool) -> String:
	if Crew.archive.has("v_six") and Crew.meet("six_mira"): return "Senn still flies the relief run. I sent her the drone footage. She asked if the little one still rides on your sleeve."
	if first: return "Cadet! I'm Mira. I keep ARRO's ships flying, yours included. Come and see me on the crew deck: press C on the star map."
	if Upgrades.get_level("ojos") == 0: return "You're flying without Ojos? He's the cheap one at the Drone Hangar in Retrania. He looks at a puzzle and tells you what it wants. The rest is up to you. Buy him first."
	if GameState.planets_done.has("tritus"): return "I found tooth marks in the hull. In the hull! Whatever you met on the way off TRITUS, please don't bring it home."
	if GameState.planets_reached.has("tritus"): return "There's salt in every seam of this ship. Your pack holds air and power, so watch both down there. And if something out there hunts by sound, give it something else to listen to."
	if GameState.planets_done.has("arcadia"): return "You made it off ARCADIA! TRITUS is next, and it's water all the way round. Your suit will hold. It's the things that live there I can't promise you anything about."
	return "ARCADIA's storms are hard on wiring. If your pack starts to spark, bring it here. That's a spare open on my bench."

func ivo_says(first: bool) -> String:
	if Crew.archive.has("v_six") and Crew.meet("six_ivo"): return "I put the six flashes beside the rescue signal. The brood copied even the pause where Senn changed batteries. The report is in the archive."
	if first: return "I'm Ivo. I look after what our expeditions find. Read the old writings out in the field, and the archive aboard your ship keeps a copy."
	if Crew.archive.has("pod") and Crew.meet("pod_told"): return "Drop Pod 07. Cadet 07. That's the number on your suit. ARRO's list says there has only ever been one of you. I'd keep this one between us."
	if Crew.found("tritus") > 0: return Crew.theory("tritus")
	return Crew.theory("arcadia")

func fit(id: String) -> void:
	Crew.toggle_fitting(id)
	rebuild()

# ---------------------------------------------------------------- side quests (see Quests.LIST)
func quest_page(what: String, id: String) -> void:
	var q: Dictionary = Quests.LIST[id]
	match what:
		"quest":
			speak(q.from, q.text)
			talk.quest = id
			talk.add_choice("I'LL DO IT", func() -> void:
				Quests.accept(id)
				Sfx.play(self, ShipSfx.blip(880.0), -14.0)
				show_page(q.from))
			talk.add_choice("NOT NOW", show_page.bind(q.from))
		"again":                                     # already on it: how it stands, and where to look
			speak(q.from, q.get("hint", q.text))
			talk.quest = id
			if Quests.tracked != id: talk.add_choice("SHOW IT ON MY SCREEN", func() -> void:
				Quests.track(id)
				show_page(q.from))
			talk.add_choice("I'LL GET BACK TO IT", show_page.bind(q.from))
		"ask", "wrong":
			speak(q.from, q.wrong if what == "wrong" else q.ask, "busy" if what == "wrong" else "")
			if q.has("dial"): number_page(id)
			else: for i in q.answers.size(): talk.add_choice(q.answers[i], answer.bind(id, i))
		"thanks":
			speak(q.from, q.thanks, "happy")
			talk.quest = id
			talk.stamp = "DONE"

## No answers to choose from: the cadet sets a number themselves.
func number_page(id: String) -> void:
	var it := [0]
	var say := func(by: int) -> void:
		it[0] = clampi(it[0] + by, 0, 20)
		talk.choices[2].text = "THE NUMBER IS %d" % it[0]
	talk.add_choice("ONE MORE", say.bind(1))
	talk.add_choice("ONE LESS", say.bind(-1))
	talk.add_choice("THE NUMBER IS 0", func() -> void:
		if it[0] != Quests.LIST[id].dial: show_page("wrong:" + id)
		elif Quests.finish(id): show_page("thanks:" + id))

func hand_in(id: String) -> void:
	if Quests.LIST[id].has("ask"): show_page("ask:" + id)
	elif Quests.finish(id): show_page("thanks:" + id)

func answer(id: String, i: int) -> void:
	if i != Quests.LIST[id].right: show_page("wrong:" + id)
	elif Quests.finish(id): show_page("thanks:" + id)
