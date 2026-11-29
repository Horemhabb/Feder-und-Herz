class_name Standbilder extends RefCounted
# Standbilder nach ägyptischer Art (4.4): der liegende Schakal des Anubis auf seinem Schrein, der sitzende Koloss und der
# Obelisk mit seinen Zeichenkolonnen. Vorher waren es gestapelte Quader. Maße und Aufrufe bleiben wie in deko.gd
# (Deko.anubis, Deko.koloss, Deko.obelisk rufen hierher). Jede Form wird einmal gebaut und geteilt.
# Schrein und Sockel mit Hohlkehle und Rundstab, dunkler Stein mit Goldeinlagen, am Fuß angewehter Sand.

static func _stein_dunkel(g: Node) -> StandardMaterial3D:
	var m: StandardMaterial3D = Deko.stone(g, "basalt", "granit", Color(0.2, 0.19, 0.21))
	m.roughness = 0.42    # polierter Stein: Lichter laufen über die Rundungen
	m.metallic_specular = 0.7
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m

static func _stein_hell(g: Node) -> StandardMaterial3D:
	return Deko.stone(g, "hell", "sandstein", Color(1.15, 1.02, 0.84))

static func _granit_rot(g: Node) -> StandardMaterial3D:
	var m: StandardMaterial3D = Deko.stone(g, "rosengranit", "granit", Color(1.12, 0.78, 0.66))
	m.roughness = 0.6
	return m

static func _sand(g: Node) -> StandardMaterial3D:
	return Deko.tex_mat("sanddrift", "t09_sand", 0.32, Color(0.92, 0.8, 0.62), 0.97)

# angewehter Sand am Fuß: flache Wehen an den Seiten eines Rechtecks (halbe Maße hx, hz)
static func _drift(s: Gestalt, hx: float, hz: float, seed_i: int) -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = seed_i
	for seite in 4:
		var ax := Vector2([1, 0, -1, 0][seite], [0, 1, 0, -1][seite])
		var d := absf(ax.x) * hx + absf(ax.y) * hz
		var w := absf(ax.y) * hx + absf(ax.x) * hz
		for k in 2:
			var entlang := rs.randf_range(-w * 0.55, w * 0.55)
			var mitte := Vector3(ax.x * d + ax.y * entlang, -0.04, ax.y * d + ax.x * entlang)
			var lang := rs.randf_range(w * 0.35, w * 0.6)
			var r := Vector3(lang if ax.y != 0 else rs.randf_range(0.22, 0.34), rs.randf_range(0.1, 0.16), lang if ax.x != 0 else rs.randf_range(0.22, 0.34))
			s.ei(mitte, r, 10, 4)

