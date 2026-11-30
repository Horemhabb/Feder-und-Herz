class_name Tier extends RefCounted
# Ein einzelnes Tier (4.3): wo es ist, was es gerade tut, wie es auf den Helden und auf Kampf reagiert. Jede Art hat
# eine kleine Zustandsmaschine mit wenigen Zahlen; die Gestalt kommt aus tiere.gd, die Bewegung der Glieder aus
# tiere.gdshader. Dem Shader wird je Bild nur gesagt: Schrittphase, Tempo und vier Posenwerte.
#
#   Eidechse     sonnt sich (Kopf hoch, ab und zu Liegestütze), huscht in Schüben, verharrt; flieht zur nächsten Mauer
#                oder unter den nächsten Stein, zögert kurz und schlüpft hinein, der Schwanz zuletzt (4.4). Nach einer
#                Weile lugt der Kopf aus dem Spalt, dann kommt sie wieder heraus. Ist nichts in der Nähe, rennt sie fort.
#   Skarabäus    krabbelt im Dreifuß, hält an, dreht um; manche schieben rückwärts ihre Kugel. Schwarzkäfer
#                (in Gräbern) krabbeln nur. Kommt der Held, erstarren sie und graben sich mit einer Staubwolke ein;
#                später wühlen sie sich wieder heraus (die Kugel bleibt liegen und wartet).
#   Maus         schnüffelt, huscht in Sprüngen, richtet sich auf und sichert; flieht wie die Eidechse in Ritzen.
#   Falke        kreist hoch über der Stunde mit Gleiten und Schlagphasen (Schatten am Boden), stößt ab und zu
#                herab, landet, sitzt und schaut; fliegt auf, wenn der Held kommt oder gekämpft wird.
#   Ibis         schreitet am Becken und stochert mit dem Schnabel im Schlamm; fliegt auf und landet am anderen Ufer.
#   Fisch        im Schwarm: alle folgen einem wandernden Ziel im Becken, wenden gemeinsam, stieben auseinander.
#   Fledermaus   flattert unregelmäßig unter der Decke.
#   Esel, Schaf, Ziege, Katze  grasen (Kopf unten, kauen), heben den Kopf, schauen dem Helden nach, weichen aus.
#                Die Tiere der Aufträge (orte.gd) stehen fest an ihrem Platz; findet man sie, trotten sie den Weg
#                zurück zu ihrem Hirten und grasen dort weiter (heimkehr).

var game                       # das Spiel (main.gd); untypisiert wie überall
var art := ""
var n: Node3D                  # Wurzel: Ort und Blickrichtung
var mi: MeshInstance3D         # der Körper
var heim := Vector3.ZERO
var ziel := Vector3.ZERO
var zustand := ""
var zeit := 0.0                # wie lange der Zustand noch dauert
var v := 0.0                   # Tempo über Grund (m/s); negativ = rückwärts
var gang := 0.0                # Schrittphase für den Shader
var tempo := 0.0               # 0 … 1, geglättet
var pose := Vector4.ZERO
var pose_soll := Vector4.ZERO
var schatten := 0.35           # Halbmesser des Schattenflecks am Boden (0 = keiner)
var schatten_form := Vector2(1, 1)   # Streckung quer und längs
var schatten_versatz := 0.0          # Mitte des Flecks vor (+) oder hinter (−) dem Tier
var sichtbar := true
var u := randf() * 100.0       # eigene Uhr
var gross := 1.0
var schritt_laenge := 0.12     # Weg je Schrittzyklus (m, in Modellmaß)
var krumm := 0.0               # Ruhe-S-Form (Eidechse)
var fest := false              # Tier eines Auftrags: bleibt, wo es ist (orte.gd bewegt es)
var flug := false              # Vogel in der Luft (andere Gestalt)
var flatter := 0.0             # Flügelschlag-Phase (Vögel, Fledermaus)
var kugel: MeshInstance3D      # Mistkugel des Skarabäus
var kugel_dreh := 0.0
var bild_flug: MeshInstance3D  # Schatten des Vogels im Flug (eigener Stoff, auf den Boden gelegt)
var schwarm := {}              # Fische: gemeinsames Ziel; Ibis: Becken
var versatz := Vector3.ZERO    # Fische: eigener Platz im Schwarm
var hoehe := 0.0
var r_kreis := 10.0
var w_kreis := 0.0
var alt_pos := Vector3.ZERO
var spalt := {}                # Versteck: {p: Punkt auf der Fläche, n: Normale nach außen, mauer: bool} (4.4)
var spalt_bild: MeshInstance3D # dunkler Spalt in der Mauer, wo die Eidechse verschwand
var laenge := 0.4              # Körperlänge in Metern (wie weit sie hineinschlüpfen muss)
var tiefe := 0.0               # wie weit hineingeschlüpft oder eingegraben (m)
var pfad: Array = []           # Heimweg eines gefundenen Tiers (Punkte)
var heimziel := Vector3.INF
var grund := 0.0               # Höhe des Geländes, die zuletzt dazugerechnet wurde (gelaende.gd)

const SCHEU := {"eidechse": 2.6, "skarabaeus": 1.0, "schwarzkaefer": 1.0, "maus": 3.0, "ibis": 4.5, "falke": 5.0, "esel": 1.7, "schaf": 2.0, "ziege": 2.0, "katze": 2.4}
const NETZ := {"skarabaeus": "kaefer", "falke": "falke_flug", "ibis": "ibis_steh"}

