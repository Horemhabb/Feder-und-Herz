class_name Gestalt extends RefCounted
# Formen aus dem Code (4.4) für Standbilder, Pflanzen und Fundstücke: Platten aus einem Umriss, Röhren entlang eines
# Weges, Drehkörper aus einem Profil, Leiber aus Ringen. Alles schreibt in einen SurfaceTool; Farbe (COLOR) und UV
# setzt der Aufrufer über die Felder farbe und uv_feld, so können Pflanzen dem Wind-Shader sagen, wie biegsam ein Punkt ist.
# Vorderseite: Godot zeigt Dreiecke, die von vorn im Uhrzeigersinn laufen.

var st: SurfaceTool
var farbe := Color.WHITE          # COLOR jedes Punkts (Pflanzen: r = Biegsamkeit, g = Flattern)
var biege := Callable()           # optional: Punkt → Color (überschreibt farbe)
var uv_mass := 0.3                # UV aus der Lage, wenn nichts anderes gesagt wird
var atlas := Rect2()              # Feld in einer Tafel: ringe() legt (rundherum, Länge) hinein; leer = aus
var atlas_laenge := 1.0           # so viele Meter Länge füllen das Feld der Höhe nach

func _init(s: SurfaceTool = null) -> void:
	if s == null:
		s = SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	st = s

func _punkt(p: Vector3, n: Vector3, uv: Vector2) -> void:
	st.set_color(biege.call(p) if biege.is_valid() else farbe)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)

# ein Dreieck, dessen Vorderseite in Richtung n schaut (die Reihenfolge wird passend gedreht)
func dreieck(a: Vector3, b: Vector3, c: Vector3, n := Vector3.ZERO, ua := Vector2.INF, ub := Vector2.INF, uc := Vector2.INF) -> void:
	var fn := (b - a).cross(c - a)
	if fn.length_squared() < 1e-14:
		return
	if n == Vector3.ZERO:
		n = -fn.normalized()
	if ua == Vector2.INF:
		ua = _uv(a, n)
		ub = _uv(b, n)
		uc = _uv(c, n)
	if fn.dot(n) > 0.0:
		_punkt(a, n, ua)
		_punkt(c, n, uc)
		_punkt(b, n, ub)
	else:
		_punkt(a, n, ua)
		_punkt(b, n, ub)
		_punkt(c, n, uc)

# Viereck a b c d (rundherum), Vorderseite nach n; mit eigenen Normalen je Ecke für runde Flächen
func viereck(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO, nd := Vector3.ZERO, uvs := []) -> void:
	if na == Vector3.ZERO:
		na = n; nb = n; nc = n; nd = n
	var u: Array = uvs if uvs.size() == 4 else [_uv(a, n), _uv(b, n), _uv(c, n), _uv(d, n)]
	var fn := (b - a).cross(c - a)
	if fn.length_squared() < 1e-14:
		fn = (c - a).cross(d - a)
	if fn.dot(n) > 0.0:
		for i in [0, 2, 1, 0, 3, 2]:
			_punkt([a, b, c, d][i], [na, nb, nc, nd][i], u[i])
	else:
		for i in [0, 1, 2, 0, 2, 3]:
			_punkt([a, b, c, d][i], [na, nb, nc, nd][i], u[i])

func _uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z) * uv_mass
	if a.x >= a.z:
		return Vector2(p.z, -p.y) * uv_mass
	return Vector2(p.x, -p.y) * uv_mass