# ---------------------------------------------------------------- Anubis
# Der Schakal liegt wie auf dem Schrein im Grab des Tutanchamun: Vorderbeine ausgestreckt, Kopf hoch, Ohren aufgestellt,
# der lange Schwanz hängt über die Hinterkante. Der Schrein hat Sockel, Hohlkehle und einen Fries aus Djed und Tit in Gold.
static func anubis(g: Node) -> ArrayMesh:
	var k := "anubis2_%s" % g.get_instance_id()
	if Deko.cache.has(k):
		return Deko.cache[k]
	var stein := Gestalt.new()    # Schrein, dunkel
	var gold := Gestalt.new()
	var tier := Gestalt.new()     # der Schakal
	var sand := Gestalt.new()
	# Schrein: Sockel, Körper (leicht geböscht), Rundstab, Hohlkehle, Deckplatte
	stein.kasten([[0.0, 0.7, 1.35], [0.12, 0.7, 1.35], [0.12, 0.64, 1.29], [0.86, 0.62, 1.27], [0.86, 0.645, 1.295], [0.9, 0.645, 1.295],
		[0.93, 0.66, 1.31], [0.98, 0.69, 1.34], [1.03, 0.73, 1.38], [1.06, 0.75, 1.4], [1.1, 0.75, 1.4]])
	# Goldband unter der Hohlkehle und an den Kanten des Schreins
	gold.kasten([[0.84, 0.632, 1.282], [0.9, 0.652, 1.302]], Vector3.ZERO, false)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			gold.rohr([Vector3(sx * 0.63, 0.13, sz * 1.28), Vector3(sx * 0.62, 0.85, sz * 1.27)], 0.025, 6, false)
	# Fries auf den Langseiten: abwechselnd Djed-Pfeiler (Dauer) und Tit-Knoten (Schutz)
	for sx in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, sx * PI / 2)
		# Goldrahmen um das Feld
		for y in [0.2, 0.82]:
			gold.quader(Vector3(0.016, 0.025, 2.26), Vector3(sx * 0.627, y - 0.012, 0))
		for z in [-1.13, 1.13]:
			gold.quader(Vector3(0.016, 0.62, 0.025), Vector3(sx * 0.627, 0.2, z))
		for i in 9:
			var z := -0.96 + i * 0.24
			var at := Vector3(sx * 0.632, 0.28, z)
			if i % 2 == 0:
				gold.quader(Vector3(0.012, 0.42, 0.05), at)
				for j in 4:
					gold.quader(Vector3(0.014, 0.025, 0.12), at + Vector3(0, 0.3 + j * 0.035, 0))
			else:
				gold.rohr([at + Vector3(0, 0.0, 0), at + Vector3(0, 0.26, 0)], [0.03, 0.018], 5)
				var schlaufe := []
				for j in 9:
					var w := TAU * j / 8.0
					schlaufe.append(at + Vector3(sx * 0.004, 0.36 + cos(w) * 0.07, sin(w) * 0.05))
				gold.rohr(schlaufe, 0.016, 5, false)
				gold.quader(Vector3(0.014, 0.03, 0.17), at + Vector3(0, 0.25, 0))
	# Schmalseiten: eine Scheintür mit Goldrahmen
	for sz in [-1.0, 1.0]:
		for x in [-0.3, 0.3]:
			gold.quader(Vector3(0.025, 0.56, 0.016), Vector3(x, 0.22, sz * 1.282))
		gold.quader(Vector3(0.62, 0.025, 0.016), Vector3(0, 0.77, sz * 1.282))
		stein.quader(Vector3(0.42, 0.48, 0.03), Vector3(0, 0.26, sz * 1.27))
	_drift(sand, 0.72, 1.37, 3)
	# der Schakal; y = 0 ist die Deckplatte des Schreins
	var top := 1.1
	var o := Vector3(0, top, 0)
	# Leib: vom Becken zur Brust, die Brust höher und tiefer
	tier.ringe([o + Vector3(0, 0.2, -0.86), o + Vector3(0, 0.24, -0.66), o + Vector3(0, 0.25, -0.35), o + Vector3(0, 0.27, -0.05), o + Vector3(0, 0.3, 0.2), o + Vector3(0, 0.31, 0.34)],
		[Vector2(0.06, 0.06), Vector2(0.16, 0.17), Vector2(0.17, 0.17), Vector2(0.15, 0.2), Vector2(0.17, 0.25), Vector2(0.1, 0.16)], 12)
	# Keulen der Hinterbeine, an den Leib gelegt, und die Hinterpfoten nach vorn
	for sx in [-1.0, 1.0]:
		tier.ei(o + Vector3(sx * 0.15, 0.17, -0.56), Vector3(0.09, 0.17, 0.27), 10, 6)
		tier.ringe([o + Vector3(sx * 0.17, 0.06, -0.38), o + Vector3(sx * 0.19, 0.04, -0.18), o + Vector3(sx * 0.19, 0.035, -0.08)], [Vector2(0.05, 0.05), Vector2(0.045, 0.035), Vector2(0.04, 0.03)], 7)
	# Vorderbeine weit nach vorn gestreckt
	for sx in [-1.0, 1.0]:
		tier.ringe([o + Vector3(sx * 0.11, 0.2, 0.24), o + Vector3(sx * 0.12, 0.08, 0.42), o + Vector3(sx * 0.115, 0.05, 0.7), o + Vector3(sx * 0.115, 0.045, 0.86)],
			[Vector2(0.075, 0.09), Vector2(0.055, 0.055), Vector2(0.045, 0.04), Vector2(0.05, 0.035)], 8)
		tier.ei(o + Vector3(sx * 0.115, 0.04, 0.9), Vector3(0.055, 0.04, 0.07), 8, 4)
	# Hals steil hinauf, Kopf mit langer Schnauze, hohe spitze Ohren
	tier.ringe([o + Vector3(0, 0.32, 0.22), o + Vector3(0, 0.5, 0.33), o + Vector3(0, 0.68, 0.4), o + Vector3(0, 0.8, 0.43)],
		[Vector2(0.12, 0.15), Vector2(0.1, 0.12), Vector2(0.085, 0.095), Vector2(0.08, 0.085)], 10)
	tier.ei(o + Vector3(0, 0.86, 0.45), Vector3(0.095, 0.09, 0.12), 10, 6)
	tier.ringe([o + Vector3(0, 0.85, 0.5), o + Vector3(0, 0.83, 0.62), o + Vector3(0, 0.8, 0.74), o + Vector3(0, 0.78, 0.8)],
		[Vector2(0.068, 0.065), Vector2(0.05, 0.048), Vector2(0.035, 0.034), Vector2(0.022, 0.024)], 8)
	for sx in [-1.0, 1.0]:
		tier.ringe([o + Vector3(sx * 0.055, 0.9, 0.42), o + Vector3(sx * 0.065, 1.02, 0.44), o + Vector3(sx * 0.07, 1.14, 0.45), o + Vector3(sx * 0.072, 1.2, 0.455)],
			[Vector2(0.045, 0.02), Vector2(0.038, 0.016), Vector2(0.02, 0.01), Vector2(0.003, 0.003)], 6, false, Vector3.FORWARD)
		gold.ringe([o + Vector3(sx * 0.055, 0.92, 0.437), o + Vector3(sx * 0.064, 1.02, 0.457), o + Vector3(sx * 0.068, 1.12, 0.466)],
			[Vector2(0.03, 0.005), Vector2(0.025, 0.004), Vector2(0.006, 0.003)], 5, false, Vector3.FORWARD)
		# Augen und Brauen mit Gold eingelegt
		gold.ei(o + Vector3(sx * 0.07, 0.885, 0.53), Vector3(0.012, 0.01, 0.022), 6, 4)
		gold.ringe([o + Vector3(sx * 0.06, 0.912, 0.5), o + Vector3(sx * 0.08, 0.91, 0.55)], [Vector2(0.006, 0.006), Vector2(0.004, 0.004)], 4)
	# Halsband aus Gold und das Band, das hinter den Ohren hängt
	var band := []
	for i in 15:
		var w := TAU * i / 14.0
		band.append(o + Vector3(sin(w) * 0.115, 0.52 - cos(w) * 0.03, 0.34 + cos(w) * 0.12))
	gold.rohr(band, 0.022, 5, false)
	gold.ringe([o + Vector3(0, 0.8, 0.36), o + Vector3(0, 0.66, 0.3), o + Vector3(0, 0.5, 0.24)], [Vector2(0.06, 0.008), Vector2(0.065, 0.008), Vector2(0.07, 0.008)], 4, true, Vector3.BACK)
	# Schwanz: über den Rücken des Schreins und dann hinab
	tier.rohr([o + Vector3(0, 0.12, -0.9), o + Vector3(0, 0.05, -1.12), o + Vector3(0, 0.0, -1.32), o + Vector3(0, -0.14, -1.43), o + Vector3(0, -0.4, -1.45)],
		[0.05, 0.045, 0.04, 0.035, 0.022], 7)
	var m := ArrayMesh.new()
	stein.in_netz(m, _stein_dunkel(g))
	tier.in_netz(m, _stein_dunkel(g))
	gold.in_netz(m, Deko.gold())
	sand.in_netz(m, _sand(g))
	Deko.cache[k] = m
	return m