static func neu(g, a: String, wo: Vector3) -> Tier:
	var e := Tier.new()
	e.game = g
	e.art = a
	e.heim = wo
	e.ziel = wo
	e.alt_pos = wo
	e.n = Node3D.new()
	e.n.set_meta("gelaende_fest", true)   # die Höhe setzt tick selbst
	g.add_child(e.n)
	e.n.global_position = wo
	e.n.rotation.y = randf() * TAU
	e.mi = MeshInstance3D.new()
	e.n.add_child(e.mi)
	e._gestalt(NETZ.get(a, a))
	e.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.mi.extra_cull_margin = 0.8
	e.mi.set_instance_shader_parameter("zeit0", randf() * 50.0)
	match a:
		"eidechse":
			e.gross = randf_range(1.25, 1.45)
			e.schatten = 0.24
			e.schatten_form = Vector2(0.55, 1.3)
			e.schatten_versatz = -0.05
			e.schritt_laenge = 0.13
			e.krumm = randf_range(-1.0, 1.0)
			e.zustand = "sonnt"
		"skarabaeus", "schwarzkaefer":
			e.gross = randf_range(1.5, 1.8)
			e.schatten = 0.1
			e.schritt_laenge = 0.05
			e.zustand = "krabbelt"
			if a == "skarabaeus" and randf() < 0.4:
				e.kugel = MeshInstance3D.new()
				e.kugel.mesh = Tiere.netz("kugel")
				e.kugel.material_override = Tiere.stoff("kugel")
				e.kugel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				g.add_child(e.kugel)
				e.zustand = "schiebt"
		"maus":
			e.gross = randf_range(1.5, 1.7)
			e.schatten = 0.11
			e.schatten_form = Vector2(0.7, 1.3)
			e.schritt_laenge = 0.07
			e.zustand = "schnueffelt"
		"falke":
			e.gross = randf_range(1.1, 1.25)
			e.schatten = 0.0
			e.flug = true
			e.hoehe = randf_range(9.0, 13.0)
			e.r_kreis = randf_range(7.0, 13.0)
			e.w_kreis = randf() * TAU
			e.zustand = "kreist"
			e.n.global_position = wo + Vector3(0, e.hoehe, 0)
			e._flugschatten()
		"ibis":
			e.gross = randf_range(1.0, 1.1)
			e.schatten = 0.2
			e.schatten_form = Vector2(0.7, 1.2)
			e.schritt_laenge = 0.22
			e.zustand = "stochert"
		"fisch":
			e.gross = randf_range(0.9, 1.2)
			e.schatten = 0.0
			e.zustand = "schwimmt"
		"fledermaus":
			e.gross = randf_range(1.3, 1.6)
			e.schatten = 0.0
			e.flug = true
			e.hoehe = randf_range(2.4, 3.3)
			e.zustand = "flattert"
			e.n.global_position = wo + Vector3(0, e.hoehe, 0)
		"esel", "schaf", "ziege", "katze":
			# der Esel 1,3fach (Feinschliff 4.5): vorher kaum größer als ein Schaf, jetzt reicht er einem Menschen bis zur Brust
			e.gross = {"esel": 1.3, "schaf": 1.05, "ziege": 1.05, "katze": 1.2}[a] * randf_range(0.93, 1.05)
			e.schatten = {"esel": 0.7, "schaf": 0.45, "ziege": 0.4, "katze": 0.22}[a]
			e.schatten_form = Vector2(0.75, 1.3)
			e.schritt_laenge = {"esel": 0.7, "schaf": 0.4, "ziege": 0.42, "katze": 0.22}[a]
			e.zustand = "grast" if a != "katze" else "sitzt"
			e.mi.set_instance_shader_parameter("farbe", Color.from_hsv(randf_range(0.05, 0.1), randf_range(0.0, 0.15), randf_range(0.82, 1.05)))
	e.zeit = randf_range(0.5, 5.0)
	e.n.scale = Vector3.ONE * e.gross
	e.laenge = e.mi.mesh.get_aabb().size.z * e.gross if e.mi.mesh else 0.4
	return e

func _gestalt(netz: String) -> void:
	mi.mesh = Tiere.netz(netz)
	mi.material_override = Tiere.stoff(netz)

# Schatten des fliegenden Vogels: dasselbe Netz mit einem Stoff, der es flach auf den Boden legt (tiere.gdshader mit
# SCHATTEN). Die Flügel schlagen auch im Schatten.
func _flugschatten() -> void:
	bild_flug = MeshInstance3D.new()
	bild_flug.mesh = mi.mesh
	bild_flug.material_override = Tiere.schatten_stoff()
	bild_flug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bild_flug.extra_cull_margin = 40.0
	n.add_child(bild_flug)

func entfernen() -> void:
	if is_instance_valid(n):
		n.queue_free()
	if kugel and is_instance_valid(kugel):
		kugel.queue_free()
	if spalt_bild and is_instance_valid(spalt_bild):
		spalt_bild.queue_free()

# ---------------------------------------------------------------- jeden Physik-Schritt
func tick(d: float, hp: Vector3) -> void:
	if fest and n.scale.x < gross * 0.3:
		sichtbar = false   # gefunden und heimgelaufen (orte.gd lässt es schrumpfen)
	u += d
	zeit -= d
	n.global_position.y -= grund   # das Verhalten rechnet über der Ebene y = 0; die Höhe des Geländes kommt danach dazu
	match art:
		"eidechse":
			_eidechse(d, hp)
		"skarabaeus", "schwarzkaefer":
			_kaefer(d, hp)
		"maus":
			_maus(d, hp)
		"falke":
			_falke(d, hp)
		"ibis":
			_ibis(d, hp)
		"fisch":
			_fisch(d, hp)
		"fledermaus":
			_fledermaus(d)
		"esel", "schaf", "ziege", "katze":
			_vierbeiner(d, hp)
	grund = Gelaende.hoehe(n.global_position.x, n.global_position.z)
	n.global_position.y += grund
	if kugel:
		kugel.global_position.y += grund
	if fest:
		# vom Auftrag bewegt (heimlaufen): Tempo aus dem Weg ablesen
		var weg := n.global_position - alt_pos
		weg.y = 0.0
		v = weg.length() / maxf(d, 0.001)
	alt_pos = n.global_position
	var ziel_tempo := clampf(absf(v) / maxf(0.01, schritt_laenge * gross * 2.5), 0.0, 1.0) if absf(v) > 0.01 else 0.0
	tempo = move_toward(tempo, ziel_tempo, d * 8.0)
	if flug:
		gang = flatter
	else:
		gang = fmod(gang + v * d / (schritt_laenge * gross) * TAU, TAU * 64.0)
	pose = pose.lerp(pose_soll, 1.0 - exp(-d * 7.0))
	mi.set_instance_shader_parameter("gang", gang)
	mi.set_instance_shader_parameter("tempo", tempo)
	mi.set_instance_shader_parameter("pose", pose)
	if bild_flug and bild_flug.visible:
		bild_flug.set_instance_shader_parameter("gang", gang)
		bild_flug.set_instance_shader_parameter("pose", pose)

