class_name Karte extends RefCounted
# Kartengenerator der 2D-Fassung (03a-dungeon.js › genDungeon, genOutdoor), in Zellen statt Weltpixeln.
# Das Raster hat 52 × 40 Zellen; eine Zelle der 2D-Fassung (50 px) ist hier 2 m groß. Jede Zelle ist frei oder Mauer,
# Mauern haben eine Höhe in Pixeln der 2D-Fassung: unter 50 versperren sie nur den Weg, ab 50 auch Sicht und Geschosse.
# Ergebnis: grid/wh/flr, Räume, Start, Hüterbau, Rudel-Plätze, Truhen, Fässer, Hindernisse, Fackeln, Türme.

# Größe des Rasters: seit 3.4 je Stunde. Die vier Stunden von Akt 1 haben die doppelte Fläche (74 × 56 Zellen statt
# 52 × 40, etwa 148 × 112 m); was eine Karte füllt (Räume, Bauten, Rudelplätze, Feuerschalen), wächst mit der Fläche.
const GW0 := 52
const GH0 := 40
static var GW := GW0
static var GH := GH0

static func groesse(stunde: int) -> void:
	var gross := stunde >= 1 and stunde <= 4
	GW = 74 if gross else GW0
	GH = 56 if gross else GH0

# wie viel größer als die alte Karte (1.0 oder etwa 2.0)
static func flaeche() -> float:
	return float(GW * GH) / float(GW0 * GH0)
const CELL := 2.0          # Meter je Zelle
const WALLH := 96
const TOWER := 255
const DPROPS := {"tomb": [0, 1, 0, 2, 3, 6, 7, 9, 12], "ruin": [8, 9, 9, 10, 11, 12, 14, 3], "glass": [15, 15, 9, 8, 11, 12, 14, 2], "vault": [15, 0, 3, 7, 2, 12, 10, 6], "dorf": [3, 14, 8, 7, 3]}

var indoor := true
var kind := "tomb"           # tomb, ruin, glass, vault oder "" (Freiland)
var grid := PackedByteArray()   # 1 = Mauer
var wh := PackedByteArray()     # Mauerhöhe (Pixel der 2D-Fassung, 0–255)
var flr := PackedByteArray()  # 0 Raum, 1 Gang, 2 Gebäudeboden
var rooms: Array = []        # {x, y, w, h, shape, kind, cx, cy} in Zellen
var start := Vector2.ZERO    # in Zellen (Kommazahlen: Mitte einer Zelle = x + 0.5)
var lair := Vector2.ZERO
var spots: Array = []        # Rudel-Plätze: {p, style, way: [Vector2, Vector2], elite, extra}
var chests: Array = []       # {p, tier}
var casks: Array = []        # Fässer und Kisten: Vector2
var obst: Array = []         # Hindernisse: {p, r (Zellen), kind, v}
var sconces: Array = []      # Wandfackeln: {p, dir} (dir: 0 Mauer im Norden, 1 Mauer im Westen)
var towers: Array = []       # {x, y} (linke obere Zelle, 4 × 4)
var rugs: Array = []         # {x, y, w, h, col} in Zellen
var deko: Array = []         # Kulisse mit Körper: {p, kind (obelisk, anubis, koloss, palme, stumpf), r, face}
var pools: Array = []        # Wasserbecken der Oase: {p, r}
var sites: Array = []        # Orte zum Handeln: {p, kind (feuer, schrein, krug, relikt, figur), v}
var road: Array = []         # Punkte entlang des Prozessionswegs (für die Wegmarken)
# Baukunst (4.5): Im Freiland ist eine Mauerzelle nicht mehr ein Block von zwei Metern, sondern eine dünne Mauer durch
# die Mitte der Zelle (baukunst.gd). Der Stil sagt, wie sie gebaut ist; die Wegsuche bleibt auf dem Raster.
const S_BLOCK := 0     # massiv, die ganze Zelle (Gruft, Höhle, Felder)
const S_LEHM := 1      # Wohnhaus: Lehmziegel, etwa ein halber Meter
const S_HOF := 2       # Hofmauer: Lehmziegel, dünn und halbhoch
const S_WEHR := 3      # Wehrmauer quer durchs Gelände, mit Tortürmen
const S_TEMPEL := 4    # Kapelle des Hüters: Sandstein mit Rundstab und Hohlkehle
var stil := PackedByteArray()
var bauten: Array = []       # Häuser im Freiland: {x, y, w, h, art (haus, werk, speicher, kapelle), zweck, tuer (Index)}
var tueren: Array = []       # Türöffnungen: {p (Mitte auf der Mauerlinie, Zellen), achse (0: Mauer entlang x), innen (Vector2), stil, bau}
var hausrat: Array = []      # Einrichtung: {p (Zellen), art, rot, r (Zellen, 0 = ohne Körper), fest (versperrt auch Sicht)}
var vordaecher: Array = []   # Mattendächer auf Pfosten: {a, b (Mauerlinie, Zellen), n (ins Haus)}
var frei := {}               # Zellen, die frei bleiben müssen (vor, in und hinter Türen): Vector2i → true

static func gi(cx: int, cy: int) -> int:
	return cy * GW + cx

static func in_grid(cx: int, cy: int) -> bool:
	return cx >= 0 and cy >= 0 and cx < GW and cy < GH

func wall(cx: int, cy: int) -> bool:
	return not in_grid(cx, cy) or grid[gi(cx, cy)] == 1

func height(cx: int, cy: int) -> int:
	return wh[gi(cx, cy)] if in_grid(cx, cy) else WALLH

func _new_grid(solid: bool) -> void:
	grid.resize(GW * GH)
	wh.resize(GW * GH)
	flr.resize(GW * GH)
	grid.fill(1 if solid else 0)
	wh.fill(WALLH if solid else 0)
	flr.fill(0)
	stil.resize(GW * GH)
	stil.fill(S_BLOCK)
	bauten = []
	tueren = []
	hausrat = []
	vordaecher = []
	frei = {}
	rooms = []
	spots = []
	chests = []
	casks = []
	obst = []
	sconces = []
	towers = []
	rugs = []

func _open(cx: int, cy: int, fl := -1) -> void:
	if cx > 0 and cy > 0 and cx < GW - 1 and cy < GH - 1:
		var i := gi(cx, cy)
		grid[i] = 0
		wh[i] = 0
		if fl >= 0:
			flr[i] = fl

func _set_wall(cx: int, cy: int, h: int) -> void:
	if in_grid(cx, cy):
		var i := gi(cx, cy)
		grid[i] = 1
		wh[i] = h

func _mauer(cx: int, cy: int, h: int, s: int) -> void:
	if in_grid(cx, cy):
		_set_wall(cx, cy, h)
		stil[gi(cx, cy)] = s

