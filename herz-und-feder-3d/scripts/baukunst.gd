class_name Baukunst extends RefCounted
# Baukunst (4.5): Mauern, Türen, Säulen und Hausrat der Stunden, gebaut wie ein Dorf oder Tempel und nicht aus Klötzen.
#
# Im Freiland ist eine Mauerzelle (karte.gd, 2 m) keine Steinkiste mehr, sondern eine dünne Mauer durch die Mitte der
# Zelle: Lehmziegel von einem halben Meter, mit leichter Böschung und gerundeter Krone, die über Bruchstellen schräg
# ausläuft. Wo zwei Mauerzellen aneinanderstoßen, laufen die Mauern durch; an Türen enden sie bündig an der Kante der
# Öffnung, und dort stehen Pfosten, Sturz und Schwelle. Die Wegsuche bleibt auf dem Raster der Zellen (eine Mauerzelle
# ist für sie weiter ganz belegt), die Körper der Physik sind so dünn wie die Mauer: Wer läuft, kommt näher heran.
#
# In Gruft, Höhle und Feldern bleiben die Mauern massiv, bekommen aber Sockel, Rundstab und Hohlkehle; einzelne
# Pfeiler werden zu Papyrussäulen. Alles läuft durch den Durchblick-Shader (mauer.gdshader), die Mauern färbt die
# Eckfarbe (dunkler am Fuß, gekalkte Hofmauern heller).

const C := Karte.CELL

# ---------------------------------------------------------------- Maße
static func dicke(s: int, hpx: int) -> float:
	match s:
		Karte.S_LEHM:
			return 0.5
		Karte.S_HOF:
			return 0.42
		Karte.S_WEHR:
			return 1.8 if hpx > Karte.WALLH else 1.15
		Karte.S_TEMPEL:
			return 0.9
	return C

static func duenn(s: int) -> bool:
	return s != Karte.S_BLOCK

# Grundfarbe der Mauer (Eckfarbe, mit der Textur multipliziert; Eckfarben reichen nur bis 1, heller macht das Material)
static func farbe(s: int) -> Color:
	match s:
		Karte.S_WEHR:
			return Color(0.88, 0.84, 0.8)
		Karte.S_TEMPEL:
			return Color(1.0, 0.97, 0.92)
	return Color(1.0, 0.97, 0.93)

# Oberfläche je Stil: Wohnhäuser und Wehrmauer Lehm, Höfe gekalkt, die Kapelle Sandstein
static func oberflaeche(s: int) -> String:
	match s:
		Karte.S_TEMPEL:
			return "sandstein"
		Karte.S_HOF:
			return "kalk"
	return "lehm"

# Material mit Durchblick zur Oberfläche; „kalk“ ist Lehm mit heller Tönung (nicht in main.gd › SURF).
# Lehm der Häuser (Feinschliff 4.5): wärmer als die graue Tönung aus SURF, die bei Nachtlicht wie Stein wirkte
static var kalk_cut := {}
const TOENUNG := {"kalk": Color(1.45, 1.42, 1.38), "lehm": Color(1.14, 1.0, 0.8)}

static func schnitt(g: Node, name: String) -> ShaderMaterial:
	if not TOENUNG.has(name):
		return g.cut_mat(name)
	var key := "%s_%d" % [name, g.get_instance_id()]
	if kalk_cut.has(key):
		return kalk_cut[key]
	var src: StandardMaterial3D = g.surf("lehm")
	var m := ShaderMaterial.new()
	m.shader = g.MAUER_SHADER
	m.set_shader_parameter("tex_albedo", src.albedo_texture)
	var t: Color = src.albedo_color
	var f: Color = TOENUNG[name]
	m.set_shader_parameter("tint", Color(t.r * f.r, t.g * f.g, t.b * f.b))
	m.set_shader_parameter("tex_normal", src.normal_texture)
	m.set_shader_parameter("use_normal", src.normal_texture != null and not g.low_gfx)
	kalk_cut[key] = m
	return m

static func periode(g: Node, name: String) -> float:
	return g.surf("lehm" if name == "kalk" else name).get_meta("period")

# ---------------------------------------------------------------- Flächen
# Viereck a b c d; „aussen“ zeigt, wohin die Fläche schauen soll (die Reihenfolge wird danach gewendet)
static func flaeche(st: SurfaceTool, p: Array, uv: Array, col: Array, aussen: Vector3) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0])
	if n.length_squared() < 1e-12:
		n = (p[2] - p[1]).cross(p[0] - p[1])
	var ord := [0, 1, 2, 3]
	if n.dot(aussen) < 0.0:
		ord = [0, 3, 2, 1]
		n = -n
	n = n.normalized() if n.length_squared() > 1e-12 else aussen.normalized()
	for i in [0, 2, 1, 0, 3, 2]:
		var j: int = ord[i]
		st.set_normal(n)
		st.set_color(col[j])
		st.set_uv(uv[j])
		st.add_vertex(p[j])

# Vieleck als Fächer (für Stirnflächen); konvex oder fast konvex
static func vieleck(st: SurfaceTool, p: Array, aussen: Vector3, col: Color, per: float, entlang: Vector3) -> void:
	for i in range(1, p.size() - 1):
		var a: Vector3 = p[0]
		var b: Vector3 = p[i]
		var c: Vector3 = p[i + 1]
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			continue
		if n.dot(aussen) < 0.0:
			var t := b
			b = c
			c = t
			n = -n
		n = n.normalized()
		for v in [a, c, b]:
			st.set_normal(n)
			st.set_color(col)
			st.set_uv(Vector2(v.dot(entlang) / per, (4.0 - v.y) / per))
			st.add_vertex(v)

static func _ton(f: Color, y: float) -> Color:
	# dunkler am Fuß (Spritzwasser, Schatten), oben ein Hauch heller
	var k := lerpf(0.7, 1.0, clampf(y / 1.7, 0.0, 1.0)) * (1.0 + 0.04 * clampf((y - 2.0) / 1.5, 0.0, 1.0))
	return Color(f.r * k, f.g * k, f.b * k)