# ---------------------------------------------------------------- Hilfen
func _frei(p: Vector3) -> bool:
	return not game.astar.is_point_solid(game._sub(p))

# Gefahr: Held zu nah oder Kampf in der Nähe. Gibt den Punkt zurück, vor dem es flieht (oder INF).
func _gefahr(hp: Vector3, scheu: float) -> Vector3:
	var pos := n.global_position
	if Vector2(pos.x - hp.x, pos.z - hp.z).length() < scheu:
		return hp
	if game.leben:
		var k: Vector3 = game.leben._gefahr(pos)
		if k != Vector3.INF and k.distance_to(pos) < 7.0:
			return k
	return Vector3.INF

# schrittweise zum Ziel; dreht sich dabei zum Ziel hin. Gibt true, wenn angekommen oder blockiert.
func _gehe(d: float, zu_tempo: float, wende := 12.0) -> bool:
	var pos := n.global_position
	var zu := ziel - pos
	zu.y = 0.0
	var l := zu.length()
	if l < 0.06:
		v = 0.0
		return true
	var soll_dreh := atan2(zu.x, zu.z)
	n.rotation.y = lerp_angle(n.rotation.y, soll_dreh, 1.0 - exp(-d * wende))
	# erst drehen, dann laufen: wer quer zum Ziel steht, läuft langsam
	var quer := absf(wrapf(soll_dreh - n.rotation.y, -PI, PI))
	v = move_toward(v, zu_tempo * clampf(1.4 - quer, 0.15, 1.0), d * zu_tempo * 10.0)
	var schritt := minf(l, v * d)
	var vor := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
	var neu := pos + vor * schritt
	if not _frei(neu):
		v = 0.0
		return true
	n.global_position = neu
	return false

func _punkt_bei(mitte: Vector3, r_min: float, r_max: float) -> Vector3:
	for i in 8:
		var w := randf() * TAU
		var q := mitte + Vector3(cos(w), 0, sin(w)) * randf_range(r_min, r_max)
		q.y = 0.0
		if _frei(q):
			return q
	return Vector3(mitte.x, 0, mitte.z)

func _weg_von(g: Vector3, weite: float) -> Vector3:
	var weg := n.global_position - g
	weg.y = 0.0
	if weg.length() < 0.05:
		weg = Vector3(1, 0, 0)
	for i in 5:
		var w := (i - 2) * 0.5
		var q := n.global_position + weg.normalized().rotated(Vector3.UP, w) * weite
		q.y = 0.0
		if _frei(q):
			return q
	return _punkt_bei(n.global_position, weite * 0.5, weite)

# Kopf zum Helden drehen (Winkel gegen die Körperrichtung, begrenzt)
func _blick(hp: Vector3, weit := 6.0, grenze := 0.9) -> float:
	var zu := hp - n.global_position
	if zu.length() > weit:
		return 0.0
	return clampf(wrapf(atan2(zu.x, zu.z) - n.rotation.y, -PI, PI), -grenze, grenze)

func _verstecken(g: Vector3) -> void:
	spalt = _spalt_suchen(g)
	if spalt.is_empty():
		# nichts in der Nähe, worin es verschwinden könnte: dann eben fort, ein gutes Stück
		ziel = _weg_von(g, 6.0)
		zustand = "flieht_frei"
	else:
		ziel = spalt.p + spalt.n * 0.1
		zustand = "flieht"
	game.sfx.play_at("ev_maus", n.global_position, 0.15, -8.0)   # Rascheln, wenn Eidechse oder Maus flieht
	zeit = 3.0

# Versteck (4.4): Strahlen in Fluchtrichtung auf Kniehöhe einer Eidechse; der nächste Treffer an einer Mauer, einem
# Stein oder einem Stamm wird zum Spalt. Becken zählen nicht (dort ist Wasser, kein Loch).
func _spalt_suchen(weg_von: Vector3) -> Dictionary:
	var pos := n.global_position
	var flucht := pos - weg_von
	flucht.y = 0.0
	var basis := atan2(flucht.x, flucht.z) if flucht.length() > 0.01 else randf() * TAU
	var raum: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var best := {}
	var best_d := 99.0
	for i in 11:
		var w := basis + (i - 5) * 0.3
		var von := pos + Vector3(0, 0.15, 0)
		var q := PhysicsRayQueryParameters3D.create(von, von + Vector3(sin(w), 0, cos(w)) * 8.0, 1 | 32)
		var hit := raum.intersect_ray(q)
		if hit.is_empty():
			continue
		var nn: Vector3 = hit.normal
		nn.y = 0.0
		if nn.length() < 0.5:
			continue
		nn = nn.normalized()
		var hp: Vector3 = hit.position
		hp.y = pos.y
		var ab := pos.distance_to(hp)
		if ab < 0.3 or _am_wasser(hp):
			continue
		var wert := ab + absf(i - 5) * 0.5   # lieber vom Helden weg als zur Seite
		if wert < best_d:
			best_d = wert
			var c: Vector2i = game._sub(hp - nn * 0.3)
			best = {"p": hp, "n": nn, "mauer": game.karte.wall(c.x, c.y)}
	return best