func stil_von(cx: int, cy: int) -> int:
	return stil[gi(cx, cy)] if in_grid(cx, cy) else S_BLOCK

static func cc(cx: int, cy: int) -> Vector2:
	return Vector2(cx + 0.5, cy + 0.5)

func _wall_nbrs(cx: int, cy: int) -> int:
	return int(wall(cx + 1, cy)) + int(wall(cx - 1, cy)) + int(wall(cx, cy + 1)) + int(wall(cx, cy - 1))

func _corner(x: int, y: int) -> bool:
	return (wall(x - 1, y) or wall(x + 1, y)) and (wall(x, y - 1) or wall(x, y + 1)) and not (wall(x - 1, y) and wall(x + 1, y)) and not (wall(x, y - 1) and wall(x, y + 1))

func _nooks(r: Dictionary) -> Array:
	var out := []
	for y in range(r.y, r.y + r.h):
		for x in range(r.x, r.x + r.w):
			if not wall(x, y) and _corner(x, y):
				out.append(cc(x, y))
	out.shuffle()
	return out

func _sides(r: Dictionary) -> Array:
	var out := []
	for y in range(r.y, r.y + r.h):
		for x in range(r.x, r.x + r.w):
			if not wall(x, y) and _wall_nbrs(x, y) == 1:
				out.append(cc(x, y))
	out.shuffle()
	return out

func _add_obst(p: Vector2, r: float, k: String, v: int) -> bool:
	if wall(int(p.x), int(p.y)) or frei.has(Vector2i(int(p.x), int(p.y))) or _hausrat_nah(p, r):
		return false
	for q in obst:
		if q.p.distance_to(p) < q.r + r + 0.12:
			return false
	for c in chests:
		if c.p.distance_to(p) < r + 0.6:
			return false
	obst.append({"p": p, "r": r, "kind": k, "v": v})
	return true

func _add_chest(p: Vector2, tier: int) -> void:
	if wall(int(p.x), int(p.y)) or frei.has(Vector2i(int(p.x), int(p.y))) or _hausrat_nah(p, 0.4):
		return
	for q in obst:
		if q.p.distance_to(p) < q.r + 0.6:
			return
	chests.append({"p": p, "tier": tier})

func _add_casks(p: Vector2) -> void:
	for k in randi_range(2, 4):
		var q := p + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
		if not wall(int(q.x), int(q.y)) and not frei.has(Vector2i(int(q.x), int(q.y))) and not _hausrat_nah(q, 0.3):
			casks.append(q)

func _hausrat_nah(p: Vector2, r: float) -> bool:
	for q in hausrat:
		if q.p.distance_to(p) < maxf(q.r, 0.3) + r + 0.1:
			return true
	return false

func _dress_walls(every: int) -> void:
	for cy in range(1, GH - 1):
		for cx in range(1, GW - 1):
			if wall(cx, cy):
				continue
			var hsh := (cx * 73 + cy * 151) % 97
			# dünne Mauern (4.5): nur wo die Mauer an der Lampe vorbeiläuft, nicht an ihrem Ende
			var lauf_n := indoor or wall(cx - 1, cy - 1) or wall(cx + 1, cy - 1)
			var lauf_w := indoor or wall(cx - 1, cy - 1) or wall(cx - 1, cy + 1)
			if height(cx, cy - 1) >= 80 and height(cx, cy - 1) != TOWER and hsh % every == 0 and lauf_n:
				sconces.append({"p": Vector2(cx + 0.5, cy + 0.06), "dir": 0})
			elif height(cx - 1, cy) >= 80 and height(cx - 1, cy) != TOWER and hsh % every == 3 and lauf_w:
				sconces.append({"p": Vector2(cx + 0.06, cy + 0.5), "dir": 1})

static func _wpick(pairs: Array):
	var sum := 0.0
	for p in pairs:
		sum += p[1]
	var r := randf() * sum
	for p in pairs:
		r -= p[1]
		if r <= 0.0:
			return p[0]
	return pairs[-1][0]

