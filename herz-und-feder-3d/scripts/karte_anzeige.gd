class_name KarteAnzeige extends Control
# Karte der Stunde oben rechts (06-draw.js › drawMini): Mauern und Böden, im Dungeon nur, was die Figur schon gesehen hat
# (Kartennebel, Umkreis 10 Zellen mit Sicht). Darauf: lebende Rudel (gelb), ungeöffnete Truhen (Quadrate), wache Gegner (rot),
# der Hüter (violett, wenn wach), die Pforte (Ring) und die Figur (weiß). Wird alle 0,2 s neu gezeichnet.

var game: Node
var karte: Karte
var seen := PackedByteArray()
var img: Image
var tex: ImageTexture
var t := 0.0
var gross := false   # große Karte (3.4): Zeichen doppelt so groß, dazu Thot und Werkstatt
# Dünne Mauern des Freilands (Feinschliff 4.5): als Linien wie im Spiel (baukunst.gd › zelle), Türen bleiben Lücken.
# Je Strich [von, bis (in Zellen), Zelle, niedrig, von in der Mitte, bis in der Mitte]; gezeichnet nach dem Bild, damit ein Nebel darüber liegen kann.
var striche: Array = []
var gemalt := 0   # Stand von „seen“ beim letzten Malen des Bildes
var malzahl := 0  # so oft wurde das Bild gemalt (Spieltest)

func setup(g: Node, k: Karte) -> void:
	game = g
	karte = k
	seen.resize(Karte.GW * Karte.GH)
	seen.fill(0 if k.indoor else 1)
	img = Image.create(Karte.GW, Karte.GH, false, Image.FORMAT_RGBA8)
	tex = ImageTexture.create_from_image(img)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS if gross else Node.PROCESS_MODE_INHERIT
	if gross:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # groß gezogen sonst verschwommen
	striche = _striche(k)
	_paint()

func _process(delta: float) -> void:
	var _u := Time.get_ticks_usec()
	_process_innen(delta)
	Protokoll.zeit("karte", _u)

func _process_innen(delta: float) -> void:
	if karte == null or seen.size() != Karte.GW * Karte.GH:
		return
	t -= delta
	if t > 0.0:
		return
	t = 0.2
	if karte.indoor and game.hero and not gross:
		_reveal()
	# das Bild der Karte nur neu malen, wenn sich etwas aufgedeckt hat (4.6.2: alle 0,2 s jede Zelle in GDScript
	# kostete im Browser spürbar; die Zeichen darauf kommen weiter aus _draw)
	var stand := hash(seen) ^ karte.get_instance_id()
	if stand != gemalt:
		gemalt = stand
		_paint()
	queue_redraw()

func _reveal() -> void:
	var h: Vector3 = game.hero.global_position
	var hc := Vector2i(int(h.x / Karte.CELL), int(h.z / Karte.CELL))
	for dy in range(-10, 11):
		for dx in range(-10, 11):
			var c := hc + Vector2i(dx, dy)
			if not Karte.in_grid(c.x, c.y) or dx * dx + dy * dy > 100:
				continue
			var i := Karte.gi(c.x, c.y)
			if seen[i] == 1:
				continue
			var p := Vector3((c.x + 0.5) * Karte.CELL, 0, (c.y + 0.5) * Karte.CELL)
			if karte.wall(c.x, c.y) or game.sees(h, p):
				seen[i] = 1

# eine entzündete Feuerschale deckt die Karte im Umkreis auf
func reveal_around(pos: Vector3, rad: int) -> void:
	var c := Vector2i(int(pos.x / Karte.CELL), int(pos.z / Karte.CELL))
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if Karte.in_grid(c.x + dx, c.y + dy) and dx * dx + dy * dy <= rad * rad:
				seen[Karte.gi(c.x + dx, c.y + dy)] = 1

func _paint() -> void:
	malzahl += 1
	for y in Karte.GH:
		for x in Karte.GW:
			var i := Karte.gi(x, y)
			var col := Color(0, 0, 0, 0)
			if seen[i] == 1:
				if karte.grid[i] == 1 and _duenn(x, y):
					# dünne Mauer: im Bild nur der Boden, die Mauer kommt als Strich (_draw)
					col = Color(0.92, 0.82, 0.6, 0.2) if karte.flr[i] != 0 else Color(0.92, 0.82, 0.6, 0.07)
				elif karte.grid[i] == 1:
					var nb := false
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if not karte.wall(x + d.x, y + d.y):
							nb = true
					# Mauern: nur die Kante zum Begehbaren, in hellem Gold; massives Gestein bleibt durchsichtig
					col = Color(0.98, 0.84, 0.52, 0.9) if nb else (Color(0, 0, 0, 0) if karte.indoor else Color(0.85, 0.72, 0.45, 0.28))
					if karte.wh[i] < 50:
						col = Color(0.85, 0.72, 0.45, 0.5)
				else:
					# Böden: ein Hauch Sand; Wege und Räume etwas kräftiger
					col = Color(0.92, 0.82, 0.6, 0.2) if karte.indoor or karte.flr[i] != 0 else Color(0.92, 0.82, 0.6, 0.07)
			img.set_pixel(x, y, col)
	tex.update(img)