func _am_wasser(p: Vector3) -> bool:
	for b in game.karte.pools:
		if Welt.cell_pos(b.p).distance_to(Vector3(p.x, 0, p.z)) < float(b.r) * Karte.CELL + 1.3:
			return true
	return false

# geradewegs zum Ziel (der Weg ist frei, der Strahl hat es gezeigt); true, wenn angekommen
func _renne(d: float, zu_tempo: float, wende := 30.0) -> bool:
	var pos := n.global_position
	var zu := ziel - pos
	zu.y = 0.0
	var l := zu.length()
	if l < 0.06:
		v = 0.0
		return true
	n.rotation.y = lerp_angle(n.rotation.y, atan2(zu.x, zu.z), 1.0 - exp(-d * wende))
	v = move_toward(v, zu_tempo, d * zu_tempo * 10.0)
	n.global_position = pos + zu.normalized() * minf(l, v * d)
	return false

# Schnittebene an den Shader: was hinter der Fläche liegt, verschwindet (Normale null = aus)
func _schnitt(normale: Vector3, punkt: Vector3) -> void:
	mi.set_instance_shader_parameter("schnitt", Vector4(normale.x, normale.y, normale.z, normale.dot(punkt)) if normale != Vector3.ZERO else Vector4.ZERO)

const IN_FLUCHT := ["flieht", "flieht_frei", "zoegert", "schluepft", "versteckt", "lugt"]

# Flucht in den Spalt und wieder heraus, für Eidechse und Maus gleich. Gibt true, wenn der Zustand hierher gehört.
func _flucht(d: float, hp: Vector3) -> bool:
	match zustand:
		"flieht":
			if _renne(d, 3.8 if art == "eidechse" else 3.4) or zeit <= 0.0:
				zustand = "zoegert"
				zeit = randf_range(0.2, 0.5)
		"flieht_frei":
			if _gehe(d, 3.4, 26.0) or zeit <= 0.0:
				zustand = "verharrt" if art == "eidechse" else "sichert"
				heim = n.global_position
				zeit = randf_range(0.8, 1.6)
		"zoegert":
			# kurz verharren, den Kopf zur Seite, dann mit dem Kopf voran hinein
			v = 0.0
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-spalt.n.x, -spalt.n.z), 1.0 - exp(-d * 18.0))
			pose_soll = Vector4(-0.05, 0.5 * sin(u * 9.0), 0.0, krumm * 0.3)
			if zeit <= 0.0:
				n.rotation.y = atan2(-spalt.n.x, -spalt.n.z)
				zustand = "schluepft"
				tiefe = 0.0
				_schnitt(spalt.n, spalt.p)
				_spalt_zeigen()
		"schluepft":
			pose_soll = Vector4(0.1, 0, 0, 0)
			v = 1.6
			var schritt := v * d
			n.global_position -= spalt.n * schritt
			tiefe += schritt
			if tiefe > laenge * 0.8 + 0.12:
				zustand = "versteckt"
				sichtbar = false
				v = 0.0
				zeit = randf_range(5.0, 10.0)
		"versteckt":
			v = 0.0
			if zeit <= 0.0 and n.global_position.distance_to(hp) > 4.5:
				if spalt.is_empty():
					zustand = "ruht"
					sichtbar = true
					return true
				# erst schaut nur der Kopf heraus
				n.rotation.y = atan2(spalt.n.x, spalt.n.z)
				n.global_position = spalt.p - spalt.n * (laenge * 0.5 - 0.05 * gross)
				sichtbar = true
				zustand = "lugt"
				zeit = randf_range(1.5, 3.0)
		"lugt":
			v = 0.0
			pose_soll = Vector4(-0.1, 0.7 * sin(u * 2.3), 0.0, 0.0)
			if n.global_position.distance_to(hp) < SCHEU[art] + 1.0:
				zustand = "versteckt"     # der Kopf ist wieder weg
				sichtbar = false
				zeit = randf_range(3.0, 6.0)
			elif zeit <= 0.0:
				zustand = "kommt"
				zeit = 2.0
		"kommt":
			pose_soll = Vector4.ZERO
			v = 1.0
			n.global_position += spalt.n * v * d
			if (n.global_position - spalt.p).dot(spalt.n) > laenge * 0.5 + 0.15 or zeit <= 0.0:
				_schnitt(Vector3.ZERO, Vector3.ZERO)
				zustand = "ruht"
				heim = n.global_position
				zeit = randf_range(3.0, 7.0)
		_:
			return false
	return true

# ein dunkler Spalt am Fuß der Mauer, wo das Tier hineingeschlüpft ist (nur an Mauern; unter Steinen sieht man nichts)
func _spalt_zeigen() -> void:
	if not spalt.get("mauer", false):
		return
	if spalt_bild == null or not is_instance_valid(spalt_bild):
		spalt_bild = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.16) * gross
		spalt_bild.mesh = q
		spalt_bild.material_override = _spalt_stoff()
		spalt_bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.add_child(spalt_bild)
	var p: Vector3 = spalt.p + spalt.n * 0.012 + Vector3(0, 0.07 * gross, 0)
	spalt_bild.look_at_from_position(p, p - spalt.n, Vector3.UP)
	spalt_bild.visible = true