# ---------------------------------------------------------------- Dungeon
func gen_dungeon(dkind: String) -> void:
	_new_grid(true)
	indoor = true
	kind = dkind
	for t in 9000:
		if rooms.size() >= int(round(11 * flaeche())):
			break
		var shape: String = _wpick([["rect", 4], ["hall", 3], ["cross", 2], ["round", 2]])
		var w := randi_range(11, 14) if shape == "hall" else randi_range(7, 11)
		var h := randi_range(7, 8) if shape == "hall" else randi_range(6, 9)
		var x := randi_range(2, GW - w - 2)
		var y := randi_range(2, GH - h - 2)
		var clash := false
		for r in rooms:
			if x < r.x + r.w + 2 and x + w + 2 > r.x and y < r.y + r.h + 2 and y + h + 2 > r.y:
				clash = true
				break
		if clash:
			continue
		rooms.append({"x": x, "y": y, "w": w, "h": h, "shape": shape, "cx": x + w / 2.0, "cy": y + h / 2.0, "kind": ""})
	rooms.sort_custom(func(a, b): return a.cx < b.cx)
	rooms[0].kind = "start"
	var last: Array = rooms.slice(-4)
	last.sort_custom(func(a, b): return a.w * a.h > b.w * b.h)
	var boss: Dictionary = last[0]
	boss.kind = "boss"
	if boss.shape != "hall":
		boss.shape = "rect"
	var rest := rooms.filter(func(r): return r.kind == "")
	rest.sort_custom(func(a, b): return a.w * a.h < b.w * b.h)
	if rest.size() > 3:
		rest[0].kind = "schatz"
	for r in rooms:
		for y in range(r.y, r.y + r.h):
			for x in range(r.x, r.x + r.w):
				var dx: float = (x + 0.5 - r.x - r.w / 2.0) / (r.w / 2.0)
				var dy: float = (y + 0.5 - r.y - r.h / 2.0) / (r.h / 2.0)
				if r.shape == "round" and dx * dx + dy * dy > 1.02:
					continue
				if r.shape == "cross" and absf(dx) > 0.45 and absf(dy) > 0.45:
					continue
				_open(x, y, 0)
	for r in rooms:
		# im Raum des Hüters keine Pfeiler in der Mitte: Dort kämpft er, und dort wächst die Pforte (4.5: Säulengang an den Wänden)
		if r.shape == "hall" and r.kind != "boss":
			var x: int = r.x + 2
			while x < r.x + r.w - 2:
				_set_wall(x, r.y + 2, WALLH)
				_set_wall(x, r.y + r.h - 3, WALLH)
				x += 3
	var links := []
	var link := func(a: Dictionary, b: Dictionary) -> void:
		var ax := int(a.cx)
		var ay := int(a.cy)
		var bx := int(b.cx)
		var by := int(b.cy)
		var hfirst := randf() < 0.5
		var my := ay if hfirst else by
		var mx := bx if hfirst else ax
		var wd := randi_range(2, 3)
		for x in range(mini(ax, bx), maxi(ax, bx) + wd):
			for k in wd:
				if wall(x, my + k):
					_open(x, my + k, 1)
		for y in range(mini(ay, by), maxi(ay, by) + wd):
			for k in wd:
				if wall(mx + k, y):
					_open(mx + k, y, 1)
		links.append([a, b])
	for i in range(1, rooms.size()):
		var best: Dictionary = rooms[0]
		for j in i:
			if Vector2(rooms[j].cx, rooms[j].cy).distance_to(Vector2(rooms[i].cx, rooms[i].cy)) < Vector2(best.cx, best.cy).distance_to(Vector2(rooms[i].cx, rooms[i].cy)):
				best = rooms[j]
		link.call(best, rooms[i])
	if rooms.size() > 3:
		for k in 2:
			var a: Dictionary = rooms.pick_random()
			var b: Dictionary = rooms.pick_random()
			if a != b:
				link.call(a, b)
	start = Vector2(rooms[0].cx, rooms[0].cy)
	lair = Vector2(boss.cx, boss.cy)
	_dress_walls(7)
	var mix: Array = DPROPS.get(dkind, DPROPS.tomb)
	for r in rooms:
		if r.kind == "boss":
			_saeulengang(r, 0.8)   # zuerst, damit kein Krug in der Ecke die Reihe unterbricht
		var nk := _nooks(r)
		var sd := _sides(r)
		var n := 2 if r.kind == "start" else randi_range(2, 4)
		for k in n:
			if nk.is_empty():
				break
			_add_obst(nk.pop_back(), 0.44, "d", mix.pick_random())
		for k in randi_range(1, 2):
			if sd.is_empty():
				break
			_add_casks(sd.pop_back())
		if r.kind == "boss":
			rugs.append({"x": r.x + 2, "y": r.cy - 1, "w": r.w - 4, "h": 2, "col": Color("5c1f1c")})
			if not nk.is_empty():
				_add_chest(nk.pop_back(), 1)
		elif r.kind == "schatz":
			rugs.append({"x": r.cx - 1.5, "y": r.cy - 1.5, "w": 3, "h": 3, "col": Color("3d2a52")})
			_add_chest(Vector2(r.cx, r.cy), 2)
			spots.append({"p": Vector2(r.cx, r.cy), "style": "wache", "elite": true})
		elif r.kind != "start":
			if randf() < 0.6 and not nk.is_empty():
				_add_chest(nk.pop_back(), 0)
			if r.shape == "rect" and randf() < 0.4:
				rugs.append({"x": r.cx - 2, "y": r.cy - 1.2, "w": 4, "h": 2.4, "col": [Color("4a2420"), Color("2c3a4a"), Color("3f3520")].pick_random()})
			var style: String = "lager" if r.shape == "round" else ("streife" if r.shape == "hall" else ["ruhe", "lager", "wache", "hinterhalt"].pick_random())
			spots.append({"p": Vector2(r.cx + randf_range(-0.8, 0.8), r.cy + randf_range(-0.8, 0.8)), "style": style, "way": [Vector2(r.x + 2, r.cy), Vector2(r.x + r.w - 2, r.cy)]})
			if r.w * r.h >= 80 and not wall(r.x + 2, r.y + 2):   # 4.0.1: in runden Räumen lag die Ecke in der Mauer
				spots.append({"p": Vector2(r.x + 2, r.y + 2), "style": "ruhe", "extra": true})
	var ls := links.filter(func(l): return l[0].kind != "start" and l[1].kind != "start" and l[0].kind != "boss" and l[1].kind != "boss")
	ls.shuffle()
	for l in ls.slice(0, 2):
		var a: Dictionary = l[0]
		var b: Dictionary = l[1]
		spots.append({"p": Vector2((a.cx + b.cx) / 2.0, (a.cy + b.cy) / 2.0), "style": "streife", "way": [Vector2(a.cx, a.cy), Vector2(b.cx, b.cy)], "snap": true})
	_place_sites()

# ---------------------------------------------------------------- Kulisse und Orte (Fassung 2.0)
func _deko_near(p: Vector2, d: float) -> bool:
	for q in deko:
		if q.p.distance_to(p) < q.r + d:
			return true
	for q in pools:
		if q.p.distance_to(p) < q.r + d:
			return true
	return false

func _open_land(p: Vector2, rad: int) -> bool:
	var cx := int(p.x)
	var cy := int(p.y)
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if not in_grid(cx + dx, cy + dy) or wall(cx + dx, cy + dy) or flr[gi(cx + dx, cy + dy)] != 0:
				return false
	return true

# eine hohe Mauer (ab 50, sichtbar) im Umkreis von rad Zellen?
func mauer_nah(p: Vector2, rad: int) -> bool:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var x := int(p.x) + dx
			var y := int(p.y) + dy
			if in_grid(x, y) and wall(x, y) and height(x, y) >= 50:
				return true
	return false

# keine Mauer im Umkreis (für größere Bauten wie die Werkstatt)
func _frei_um(p: Vector2, rad: int) -> bool:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if not in_grid(int(p.x) + dx, int(p.y) + dy) or wall(int(p.x) + dx, int(p.y) + dy):
				return false
	return true

# gepflasterter Weg entlang der Punkte (Bodenart 3), zwei Zellen breit; daneben abwechselnd Obelisken und Wächterstatuen
func _road(pts: Array) -> void:
	var walked := 0.0
	var next_deko := 5.0
	var k := 0
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var steps := maxi(1, int(a.distance_to(b) / 0.4))
		for j in steps + 1:
			var q := a.lerp(b, float(j) / steps)
			for o in [Vector2.ZERO, side * 0.9, -side * 0.9]:
				var c: Vector2 = q + o
				if in_grid(int(c.x), int(c.y)) and not wall(int(c.x), int(c.y)) and flr[gi(int(c.x), int(c.y))] == 0:
					flr[gi(int(c.x), int(c.y))] = 3
			if j % 3 == 0:
				road.append(q)
			walked += a.distance_to(b) / steps
			if walked >= next_deko:
				next_deko += 5.5
				k += 1
				if q.distance_to(start) < 5.0 or q.distance_to(lair) < 6.0:
					continue
				for sg in [1.0, -1.0]:
					var dp: Vector2 = q + side * 2.6 * sg
					if _open_land(dp, 1) and not _deko_near(dp, 1.0):
						deko.append({"p": dp, "kind": "obelisk" if k % 2 == 1 else "anubis", "r": 0.45 if k % 2 == 1 else 0.7, "face": atan2(-side.x * sg, -side.y * sg)})