# flache Platte aus einem Umriss (in der Ebene xz, gegen den Uhrzeigersinn oder mit ihm), dick nach oben (+y),
# danach mit xf an ihren Platz gesetzt. Kanten bekommen eigene Normalen: so bleiben die Umrisse scharf.
func platte(umriss: PackedVector2Array, dick: float, xf := Transform3D.IDENTITY, schraeg := 0.0) -> void:
	var idx := Geometry2D.triangulate_polygon(umriss)
	if idx.is_empty():
		return
	var oben := xf.basis * Vector3.UP
	oben = oben.normalized()
	var mitte := Vector2.ZERO
	for q in umriss:
		mitte += q
	mitte /= umriss.size()
	for i in range(0, idx.size(), 3):
		var a := umriss[idx[i]]
		var b := umriss[idx[i + 1]]
		var c := umriss[idx[i + 2]]
		# oben (etwas kleiner, wenn die Kante abgeschrägt ist)
		var ao := a.lerp(mitte, schraeg)
		var bo := b.lerp(mitte, schraeg)
		var co := c.lerp(mitte, schraeg)
		dreieck(xf * Vector3(ao.x, dick, ao.y), xf * Vector3(bo.x, dick, bo.y), xf * Vector3(co.x, dick, co.y), oben)
		dreieck(xf * Vector3(a.x, 0, a.y), xf * Vector3(b.x, 0, b.y), xf * Vector3(c.x, 0, c.y), -oben)
	var n := umriss.size()
	for i in n:
		var a := umriss[i]
		var b := umriss[(i + 1) % n]
		var ao := a.lerp(mitte, schraeg)
		var bo := b.lerp(mitte, schraeg)
		var aus := Vector2(b.y - a.y, a.x - b.x).normalized()
		if aus.dot((a + b) * 0.5 - mitte) < 0.0:
			aus = -aus
		var nn := (xf.basis * Vector3(aus.x, schraeg * 0.8, aus.y)).normalized()
		viereck(xf * Vector3(a.x, 0, a.y), xf * Vector3(b.x, 0, b.y), xf * Vector3(bo.x, dick, bo.y), xf * Vector3(ao.x, dick, ao.y), nn)

# Röhre mit rundem Querschnitt entlang eines Weges; r: ein Halbmesser oder einer je Wegpunkt
func rohr(weg: Array, r, seg := 6, deckel := true) -> void:
	var rr: Array = r if r is Array else []
	if rr.is_empty():
		for i in weg.size():
			rr.append(float(r))
	var flach: Array = []
	for i in weg.size():
		flach.append(Vector2(rr[i], rr[i]))
	ringe(weg, flach, seg, deckel)

# Leib aus Ringen: weg = Mittelpunkte, halb = Vector2(Breite, Höhe) je Ring (elliptischer Querschnitt).
# oben: Richtung, nach der die Höhe des Querschnitts zeigt (wird auf den Weg senkrecht gestellt).
func ringe(weg: Array, halb: Array, seg := 8, deckel := true, oben := Vector3.UP) -> void:
	var n := weg.size()
	if n < 2:
		return
	var rahmen: Array = []
	for i in n:
		var t: Vector3
		if i == 0:
			t = weg[1] - weg[0]
		elif i == n - 1:
			t = weg[n - 1] - weg[n - 2]
		else:
			t = (weg[i + 1] - weg[i - 1])
		t = t.normalized()
		var hoch := oben - t * oben.dot(t)
		if hoch.length() < 0.05:
			hoch = Vector3.FORWARD - t * Vector3.FORWARD.dot(t)
		hoch = hoch.normalized()
		var quer := t.cross(hoch).normalized()
		rahmen.append([t, quer, hoch])
	var pts: Array = []
	var nrm: Array = []
	for i in n:
		var row := []
		var nr := []
		var h: Vector2 = halb[i]
		for s in seg + 1:
			var w := TAU * s / seg
			var q: Vector3 = rahmen[i][1] * cos(w) * h.x + rahmen[i][2] * sin(w) * h.y
			row.append(weg[i] + q)
			var nq: Vector3 = rahmen[i][1] * cos(w) / maxf(h.x, 0.0001) + rahmen[i][2] * sin(w) / maxf(h.y, 0.0001)
			nr.append(nq.normalized())
		pts.append(row)
		nrm.append(nr)
	var laenge := 0.0
	for i in n - 1:
		var l2: float = laenge + (weg[i + 1] - weg[i]).length()
		for s in seg:
			var uvs := [Vector2(float(s) / seg, laenge), Vector2(float(s + 1) / seg, laenge), Vector2(float(s + 1) / seg, l2), Vector2(float(s) / seg, l2)]
			if atlas.size != Vector2.ZERO:
				for k in 4:
					uvs[k] = atlas.position + atlas.size * Vector2(uvs[k].x, clampf(1.0 - uvs[k].y / atlas_laenge, 0.0, 1.0))
			var a: Vector3 = pts[i][s]
			var b: Vector3 = pts[i][s + 1]
			var c: Vector3 = pts[i + 1][s + 1]
			var d: Vector3 = pts[i + 1][s]
			var mittel: Vector3 = (nrm[i][s] + nrm[i][s + 1] + nrm[i + 1][s] + nrm[i + 1][s + 1]).normalized()
			viereck(a, b, c, d, mittel, nrm[i][s], nrm[i][s + 1], nrm[i + 1][s + 1], nrm[i + 1][s], uvs)
		laenge = l2
	if deckel:
		for e in [[0, -1.0], [n - 1, 1.0]]:
			var i: int = e[0]
			var nn: Vector3 = rahmen[i][0] * float(e[1])
			if (halb[i] as Vector2).length() < 0.0005:
				continue
			for s in seg:
				dreieck(weg[i], pts[i][s], pts[i][s + 1], nn)