static var _spalt_m: StandardMaterial3D
static func _spalt_stoff() -> StandardMaterial3D:
	if _spalt_m:
		return _spalt_m
	# ein unregelmäßiger, dunkler Riss: unten breiter, oben ausgefranst
	var im := Image.create(64, 24, false, Image.FORMAT_RGBA8)
	var rs := RandomNumberGenerator.new()
	rs.seed = 17
	var oben := []
	for x in 64:
		oben.append(rs.randf_range(0.0, 3.0))
	for y in 24:
		for x in 64:
			var dx := absf(x - 31.5) / 31.5
			var hoch := (1.0 - dx * dx) * 15.0 + float(oben[x]) - 2.0
			var a := clampf((hoch - float(23 - y)) / 3.0, 0.0, 1.0) * clampf((1.0 - dx) * 4.0, 0.0, 1.0)
			im.set_pixel(x, y, Color(0.02, 0.015, 0.01, a))
	_spalt_m = StandardMaterial3D.new()
	_spalt_m.albedo_texture = ImageTexture.create_from_image(im)
	_spalt_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spalt_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spalt_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _spalt_m

# eine kleine Staubwolke (Käfer, die sich eingraben oder herauswühlen)
func _staub(p: Vector3, menge := 10) -> void:
	var t := CPUParticles3D.new()
	t.one_shot = true
	t.amount = menge
	t.lifetime = 1.1
	t.explosiveness = 0.8
	t.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	t.emission_sphere_radius = 0.06
	t.direction = Vector3.UP
	t.spread = 75.0
	t.initial_velocity_min = 0.25
	t.initial_velocity_max = 0.7
	t.gravity = Vector3(0, -0.5, 0)
	t.damping_min = 0.8
	t.damping_max = 1.5
	t.scale_amount_min = 0.7
	t.scale_amount_max = 1.5
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(0.62, 0.52, 0.38, 0.7))
	verlauf.set_color(1, Color(0.62, 0.52, 0.38, 0.0))
	t.color_ramp = verlauf
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.material = _staub_stoff()
	t.mesh = q
	game.add_child(t)
	t.global_position = p + Vector3(0, 0.03, 0)
	t.emitting = true
	game.get_tree().create_timer(1.6, false).timeout.connect(t.queue_free)

static var _staub_m: StandardMaterial3D
static func _staub_stoff() -> StandardMaterial3D:
	if _staub_m:
		return _staub_m
	_staub_m = StandardMaterial3D.new()
	_staub_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_staub_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_staub_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_staub_m.vertex_color_use_as_albedo = true
	_staub_m.albedo_texture = Leben._fleck_tex()
	_staub_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _staub_m

# Ein Tier eines Auftrags ist gefunden (orte.gd): es trottet den Weg zurück zum Hirten, statt im Sand zu verschwinden (4.4)
func heimkehr(wohin: Vector3) -> void:
	heimziel = wohin
	pfad = Array(game.find_path(n.global_position, wohin))
	if pfad.is_empty():
		pfad = [wohin]
	zustand = "heim"
	zeit = 60.0

# ---------------------------------------------------------------- Eidechse
func _eidechse(d: float, hp: Vector3) -> void:
	var g := _gefahr(hp, SCHEU.eidechse)
	if g != Vector3.INF and not zustand in IN_FLUCHT:
		_schnitt(Vector3.ZERO, Vector3.ZERO)
		_verstecken(g)
		pose_soll = Vector4.ZERO
	if _flucht(d, hp):
		return
	match zustand:
		"sonnt", "ruht":
			# still, den Kopf etwas erhoben; ab und zu den Kopf drehen oder drei Liegestütze zeigen
			v = 0.0
			var stuetz := 0.0
			var ph := fmod(u, 9.0)
			if ph > 6.5 and ph < 8.3:
				stuetz = maxf(0.0, sin((ph - 6.5) * TAU * 1.6))
			pose_soll = Vector4(0.12, 0.35 * sin(u * 0.5) * float(fmod(u, 5.0) < 2.5), stuetz, krumm)
			if zeit <= 0.0:
				zustand = "lauscht"
				zeit = randf_range(0.3, 1.2)
		"lauscht":
			v = 0.0
			pose_soll = Vector4(0.0, 0.5 * sin(u * 3.0), 0.0, krumm * 0.5)
			if zeit <= 0.0:
				ziel = _punkt_bei(heim, 0.6, 2.6)
				zustand = "huscht"
				zeit = 1.6
		"huscht":
			pose_soll = Vector4.ZERO
			var da := _gehe(d, 2.4, 22.0)
			# in Schüben: mitten im Weg kurz anhalten
			if not da and randf() < d * 1.2:
				zustand = "verharrt"
				zeit = randf_range(0.25, 0.8)
			elif da or zeit <= 0.0:
				zustand = "sonnt"
				zeit = randf_range(2.5, 8.0)
				krumm = randf_range(-1.0, 1.0)
		"verharrt":
			v = 0.0
			pose_soll = Vector4(-0.05, 0.0, 0.0, krumm * 0.4)
			if zeit <= 0.0:
				zustand = "huscht"
				zeit = 1.5