# ---------------------------------------------------------------- Mauerzug
# Querschnitte: [seitlicher Abstand, Abzug von der Krone, am Boden?]. Gegen den Uhrzeigersinn von rechts unten.
static func _profil(t: float, krone: int) -> Array:
	var hw := t * 0.5
	var fuss := hw + minf(0.06, t * 0.08)          # Böschung: der Fuß ist breiter als der Kopf
	if krone == 1:
		# Sandstein: Rundstab unter einer Hohlkehle, die nach außen ausschwingt
		var o := [[hw, 0.5], [hw + 0.05, 0.47], [hw + 0.06, 0.42], [hw + 0.05, 0.37], [hw, 0.35],
			[hw + 0.04, 0.26], [hw + 0.11, 0.15], [hw + 0.2, 0.06], [hw + 0.25, 0.0]]
		var out := [[fuss, 0.0, true]]
		for q in o:
			out.append([q[0], q[1], false])
		for i in range(o.size() - 1, -1, -1):
			out.append([-o[i][0], o[i][1], false])
		out.append([-fuss, 0.0, true])
		return out
	var kr := minf(0.16, t * 0.32)
	var grat := hw * 0.42
	return [[fuss, 0.0, true], [hw, kr, false], [hw * 0.78, kr * 0.35, false], [grat, 0.0, false],
		[-grat, 0.0, false], [-hw * 0.78, kr * 0.35, false], [-hw, kr, false], [-fuss, 0.0, true]]

static func _y(q: Array, h: float) -> float:
	return 0.0 if q[2] else maxf(0.05, h - q[1])

# Ein gerades Mauerstück auf dem Boden von p0 nach p1 (Weltmeter, x/z), Krone h0 → h1, Dicke t.
# kappe0/kappe1: Stirnfläche an diesem Ende (wo die Mauer aufhört).
static func zug(st: SurfaceTool, p0: Vector2, p1: Vector2, h0: float, h1: float, t: float, per: float, f: Color, kappe0 := true, kappe1 := true, krone := 0) -> void:
	if p0.distance_to(p1) < 0.01:
		return
	var u2 := (p1 - p0).normalized()
	var U := Vector3(u2.x, 0, u2.y)
	var V := Vector3(-u2.y, 0, u2.x)
	var A := Vector3(p0.x, 0, p0.y)
	var B := Vector3(p1.x, 0, p1.y)
	var pr := _profil(t, krone)
	var kmin: float = 0.55 if krone == 1 else minf(0.16, t * 0.32) + 0.05
	h0 = maxf(h0, kmin)
	h1 = maxf(h1, kmin)
	for i in pr.size() - 1:
		var q0: Array = pr[i]
		var q1: Array = pr[i + 1]
		var a: Vector3 = A + V * q0[0] + Vector3(0, _y(q0, h0), 0)
		var b: Vector3 = B + V * q0[0] + Vector3(0, _y(q0, h1), 0)
		var c: Vector3 = B + V * q1[0] + Vector3(0, _y(q1, h1), 0)
		var d: Vector3 = A + V * q1[0] + Vector3(0, _y(q1, h0), 0)
		# Außenrichtung im Querschnitt: Kante (dv, dy) um 90° nach außen gedreht
		var dv: float = q1[0] - q0[0]
		var dy: float = (d.y - a.y)
		var aussen := V * dy - Vector3(0, dv, 0)
		var oben := absf(aussen.normalized().y) > 0.55
		var uv := []
		for p in [a, b, c, d]:
			if oben:
				uv.append(Vector2(p.dot(U) / per, 0.5 + p.dot(V) / per))
			else:
				uv.append(Vector2(p.dot(U) / per, (4.0 - p.y) / per))
		flaeche(st, [a, b, c, d], uv, [_ton(f, a.y), _ton(f, b.y), _ton(f, c.y), _ton(f, d.y)], aussen)
	if kappe0:
		var poly := []
		for q in pr:
			poly.append(A + V * q[0] + Vector3(0, _y(q, h0), 0))
		vieleck(st, poly, -U, _ton(f, h0 * 0.6), per, V)
	if kappe1:
		var poly := []
		for q in pr:
			poly.append(B + V * q[0] + Vector3(0, _y(q, h1), 0))
		vieleck(st, poly, U, _ton(f, h1 * 0.6), per, V)

# Kasten mit Fuß bei p.y (Weltmeter), Kanten parallel zu den Achsen; welche Flächen: Seiten und Deckel
static func kasten(st: SurfaceTool, p: Vector3, size: Vector3, per: float, f: Color, unten := false) -> void:
	var x := size.x / 2
	var z := size.z / 2
	var h := size.y
	var P := [p + Vector3(-x, 0, -z), p + Vector3(x, 0, -z), p + Vector3(x, 0, z), p + Vector3(-x, 0, z)]
	for i in 4:
		var a: Vector3 = P[i]
		var b: Vector3 = P[(i + 1) % 4]
		var mitte := (a + b) / 2.0 - p
		mitte.y = 0
		var ent := (b - a).normalized()
		var q := [a, b, b + Vector3(0, h, 0), a + Vector3(0, h, 0)]
		var uv := []
		for v in q:
			uv.append(Vector2(v.dot(ent) / per, (4.0 - v.y) / per))
		flaeche(st, q, uv, [_ton(f, q[0].y), _ton(f, q[1].y), _ton(f, q[2].y), _ton(f, q[3].y)], mitte)
	var top := []
	var tuv := []
	for v in P:
		top.append(v + Vector3(0, h, 0))
		tuv.append(Vector2(v.x / per, 0.5 + v.z / per))
	var tc := _ton(f, p.y + h)
	flaeche(st, top, tuv, [tc, tc, tc, tc], Vector3.UP)
	if unten:
		flaeche(st, P, tuv, [tc, tc, tc, tc], Vector3.DOWN)