# Oase: ein Wasserbecken mit Palmen, dazu einzelne Palmen und Säulenstümpfe im Gelände
func _oasis() -> void:
	for oase in (2 if flaeche() > 1.5 else 1):
		_ein_becken()
	_palmen()

func _ein_becken() -> void:
	for t in 200:
		var p := Vector2(randf_range(8, GW - 8), randf_range(6, GH - 6))
		if p.distance_to(start) < 12 or p.distance_to(lair) < 10 or not _open_land(p, 4) or _deko_near(p, 4.0) or pools.any(func(o): return o.p.distance_to(p) < 16.0):
			continue
		pools.append({"p": p, "r": 2.1})
		for i in randi_range(5, 7):
			var a := randf() * TAU
			var q := p + Vector2(cos(a), sin(a)) * randf_range(2.9, 3.9)
			if _open_land(q, 0) and not _deko_near(q, 0.5) and not mauer_nah(q, 2):
				deko.append({"p": q, "kind": "palme", "r": 0.3, "face": randf() * TAU})
		break

func _palmen() -> void:
	var n := 0
	for t in 600:
		if n >= int(round(12 * flaeche())):
			break
		var p := Vector2(randf_range(3, GW - 3), randf_range(3, GH - 3))
		if p.distance_to(start) < 4 or not _open_land(p, 1) or _deko_near(p, 2.0) or mauer_nah(p, 2):   # 4.0.1: Wedel ragten in Mauern
			continue
		deko.append({"p": p, "kind": "palme" if n % 3 != 2 else "koloss", "r": 0.3 if n % 3 != 2 else 0.8, "face": randf() * TAU})
		n += 1

func _site_ok(p: Vector2, reach: PackedInt32Array, gap := 2.2) -> bool:
	var cx := int(p.x)
	var cy := int(p.y)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if wall(cx + dx, cy + dy):
				return false
	if reach[gi(cx, cy)] < 0 or _deko_near(p, 0.9) or frei.has(Vector2i(cx, cy)) or _hausrat_nah(p, 0.6):
		return false
	for q in obst:
		if q.p.distance_to(p) < q.r + 1.0:
			return false
	for q in chests:
		if q.p.distance_to(p) < 1.4:
			return false
	for q in casks:
		if q.distance_to(p) < 1.2:
			return false
	for q in spots:
		if q.p.distance_to(p) < 1.8:
			return false
	for q in sites:
		if q.p.distance_to(p) < gap:
			return false
	return p.distance_to(start) > 2.0 and p.distance_to(lair) > 4.5

# Feuerschalen, Schreine, Seelenkrüge, das Fundstück der Stunde und die Figur am Eingang
func _place_sites() -> void:
	var reach := flood(int(start.x), int(start.y))
	# die Figur wartet in Sichtweite des Starts
	for t in 80:
		var a := randf() * TAU
		var p := start + Vector2(cos(a), sin(a)) * randf_range(2.4, 4.0)
		if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach):
			sites.append({"p": p, "kind": "figur", "v": 0})
			break
	# Plätze: Räume (ohne Start und Hüter), im Freiland zusätzlich offene Stellen; sortiert nach Entfernung vom Start
	var places := []
	for r in rooms:
		if r.kind == "start" or r.kind == "boss" or r.kind == "kapelle":
			continue
		places.append({"x": r.x + 1, "y": r.y + 1, "w": maxi(1, r.w - 2), "h": maxi(1, r.h - 2), "c": Vector2(r.cx, r.cy)})
	if not indoor:
		for q in road:
			if q.distance_to(start) > 9 and q.distance_to(lair) > 8 and (places.is_empty() or places[-1].c.distance_to(q) > 12):
				places.append({"x": int(q.x) - 3, "y": int(q.y) - 3, "w": 7, "h": 7, "c": q})
		for t in 200:
			if places.size() >= 13:
				break
			var p := Vector2(randf_range(5, GW - 5), randf_range(4, GH - 4))
			var far := _open_land(p, 2)
			for q in places:
				if q.c.distance_to(p) < 9:
					far = false
			if far:
				places.append({"x": int(p.x) - 2, "y": int(p.y) - 2, "w": 5, "h": 5, "c": p})
	places.sort_custom(func(a, b): return a.c.distance_to(start) < b.c.distance_to(start))
	var plan := ["feuer", "krug", "feuer", "schrein", "feuer", "krug", "feuer", "schrein", "krug", "feuer"]
	if flaeche() > 1.5:
		# große Karten (3.4): mehr Feuerschalen, denn sie sind jetzt auch Rückkehrpunkte
		plan += ["feuer", "krug", "feuer", "schrein", "feuer"]
	var i := 0
	var v := 0
	for pl in places:
		if i >= plan.size():
			break
		for t in 40:
			var p := Vector2(pl.x + randf() * pl.w, pl.y + randf() * pl.h)
			if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach):
				sites.append({"p": Vector2(int(p.x) + 0.5, int(p.y) + 0.5), "kind": plan[i], "v": v})
				v += 1
				i += 1
				break
	# drei verlorene Dinge der Leute, verstreut über die Stunde (nicht direkt am Start)
	var rest := places.filter(func(pl): return pl.c.distance_to(start) > 8.0)
	rest.shuffle()
	var found := 0
	for pl in rest + rest:
		if found >= 3:
			break
		for t in 30:
			var p := Vector2(pl.x + randf() * pl.w, pl.y + randf() * pl.h)
			if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach, 3.0):
				sites.append({"p": Vector2(int(p.x) + 0.5, int(p.y) + 0.5), "kind": "such", "v": found})
				found += 1
				break
	# der Mensch mit der Sorge steht ebenfalls am Eingang
	for t in 120:
		var a := randf() * TAU
		var p := start + Vector2(cos(a), sin(a)) * randf_range(2.6, 4.6)
		if found >= 3 and in_grid(int(p.x), int(p.y)) and _site_ok(p, reach, 2.4):
			sites.append({"p": p, "kind": "helfer", "v": 0})
			break
	# die Werkstatt des Ptah steht nahe am Eingang (3.0): nur dort wird aufgewertet und neu gefasst
	for t in 200:
		var a := randf() * TAU
		var p := start + Vector2(cos(a), sin(a)) * randf_range(4.5, 8.5)
		if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach, 3.4) and _frei_um(p, 2) and not _deko_near(p, 2.8):
			sites.append({"p": Vector2(int(p.x) + 0.5, int(p.y) + 0.5), "kind": "werkstatt", "v": 0})
			break
	# der Schrein des Thot (3.3): Hier wird umgelernt. Er steht in jeder Stunde nahe am Eingang; findet sich dort kein
	# Platz, rückt er weiter hinaus und nimmt zur Not auch einen engeren Platz.
	var thot := false
	for ring in [[4.0, 9.0, true], [6.0, 13.0, true], [3.0, 16.0, false]]:
		for t in 160:
			var a := randf() * TAU
			var p := start + Vector2(cos(a), sin(a)) * randf_range(ring[0], ring[1])
			if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach, 2.6) and (not ring[2] or _frei_um(p, 1)):
				sites.append({"p": Vector2(int(p.x) + 0.5, int(p.y) + 0.5), "kind": "thot", "v": 0})
				thot = true
				break
		if thot:
			break
	if not thot:
		# letzter Ausweg: die nächste erreichbare freie Zelle ab drei Zellen vom Start, die keinem anderen Ort zu nahe ist
		var best := Vector2(-1, -1)
		var bd := 1e9
		for y in GH:
			for x in GW:
				var q := Vector2(x + 0.5, y + 0.5)
				var dd := q.distance_to(start)
				if dd < 3.0 or dd >= bd or wall(x, y) or reach[gi(x, y)] < 0 or q.distance_to(lair) < 6.0:
					continue
				if sites.any(func(s): return s.p.distance_to(q) < 2.0):
					continue
				best = q
				bd = dd
		if best.x >= 0.0:
			sites.append({"p": best, "kind": "thot", "v": 0})
	# das Fundstück liegt weit hinten
	places.reverse()
	for pl in places:
		var done := false
		for t in 40:
			var p := Vector2(pl.x + randf() * pl.w, pl.y + randf() * pl.h)
			if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach):
				sites.append({"p": Vector2(int(p.x) + 0.5, int(p.y) + 0.5), "kind": "relikt", "v": 0})
				done = true
				break
		if done:
			break
	# der Händler der Stunde (4.4, haendler.gd): nahe am Eingang, mit Platz für seinen Stand
	for ring in [[4.0, 10.0, 2], [4.0, 14.0, 1], [3.0, 18.0, 0]]:
		var gesetzt := false
		for t in 160:
			var a := randf() * TAU
			var p := start + Vector2(cos(a), sin(a)) * randf_range(ring[0], ring[1])
			if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach, 3.4) and (ring[2] == 0 or (_frei_um(p, ring[2] - 1) and not _deko_near(p, 1.0 + ring[2]))):
				sites.append({"p": Vector2(int(p.x) + 0.5, int(p.y) + 0.5), "kind": "haendler", "v": 0})
				gesetzt = true
				break
		if gesetzt:
			break
	# zwei Wächter vor dem Lager des Hüters
	for o in [Vector2(-4.5, -2.5), Vector2(-4.5, 2.5)]:
		var p: Vector2 = lair + o
		if in_grid(int(p.x), int(p.y)) and _site_ok(p, reach, 1.0) and p.distance_to(lair) > 3.0:
			deko.append({"p": p, "kind": "anubis", "r": 0.7, "face": PI / 2})

