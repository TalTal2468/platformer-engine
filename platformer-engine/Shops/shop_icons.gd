class_name ShopIcons
## A little picture of every upgrade, 12 by 12. a, b, c: the shop's colour, lighter, darker; the rest: INK.
const INK := {"w": Color8(250, 248, 240), "k": Color8(18, 14, 38), "g": Color8(255, 212, 108), "o": Color8(214, 140, 48), "r": Color8(232, 78, 84), "s": Color8(196, 208, 226),
	"d": Color8(116, 130, 158), "t": Color8(112, 240, 232), "y": Color8(176, 116, 72)}
const ART := {
	"suit_reserve": ".....ss.....|....dssd....|...kkkkkk...|..kabbaaak..|..kabbaaak..|..kabkkkak..|..kabttkak..|..kabttkak..|..kabttkak..|..kaakkkak..|...kaaaak...|....kkkk....",
	"quick_recharge": "....bbbb....|..bb....bb..|.b....gg..b.|.b...gg.....|b...ggo.....|b..gggggg...|...gggggo..b|.....ggo...b|.....go...b.|.b..go....b.|..bb....bb..|....bbbb....",
	"power_cell": "....ssss....|..kkkkkkkk..|..kbaaaaak..|..kbaagaak..|..kbaggaak..|..kbgggaak..|..kbggggak..|..kbaaggak..|..kbaagaak..|..kbaaaaak..|..kcccccck..|..kkkkkkkk..",
	"shield": "kkkkkkkkkkkk|kbbbbbaaaaak|kbbbwwwwaaak|kbbbwwwwaaak|kbwwwwwwwwak|kbwwwwwwwwak|kbbbwwwwaaak|.kbbwwwwaak.|.kbbbbaaaak.|..kbbbaaak..|...kbbaak...|....kkkk....",
	"second_wind": "............|..rrr..rrr..|.rwwrrrrrrr.|.rwrrrrrrrr.|.rrrrrrrrrr.|b.rrrrrrrr.b|bb.rrrrrr.bb|.bb.rrrr.bb.|b.bb.rr.bb.b|.bbbb..bbbb.|...bb..bb...|............",
	"move_speed": ".....kkkkk..|.....kabak..|bb...kabak..|.....kabak..|.bbb.kabaakk|.....kabaaak|bbbb.kabaaak|.....kaaaaak|.....kkkkkkk|.....ksskssk|......kk..kk|............",
	"fins": "........kkk.|.......kaabk|......kabaak|.....kaabaak|....kabaabk.|...kaabaaak.|..kabaabak..|.kaabaabak..|kaabaabak...|kabaabak....|.kkaakk.....|...kk.......",
	"push_power": "............|.....kkkkkkk|..b..kyyyyyk|..bb.kykkkyk|bbbbbkyykyyk|bbbbbkykkkyk|bbbbbkyykyyk|..bb.kykkkyk|..b..kyyyyyk|.....kkkkkkk|.ddd.dddddd.|............",
	"elasticity": ".....bb.....|....bbbb....|...bbbbbb...|.....aa.....|.ww..aa..ww.|wwww.aa.wwww|wwww.aa.wwww|.ww..aa..ww.|.....aa.....|...bbbbbb...|....bbbb....|.....bb.....",
	"jump_height": "..wwwwwwww..|..ssssssss..|...aaaaaa...|.......bba..|...aaaaaa...|..abb.......|...aaaaaa...|.......bba..|...aaaaaa...|..abb.......|..dddddddd..|..kkkkkkkk..",
	"air_jumps": "........www.|......wwwssw|....wwwsswww|..wwwsswwsw.|.wwsswwwwww.|wwwwwwwssw..|wsssswwwww..|.wwwwwssw...|..wsswww....|....ww......|a..a...a..a.|.aa.....aa..",
	"gravity": ".........bb.|.......bbab.|......bawab.|.....baawab.|....baawaab.|...baawaab..|...bawaaab..|..bawaaab...|..bwaabb....|..wbbb......|.w..........|w...........",
	"coyote_time": "....kkkk....|..kkwwwwkk..|.kwwwkkwwwk.|.kwwwkkwwwk.|kwwwwkkwwwwk|kwwwwkkkkwwk|kwwwwkkkkwwk|kwwwwwwwwwwk|.kwwwwwwwwk.|.kwwwwwwwwk.|..kkwwwwkk..|..a.kkkk.a..",
	"dash_speed": "............|.....aa.....|bbb..aba....|.....abba...|.bbb.abbba..|.....abbbba.|.....abbbba.|.bbb.abbba..|.....abba...|bbb..aba....|.....aa.....|............",
	"dash_reach": "............|........a...|........aa..|........aaa.|b.bb.bbbbaaa|b.bb.bbbbbaa|b.bb.bbbbaaa|........aaa.|........aa..|........a...|............|ww.ww.ww.ww.",
	"dash_cooldown": "..kkkkkkkk..|..kooooook..|...swwwws...|...sggggs...|....sggs....|.....gg.....|.....gg.....|....swgs....|...swggws...|...sggggs...|..kooooook..|..kkkkkkkk..",
	"phantom_dash": "............|a...b...w...|aa..bb..ww..|aaa.bbb.www.|.aaa.bbb.www|..aa..bb..ww|..aa..bb..ww|.aaa.bbb.www|aaa.bbb.www.|aa..bb..ww..|a...b...w...|............",
	"wall_push": "kkk.........|dsk..b......|dsk.bb......|kkkbbbbbb...|sdk.bb...b..|sdk..b....b.|kkk.......b.|dsk......www|dsk......www|kkk......www|sdk.........|sdk.........",
	"wall_cling": "...k.k.k.k..|..kakakakak.|..kakakakak.|..kabababak.|k.kabababak.|akkaaaaaaak.|aakaaaaaaak.|.akaabbaaak.|..kaabbaaak.|...kaaaaak..|...kgggggk..|...kkkkkkk..",
	"wall_master": "k..........k|kk........kk|kakk....kkak|.kaakkkkaak.|.kabaaaaaak.|.kggkaakggk.|.kagggggaak.|.kaaakkaaak.|.kwkwkwkwkk.|..kaaaaaak..|...kaaaak...|....kkkk....",
	"bright_lamp": "............|..kkkk....g.|.kyyyyk..g..|.kyaayk.g...|.kakkkkk...g|kaaaabwkgggg|kaaaabwkgggg|.kakkkkk...g|.kyaayk.g...|.kyyyyk..g..|..kkkk....g.|............",
	"field_tools": "..kkkkkk....|.ksssssskk..|kssddddsssk.|kskkkkyydssk|kk...kyykdsk|....kyyk.ksk|...kyyk..ksk|..kyyk....k.|.kyyk.......|kyyk........|kyk.........|.k..........",
	"salvager": "g..........g|...kkkkkk...|..kbbwbaak..|.kbbwbbaaak.|kbbbbbbaaaak|kkkkkkkkkkkk|.kbbbaaaack.|..kbbaaack..|...kbaack...|....kack....|g....kk....g|............",
	"builders_range": "............|kkkkkkkkkkkk|gggggggggggg|gkgggkgggkgg|gkgkgkgkgkgk|kkkkkkkkkkkk|............|..b......b..|.bb......bb.|bbbbbbbbbbbb|.bb......bb.|..b......b..",
	"magnet": "...kkkkkk...|..krrrrrrk..|.krwrrrrrrk.|krwrkkkkrrrk|krrk....krrk|krrk....krrk|krrk....krrk|kssk....kssk|kssk.gg.kssk|kkkkgwggkkkk|....gggg....|.....oo.....",
	"greed": "............|.......gggg.|......gwgggg|......oooooo|..gggggwgggg|.gwgggoooooo|.oooooogwggg|gggg.goooooo|wggggwgggggg|oooooooooooo|gwggggwggggo|.oooooooooo.",
	"crit_coins": "....gggg....|..gggggggg..|.ggwggggggo.|.gwgg.wggggo|ggggwwwgggoo|gggwwwwwggoo|ggggwwwgggoo|gggwwgwwggoo|.ggggggggoo.|.ggggggggoo.|..ggooooo...|....oooo....",
	"haggler": "......kkkkk.|.....kbbbbwk|....kbbbbkbk|...kabbbbbbk|..kawabbbwbk|.kaaaabbwbk.|kaaaaabwbk..|kaaaaawbk...|.kaaawabk...|..kaaabk....|...kaak.....|....kk......",
}

static func paint(c: CanvasItem, id: String, mid: Vector2, px: float, tint: Color, dim := Color.WHITE) -> void:
	if not ART.has(id): return
	var at := (mid - Vector2(6, 6) * px).round()
	var rows: PackedStringArray = (ART[id] as String).split("|")
	for y in rows.size():
		var x := 0
		while x < rows[y].length():                            # a run of one colour at a time
			var k := rows[y][x]
			var n := 1
			while x + n < rows[y].length() and rows[y][x + n] == k: n += 1
			if k != "." and k != " ":
				var col: Color = tint if k == "a" else (tint.lightened(0.45) if k == "b" else (tint.darkened(0.4) if k == "c" else INK[k]))
				c.draw_rect(Rect2(at + Vector2(x, y) * px, Vector2(n, 1) * px), col * dim)
			x += n