# ---------------------------------------------------------------- Mauerzelle im Freiland
# Baut die Mauer einer Zelle in st und gibt die Körper zurück: [[Mitte (Welt, Fuß), Größe], …]
static func zelle(k: Karte, x: int, y: int, st: SurfaceTool, per: float) -> Array:
	var s := k.stil_von(x, y)
	var hpx := k.height(x, y)
	var t := dicke(s, hpx)
	var h := Welt.wall_m(hpx)
	var f := farbe(s)
	var krone := 1 if s == Karte.S_TEMPEL or (s == Karte.S_WEHR and hpx > Karte.WALLH) else 0
	var c := Vector2((x + 0.5) * C, (y + 0.5) * C)
	var nb := {}
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		nb[d] = k.in_grid(nx, ny) and k.wall(nx, ny) and k.height(nx, ny) != Karte.TOWER
	var E: bool = nb[Vector2i(1, 0)]
	var W: bool = nb[Vector2i(-1, 0)]
	var S: bool = nb[Vector2i(0, 1)]
	var N: bool = nb[Vector2i(0, -1)]
	var koerper := []
	var lay := 1 if hpx >= 50 else Welt.LOW_LAYER
	var hh := maxf(h, 1.0)
	# Krone an der Zellkante: Mittel mit dem Nachbarn (so laufen Bruchstellen schräg aus statt in Stufen)
	var kante := func(d: Vector2i) -> float:
		if not nb[d]:
			return h
		var hn := Welt.wall_m(k.height(x + d.x, y + d.y))
		# Tempel und gerade Mauern gleicher Art: waagrecht; sonst schräg
		return (h + hn) * 0.5 if krone == 0 else minf(h, hn)
	var fenster := s == Karte.S_LEHM and h >= 2.9 and ((x * 7 + y * 13) % 5 == 0)
	for achse in 2:
		var plus: bool = E if achse == 0 else S
		var minus: bool = W if achse == 0 else N
		var quer1: bool = N if achse == 0 else W
		var quer2: bool = S if achse == 0 else E
		if not plus and not minus:
			continue
		var gerade := not quer1 and not quer2
		var lo := -C / 2 if minus or (plus and gerade) else -t / 2
		var hi := C / 2 if plus or (minus and gerade) else t / 2
		var dir := Vector2(1, 0) if achse == 0 else Vector2(0, 1)
		var h_lo: float = kante.call(Vector2i(-1, 0) if achse == 0 else Vector2i(0, -1)) if minus else h
		var h_hi: float = kante.call(Vector2i(1, 0) if achse == 0 else Vector2i(0, 1)) if plus else h
		if fenster and gerade and plus and minus:
			# Lichtschlitz: die Mauer steht unten und oben, dazwischen ein schmaler Spalt
			# (die Stirnflächen neben dem Spalt sind seine Laibung)
			zug(st, c + dir * lo, c - dir * 0.13, h_lo, h, t, per, f, false, true, krone)
			zug(st, c - dir * 0.13, c + dir * 0.13, 2.15, 2.15, t, per, f, false, false, krone)
			_sturz(st, c - dir * 0.13, c + dir * 0.13, 2.75, h, t, per, f)
			zug(st, c + dir * 0.13, c + dir * hi, h, h_hi, t, per, f, true, false, krone)
		else:
			zug(st, c + dir * lo, c, h_lo, h, t, per, f, not minus, false, krone)
			zug(st, c, c + dir * hi, h, h_hi, t, per, f, false, not plus, krone)
		var m := c + dir * (lo + hi) * 0.5
		var size := Vector3(hi - lo, hh, t) if achse == 0 else Vector3(t, hh, hi - lo)
		koerper.append([Vector3(m.x, 0, m.y), size, lay])
	if koerper.is_empty():
		# allein stehender Rest: ein Pfeiler
		var tp := t * 1.3
		zug(st, c - Vector2(tp / 2, 0), c + Vector2(tp / 2, 0), h, h, tp, per, f, true, true, krone)
		koerper.append([Vector3(c.x, 0, c.y), Vector3(tp, hh, tp), lay])
	return koerper

# Mauerstück, das in der Luft beginnt (über einem Schlitz oder einer Tür): Unterseite dazu
static func _sturz(st: SurfaceTool, p0: Vector2, p1: Vector2, y0: float, h: float, t: float, per: float, f: Color) -> void:
	if h - y0 < 0.1:
		return
	var m := (p0 + p1) / 2.0
	var lang := p0.distance_to(p1)
	var achse_x := absf(p1.x - p0.x) > absf(p1.y - p0.y)
	var size := Vector3(lang, h - y0, t) if achse_x else Vector3(t, h - y0, lang)
	kasten(st, Vector3(m.x, y0, m.y), size, per, f, true)