# Drehkörper um die y-Achse aus einem Profil [Vector2(Halbmesser, Höhe), …] von unten nach oben
func dreh(profil: Array, at := Vector3.ZERO, seg := 12, quer := Vector2.ONE) -> void:
	for i in profil.size() - 1:
		var p0: Vector2 = profil[i]
		var p1: Vector2 = profil[i + 1]
		var t := (p1 - p0)
		var nprof := Vector2(t.y, -t.x).normalized()   # nach außen, wenn das Profil nach oben läuft
		for s in seg:
			var w0 := TAU * s / seg
			var w1 := TAU * (s + 1) / seg
			var c0 := Vector3(cos(w0) * quer.x, 0, sin(w0) * quer.y)
			var c1 := Vector3(cos(w1) * quer.x, 0, sin(w1) * quer.y)
			var a := at + c0 * p0.x + Vector3(0, p0.y, 0)
			var b := at + c1 * p0.x + Vector3(0, p0.y, 0)
			var c := at + c1 * p1.x + Vector3(0, p1.y, 0)
			var d := at + c0 * p1.x + Vector3(0, p1.y, 0)
			var n0 := (Vector3(cos(w0), 0, sin(w0)) * nprof.x + Vector3(0, nprof.y, 0)).normalized()
			var n1 := (Vector3(cos(w1), 0, sin(w1)) * nprof.x + Vector3(0, nprof.y, 0)).normalized()
			var nm := (n0 + n1).normalized()
			if p0.x < 0.0001:
				dreieck(a, c, d, nm)
			elif p1.x < 0.0001:
				dreieck(a, b, c, nm)
			else:
				viereck(a, b, c, d, nm, n0, n1, n1, n0)

# Ellipsoid
func ei(c: Vector3, r: Vector3, seg := 8, lagen := 5, xf := Transform3D.IDENTITY) -> void:
	for j in lagen:
		var v0 := PI * j / lagen
		var v1 := PI * (j + 1) / lagen
		for i in seg:
			var u0 := TAU * i / seg
			var u1 := TAU * (i + 1) / seg
			var q := []
			var nq := []
			for vu in [[v0, u0], [v0, u1], [v1, u1], [v1, u0]]:
				var k := Vector3(sin(vu[0]) * cos(vu[1]), cos(vu[0]), sin(vu[0]) * sin(vu[1]))
				q.append(xf * (c + k * r))
				nq.append((xf.basis * (k / r)).normalized())
			var nm: Vector3 = (nq[0] + nq[1] + nq[2] + nq[3]).normalized()
			if j == 0:
				dreieck(q[0], q[2], q[3], nm)
			elif j == lagen - 1:
				dreieck(q[0], q[1], q[2], nm)
			else:
				viereck(q[0], q[1], q[2], q[3], nm, nq[0], nq[1], nq[2], nq[3])

