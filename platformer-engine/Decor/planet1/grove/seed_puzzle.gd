class_name SeedPuzzle extends GrovePuzzle
## Seeds (HeavySeed children) to carry and bowls (RootBowl children) to put them in: F picks one up, and puts it down.

var seeds: Array = []
var bowls: Array = []
var held: HeavySeed = null
var took_from: RootBowl = null

func set_up() -> void:
	seeds = parts(HeavySeed)
	bowls = parts(RootBowl)

## The seeds, bowl by bowl, for a puzzle that is solved already: [[seed numbers], ...].
func fill(list: Array) -> void:
	for i in bowls.size(): for s: int in list[i]: put(seeds[s], bowls[i])
	for s: HeavySeed in seeds: if s.bowl: s.position = s.bowl.place(s.bowl.seeds.find(s))

func put(s: HeavySeed, b: RootBowl) -> void:
	s.bowl = b
	b.seeds.append(s)
	b.shake = 1.0

func work(delta: float) -> void:
	if held and player.is_dead: drop_home()
	for s: HeavySeed in seeds:
		if s == held:
			s.position = to_local(player.global_position + Vector2(0, -58.0 * player.scale.y + 2.0 * sin(clock * 9.0) * (1.0 if absf(player.velocity.x) > 40.0 else 0.2)))
		elif s.bowl:
			s.position = s.position.move_toward(s.bowl.place(s.bowl.seeds.find(s)), delta * 420.0)
	hands()

func hands() -> void:
	if solved or not inside() and held == null: return
	var me := to_local(player.global_position)
	if held:
		var b := nearest_bowl(me)
		if b:
			if ask("PUT IT IN", to_global(b.position) + Vector2(0, -150)):
				put(held, b)
				held.carried = false
				held = null
				Sfx.play(self, Sfx.knock(), -12.0)
				placed()
		elif player.is_on_floor() and player.velocity.y >= 0.0 and Input.is_action_pressed("interact") and not down_before and player.can_move:
			held.position = me
			held.carried = false
			held = null
			Sfx.play(self, Sfx.knock(), -18.0)
		return
	var best: HeavySeed = null
	for s: HeavySeed in seeds:
		if s.bowl and s != s.bowl.seeds[-1]: continue
		if s.position.distance_to(me) < 84.0 and (best == null or s.position.distance_to(me) < best.position.distance_to(me)): best = s
	if best and ask("PICK UP   " + str(best.weight), to_global(best.position) + Vector2(0, -110)):
		if best.bowl:
			best.bowl.seeds.erase(best)
			best.bowl.shake = 1.0
			best.bowl = null
			placed()
		else: best.home = best.position
		held = best
		held.carried = true
		Sfx.play(self, Sfx.knock(), -20.0)

func nearest_bowl(me: Vector2) -> RootBowl:
	for b: RootBowl in bowls: if absf(b.position.x - me.x) < 78.0 and me.y - b.position.y < 24.0 and me.y - b.position.y > -110.0: return b
	return null

func drop_home() -> void:
	held.position = held.home
	held.carried = false
	held = null

func placed() -> void: pass

func weights() -> void:                                 # the sum, over every bowl
	for b: RootBowl in bowls: GroveKit.text(glow, str(b.weight()), b.position + Vector2(0, 26), Color(1.0, 0.9, 0.66, 0.95), 20)