# ---------------------------------------------------------------- Türen
# Pfosten aus Kalkstein, Sturz und Schwelle; über dem Sturz läuft die Mauer weiter (Lehm). Bei Hofmauern ohne Sturz,
# dafür etwas höhere Torpfosten. Ein Türflügel aus Holz steht offen an der Innenseite.
# st_stein: Kalkstein (sandstein_sims), st_wand: Lehm der Mauer, st_holz: Holz
static func tuer(k: Karte, td: Dictionary, st_stein: SurfaceTool, st_wand: SurfaceTool, st_holz: SurfaceTool) -> void:
	var p := Vector2(td.p.x * C, td.p.y * C)
	var langs := Vector2(1, 0) if td.achse == 0 else Vector2(0, 1)
	var innen: Vector2 = td.innen
	var s: int = td.stil
	var t := dicke(s, 0)
	# Höhe der Mauer neben der Öffnung (die niedrigere der beiden Seiten)
	var c := Vector2i(int(td.p.x), int(td.p.y))
	var seiten := []
	for sg in [-1, 1]:
		var q: Vector2 = Vector2(td.p.x, td.p.y) + langs * (1.5 * sg)
		var qc := Vector2i(int(floor(q.x)), int(floor(q.y)))
		if k.wall(qc.x, qc.y):
			seiten.append(Welt.wall_m(k.height(qc.x, qc.y)))
	var hw: float = seiten.min() if not seiten.is_empty() else 3.0
	var breite := 2.0 * C
	var pf := 0.34 if s != Karte.S_TEMPEL else 0.5          # Pfostenbreite
	var tief := t + (0.14 if s != Karte.S_TEMPEL else 0.2)
	var sturz := hw >= 2.6
	var hp := 2.55 if sturz else hw + 0.25
	if s == Karte.S_TEMPEL:
		hp = 2.9
	var stein := Color(1.08, 1.04, 0.96)
	for sg in [-1, 1]:
		var m: Vector2 = p + langs * (breite / 2.0 - pf / 2.0) * sg
		var size := Vector3(pf, hp, tief) if td.achse == 0 else Vector3(tief, hp, pf)
		kasten(st_stein, Vector3(m.x, 0, m.y), size, 4.0, stein)
	# Schwelle
	var ssize := Vector3(breite, 0.07, tief + 0.1) if td.achse == 0 else Vector3(tief + 0.1, 0.07, breite)
	kasten(st_stein, Vector3(p.x, 0, p.y), ssize, 4.0, stein * 0.92)
	if sturz:
		var ls := breite + 0.3
		var lh := 0.34 if s != Karte.S_TEMPEL else 0.45
		var lsize := Vector3(ls, lh, tief + 0.04) if td.achse == 0 else Vector3(tief + 0.04, lh, ls)
		kasten(st_stein, Vector3(p.x, hp, p.y), lsize, 4.0, stein, true)
		if s == Karte.S_TEMPEL:
			# Hohlkehle über dem Tor
			zug(st_stein, p - langs * (ls / 2 + 0.1), p + langs * (ls / 2 + 0.1), hp + lh + 0.55, hp + lh + 0.55, tief + 0.1, 4.0, stein, true, true, 1)
		elif hw > hp + lh + 0.1:
			# die Lehmmauer über dem Sturz
			var a := p - langs * (breite / 2.0)
			var b := p + langs * (breite / 2.0)
			_sturz(st_wand, a, b, hp + lh, hw, t, 5.0, farbe(s))
	# offener Türflügel aus Holz, innen an einem Pfosten
	if s == Karte.S_LEHM:
		var sg := 1 if (c.x + c.y) % 2 == 0 else -1
		var anker := p + langs * (breite / 2.0 - pf - 0.04) * sg + innen * (t / 2.0 + 0.05)
		var fl := 1.15
		var m := anker + innen * (fl / 2.0)
		var size := Vector3(0.07, 2.2, fl) if td.achse == 0 else Vector3(fl, 2.2, 0.07)
		kasten(st_holz, Vector3(m.x, 0.03, m.y), size, 1.6, Color(0.82, 0.68, 0.52))
		for yy in [0.35, 1.75]:   # Querleisten
			var qs := Vector3(0.1, 0.12, fl - 0.1) if td.achse == 0 else Vector3(fl - 0.1, 0.12, 0.1)
			kasten(st_holz, Vector3(m.x, yy, m.y) - Vector3(innen.x, 0, innen.y) * 0.0, qs, 1.6, Color(0.66, 0.52, 0.38))

# ---------------------------------------------------------------- Gliederung massiver Mauern (Gruft, Höhle, Felder)
# Entlang einer Mauerfläche: Sockel, Rundstab und Hohlkehle. a, b: Kante am Boden (Welt, x/z), n: aus der Mauer heraus.
# ext0/ext1: um so viel über das Ende hinaus (an äußeren Ecken treffen sich so die Profile).
const SOCKEL := [[0.0, 0.0], [0.09, 0.0], [0.09, 0.27], [0.0, 0.35]]
const STAB := [[0.0, 3.47], [0.05, 3.49], [0.075, 3.535], [0.05, 3.58], [0.0, 3.6]]
const KEHLE := [[0.0, 3.6], [0.03, 3.72], [0.1, 3.83], [0.22, 3.91], [0.36, 3.95], [0.36, 4.02], [-0.6, 4.02], [-0.6, 3.6]]

static func gliederung(st: SurfaceTool, a: Vector2, b: Vector2, n: Vector2, ext0: float, ext1: float, per: float) -> void:
	var u2 := (b - a).normalized()
	var U := Vector3(u2.x, 0, u2.y)
	var N := Vector3(n.x, 0, n.y)
	var A := Vector3(a.x, 0, a.y) - U * ext0
	var B := Vector3(b.x, 0, b.y) + U * ext1
	for prof in [SOCKEL, STAB, KEHLE]:
		for i in prof.size() - 1:
			var q0: Array = prof[i]
			var q1: Array = prof[i + 1]
			var pa: Vector3 = A + N * q0[0] + Vector3(0, q0[1], 0)
			var pb: Vector3 = B + N * q0[0] + Vector3(0, q0[1], 0)
			var pc: Vector3 = B + N * q1[0] + Vector3(0, q1[1], 0)
			var pd: Vector3 = A + N * q1[0] + Vector3(0, q1[1], 0)
			var dn: float = q1[0] - q0[0]
			var dy: float = q1[1] - q0[1]
			var aussen := N * dy - Vector3(0, dn, 0)
			# Profile laufen hier von der Mauer weg nach oben: Außen ist rechts der Laufrichtung
			if aussen.length_squared() < 1e-9:
				continue
			var oben := absf(aussen.normalized().y) > 0.55
			var uv := []
			for p in [pa, pb, pc, pd]:
				uv.append(Vector2(p.dot(U) / per, (0.5 + p.dot(N) / per) if oben else (4.0 - p.y) / per))
			var w := Color.WHITE
			flaeche(st, [pa, pb, pc, pd], uv, [w, w, w, w], aussen)
		for ende in 2:
			var e := ext0 if ende == 0 else ext1
			if e <= 0.0:
				continue
			var P := A if ende == 0 else B
			var poly := []
			for q in prof:
				poly.append(P + N * q[0] + Vector3(0, q[1], 0))
			vieleck(st, poly, -U if ende == 0 else U, Color.WHITE, per, N)

# Rundstab an einer äußeren Ecke, senkrecht vom Sockel bis unter die Kehle
static func eckstab(st: SurfaceTool, p: Vector2, per: float) -> void:
	var seg := 8
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var r := 0.08
		var v0 := Vector3(cos(a0), 0, sin(a0))
		var v1 := Vector3(cos(a1), 0, sin(a1))
		var P := Vector3(p.x, 0, p.y)
		var q := [P + v0 * r + Vector3(0, 0.35, 0), P + v1 * r + Vector3(0, 0.35, 0), P + v1 * r + Vector3(0, 3.47, 0), P + v0 * r + Vector3(0, 3.47, 0)]
		var uv := [Vector2(i * 0.04, (4.0 - 0.35) / per), Vector2((i + 1) * 0.04, (4.0 - 0.35) / per), Vector2((i + 1) * 0.04, (4.0 - 3.47) / per), Vector2(i * 0.04, (4.0 - 3.47) / per)]
		var w := Color.WHITE
		flaeche(st, q, uv, [w, w, w, w], (v0 + v1) * 0.5)