# ---------------------------------------------------------------- Käfer
func _kaefer(d: float, hp: Vector3) -> void:
	var g := _gefahr(hp, SCHEU.skarabaeus)
	if g != Vector3.INF and not zustand in ["erstarrt", "graebt", "eingegraben", "wuehlt"]:
		zustand = "erstarrt"
		zeit = randf_range(0.5, 1.0)
	match zustand:
		"krabbelt":
			pose_soll = Vector4.ZERO
			if _gehe(d, 0.16, 4.0) or zeit <= 0.0:
				zustand = "haelt"
				zeit = randf_range(0.8, 3.5)
		"haelt":
			v = 0.0
			if zeit <= 0.0:
				ziel = _punkt_bei(heim, 0.3, 1.4)
				zustand = "krabbelt"
				zeit = randf_range(4.0, 9.0)
		"schiebt":
			# rückwärts, Kopf unten, die Kugel liegt hinter dem Käfer und rollt
			pose_soll = Vector4(0.42, 0, 0, 0)
			var hinter := -Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
			n.rotation.y += sin(u * 0.7) * d * 0.5
			v = -0.09
			var neu := n.global_position + hinter * 0.09 * d
			var kp := neu + hinter * 0.11 * gross
			if not _frei(kp) or neu.distance_to(heim) > 2.5:
				# Hindernis oder zu weit: drehen
				n.rotation.y += PI * 0.6 * d * 3.0
				v = 0.0
				if neu.distance_to(heim) > 2.5:
					heim = n.global_position
			else:
				n.global_position = neu
				kugel_dreh += 0.09 * d / (0.045 * gross)
		"erstarrt":
			v = 0.0
			if zeit <= 0.0:
				# eingraben: der Käfer wühlt sich mit den Beinen in den Sand, der Boden schneidet ihn ab (4.4)
				zustand = "graebt"
				tiefe = 0.0
				_schnitt(Vector3.UP, n.global_position + Vector3(0, 0.003, 0))
				_staub(n.global_position, 9)
				zeit = 0.7
		"graebt":
			v = 0.3          # die Beine scharren, der Leib bleibt am Platz
			pose_soll = Vector4(0.45, 0.0, 0.0, 0.0)
			tiefe += d * 0.075 * gross
			mi.position.y = -tiefe / gross
			mi.rotation.z = sin(u * 31.0) * 0.18
			if zeit <= 0.0:
				_staub(n.global_position, 6)
				zeit = 99.0
			if tiefe > 0.07 * gross:
				zustand = "eingegraben"
				sichtbar = false
				v = 0.0
				zeit = randf_range(6.0, 12.0)
		"eingegraben":
			v = 0.0
			if zeit <= 0.0 and n.global_position.distance_to(hp) > 4.0:
				zustand = "wuehlt"
				sichtbar = true
				_staub(n.global_position, 8)
		"wuehlt":
			v = 0.3
			pose_soll = Vector4(-0.2, 0.0, 0.0, 0.0)
			tiefe = maxf(0.0, tiefe - d * 0.06 * gross)
			mi.position.y = -tiefe / gross
			mi.rotation.z = sin(u * 27.0) * 0.14
			if tiefe <= 0.0:
				mi.position.y = 0.0
				mi.rotation.z = 0.0
				_schnitt(Vector3.ZERO, Vector3.ZERO)
				heim = n.global_position
				zustand = "schiebt" if kugel else "haelt"
				zeit = 2.0
	if kugel:
		kugel.visible = true    # die Kugel bleibt liegen, auch wenn der Käfer im Sand steckt
		if zustand in ["erstarrt", "graebt", "eingegraben", "wuehlt"]:
			return
		var hinter := -Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
		kugel.global_position = n.global_position + hinter * 0.11 * gross + Vector3(0, 0.045 * gross, 0)
		kugel.scale = Vector3.ONE * gross
		kugel.rotation = Vector3(-kugel_dreh, n.rotation.y, 0)

# ---------------------------------------------------------------- Maus
func _maus(d: float, hp: Vector3) -> void:
	var g := _gefahr(hp, SCHEU.maus)
	if g != Vector3.INF and not zustand in IN_FLUCHT:
		_schnitt(Vector3.ZERO, Vector3.ZERO)
		_verstecken(g)
		pose_soll = Vector4.ZERO
	if _flucht(d, hp):
		return
	match zustand:
		"schnueffelt", "ruht":
			v = 0.0
			pose_soll = Vector4(0.25 + 0.15 * sin(u * 11.0), 0.3 * sin(u * 1.3), 0, 0)
			if zeit <= 0.0:
				if randf() < 0.35:
					zustand = "sichert"
					zeit = randf_range(1.2, 2.8)
				else:
					ziel = _punkt_bei(heim, 0.4, 2.0)
					zustand = "huscht"
					zeit = 2.0
		"sichert":
			v = 0.0
			pose_soll = Vector4(-0.1, 0.7 * sin(u * 2.2), 1.0, 0)
			if zeit <= 0.0:
				zustand = "schnueffelt"
				zeit = randf_range(1.0, 3.0)
		"huscht":
			pose_soll = Vector4(0.1, 0, 0, 0)
			if _gehe(d, 1.8, 18.0) or zeit <= 0.0:
				zustand = "schnueffelt"
				zeit = randf_range(0.8, 3.0)

# ---------------------------------------------------------------- Falke
func _falke(d: float, hp: Vector3) -> void:
	var pos := n.global_position
	match zustand:
		"kreist":
			# Kreise um einen Punkt zwischen Held und Heim; lange Gleitphasen, dazwischen ein paar Schläge
			var mitte := Vector3(hp.x, 0, hp.z).lerp(Vector3(heim.x, 0, heim.z), 0.6)
			w_kreis += d * 5.5 / r_kreis
			var soll := mitte + Vector3(cos(w_kreis) * r_kreis, hoehe + sin(u * 0.3) * 1.2, sin(w_kreis) * r_kreis)
			_fliege(d, soll, 5.5, 0.9)
			var schlag := fmod(u, 9.0) < 1.6
			flatter += d * (11.0 if schlag else 0.0)
			pose_soll = Vector4(0, -0.35, 0.55 if schlag else 0.0, 0.12 if not schlag else 0.0)
			if zeit <= 0.0 and randf() < d * 0.05:
				# herabstoßen und landen, nicht zu nah am Helden
				var q := _punkt_bei(Vector3(hp.x, 0, hp.z), 7.0, 12.0)
				if q.distance_to(hp) > 6.0:
					ziel = q
					zustand = "stoesst"
		"stoesst":
			var soll := ziel + Vector3(0, 0.02, 0)
			var nah := pos.distance_to(soll)
			_fliege(d, soll, clampf(nah * 1.4, 3.0, 14.0), 3.0)
			pose_soll = Vector4(0.0, 0, 0.0 if nah > 3.0 else 0.8, -0.35 if nah > 3.0 else 0.2)
			flatter += d * (0.0 if nah > 3.0 else 16.0)
			if nah < 0.25:
				zustand = "sitzt"
				zeit = randf_range(6.0, 14.0)
				flug = false
				_gestalt("falke_sitz")
				bild_flug.visible = false
				schatten = 0.16
				n.global_position = Vector3(soll.x, 0, soll.z)
				n.rotation.x = 0.0
				n.rotation.z = 0.0
		"sitzt":
			v = 0.0
			pose_soll = Vector4(0.08 * sin(u * 0.9), _blick(hp, 12.0, 1.4) if fmod(u, 6.0) < 4.0 else 1.1 * sin(u * 0.6), 0, 0)
			var g := _gefahr(hp, SCHEU.falke)
			if g != Vector3.INF or zeit <= 0.0:
				zustand = "steigt"
				game.sfx.play_at("ev_fluegel", pos, 0.15, -6.0)
				zeit = 4.0
				flug = true
				_gestalt("falke_flug")
				bild_flug.mesh = mi.mesh
				bild_flug.visible = true
				schatten = 0.0
				var weg := pos - (g if g != Vector3.INF else hp)
				weg.y = 0.0
				ziel = pos + weg.normalized() * 10.0 + Vector3(0, hoehe, 0)
		"steigt":
			_fliege(d, ziel, 6.5, 2.5)
			flatter += d * 15.0
			pose_soll = Vector4(0, 0, 0.95, 0.1)
			if zeit <= 0.0 or pos.distance_to(ziel) < 1.0:
				zustand = "kreist"
				if game.sfx.rng.randf() < 0.35: game.sfx.play_at("ev_falke", pos, 0.1, -4.0)   # selten ein Schrei beim Kreisen
				zeit = randf_range(20.0, 45.0)
				heim = Vector3(pos.x, 0, pos.z)