# ---------------------------------------------------------------- Koloss
# sitzender König wie die Memnonkolosse: Thron mit Seitenrelief, Hände flach auf den Knien, Nemes-Kopftuch mit
# den langen Laschen über der Brust, Königsbart; vom Wind abgeschliffen
static func koloss(g: Node) -> ArrayMesh:
	var k := "koloss2_%s" % g.get_instance_id()
	if Deko.cache.has(k):
		return Deko.cache[k]
	var s := Gestalt.new()
	var dunkel := Gestalt.new()
	var sand := Gestalt.new()
	s.kasten([[0.0, 0.92, 1.22], [0.34, 0.9, 1.2], [0.34, 0.86, 1.16], [0.4, 0.86, 1.16]])
	# Thron: Block mit niedriger Lehne
	s.kasten([[0.0, 0.62, 0.55], [1.05, 0.6, 0.54], [1.1, 0.62, 0.56]], Vector3(0, 0.4, -0.38))
	s.kasten([[0.0, 0.6, 0.12], [1.0, 0.56, 0.1]], Vector3(0, 1.5, -0.84))
	# Relief an der Thronseite: die zwei Nilgötter binden Papyrus und Lotos (angedeutet als Rahmen und Pflanzenbündel)
	for sx in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, sx * PI / 2)
		dunkel.kasten([[0.0, 0.44, 0.006], [0.8, 0.44, 0.006]], Vector3(sx * 0.605, 0.52, -0.38), false, b)
		dunkel.rohr([Vector3(sx * 0.61, 0.6, -0.38), Vector3(sx * 0.61, 1.2, -0.38)], 0.03, 5)
		for j in 3:
			var w := (j - 1) * 0.5
			dunkel.rohr([Vector3(sx * 0.61, 1.0, -0.38), Vector3(sx * 0.612, 1.2, -0.38 + sin(w) * 0.25)], 0.018, 4)
	# Füße und Unterschenkel
	for sx in [-1.0, 1.0]:
		s.ringe([Vector3(sx * 0.2, 0.4, 0.88), Vector3(sx * 0.2, 0.44, 0.78), Vector3(sx * 0.2, 0.47, 0.62)], [Vector2(0.11, 0.04), Vector2(0.12, 0.06), Vector2(0.12, 0.08)], 6)
		s.ringe([Vector3(sx * 0.2, 0.44, 0.62), Vector3(sx * 0.2, 0.9, 0.6), Vector3(sx * 0.21, 1.35, 0.6), Vector3(sx * 0.21, 1.55, 0.6)], [Vector2(0.11, 0.1), Vector2(0.12, 0.12), Vector2(0.13, 0.14), Vector2(0.15, 0.15)], 8)
		# Oberschenkel waagrecht nach hinten
		s.ringe([Vector3(sx * 0.21, 1.58, 0.66), Vector3(sx * 0.22, 1.62, 0.3), Vector3(sx * 0.25, 1.64, -0.1)], [Vector2(0.15, 0.13), Vector2(0.17, 0.14), Vector2(0.2, 0.15)], 8)
	# Schurz zwischen den Beinen
	s.kasten([[0.0, 0.09, 0.03], [0.55, 0.12, 0.03]], Vector3(0, 1.08, 0.68))
	s.kasten([[0.0, 0.38, 0.5], [0.18, 0.4, 0.52]], Vector3(0, 1.5, 0.12))
	# Rumpf, Schultern
	s.ringe([Vector3(0, 1.62, -0.36), Vector3(0, 1.9, -0.37), Vector3(0, 2.2, -0.38), Vector3(0, 2.45, -0.4), Vector3(0, 2.62, -0.42), Vector3(0, 2.7, -0.42)],
		[Vector2(0.36, 0.24), Vector2(0.33, 0.2), Vector2(0.38, 0.21), Vector2(0.46, 0.21), Vector2(0.5, 0.19), Vector2(0.36, 0.15)], 12)
	for sx in [-1.0, 1.0]:
		s.ei(Vector3(sx * 0.46, 2.56, -0.4), Vector3(0.14, 0.13, 0.15), 8, 5)
		s.ringe([Vector3(sx * 0.5, 2.55, -0.4), Vector3(sx * 0.52, 2.2, -0.36), Vector3(sx * 0.48, 1.95, -0.3)], [Vector2(0.11, 0.12), Vector2(0.1, 0.1), Vector2(0.09, 0.09)], 8)
		s.ringe([Vector3(sx * 0.48, 1.95, -0.3), Vector3(sx * 0.4, 1.84, 0.05), Vector3(sx * 0.3, 1.78, 0.42), Vector3(sx * 0.27, 1.77, 0.58)], [Vector2(0.09, 0.09), Vector2(0.08, 0.075), Vector2(0.08, 0.05), Vector2(0.08, 0.035)], 8)
	# Kopf mit Nemes
	s.ringe([Vector3(0, 2.66, -0.4), Vector3(0, 2.82, -0.38)], [Vector2(0.12, 0.11), Vector2(0.11, 0.1)], 8)
	s.ei(Vector3(0, 3.0, -0.36), Vector3(0.17, 0.21, 0.19), 10, 6)
	s.ei(Vector3(0, 2.98, -0.2), Vector3(0.025, 0.05, 0.035), 5, 3)    # Nase
	s.ringe([Vector3(0, 2.83, -0.24), Vector3(0, 2.68, -0.2), Vector3(0, 2.6, -0.17)], [Vector2(0.04, 0.03), Vector2(0.035, 0.03), Vector2(0.04, 0.03)], 6)  # Bart
	s.ringe([Vector3(0, 3.2, -0.42), Vector3(0, 3.1, -0.42), Vector3(0, 2.95, -0.44), Vector3(0, 2.8, -0.5)], [Vector2(0.2, 0.18), Vector2(0.27, 0.21), Vector2(0.31, 0.21), Vector2(0.24, 0.16)], 10)
	for sx in [-1.0, 1.0]:
		s.ringe([Vector3(sx * 0.24, 2.95, -0.36), Vector3(sx * 0.25, 2.72, -0.3), Vector3(sx * 0.2, 2.45, -0.24)], [Vector2(0.03, 0.11), Vector2(0.035, 0.1), Vector2(0.03, 0.09)], 6, true, Vector3.FORWARD)
	dunkel.ei(Vector3(0, 3.18, -0.19), Vector3(0.025, 0.05, 0.02), 5, 3)    # Uräus
	_drift(sand, 0.94, 1.24, 7)
	var m := ArrayMesh.new()
	s.in_netz(m, _stein_hell(g))
	dunkel.in_netz(m, Deko.stone(g, "hell_dunkel", "sandstein", Color(0.72, 0.62, 0.5)))
	sand.in_netz(m, _sand(g))
	Deko.cache[k] = m
	return m