# Quader (Mitte unten bei at), gedreht mit b
func quader(groesse: Vector3, at: Vector3, b := Basis()) -> void:
	var h := groesse / 2.0
	var ecken := []
	for z in [-1, 1]:
		for y in [0, 1]:
			for x in [-1, 1]:
				ecken.append(at + b * Vector3(x * h.x, y * groesse.y, z * h.z))
	# Reihenfolge: index = x + 2y + 4z (x,y,z ∈ {0,1})
	var flaechen := [[0, 1, 3, 2, Vector3(0, 0, -1)], [4, 5, 7, 6, Vector3(0, 0, 1)], [0, 2, 6, 4, Vector3(-1, 0, 0)],
		[1, 3, 7, 5, Vector3(1, 0, 0)], [0, 1, 5, 4, Vector3(0, -1, 0)], [2, 3, 7, 6, Vector3(0, 1, 0)]]
	for f in flaechen:
		viereck(ecken[f[0]], ecken[f[1]], ecken[f[2]], ecken[f[3]], (b * f[4]).normalized())

# Blatt: Viereck mit eigener Farbe, UV und Normale je Ecke (Pflanzen: Biegung und Licht je Punkt)
func blatt(p: Array, uv: Array, farben: Array, nrm: Array) -> void:
	var n: Vector3 = (nrm[0] + nrm[1] + nrm[2] + nrm[3]).normalized()
	var fn: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	var folge := [0, 2, 1, 0, 3, 2] if fn.dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]
	for i in folge:
		st.set_color(farben[i])
		st.set_normal(nrm[i])
		st.set_uv(uv[i])
		st.add_vertex(p[i])

# Kasten mit Profil (Sockel, Schrein, Hohlkehle): profil = [[y, halbe Breite x, halbe Tiefe z], …] von unten nach oben;
# zwischen zwei Lagen je vier schräge Flächen, oben ein Deckel
func kasten(profil: Array, at := Vector3.ZERO, deckel := true, b := Basis()) -> void:
	for i in profil.size() - 1:
		var p0: Array = profil[i]
		var p1: Array = profil[i + 1]
		var y0: float = p0[0]
		var y1: float = p1[0]
		for seite in 4:
			var ax := Vector2([1, 0, -1, 0][seite], [0, 1, 0, -1][seite])   # Richtung der Fläche (x, z)
			var q := Vector2(-ax.y, ax.x)
			var h0 := Vector2(p0[1], p0[2])
			var h1 := Vector2(p1[1], p1[2])
			var d0 := absf(ax.x) * h0.x + absf(ax.y) * h0.y
			var d1 := absf(ax.x) * h1.x + absf(ax.y) * h1.y
			var w0 := absf(q.x) * h0.x + absf(q.y) * h0.y
			var w1 := absf(q.x) * h1.x + absf(q.y) * h1.y
			var a := Vector3(ax.x * d0 + q.x * w0, y0, ax.y * d0 + q.y * w0)
			var bb := Vector3(ax.x * d0 - q.x * w0, y0, ax.y * d0 - q.y * w0)
			var c := Vector3(ax.x * d1 - q.x * w1, y1, ax.y * d1 - q.y * w1)
			var d := Vector3(ax.x * d1 + q.x * w1, y1, ax.y * d1 + q.y * w1)
			var nn := Vector3(ax.x * (y1 - y0), d0 - d1, ax.y * (y1 - y0)).normalized()
			if nn.length_squared() < 0.5:
				nn = Vector3(0, signf(d0 - d1), 0)
			viereck(at + b * a, at + b * bb, at + b * c, at + b * d, b * nn)
	if deckel:
		var t: Array = profil[-1]
		var y: float = t[0]
		viereck(at + b * Vector3(-t[1], y, -t[2]), at + b * Vector3(t[1], y, -t[2]), at + b * Vector3(t[1], y, t[2]), at + b * Vector3(-t[1], y, t[2]), b * Vector3.UP)

func fertig(stoff: Material = null, tangenten := false) -> ArrayMesh:
	if stoff:
		st.set_material(stoff)
	if tangenten:
		st.generate_tangents()
	return st.commit()

func in_netz(m: ArrayMesh, stoff: Material, tangenten := true) -> void:
	st.set_material(stoff)
	if tangenten:
		st.generate_tangents()
	st.commit(m)