# fliegt zum Punkt, neigt sich in die Kurve
func _fliege(d: float, soll: Vector3, tempo_m: float, wende: float) -> void:
	var pos := n.global_position
	var zu := soll - pos
	if zu.length() < 0.01:
		return
	var richt := atan2(zu.x, zu.z)
	var alt := n.rotation.y
	n.rotation.y = lerp_angle(n.rotation.y, richt, 1.0 - exp(-d * wende))
	var kurve := wrapf(n.rotation.y - alt, -PI, PI) / maxf(d, 0.001)
	n.rotation.z = lerpf(n.rotation.z, clampf(-kurve * 0.5, -0.7, 0.7), 1.0 - exp(-d * 3.0))
	n.rotation.x = lerpf(n.rotation.x, clampf(-zu.normalized().y * 0.8, -0.8, 0.8), 1.0 - exp(-d * 3.0))
	n.global_position = pos + zu.normalized() * minf(zu.length(), tempo_m * d)
	v = tempo_m

# ---------------------------------------------------------------- Ibis
func _ibis(d: float, hp: Vector3) -> void:
	var pos := n.global_position
	if not flug:
		var g := _gefahr(hp, SCHEU.ibis)
		if g != Vector3.INF:
			# auffliegen: hinüber zum anderen Ufer
			flug = true
			_gestalt("ibis_flug")
			if bild_flug == null:
				_flugschatten()
			bild_flug.mesh = mi.mesh
			bild_flug.visible = true
			schatten = 0.0
			zustand = "fliegt"
			game.sfx.play_at("ev_fluegel", pos, 0.15, -5.0)
			var gegen: Vector3 = schwarm.get("mitte", heim) * 2.0 - pos
			gegen.y = 0.0
			ziel = gegen if gegen.distance_to(hp) > 6.0 and _frei(gegen) else _weg_von(g, 9.0)
			zeit = 8.0
	match zustand:
		"stochert":
			# langsam schreiten, alle paar Schritte den Schnabel in den Schlamm
			var ph := fmod(u, 2.6)
			if ph < 1.2:
				pose_soll = Vector4(-0.05, 0.2 * sin(u), 0, 0)
				if _gehe(d, 0.35, 3.0):
					ziel = _ufer()
			else:
				v = 0.0
				pose_soll = Vector4(1.25 + 0.12 * sin(u * 14.0), 0, 0, 0)
			if zeit <= 0.0:
				zustand = "steht"
				zeit = randf_range(2.0, 5.0)
		"steht":
			v = 0.0
			pose_soll = Vector4(-0.1, _blick(hp, 9.0, 1.2), 0, 0.3 * sin(u * 3.0))
			if zeit <= 0.0:
				zustand = "stochert"
				zeit = randf_range(6.0, 14.0)
				ziel = _ufer()
		"fliegt":
			var nah := Vector2(pos.x - ziel.x, pos.z - ziel.z).length()
			var hoch := clampf(nah * 0.5, 0.0, 3.5)
			_fliege(d, ziel + Vector3(0, hoch, 0), 4.5, 2.0)
			flatter += d * (9.0 if nah > 1.5 else 13.0)
			pose_soll = Vector4(0, 0, 0.8, 0.05)
			if nah < 0.3 or zeit <= 0.0:
				flug = false
				_gestalt("ibis_steh")
				bild_flug.visible = false
				schatten = 0.2
				n.global_position = Vector3(pos.x, 0, pos.z)
				n.rotation.x = 0.0
				n.rotation.z = 0.0
				heim = n.global_position
				zustand = "steht"
				zeit = randf_range(2.0, 4.0)

# ein Punkt am Ufer des Beckens (oder in der Nähe des Heims)
func _ufer() -> Vector3:
	if schwarm.has("mitte"):
		var w := randf() * TAU
		var q: Vector3 = schwarm.mitte + Vector3(cos(w), 0, sin(w)) * (float(schwarm.r) + randf_range(0.2, 0.6))
		q.y = 0.0
		if _frei(q):
			return q
	return _punkt_bei(heim, 0.5, 2.0)