# ---------------------------------------------------------------- Drehkörper (Säulen, Speicher, Öfen)
# Profil: [[Radius, Höhe, Lappen], …] von unten nach oben; Lappen > 0 kerbt den Umfang (Bündel aus Papyrusstängeln)
static func dreh(st: SurfaceTool, prof: Array, at: Vector3, per: float, f: Color, seg := 20, deckel := true) -> void:
	var ring := func(q: Array, a: float) -> Vector3:
		var r: float = q[0]
		if q.size() > 2 and q[2] > 0.0:
			r *= 1.0 + q[2] * (absf(cos(a * 4.0)) - 0.6)
		return at + Vector3(cos(a) * r, q[1], sin(a) * r)
	for i in prof.size() - 1:
		var q0: Array = prof[i]
		var q1: Array = prof[i + 1]
		for j in seg:
			var a0 := TAU * j / seg
			var a1 := TAU * (j + 1) / seg
			var p := [ring.call(q0, a0), ring.call(q0, a1), ring.call(q1, a1), ring.call(q1, a0)]
			var am := (a0 + a1) * 0.5
			var dr: float = q1[0] - q0[0]
			var dy: float = q1[1] - q0[1]
			var aussen := Vector3(cos(am), 0, sin(am)) * dy - Vector3(0, dr, 0)
			if aussen.length_squared() < 1e-9:
				aussen = Vector3.UP if dr < 0 else Vector3.DOWN
			var uv := [Vector2(j * 2.0 / seg, (4.0 - p[0].y) / per), Vector2((j + 1) * 2.0 / seg, (4.0 - p[1].y) / per),
				Vector2((j + 1) * 2.0 / seg, (4.0 - p[2].y) / per), Vector2(j * 2.0 / seg, (4.0 - p[3].y) / per)]
			flaeche(st, p, uv, [_ton(f, p[0].y - at.y), _ton(f, p[1].y - at.y), _ton(f, p[2].y - at.y), _ton(f, p[3].y - at.y)], aussen)
	if deckel and prof[-1][0] > 0.0:
		var oben := []
		for j in seg:
			oben.append(ring.call(prof[-1], TAU * j / seg))
		vieleck(st, oben, Vector3.UP, _ton(f, prof[-1][1]), per, Vector3.RIGHT)

# Papyrusbündelsäule mit offenem Kapitell: runder Fuß, eingezogener Schaft, drei Binden, Kelch und Deckplatte
const SAEULE := [[0.62, 0.0], [0.64, 0.06], [0.62, 0.2], [0.42, 0.22, 0.12], [0.47, 0.7, 0.12], [0.44, 1.8, 0.12], [0.38, 2.62, 0.12],
	[0.41, 2.64], [0.41, 2.72], [0.38, 2.74], [0.41, 2.76], [0.41, 2.84], [0.37, 2.86], [0.37, 2.95],
	[0.42, 3.05], [0.56, 3.26], [0.7, 3.44], [0.74, 3.5], [0.0, 3.5]]
static var saeulen := {}

static func saeule_mesh(g: Node, surf_name: String, s: float) -> ArrayMesh:
	var key := "%s|%s|%.2f" % [g.get_instance_id(), surf_name, s]
	if saeulen.has(key):
		return saeulen[key]
	var mat: StandardMaterial3D = g.surf(surf_name)
	var per: float = mat.get_meta("period")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := []
	for q in SAEULE:
		var r := [q[0] * s, q[1] * s]
		if q.size() > 2:
			r.append(q[2])
		prof.append(r)
	dreh(st, prof, Vector3.ZERO, per, Color(1.04, 1.0, 0.94), 24, false)
	# Deckplatte (Abakus)
	kasten(st, Vector3(0, 3.5 * s, 0), Vector3(1.2 * s, 0.3 * s, 1.2 * s), per, Color(1.04, 1.0, 0.94))
	st.generate_tangents()
	var m := st.commit()
	saeulen[key] = m
	return m