func _duenn(x: int, y: int) -> bool:
	return not karte.indoor and Baukunst.duenn(karte.stil_von(x, y))

# Striche der dünnen Mauern, wie baukunst.gd › zelle sie baut: durch die Zellmitte, an Ecken bis zur Mitte, gerade
# Stücke und freie Enden bis an die Zellkante (so endet die Mauer bündig an der Tür)
func _striche(k: Karte) -> Array:
	var out: Array = []
	if k.indoor:
		return out
	for y in Karte.GH:
		for x in Karte.GW:
			if not k.wall(x, y) or not Baukunst.duenn(k.stil_von(x, y)) or k.height(x, y) == Karte.TOWER:
				continue
			var nb := {}
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				nb[d] = Karte.in_grid(x + d.x, y + d.y) and k.wall(x + d.x, y + d.y) and k.height(x + d.x, y + d.y) != Karte.TOWER
			var c := Vector2(x + 0.5, y + 0.5)
			var niedrig: bool = k.wh[Karte.gi(x, y)] < 50
			var etwas := false
			for achse in 2:
				var plus: bool = nb[Vector2i(1, 0)] if achse == 0 else nb[Vector2i(0, 1)]
				var minus: bool = nb[Vector2i(-1, 0)] if achse == 0 else nb[Vector2i(0, -1)]
				var quer: bool = (nb[Vector2i(0, -1)] or nb[Vector2i(0, 1)]) if achse == 0 else (nb[Vector2i(-1, 0)] or nb[Vector2i(1, 0)])
				if not plus and not minus:
					continue
				var dir := Vector2(1, 0) if achse == 0 else Vector2(0, 1)
				var lo := -0.5 if minus or (plus and not quer) else 0.0
				var hi := 0.5 if plus or (minus and not quer) else 0.0
				out.append([c + dir * lo, c + dir * hi, Vector2i(x, y), niedrig, lo == 0.0, hi == 0.0])
				etwas = true
			if not etwas:
				out.append([c - Vector2(0.2, 0), c + Vector2(0.2, 0), Vector2i(x, y), niedrig, false, false])   # ein Pfeiler
	return out

func _striche_zeichnen(feld: Rect2) -> void:
	if striche.is_empty():
		return
	var s := feld.size / Vector2(Karte.GW, Karte.GH)
	var breit := maxf(1.2, s.x * (0.32 if gross else 0.42))
	var hoch := PackedVector2Array()
	var tief := PackedVector2Array()
	for st in striche:
		var c: Vector2i = st[2]
		if seen[Karte.gi(c.x, c.y)] != 1:
			continue
		var ziel: PackedVector2Array = tief if st[3] else hoch
		var a: Vector2 = feld.position + st[0] * s
		var b: Vector2 = feld.position + st[1] * s
		# an Ecken (Ende in der Zellmitte) um die halbe Strichbreite verlängert, sonst bleibt eine Kerbe
		var r := (b - a).normalized() * breit * 0.5
		ziel.append(a - r if st[4] else a)
		ziel.append(b + r if st[5] else b)
	if not tief.is_empty():
		draw_multiline(tief, Color(0.85, 0.72, 0.45, 0.6), breit * 0.8)
	if not hoch.is_empty():
		draw_multiline(hoch, Color(0.98, 0.84, 0.52, 0.95), breit)

func _to_px(p: Vector3) -> Vector2:
	var s := size / Vector2(Karte.GW, Karte.GH)
	return Vector2(p.x / Karte.CELL, p.z / Karte.CELL) * s

func _seen_at(p: Vector3) -> bool:
	var c := Vector2i(int(p.x / Karte.CELL), int(p.z / Karte.CELL))
	return Karte.in_grid(c.x, c.y) and seen[Karte.gi(c.x, c.y)] == 1