# ---------------------------------------------------------------- Freiland
func gen_outdoor(mix: Array) -> void:
	_new_grid(false)
	indoor = false
	kind = ""
	start = Vector2(4.8, GH / 2.0)
	var sx := int(start.x)
	var sy := int(start.y)
	var B := []
	# Die Kapelle des Hüters steht zuerst (4.5): am Ostrand, quer gelegt, das Tor im Westen auf ihrer Achse. So kommt der
	# Prozessionsweg von vorn, und die Säulen stehen als Gang an den Längswänden statt mitten in der Arena.
	var kw := 12 if flaeche() > 1.5 else 10
	var kh := 10 if flaeche() > 1.5 else 8
	var kx := GW - kw - randi_range(3, 5)
	var ky := randi_range(4, GH - kh - 4)
	B.append({"x": kx, "y": ky, "w": kw, "h": kh, "ruin": 0.0, "cx": kx + kw / 2.0, "cy": ky + kh / 2.0, "kind": "kapelle"})
	for t in 6000:
		if B.size() >= int(round(6 * flaeche())):
			break
		var w := randi_range(8, 12)
		var h := randi_range(6, 9)
		var x := randi_range(9, GW - w - 3)
		var y := randi_range(3, GH - h - 3)
		var clash := x < sx + 9 and absf(y + h / 2.0 - sy) < 9
		for b in B:
			if x < b.x + b.w + 3 and x + w + 3 > b.x and y < b.y + b.h + 3 and y + h + 3 > b.y:
				clash = true
				break
		if clash:
			continue
		B.append({"x": x, "y": y, "w": w, "h": h, "ruin": randf_range(0.25, 0.85), "cx": x + w / 2.0, "cy": y + h / 2.0, "kind": ""})
	B.sort_custom(func(a, b): return a.cx < b.cx)
	# Was ein Haus ist (4.5): Wohnhaus, Hof mit Mattendach (Bäckerei, Weberei) oder Speicherhof mit Kornspeichern.
	# Jedes hat eine Tür und drinnen etwas, woran man den Zweck erkennt.
	var arten := ["haus", "speicher", "werk", "haus", "haus", "werk", "haus", "speicher", "haus", "werk", "haus", "haus", "werk", "speicher"]
	var ai := 0
	for b in B:
		if b.kind == "":
			b.kind = arten[ai % arten.size()]
			ai += 1
	# Wehrmauer quer durchs Gelände, mit Tor und Breschen
	# (auf großen Karten zwei: Sie teilen die Stunde in Abschnitte mit dichten Bereichen und stillen Wegen dazwischen)
	var tore := []
	for anteil in ([0.33, 0.66] if flaeche() > 1.5 else [0.36]):
		var wx := int(GW * anteil)
		var gate := randi_range(8, GH - 12)
		var blocked := false
		for b in B:
			if wx >= b.x - 2 and wx <= b.x + b.w + 1:
				blocked = true
		if not blocked:
			for y in range(2, GH - 2):
				if (y >= gate and y < gate + 4) or randf() < 0.07:
					continue
				_mauer(wx, y, randi_range(14, 60) if randf() < 0.2 else WALLH, S_WEHR)
				if y == gate - 1 or y == gate + 4:
					_mauer(wx, y, WALLH + 30, S_WEHR)
			tore.append(Vector2(wx + 0.5, gate + 2.0))
	for b in B:
		_haus(b)
	if lair == Vector2.ZERO:
		lair = Vector2(GW - 6, GH / 2.0)
	# Prozessionsweg vom Start durch das Tor bis vor die Kapelle des Hüters, gesäumt von Obelisken und Wächtern
	var pts := [start] + tore + [lair]
	_road(pts)
	_oasis()
	# zwei Türme als Landmarken
	var n := 0
	for t in 400:
		if n >= int(round(2 * flaeche())):
			break
		var x := randi_range(4, GW - 9)
		var y := randi_range(3, GH - 8)
		var free := true
		for yy in range(y - 2, y + 6):
			for xx in range(x - 2, x + 6):
				if wall(xx, yy) or (in_grid(xx, yy) and flr[gi(xx, yy)] != 0) or (absi(xx - sx) < 7 and absi(yy - sy) < 7):
					free = false
		for q in towers:
			if Vector2(q.x, q.y).distance_to(Vector2(x, y)) < 14:
				free = false
		if _deko_near(Vector2(x + 2, y + 2), 5.0):
			free = false   # 4.0.1: Türme wuchsen sonst neben Palmen auf, deren Wedel dann in der Mauer steckten
		if not free:
			continue
		for yy in range(y, y + 4):
			for xx in range(x, x + 4):
				_set_wall(xx, yy, TOWER)
		towers.append({"x": x, "y": y})
		n += 1
	_dress_walls(11)
	# Felsen, Glasnadeln und Wracks im offenen Land
	for i in int(110 * flaeche()):
		var p := Vector2(randf_range(2.4, GW - 2.4), randf_range(2.4, GH - 2.4))
		var r := randf_range(0.32, 0.8)
		var k: String = _wpick(mix)
		var cx := int(p.x)
		var cy := int(p.y)
		var clear := true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if wall(cx + dx, cy + dy) or (in_grid(cx + dx, cy + dy) and flr[gi(cx + dx, cy + dy)] != 0):
					clear = false
		if not clear or p.distance_to(start) < 4.8:
			continue
		var near := _deko_near(p, r + 1.3)
		for q in obst:
			if q.p.distance_to(p) < q.r + r + 0.88:
				near = true
				break
		if not near:
			obst.append({"p": p, "r": r, "kind": k, "v": randi_range(0, 1) if k == "needle" else [0, 0, 1, 1, 2, 3, 4, 5].pick_random()})
	# Rudel im offenen Land
	n = 0
	for t in 800:
		if n >= int(round(9 * flaeche())):
			break
		var p := Vector2(randf_range(4, GW - 4), randf_range(4, GH - 4))
		if wall(int(p.x), int(p.y)) or flr[gi(int(p.x), int(p.y))] != 0 or p.distance_to(start) < 10.4:
			continue
		var close := _deko_near(p, 3.2)
		for q in spots:
			if q.p.distance_to(p) < 6.6:
				close = true
		if close:
			continue
		var a := randf() * TAU
		var to := Vector2(clampf(p.x + cos(a) * 8.4, 3, GW - 3), clampf(p.y + sin(a) * 8.4, 3, GH - 3))
		spots.append({"p": p, "style": ["streife", "streife", "lager", "ruhe", "hinterhalt"].pick_random(), "way": [p, _free_path(p, to)]})
		n += 1
	_place_sites()