# ---------------------------------------------------------------- Fische im Schwarm
func _fisch(d: float, hp: Vector3) -> void:
	var s := schwarm
	var mitte: Vector3 = s.mitte
	var r: float = s.r
	# das Ziel des Schwarms wandert; der erste Fisch des Schwarms führt es nach
	if s.fuehrer == self:
		s.zeit -= d
		var scheu := Vector2(hp.x - mitte.x, hp.z - mitte.z).length() < r + 1.6
		if s.zeit <= 0.0 or (scheu and not s.scheu):
			var w := randf() * TAU
			if scheu:
				var weg := mitte - hp
				w = atan2(weg.z, weg.x) + randf_range(-0.6, 0.6)
			s.ziel = mitte + Vector3(cos(w), 0, sin(w)) * randf_range(0.2, r * 0.75)
			s.zeit = randf_range(2.5, 6.0)
			s.tempo = 1.6 if scheu else randf_range(0.35, 0.6)
		s.scheu = scheu
		s.tempo = move_toward(float(s.tempo), 0.45, d * 0.4)
	var soll: Vector3 = s.ziel + versatz
	var off := soll - mitte
	off.y = 0.0
	if off.length() > r - 0.15:
		soll = mitte + off.normalized() * (r - 0.15)
	soll.y = mitte.y + 0.12 + versatz.y
	var pos := n.global_position
	var zu := soll - pos
	zu.y = 0.0
	var t: float = float(s.tempo) * (1.0 + 0.15 * sin(u * 1.7))
	if zu.length() > 0.08:
		var richt := atan2(zu.x, zu.z)
		var alt := n.rotation.y
		n.rotation.y = lerp_angle(n.rotation.y, richt, 1.0 - exp(-d * 4.0))
		pose_soll.y = clampf(wrapf(n.rotation.y - alt, -PI, PI) / maxf(d, 0.001) * 0.4, -1.0, 1.0)
		var vor := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
		n.global_position = pos + vor * minf(zu.length(), t * d)
		v = t
	else:
		v = 0.1
	n.global_position.y = soll.y
	flatter += d * (5.0 + t * 14.0)
	flug = true

# ---------------------------------------------------------------- Fledermaus
func _fledermaus(d: float) -> void:
	if zeit <= 0.0 or n.global_position.distance_to(ziel) < 0.4:
		ziel = heim + Vector3(randf_range(-3.0, 3.0), hoehe + randf_range(-0.5, 0.6), randf_range(-3.0, 3.0))
		zeit = randf_range(0.4, 1.4)
		if game.sfx.rng.randf() < 0.04: game.sfx.play_at("ev_fledermaus", n.global_position, 0.15, -8.0)   # selten ein Fiepen
	_fliege(d, ziel, 3.2 + sin(u * 4.0), 7.0)
	flatter += d * (17.0 + 6.0 * sin(u * 3.3))
	pose_soll = Vector4(0, 0, 0.95, 0.05)

# ---------------------------------------------------------------- Esel, Schaf, Ziege, Katze
func _vierbeiner(d: float, hp: Vector3) -> void:
	var katze := art == "katze"
	if not fest:
		var g := _gefahr(hp, SCHEU[art])
		if g != Vector3.INF and zustand != "weicht":
			ziel = _weg_von(g, 2.5 if not katze else 4.0)
			zustand = "weicht"
			if art == "esel" and game.sfx.rng.randf() < 0.5: game.sfx.play_at("ev_esel", n.global_position, 0.1, -2.0)
			zeit = 3.0
	var blick := _blick(hp, 7.0, 1.0)
	match zustand:
		"heim":
			# gefunden: zurück zum Hirten, Weg für Weg, im Trab; dort bleibt es stehen und grast weiter
			pose_soll = Vector4(0.1, 0, 0, 0.6 if katze else 0.0)
			while not pfad.is_empty() and Vector2(pfad[0].x - n.global_position.x, pfad[0].z - n.global_position.z).length() < 0.35:
				pfad.pop_front()
			if pfad.is_empty() or Vector2(heimziel.x - n.global_position.x, heimziel.z - n.global_position.z).length() < 2.2 or zeit <= 0.0:
				v = 0.0
				heim = n.global_position
				zustand = "schaut"
				zeit = randf_range(2.0, 4.0)
			else:
				ziel = pfad[0]
				_renne(d, {"esel": 1.25, "schaf": 1.4, "ziege": 1.5, "katze": 1.7}.get(art, 1.4), 6.0)
		"grast":
			v = 0.0
			pose_soll = Vector4(1.0 if not katze else 0.5, 0.15 * sin(u * 0.4), 0, 0)
			if zeit <= 0.0 or (blick != 0.0 and randf() < d * 0.6):
				zustand = "schaut"
				zeit = randf_range(2.0, 5.0)
		"schaut", "sitzt":
			v = 0.0
			pose_soll = Vector4(-0.15, blick if blick != 0.0 else 0.6 * sin(u * 0.5), 0.6 if katze and zustand == "sitzt" else 0.0, 0.4 if katze else 0.0)
			if zeit <= 0.0:
				if fest or randf() < 0.55:
					zustand = "grast" if not katze else ("sitzt" if randf() < 0.5 else "schaut")
					zeit = randf_range(4.0, 10.0)
				else:
					ziel = _punkt_bei(heim, 1.0, 4.0)
					zustand = "geht"
					zeit = 8.0
		"geht":
			pose_soll = Vector4(0.15, 0, 0, 0.8 if katze else 0.0)
			if _gehe(d, 0.75 if not katze else 0.6, 3.0) or zeit <= 0.0:
				zustand = "grast" if not katze else "sitzt"
				zeit = randf_range(5.0, 12.0)
		"weicht":
			pose_soll = Vector4(-0.25, 0, 0, 0.9 if katze else 0.3)
			if _gehe(d, 1.6 if not katze else 2.6, 5.0) or zeit <= 0.0:
				heim = n.global_position
				zustand = "schaut"
				zeit = randf_range(2.0, 4.0)