# ---------------------------------------------------------------- Obelisk
# aus Rosengranit wie die von Assuan: zweistufiger Sockel, auf jeder Seite eine Kolonne eingetiefter Zeichen mit
# Kartusche, die Spitze mit Elektron (Gold) beschlagen
static func obelisk(g: Node) -> ArrayMesh:
	var k := "obelisk2_%s" % g.get_instance_id()
	if Deko.cache.has(k):
		return Deko.cache[k]
	var sockel := Gestalt.new()
	var schaft := Gestalt.new()
	var zeichen := Gestalt.new()
	var gold := Gestalt.new()
	var sand := Gestalt.new()
	sockel.kasten([[0.0, 0.72, 0.72], [0.2, 0.72, 0.72], [0.2, 0.62, 0.62], [0.45, 0.6, 0.6]])
	schaft.kasten([[0.45, 0.475, 0.475], [5.85, 0.31, 0.31]])
	gold.kasten([[5.85, 0.31, 0.31], [6.6, 0.004, 0.004]], Vector3.ZERO, false)
	var rs := RandomNumberGenerator.new()
	rs.seed = 41
	for seite in 4:
		var b := Basis(Vector3.UP, seite * PI / 2)
		# Kartusche oben: ein Goldring um eingetiefte Zeichen
		var oben := 5.35
		var halb_o := lerpf(0.475, 0.31, (oben - 0.45) / 5.4)
		var ring := []
		for i in 17:
			var w := TAU * i / 16.0
			ring.append(b * Vector3(sin(w) * 0.13, oben + cos(w) * 0.24, halb_o + 0.008))
		gold.rohr(ring, 0.014, 4, false)
		# Kolonne: Zeichen unter der Kartusche bis zum Sockel
		var y := 4.95
		while y > 0.9:
			var halb := lerpf(0.475, 0.31, (y - 0.45) / 5.4)
			var art := rs.randi() % 4
			var h := rs.randf_range(0.12, 0.22)
			var lokal := Vector3(rs.randf_range(-0.04, 0.04), y - h, halb + 0.004)
			var at := b * lokal
			match art:
				0:
					zeichen.quader(Vector3(0.2, h * 0.35, 0.012), at, b)
				1:
					zeichen.quader(Vector3(0.06, h, 0.012), at, b)
					zeichen.quader(Vector3(0.16, 0.03, 0.012), at + b * Vector3(0, h * 0.7, 0), b)
				2:
					zeichen.ei(lokal + Vector3(0, h * 0.5, 0), Vector3(0.09, h * 0.45, 0.012), 8, 4, Transform3D(b, Vector3.ZERO))
				3:
					zeichen.quader(Vector3(0.18, 0.025, 0.012), at, b)
					zeichen.quader(Vector3(0.025, h, 0.012), at + b * Vector3(-0.06, 0, 0), b)
					zeichen.quader(Vector3(0.025, h, 0.012), at + b * Vector3(0.06, 0, 0), b)
			y -= h + rs.randf_range(0.08, 0.14)
	_drift(sand, 0.74, 0.74, 11)
	var m := ArrayMesh.new()
	sockel.in_netz(m, _stein_hell(g))
	schaft.in_netz(m, _granit_rot(g))
	zeichen.in_netz(m, Deko.mat("eingetieft", Color(0.2, 0.12, 0.1), 0.95))
	gold.in_netz(m, Deko.gold())
	sand.in_netz(m, _sand(g))
	Deko.cache[k] = m
	return m