# ---------------------------------------------------------------- Häuser (4.5)
# Ein Haus steht auf dem Rand seines Rechtecks: dünne Mauern durch die Mitte der Randzellen (baukunst.gd), eine Tür von
# zwei Zellen, die nie zugestellt wird. Vor ihr liegt ein kleiner gepflasterter Vorplatz, hinter ihr bleibt Platz.
# Wohnhäuser haben volle Mauern (teils verfallen) und manchmal eine Zwischenwand, Höfe und Speicher halbhohe Mauern,
# die Kapelle des Hüters Sandstein. Drinnen steht, wozu das Haus da war.
const RAUS := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]   # Seite 0 Nord, 1 Süd, 2 West, 3 Ost

func _tuer_zellen(b: Dictionary, side: int, dpos: int) -> Array:
	match side:
		0:
			return [Vector2i(dpos, b.y), Vector2i(dpos + 1, b.y)]
		1:
			return [Vector2i(dpos, b.y + b.h - 1), Vector2i(dpos + 1, b.y + b.h - 1)]
		2:
			return [Vector2i(b.x, dpos), Vector2i(b.x, dpos + 1)]
	return [Vector2i(b.x + b.w - 1, dpos), Vector2i(b.x + b.w - 1, dpos + 1)]

# vor der Tür zwei Zellen freies Land (keine Mauer, kein anderes Haus, nicht am Rand der Karte)
func _vorplatz_ok(b: Dictionary, side: int, dpos: int) -> bool:
	for c in _tuer_zellen(b, side, dpos):
		for k in range(1, 3):
			var q: Vector2i = c + RAUS[side] * k
			if q.x < 1 or q.y < 1 or q.x >= GW - 1 or q.y >= GH - 1 or wall(q.x, q.y) or flr[gi(q.x, q.y)] == 2:
				return false
	return true

func _wandhoehe(art: String, ruin: float, nah_tuer: bool) -> int:
	match art:
		"kapelle":
			return WALLH if randf() > 0.08 else randi_range(84, 92)
		"haus":
			if nah_tuer:
				return randi_range(82, 90)    # neben der Tür steht die Mauer, sonst trüge nichts den Sturz
			var r := randf()
			if r < ruin * 0.35:
				return randi_range(20, 44)
			if r < ruin * 0.7:
				return randi_range(56, 76)
			return randi_range(80, 90)
	return randi_range(24, 34) if randf() < 0.1 else randi_range(36, 46)