func _draw() -> void:
	if karte == null or seen.size() != Karte.GW * Karte.GH:   # beim Wechsel in die Nebengruft (gruft.gd)
		return
	# durchsichtig: nur ein dunkler Hauch, damit die Zeichen auf hellem Sand lesbar bleiben; groß ein Grund aus
	# Pergament, wenn gemalt vorhanden (ui/zier/gemalt/karte_grund), sonst dunkles Blau wie Lapislazuli
	var feld := Rect2(Vector2.ZERO, size)
	if gross:
		var g := Zier.tex("karte_grund") if Zier.gemalt("karte_grund") else null
		if g:
			draw_texture_rect(g, feld, false)
		else:
			draw_rect(feld, Color(0.03, 0.04, 0.08, 0.9))
	else:
		draw_rect(feld, Color(0.02, 0.02, 0.04, 0.28))
	draw_texture_rect(tex, feld, false)
	_striche_zeichnen(feld)
	var z := 2.2 if gross else 1.0
	var packs := {}
	for f in game.foes:
		if f.state == Foe.St.DEAD or f.hidden:
			continue
		if f.kind == "boss":
			if game.boss_awake:
				draw_circle(_to_px(f.global_position), 4.0 * z, Color("b06be0"))
		elif f.state == Foe.St.FIGHT:
			draw_circle(_to_px(f.global_position), 2.0 * z, Color(0.9, 0.3, 0.25))
		elif _seen_at(f.global_position) and not packs.has(f.pack):
			packs[f.pack] = true
			draw_circle(_to_px(f.global_position), 2.5 * z, Color(0.95, 0.82, 0.29))
	for c in game.chests:
		if not c.open and _seen_at(c.pos):
			var p := _to_px(c.pos)
			draw_rect(Rect2(p - Vector2(2.5, 2.5) * z, Vector2(5, 5) * z), Color(0.85, 0.7, 0.4))
	# Orte: Feuerschalen (Ring, entzündet gefüllt), Schreine, Seelenkrüge, Fundstück (Raute), Figur
	for st in game.orte.sites:
		if not _seen_at(st.pos):
			continue
		var q := _to_px(st.pos)
		match st.kind:
			"feuer":
				if st.done:
					draw_circle(q, 2.5 * z, Color(1.0, 0.62, 0.25))
				else:
					draw_arc(q, 2.5 * z, 0.0, TAU, 12, Color(1.0, 0.62, 0.25), 1.0 * z)
			"schrein":
				if not st.done:
					draw_rect(Rect2(q - Vector2(1.5, 3) * z, Vector2(3, 6) * z), st.gott.col)
			"krug":
				if not st.done:
					draw_circle(q, 2.0 * z, Color(1.0, 0.35, 0.3))
			"relikt":
				if not st.done:
					draw_colored_polygon(PackedVector2Array([q + Vector2(0, -4) * z, q + Vector2(4, 0) * z, q + Vector2(0, 4) * z, q + Vector2(-4, 0) * z]), Color(1.0, 0.85, 0.4))
			"figur":
				draw_circle(q, 2.5 * z, Color(0.56, 0.89, 0.88))
			"helfer":
				draw_circle(q, 2.5 * z, Color(0.8, 1.0, 0.6))
			"thot":
				draw_rect(Rect2(q - Vector2(1.5, 3) * z, Vector2(3, 6) * z), Color(0.55, 0.75, 1.0))
			"werkstatt":
				draw_rect(Rect2(q - Vector2(2.5, 2.5) * z, Vector2(5, 5) * z), Color(0.95, 0.75, 0.4), false, 1.0 * z)
			"haendler":
				# Händler (4.4): eine Goldmünze mit dunklem Rand
				draw_circle(q, 3.0 * z, Color(0.25, 0.16, 0.05))
				draw_circle(q, 2.2 * z, Color(1.0, 0.82, 0.35))
			"such":
				if not st.done and game.orte.helfer_talked:
					draw_circle(q, 1.8 * z, Color(0.95, 0.95, 0.85))
	if game.get("gruft") != null:
		game.gruft.karte_zeichnen(self, z)   # Grabeingang, unten Treppe, Türen, Schalen und Schacht (gruft.gd)
	if game.gate:
		draw_arc(_to_px(game.gate.global_position), 5.0 * z, 0.0, TAU, 16, Color(0.56, 0.89, 0.88), 1.5 * z)
	# Fassung (4.3): vertiefter Goldrahmen mit Nieten wie die Plätze der Fähigkeiten; groß dazu eine Windrose
	Zier.platz_zeichnen(self, feld.grow(3), Color(0, 0, 0, 0), true)
	if gross:
		var wr := Zier.tex("windrose")
		if wr:
			var w := clampf(size.x * 0.09, 56.0, 96.0)
			draw_texture_rect(wr, Rect2(Vector2(size.x - w - 14, 14), Vector2(w, w)), false, Color(1, 1, 1, 0.85))
	if game.hero:
		# die Figur als Pfeil in Blickrichtung, mit weichem Schein
		var hp := _to_px(game.hero.global_position)
		var f: float = game.hero.face
		var v := Vector2(sin(f), cos(f))
		var q := Vector2(-v.y, v.x)
		draw_circle(hp, 7.0 * z, Color(1.0, 0.9, 0.6, 0.18))
		draw_colored_polygon(PackedVector2Array([hp + v * 6.5 * z, hp - v * 4.0 * z + q * 4.2 * z, hp - v * 1.5 * z, hp - v * 4.0 * z - q * 4.2 * z]), Color(1.0, 0.97, 0.88))