static func saeule(g: Node, pos: Vector3, surf_name: String, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = saeule_mesh(g, surf_name, s)
	mi.material_override = g.cut_mat(surf_name)
	g.add_child(mi)
	mi.global_position = pos
	return mi

# ---------------------------------------------------------------- Türme
# Ein Wachturm (4 × 4 Zellen): geböschter Körper, Rundstäbe an den Kanten, Hohlkehle, flaches Dach mit Luke,
# schmale Schießscharten. Kein Eingang: Er soll als geschlossener Baukörper lesbar sein.
static func turm(st: SurfaceTool, x0: float, z0: float, per: float) -> void:
	var w := 4.0 * C
	var m := Vector3(x0 + w / 2, 0, z0 + w / 2)
	var h := 8.6
	var b0 := w / 2 - 0.15
	var b1 := w / 2 - 0.65
	var f := Color(1.0, 0.95, 0.86)
	var ecke := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	for i in 4:
		var e0: Vector3 = ecke[i]
		var e1: Vector3 = ecke[(i + 1) % 4]
		var q := [m + e0 * b0, m + e1 * b0, m + e1 * b1 + Vector3(0, h, 0), m + e0 * b1 + Vector3(0, h, 0)]
		var ent := (e1 - e0).normalized()
		var aussen := (e0 + e1) * 0.5
		var uv := []
		for v in q:
			uv.append(Vector2(v.dot(ent) / per, (4.0 - v.y) / per))
		flaeche(st, q, uv, [_ton(f, 0), _ton(f, 0), _ton(f, h), _ton(f, h)], aussen + Vector3(0, 0.06, 0))
		# Schießscharten: dunkle Schlitze in zwei Höhen
		for k in 2:
			var y0 := 3.0 + k * 2.6
			var y1 := y0 + 1.1
			var sx := -0.9 + k * 1.8
			var s0: float = lerpf(b0, b1, y0 / h) + 0.02
			var s1: float = lerpf(b0, b1, y1 / h) + 0.02
			var p := [m + aussen * s0 + ent * (sx - 0.12) + Vector3(0, y0, 0), m + aussen * s0 + ent * (sx + 0.12) + Vector3(0, y0, 0),
				m + aussen * s1 + ent * (sx + 0.12) + Vector3(0, y1, 0), m + aussen * s1 + ent * (sx - 0.12) + Vector3(0, y1, 0)]
			var dk := Color(0.1, 0.08, 0.07)
			flaeche(st, p, [Vector2.ZERO, Vector2(0.02, 0), Vector2(0.02, 0.1), Vector2(0, 0.1)], [dk, dk, dk, dk], aussen)
	# Rundstäbe an den Kanten
	for e in ecke:
		for j in 6:
			var a0 := TAU * j / 6
			var a1 := TAU * (j + 1) / 6
			var r := 0.14
			var v0 := Vector3(cos(a0), 0, sin(a0)) * r
			var v1 := Vector3(cos(a1), 0, sin(a1)) * r
			var u0: Vector3 = m + e * b0
			var u1: Vector3 = m + e * b1 + Vector3(0, h, 0)
			var q := [u0 + v0, u0 + v1, u1 + v1, u1 + v0]
			flaeche(st, q, [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 1), Vector2(0, 1)], [_ton(f, 0), _ton(f, 0), _ton(f, h), _ton(f, h)], (v0 + v1))
	# Rundstab waagrecht und Hohlkehle, darauf das Dach
	var kr := [[0.0, 0.0], [0.08, 0.04], [0.1, 0.12], [0.08, 0.2], [0.02, 0.24], [0.06, 0.36], [0.16, 0.52], [0.32, 0.66], [0.46, 0.74], [0.46, 0.9]]
	for i in 4:
		var e0: Vector3 = ecke[i]
		var e1: Vector3 = ecke[(i + 1) % 4]
		var aussen := ((e0 + e1) * 0.5).normalized()
		var ent := (e1 - e0).normalized()
		for j in kr.size() - 1:
			var q0: Array = kr[j]
			var q1: Array = kr[j + 1]
			var q := []
			for z in [[e0, q0], [e1, q0], [e1, q1], [e0, q1]]:
				var ee: Vector3 = z[0]
				var qq: Array = z[1]
				# an der Ecke wächst der Überstand diagonal mit
				q.append(m + ee * b1 + ee * qq[0] + Vector3(0, h + qq[1], 0))
			var dn: float = q1[0] - q0[0]
			var dy: float = q1[1] - q0[1]
			var uv := []
			for v in q:
				uv.append(Vector2(v.dot(ent) / per, (4.0 - v.y) / per))
			flaeche(st, q, uv, [_ton(f, 9), _ton(f, 9), _ton(f, 9), _ton(f, 9)], aussen * dy - Vector3(0, dn, 0))
	var top := h + 0.9
	var ro := b1 + 0.46
	var dach := [m + Vector3(-ro, top, -ro), m + Vector3(ro, top, -ro), m + Vector3(ro, top, ro), m + Vector3(-ro, top, ro)]
	var fd := Color(0.86, 0.8, 0.72)
	flaeche(st, dach, [Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)], [fd, fd, fd, fd], Vector3.UP)
	# Luke im Dach
	var dk := Color(0.12, 0.1, 0.08)
	var lk := [m + Vector3(0.6, top + 0.01, 0.6), m + Vector3(1.6, top + 0.01, 0.6), m + Vector3(1.6, top + 0.01, 1.6), m + Vector3(0.6, top + 0.01, 1.6)]
	flaeche(st, lk, [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], [dk, dk, dk, dk], Vector3.UP)

# ---------------------------------------------------------------- Hausrat
# Einfache Formen aus Lehm, Ton, Holz und Matte; jede Form einmal gebaut und geteilt. Die Farbe der Ecken tönt die Textur.
static var mats := {}
static var formen := {}

static func _mat(key: String, datei: String, kachel: float) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/%s.jpg" % datei)
	m.vertex_color_use_as_albedo = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * kachel
	m.roughness = 0.92
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mats[key] = m
	return m

static func lehm() -> StandardMaterial3D:
	return _mat("lehm", "w03_lehm", 0.45)

static func kalk() -> StandardMaterial3D:
	var neu := not mats.has("kalk")
	var m := _mat("kalk", "w03_lehm", 0.45)
	if neu:
		m.albedo_color = Color(1.6, 1.55, 1.42)   # gekalkt
	return m

static func holz() -> StandardMaterial3D:
	var neu := not mats.has("holz")
	var m := _mat("holz", "p02_holz", 1.2)
	if neu:
		m.albedo_color = Color(1.75, 1.45, 1.12)   # das Holzbild ist sehr dunkel: Türflügel waren bei Nacht fast schwarz (4.5)
	return m

static func korb() -> StandardMaterial3D:
	return _mat("korb", "p05_korb", 1.4)

static func ton() -> StandardMaterial3D:
	return _mat("ton", "p01_ton", 1.4)

# Mattendach: dieselbe Matte, aber mit Durchblick (das Dach verdeckt sonst die Figur darunter)
static var matte_cut: ShaderMaterial

static func matte_mat(g: Node) -> ShaderMaterial:
	if matte_cut != null:
		return matte_cut
	matte_cut = ShaderMaterial.new()
	matte_cut.shader = g.MAUER_SHADER
	matte_cut.set_shader_parameter("tex_albedo", load("res://textures/p05_korb.jpg"))
	matte_cut.set_shader_parameter("tint", Color(0.62, 0.52, 0.36))
	matte_cut.set_shader_parameter("use_normal", false)
	return matte_cut