func _haus(b: Dictionary) -> void:
	var art: String = b.kind
	var s := S_TEMPEL if art == "kapelle" else (S_LEHM if art == "haus" else S_HOF)
	# die Tür: bei der Kapelle im Westen auf der Achse, sonst bevorzugt zur Kamera hin (Süden, Osten)
	var side := 2
	var dpos: int = int(b.cy) - 1
	if art != "kapelle":
		var wahl := [1, 1, 1, 3, 3, 3, 0, 2]
		wahl.shuffle()
		var gefunden := false
		for sd in wahl:
			for t in 6:
				var dp := randi_range(b.x + 2, b.x + b.w - 4) if sd < 2 else randi_range(b.y + 2, b.y + b.h - 4)
				if _vorplatz_ok(b, sd, dp):
					side = sd
					dpos = dp
					gefunden = true
					break
			if gefunden:
				break
		if not gefunden:
			side = 1
			dpos = b.x + b.w / 2 - 1
	var tz := _tuer_zellen(b, side, dpos)
	var raus: Vector2i = RAUS[side]
	var entlang := Vector2i(1, 0) if side < 2 else Vector2i(0, 1)
	for y in range(b.y, b.y + b.h):
		for x in range(b.x, b.x + b.w):
			flr[gi(x, y)] = 2
			var edge: bool = x == b.x or y == b.y or x == b.x + b.w - 1 or y == b.y + b.h - 1
			if not edge or Vector2i(x, y) in tz:
				continue
			var nah_tuer := false
			for c in tz:
				if absi(c.x - x) + absi(c.y - y) <= 2:
					nah_tuer = true
			if art == "haus" and not nah_tuer and randf() < b.ruin * 0.08:
				continue   # Bresche
			_mauer(x, y, _wandhoehe(art, b.ruin, nah_tuer), s)
	# Zwischenwand mit Durchgang; nie direkt hinter der Tür
	var px2: int = b.x + b.w / 2
	if art == "haus" and b.w >= 10 and randf() < 0.6 and not (side < 2 and dpos >= px2 - 2 and dpos <= px2 + 1):
		var gap := randi_range(b.y + 2, b.y + b.h - 4)
		for y in range(b.y + 1, b.y + b.h - 1):
			if y < gap or y > gap + 1:
				_mauer(px2, y, randi_range(56, 76) if randf() < 0.3 else randi_range(80, 88), S_LEHM)
			else:
				for dx in range(-1, 2):
					frei[Vector2i(px2 + dx, y)] = true
	# Tür, Vorplatz und Platz dahinter
	for c in tz:
		frei[c] = true
		for k in range(1, 3):
			for j in range(-1, 2):
				var au: Vector2i = c + raus * k + entlang * j
				var inn: Vector2i = c - raus * k + entlang * j
				if in_grid(au.x, au.y) and not wall(au.x, au.y) and flr[gi(au.x, au.y)] == 0:
					flr[gi(au.x, au.y)] = 3
					frei[au] = true
				if in_grid(inn.x, inn.y):
					frei[inn] = true
	tueren.append({"p": (cc(tz[0].x, tz[0].y) + cc(tz[1].x, tz[1].y)) / 2.0, "achse": 0 if side < 2 else 1, "innen": Vector2(-raus.x, -raus.y), "stil": s, "bau": bauten.size()})
	var bau := {"x": b.x, "y": b.y, "w": b.w, "h": b.h, "art": art, "zweck": art, "tuer": tueren.size() - 1, "seite": side}
	bauten.append(bau)
	var r := {"x": b.x + 1, "y": b.y + 1, "w": b.w - 2, "h": b.h - 2}
	if art == "kapelle":
		lair = Vector2(b.cx, b.cy)
		_saeulengang(r, 0.6)
		rugs.append({"x": b.x + 1.5, "y": b.cy - 0.8, "w": b.w - 3.5, "h": 1.6, "col": Color("5c1f1c")})
		_add_obst(Vector2(b.x + b.w - 2.5, b.cy), 0.48, "d", 6)
		var nk := _nooks(r)
		if not nk.is_empty():
			_add_chest(nk.pop_back(), 1)
	else:
		_einrichten(b, bau, side)
	rooms.append({"x": r.x, "y": r.y, "w": r.w, "h": r.h, "cx": b.cx, "cy": b.cy, "kind": "kapelle" if art == "kapelle" else "haus", "art": art, "shape": "rect"})

# Säulengang (4.5): zwei Reihen entlang der Längswände, symmetrisch zur Achse des Raums, im Abstand von zwei Zellen.
# Mitte und Wege bleiben frei; vor einer Öffnung in der Wand (Gang, Tür) fällt die Säule aus.
func _saeulengang(r: Dictionary, einzug: float) -> void:
	var laengs: bool = r.w >= r.h
	var a0: float = r.x if laengs else r.y
	var L: float = r.w if laengs else r.h
	var q0: float = r.y if laengs else r.x
	var Q: float = r.h if laengs else r.w
	var mitte := a0 + L / 2.0
	var lagen := []
	var o := 1.0
	while mitte + o <= a0 + L - 1.5:
		lagen.append(mitte - o)
		lagen.append(mitte + o)
		o += 2.0
	for a in lagen:
		for seite in 2:
			var q: float = q0 + einzug if seite == 0 else q0 + Q - einzug
			var wand_q: int = int(q0) - 1 if seite == 0 else int(q0 + Q)
			var offen := false
			for d in range(-1, 2):
				var wa: int = int(a) + d
				var c := Vector2i(wa, wand_q) if laengs else Vector2i(wand_q, wa)
				if not wall(c.x, c.y):
					offen = true
			# in schmalen Räumen rückten die Säulen dem Hüter zu nah: Die Arena um die Mitte bleibt frei
			var zentrum := Vector2(r.x + r.w / 2.0, r.y + r.h / 2.0)
			var pp := Vector2(a, q) if laengs else Vector2(q, a)
			if not offen and pp.distance_to(zentrum) >= 3.0:
				_add_obst(Vector2(a, q) if laengs else Vector2(q, a), 0.3, "d", 9)

# Plätze an den Wänden eines Hauses: {c (Zelle), n (Richtung zur Wand; zwei Anteile in Ecken)}
func _wandplaetze(b: Dictionary) -> Array:
	var out := []
	for y in range(b.y + 1, b.y + b.h - 1):
		for x in range(b.x + 1, b.x + b.w - 1):
			var c := Vector2i(x, y)
			if wall(x, y) or frei.has(c):
				continue
			var n := Vector2.ZERO
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if wall(x + d.x, y + d.y):
					n += Vector2(d)
			if n != Vector2.ZERO:
				out.append({"c": c, "n": n})
	out.shuffle()
	return out

func _hausrat_add(p: Vector2, art: String, rot: float, r: float, fest := false) -> bool:
	if wall(int(p.x), int(p.y)) or frei.has(Vector2i(int(p.x), int(p.y))) or _hausrat_nah(p, r):
		return false
	for q in obst:
		if q.p.distance_to(p) < q.r + r + 0.1:
			return false
	for c in chests:
		if c.p.distance_to(p) < r + 0.6:
			return false
	hausrat.append({"p": p, "art": art, "rot": rot, "r": r, "fest": fest})
	return true

# ein Stück an einen Wandplatz der passenden Art stellen (hinten: gegenüber der Tür, seite: quer dazu, ecke)
func _an_wand(plaetze: Array, wo: String, hinten: Vector2, art: String, r: float, ab: float, fest := false) -> bool:
	for i in plaetze.size():
		var q: Dictionary = plaetze[i]
		var n: Vector2 = q.n
		var ecke := n.x != 0.0 and n.y != 0.0
		var passt := (wo == "ecke" and ecke) or (wo == "hinten" and not ecke and n == hinten) \
			or (wo == "seite" and not ecke and is_zero_approx(n.dot(hinten))) or wo == "irgend"
		if not passt:
			continue
		var p: Vector2 = cc(q.c.x, q.c.y) + n.normalized() * ab
		var ok := false
		if art.begins_with("v"):
			ok = _add_obst(p, r, "d", int(art.substr(1)))
		else:
			ok = _hausrat_add(p, art, atan2(-n.x, -n.y), r, fest)
		if ok:
			plaetze.remove_at(i)
			return true
	return false

func _einrichten(b: Dictionary, bau: Dictionary, side: int) -> void:
	var art: String = b.kind
	var raus: Vector2i = RAUS[side]
	var hinten := Vector2(-raus.x, -raus.y)
	var pl := _wandplaetze(b)
	var zweck: String = art
	match art:
		"haus":
			zweck = ["wohnen", "wohnen", "baecker", "weber"].pick_random()
		"werk":
			zweck = ["baecker", "weber"].pick_random()
	bau.zweck = zweck
	if art == "werk":
		# Mattendach auf Pfosten an der Rückwand; darunter Vorräte
		var hs: int = [1, 0, 3, 2][side]
		var a: Vector2
		var e: Vector2
		match hs:
			0:
				a = Vector2(b.x + 1, b.y + 0.5)
				e = Vector2(b.x + b.w - 1, b.y + 0.5)
			1:
				a = Vector2(b.x + 1, b.y + b.h - 0.5)
				e = Vector2(b.x + b.w - 1, b.y + b.h - 0.5)
			2:
				a = Vector2(b.x + 0.5, b.y + 1)
				e = Vector2(b.x + 0.5, b.y + b.h - 1)
			_:
				a = Vector2(b.x + b.w - 0.5, b.y + 1)
				e = Vector2(b.x + b.w - 0.5, b.y + b.h - 1)
		vordaecher.append({"a": a, "b": e, "n": hinten * -1.0})
		for k in 3:
			_an_wand(pl, "hinten", hinten, ["v14", "v10", "v0"][k], 0.38, 0.2)
	match zweck:
		"wohnen":
			_an_wand(pl, "hinten", hinten, "altar", 0.4, 0.2)
			for k in 2:
				if not _an_wand(pl, "seite", hinten, "matte", 0.45, 0.15):
					_an_wand(pl, "hinten", hinten, "matte", 0.45, 0.15)
			_an_wand(pl, "ecke", hinten, "v14", 0.38, 0.18)
			_an_wand(pl, "ecke", hinten, "v0", 0.36, 0.18)
			_an_wand(pl, "irgend", hinten, "v10", 0.34, 0.18)
			# die Feuerstelle in der Mitte des Raums: ohne Körper, man tritt darüber
			var m := Vector2i(int(b.cx), int(b.cy))
			for t in 8:
				var c := m + Vector2i(randi_range(-1, 1), randi_range(-1, 1))
				if not wall(c.x, c.y) and not frei.has(c) and _hausrat_add(cc(c.x, c.y), "herd", 0.0, 0.3):
					break
		"baecker":
			for k in 2:
				if not _an_wand(pl, "seite", hinten, "ofen", 0.38, 0.15):
					_an_wand(pl, "hinten", hinten, "ofen", 0.38, 0.15)
			_an_wand(pl, "seite", hinten, "mahlstein", 0.32, 0.2)
			_an_wand(pl, "ecke", hinten, "v14", 0.38, 0.18)
			_an_wand(pl, "irgend", hinten, "v10", 0.34, 0.18)
		"weber":
			if not _an_wand(pl, "seite", hinten, "webstuhl", 0.5, 0.1):
				_an_wand(pl, "hinten", hinten, "webstuhl", 0.5, 0.1)
			_an_wand(pl, "ecke", hinten, "v10", 0.34, 0.18)
			_an_wand(pl, "ecke", hinten, "v10", 0.34, 0.18)
			_an_wand(pl, "seite", hinten, "matte", 0.45, 0.15)
		"speicher":
			# Kornspeicher mit Kuppel in einer Reihe an der Rückwand, jeder zweite Platz
			var reihe: Array = pl.filter(func(q): return q.n == hinten)
			reihe.sort_custom(func(p, q): return p.c.x + p.c.y < q.c.x + q.c.y)
			var n := 0
			for q in reihe:
				if n >= 4:
					break
				if _hausrat_add(cc(q.c.x, q.c.y) + hinten * 0.12, "silo", 0.0, 0.6, true):
					pl.erase(q)
					n += 1
			if n < 2:
				for k in 2:
					_an_wand(pl, "seite", hinten, "silo", 0.6, 0.12, true)
			_an_wand(pl, "ecke", hinten, "v10", 0.34, 0.18)
			_an_wand(pl, "ecke", hinten, "v3", 0.4, 0.18)
	# manchmal eine Truhe, die den Blick hinein lohnt; ein paar Krüge zum Zerschlagen
	if randf() < 0.7:
		for q in pl:
			if q.n.x != 0.0 and q.n.y != 0.0:
				var n0 := chests.size()
				_add_chest(cc(q.c.x, q.c.y) + q.n.normalized() * 0.15, 1 if randf() < 0.25 else 0)
				if chests.size() > n0:
					pl.erase(q)
					break
	for k in randi_range(1, 2):
		if pl.is_empty():
			break
		var q: Dictionary = pl.pop_back()
		_add_casks(cc(q.c.x, q.c.y))
	# das Rudel wartet in der Mitte, auf einer freien Zelle
	var mitte := Vector2(b.cx, b.cy)
	for t in 12:
		var c := Vector2i(int(mitte.x), int(mitte.y)) + Vector2i(randi_range(-1, 1), randi_range(-1, 1)) * (0 if t == 0 else 1)
		if not wall(c.x, c.y) and not frei.has(c) and not _hausrat_nah(cc(c.x, c.y), 0.6):
			spots.append({"p": cc(c.x, c.y), "style": ["lager", "ruhe", "hinterhalt", "wache"].pick_random()})
			break

func _free_path(a: Vector2, b: Vector2) -> Vector2:
	var steps := maxi(1, int(a.distance_to(b) / 0.24))
	var last := a
	for i in range(1, steps + 1):
		var q := a.lerp(b, float(i) / steps)
		if wall(int(q.x), int(q.y)):
			break
		last = q
	return last

# Breitensuche über freie Zellen (4er-Nachbarschaft): Abstand jeder Zelle zu (tx, ty) in Schritten, -1 = unerreichbar
func flood(tx: int, ty: int, block := PackedByteArray()) -> PackedInt32Array:
	var f := PackedInt32Array()
	f.resize(GW * GH)
	f.fill(-1)
	if wall(tx, ty):
		return f
	var q := [gi(tx, ty)]
	f[q[0]] = 0
	var i := 0
	while i < q.size():
		var c: int = q[i]
		i += 1
		var cx := c % GW
		var cy := c / GW
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cx + d.x
			var ny: int = cy + d.y
			if wall(nx, ny):
				continue
			var n := gi(nx, ny)
			if f[n] < 0 and (block.is_empty() or block[n] == 0):
				f[n] = f[c] + 1
				q.append(n)
	return f