static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _fertig(teile: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for p in teile:
		var st: SurfaceTool = p[0]
		st.set_material(p[1])
		st.generate_tangents()
		st.commit(m)
	return m

# Größe des Körpers je Stück (Meter) und ob es auch Sicht versperrt; Stücke ohne Eintrag haben keinen Körper
const KOERPER := {"altar": [Vector3(1.3, 1.0, 0.8), false], "ofen": [Vector3(1.1, 0.9, 1.1), false], "mahlstein": [Vector3(0.9, 0.6, 0.6), false],
	"webstuhl": [Vector3(1.9, 0.5, 1.2), false], "silo": [Vector3(2.0, 3.0, 2.0), true]}

static func form(art: String) -> ArrayMesh:
	if formen.has(art):
		return formen[art]
	var a := _st()   # Lehm
	var b := _st()   # Holz
	var c := _st()   # Matte
	var d := _st()   # Ton
	var e := _st()   # Kalk
	var weiss := Color(1.0, 0.98, 0.94)
	var dunkel := Color(0.14, 0.11, 0.09)
	var voll := ""
	match art:
		"matte":     # Schlafmatte aus Binsen, am Kopfende eine hölzerne Kopfstütze
			kasten(c, Vector3(0, 0.0, 0), Vector3(1.9, 0.05, 0.85), 1.0, Color(0.95, 0.85, 0.62))
			kasten(c, Vector3(0.35, 0.05, 0.05), Vector3(0.9, 0.03, 0.7), 1.0, Color(0.72, 0.5, 0.38))   # Decke
			kasten(b, Vector3(-0.78, 0.05, 0), Vector3(0.12, 0.14, 0.24), 1.0, Color(0.8, 0.62, 0.45))
			kasten(b, Vector3(-0.78, 0.19, 0), Vector3(0.18, 0.05, 0.3), 1.0, Color(0.8, 0.62, 0.45))
			voll = "bc"
		"altar":     # Hausaltar: gekalkte Bank aus Lehm, darauf eine Stele mit rundem Kopf, Opferschale und Krüglein
			kasten(e, Vector3(0, 0, -0.05), Vector3(1.2, 0.55, 0.62), 1.0, weiss)
			kasten(e, Vector3(0, 0.55, -0.2), Vector3(0.48, 0.62, 0.14), 1.0, weiss * 0.95)
			dreh(e, [[0.24, 0.0], [0.24, 0.02], [0.2, 0.14], [0.1, 0.22], [0.0, 0.24]], Vector3(0, 1.15, -0.2), 1.0, weiss * 0.95, 10)
			kasten(e, Vector3(0, 0.75, -0.12), Vector3(0.3, 0.3, 0.02), 1.0, Color(0.55, 0.22, 0.14))   # gemaltes Feld
			dreh(d, [[0.06, 0.0], [0.16, 0.06], [0.17, 0.08], [0.0, 0.08]], Vector3(0.3, 0.55, 0.12), 1.0, Color(0.9, 0.7, 0.55), 12)
			dreh(d, [[0.05, 0.0], [0.09, 0.08], [0.08, 0.18], [0.04, 0.22], [0.05, 0.25], [0.0, 0.25]], Vector3(-0.35, 0.55, 0.1), 1.0, Color(0.85, 0.6, 0.45), 10)
			voll = "ed"
		"ofen":      # Backofen: Kuppel aus Lehm mit dunkler Öffnung, ein paar Brotfladen daneben
			dreh(a, [[0.55, 0.0], [0.58, 0.3], [0.52, 0.6], [0.36, 0.82], [0.14, 0.93], [0.0, 0.95]], Vector3.ZERO, 1.0, Color(0.92, 0.78, 0.62), 16)
			var o := [Vector3(-0.2, 0.08, 0.565), Vector3(0.2, 0.08, 0.565), Vector3(0.18, 0.42, 0.55), Vector3(-0.18, 0.42, 0.55)]
			flaeche(a, o, [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], [dunkel, dunkel, dunkel, dunkel], Vector3(0, 0, 1))
			dreh(d, [[0.17, 0.0], [0.18, 0.03], [0.0, 0.05]], Vector3(0.62, 0, 0.45), 1.0, Color(0.95, 0.72, 0.45), 10)
			dreh(d, [[0.15, 0.0], [0.16, 0.03], [0.0, 0.05]], Vector3(0.7, 0.04, 0.4), 1.0, Color(0.9, 0.66, 0.4), 10)
			voll = "ad"
		"mahlstein": # Reibstein: geneigte Platte auf einem Sockel, der Läufer liegt darauf
			kasten(a, Vector3(0, 0, 0), Vector3(0.8, 0.3, 0.5), 1.0, Color(0.95, 0.9, 0.8))
			kasten(a, Vector3(0, 0.3, 0), Vector3(0.7, 0.08, 0.42), 1.0, Color(0.7, 0.68, 0.66))
			kasten(a, Vector3(0.1, 0.38, 0), Vector3(0.22, 0.09, 0.3), 1.0, Color(0.6, 0.58, 0.56))
			dreh(c, [[0.24, 0.0], [0.3, 0.2], [0.32, 0.24], [0.0, 0.24]], Vector3(-0.6, 0, 0.1), 1.0, Color(0.9, 0.8, 0.55), 12)
			voll = "ac"
		"webstuhl":  # Flachwebstuhl am Boden: zwei Bäume an Pflöcken, das Gewebe dazwischen, halb fertig
			for sx in [-0.85, 0.85]:
				kasten(b, Vector3(sx, 0, 0), Vector3(0.1, 0.12, 1.2), 1.0, Color(0.72, 0.55, 0.4))
				for sz in [-0.55, 0.55]:
					kasten(b, Vector3(sx + 0.12 * signf(sx), 0, sz), Vector3(0.07, 0.32, 0.07), 1.0, Color(0.6, 0.45, 0.32))
			kasten(c, Vector3(-0.2, 0.05, 0), Vector3(1.25, 0.02, 1.05), 1.0, Color(1.3, 1.25, 1.12))     # Kette
			kasten(c, Vector3(-0.5, 0.06, 0), Vector3(0.62, 0.02, 1.05), 1.0, Color(1.1, 0.95, 0.75))    # Gewebe
			kasten(c, Vector3(-0.5, 0.075, 0), Vector3(0.12, 0.01, 1.05), 1.0, Color(0.7, 0.25, 0.18))   # rote Borte
			kasten(b, Vector3(0.15, 0.08, 0), Vector3(0.05, 0.05, 1.25), 1.0, Color(0.8, 0.64, 0.46))    # Schiffchen
			voll = "bc"
		"herd":      # Feuerstelle: ein Ring aus Steinen, Asche, zwei Töpfe
			for i in 7:
				var w := TAU * i / 7.0
				kasten(a, Vector3(cos(w) * 0.42, 0, sin(w) * 0.42), Vector3(0.2, 0.13, 0.16), 1.0, Color(0.7, 0.66, 0.62))
			kasten(a, Vector3(0, 0, 0), Vector3(0.62, 0.025, 0.62), 1.0, Color(0.22, 0.2, 0.19))
			dreh(d, [[0.12, 0.0], [0.2, 0.12], [0.18, 0.24], [0.13, 0.28], [0.0, 0.28]], Vector3(0.7, 0, -0.2), 1.0, Color(0.7, 0.45, 0.32), 12)
			voll = "ad"
		"silo":      # Kornspeicher: Lehmkuppel, oben die Einfüllöffnung, unten die Luke zum Entnehmen
			dreh(a, [[1.0, 0.0], [1.04, 0.5], [1.02, 1.4], [0.92, 2.0], [0.7, 2.5], [0.44, 2.82], [0.28, 2.92], [0.28, 3.05], [0.33, 3.08], [0.0, 3.08]], Vector3.ZERO, 1.0, Color(1.12, 1.06, 0.96), 18)
			var o := [Vector3(-0.28, 0.25, 1.03), Vector3(0.28, 0.25, 1.03), Vector3(0.28, 0.75, 1.05), Vector3(-0.28, 0.75, 1.05)]
			flaeche(a, o, [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], [dunkel, dunkel, dunkel, dunkel], Vector3(0, 0, 1))
			kasten(b, Vector3(0, 0.22, 1.08), Vector3(0.7, 0.06, 0.08), 1.0, Color(0.7, 0.55, 0.4))
			kasten(b, Vector3(0, 0.78, 1.06), Vector3(0.7, 0.06, 0.08), 1.0, Color(0.7, 0.55, 0.4))
			voll = "ab"
	var alle := {"a": [a, lehm()], "b": [b, holz()], "c": [c, korb()], "d": [d, ton()], "e": [e, kalk()]}
	var teile := []
	for z in voll:
		teile.append(alle[z])
	formen[art] = _fertig(teile)
	return formen[art]

static func hausrat(g: Node, h: Dictionary) -> void:
	var pos := Vector3(h.p.x * C, 0, h.p.y * C)
	var mi := MeshInstance3D.new()
	mi.mesh = form(h.art)
	g.add_child(mi)
	mi.global_position = pos
	mi.rotation.y = h.rot
	if KOERPER.has(h.art):
		var kd: Array = KOERPER[h.art]
		var size: Vector3 = kd[0]
		var body: StaticBody3D = g._box(pos, size, h.rot)
		body.collision_layer = 1 if kd[1] else Welt.LOW_LAYER
		var r := maxf(size.x, size.z)
		g.mark_solid(pos, Vector3(r, size.y, r) * (0.75 if h.art != "silo" else 1.0))

# ---------------------------------------------------------------- Mattendach
# Matten auf Stangen, von der Mauer zu einer Reihe Pfosten; vorn leicht geneigt
static func vordach(g: Node, v: Dictionary) -> void:
	var a := Vector2(v.a.x * C, v.a.y * C)
	var b := Vector2(v.b.x * C, v.b.y * C)
	var n: Vector2 = v.n
	var tiefe := 2.5
	var y0 := 2.55
	var y1 := 2.25
	var hz := _st()
	var mt := _st()
	var A := Vector3(a.x, 0, a.y)
	var B := Vector3(b.x, 0, b.y)
	var N := Vector3(n.x, 0, n.y)
	var lang := a.distance_to(b)
	var U := (B - A).normalized()
	# Pfosten an den Zellgrenzen (dort läuft kein Weg der Wegsuche hindurch)
	var schritte := maxi(1, int(round(lang / C)))
	var pf := []
	for i in range(0, schritte + 1, 1 if schritte <= 3 else 2):
		var p := A + U * (lang * i / schritte) + N * tiefe
		if i == 0:
			p += U * 0.15
		elif i == schritte:
			p -= U * 0.15
		pf.append(p)
	if pf.size() < 2 or not (pf[-1] - (A + U * (lang - 0.15) + N * tiefe)).is_zero_approx():
		pf.append(A + U * (lang - 0.15) + N * tiefe)
	for p in pf:
		kasten(hz, p, Vector3(0.14, y1, 0.14), 1.0, Color(0.7, 0.55, 0.4))
		var body: StaticBody3D = g._box(p, Vector3(0.18, 2.0, 0.18))
		body.collision_layer = Welt.LOW_LAYER
		# hinten steht der Pfosten an der Mauer (Hofmauern sind nur halb so hoch wie das Dach)
		kasten(hz, p - N * (tiefe - 0.32), Vector3(0.14, y0, 0.14), 1.0, Color(0.7, 0.55, 0.4))
	# Querbalken vorn und Stangen zur Mauer
	var mitte := (A + B) / 2.0 + N * tiefe
	var qs := Vector3(lang, 0.14, 0.16) if absf(U.x) > 0.5 else Vector3(0.16, 0.14, lang)
	kasten(hz, mitte + Vector3(0, y1, 0), qs, 1.0, Color(0.66, 0.5, 0.36))
	for i in schritte + 1:
		var p := A + U * clampf(lang * i / schritte, 0.15, lang - 0.15)
		var q := p + N * (tiefe + 0.25)
		var m := (p + q) / 2.0
		var ss := Vector3(0.1, 0.1, tiefe + 0.25) if absf(U.x) > 0.5 else Vector3(tiefe + 0.25, 0.1, 0.1)
		kasten(hz, Vector3(m.x, lerpf(y0, y1, 0.5) + 0.1, m.z), ss, 1.0, Color(0.72, 0.56, 0.4))
	# die Matte
	var o := 0.3
	var p0 := A + Vector3(0, y0 + 0.2, 0) - U * 0.0
	var mp := [p0, B + Vector3(0, y0 + 0.2, 0), B + N * (tiefe + o) + Vector3(0, y1 + 0.12, 0), A + N * (tiefe + o) + Vector3(0, y1 + 0.12, 0)]
	var uv := []
	for q in mp:
		uv.append(Vector2(q.x, q.z) / 1.2)
	var w := Color(1, 1, 1)
	flaeche(mt, mp, uv, [w, w, w, w], Vector3.UP)
	flaeche(mt, mp, uv, [w * 0.6, w * 0.6, w * 0.6, w * 0.6], Vector3.DOWN)
	var mi := MeshInstance3D.new()
	mi.mesh = _fertig([[hz, holz()]])
	g.add_child(mi)
	var mm := MeshInstance3D.new()
	mt.generate_tangents()
	mm.mesh = mt.commit()
	mm.material_override = matte_mat(g)
	g.add_child(mm)
