extends Node
# Spieltest (Start mit „-- --playtest“): spielt echte Eingaben ein, also Tasten, Mausbewegung und Klicks in Echtzeit,
# genau der Weg, den ein Mensch nimmt. Prüft Start, Laufen, Fähigkeiten, Niederlage, Rückkehr, Pforte und Neustart.

var ok := 0
var bad := 0

func g() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func key(code: int, hold := 0.08) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await wait(hold)
	var r := InputEventKey.new()
	r.keycode = code
	r.physical_keycode = code
	r.pressed = false
	Input.parse_input_event(r)
	await wait(0.05)

func mouse(logical: Vector2, button := 0, pressed := true) -> void:
	# Spielkoordinaten (1600 x 900) in Fensterpunkte umrechnen: eingespielte Ereignisse erwarten Fensterpunkte
	Input.warp_mouse(logical)
	var pos: Vector2 = get_viewport().get_final_transform() * logical
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)
	if button != 0:
		var b := InputEventMouseButton.new()
		b.position = pos
		b.global_position = pos
		b.button_index = button
		b.pressed = pressed
		Input.parse_input_event(b)

func check(what: String, cond: bool) -> void:
	if cond: ok += 1
	else: bad += 1
	print(("  ok      " if cond else "  FEHLER  ") + what)

func shot(tag: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_out"))
	if DisplayServer.get_name() == "headless":
		return   # ohne Bildschirm (Prüfung beim Bauen) gibt es kein Bild
	get_viewport().get_texture().get_image().save_png("res://test_out/pt_%s.png" % tag)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

# eine Stelle neben einem Gegner, von der aus er frei zu erreichen ist (die Karten sind zufällig: blind daneben gesetzt,
# stand die Figur manchmal in einem Felsblock, und die halbe Prüfung fiel als Folgefehler um)
func frei_neben(G: Node, pos: Vector3, r: float) -> Vector3:
	for i in 8:
		var q: Vector3 = pos + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * r
		if G.walkable(pos, q) and not G.astar.is_point_solid(G._sub(q)):
			return q
	return pos + Vector3(r, 0, 0)

func pad_knopf(b: int) -> void:
	for gedrueckt in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = b
		e.pressed = gedrueckt
		Input.parse_input_event(e)
		await wait(0.12)

func pad_achse(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await wait(0.1)

# Fußrutschen messen: Eine Figur bewegt sich, je Physikschritt wird die Weltlage von Knöchel und Ballen beider Füße
# abgetastet. Aufgesetzt ist der tiefste dieser Punkte, solange er höchstens 4 cm über dem tiefsten Stand der ganzen
# Messung steht. Wie weit er dabei waagrecht über den Boden wandert, geteilt durch die Zeit am Boden, ist das Rutschen.
# Ergebnis: Rutschen in m/s (0 = der Fuß steht still) und Tempo der Figur über Grund in m/s.
func fussrutschen(a: Actor, dauer: float) -> Vector2:
	var ids := ["foot.l", "toes.l", "foot.r", "toes.r"].map(func(n): return a.skel.find_bone(n))
	# Bewegung im Physiktakt abspielen, damit Figur und Knochen zum selben Zeitpunkt gelesen werden
	var takt := a.ap.callback_mode_process
	a.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	var proben := []
	var t := 0.0
	while t < dauer:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var gt := a.skel.global_transform
		var tief := Vector3(0, INF, 0)
		var welcher := -1
		for i in ids:
			var p: Vector3 = gt * a.skel.get_bone_global_pose(i).origin
			if p.y < tief.y:
				tief = p
				welcher = i
		proben.append([tief, a.global_position, welcher])
	a.ap.callback_mode_process = takt
	var boden := INF
	for p in proben:
		boden = minf(boden, p[0].y)
	var rutsch := 0.0
	var am_boden := 0.0
	for i in range(1, proben.size()):
		var p: Vector3 = proben[i][0]
		var q: Vector3 = proben[i - 1][0]
		# nur derselbe Punkt zählt: wechselt der Fuß, ist das ein Schritt und kein Rutschen
		if proben[i][2] == proben[i - 1][2] and p.y < boden + 0.04 and q.y < boden + 0.04:
			rutsch += Vector2(p.x - q.x, p.z - q.z).length()
			am_boden += t / proben.size()
	var weg: Vector3 = proben[-1][1] - proben[0][1]
	return Vector2(rutsch / maxf(am_boden, 0.01), Vector2(weg.x, weg.z).length() / t)

# Fußaufsätze zählen, unabhängig vom Schrittklang: je Physikschritt Höhe von Knöchel und Ballen beider Füße, danach
# gegen den tiefsten Stand der ganzen Messung gerechnet. Ein Aufsatz ist, wenn ein Fuß von über 12 cm unter 6 cm über
# diesen Stand fällt. Das Ergebnis steht in auf_zahl (läuft neben fussrutschen, damit beide dieselben Bilder sehen).
var auf_zahl := -1
func fussaufsaetze(a: Actor, dauer: float) -> void:
	var ids := ["foot.l", "toes.l", "foot.r", "toes.r"].map(func(n): return a.skel.find_bone(n))
	var reihe := [[], [], [], []]
	var t := 0.0
	auf_zahl = -1
	while t < dauer:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var gt := a.skel.global_transform
		for i in 4:
			reihe[i].append((gt * a.skel.get_bone_global_pose(ids[i])).origin.y)
	var n := 0
	for f in 2:
		var boden := [reihe[f * 2].min(), reihe[f * 2 + 1].min()]
		var unten := true
		for k in reihe[0].size():
			var hh := minf(reihe[f * 2][k] - boden[0], reihe[f * 2 + 1][k] - boden[1])
			if unten and hh > 0.12:
				unten = false
			elif not unten and hh < 0.06:
				unten = true
				n += 1
	auf_zahl = n

# Geschichte (4.3): Rückbezüge, Rückblick am Ende des ersten Aktes, wer flüstert, Anrede, Enden
func geschichte() -> void:
	var wv: Dictionary = Spiel.wahl.duplicate()
	var mf: int = Spiel.max_fall
	var hz: float = Spiel.herz
	var cls0: String = Spiel.cls
	Spiel.wahl = {"1": "maat"}
	var e_m := Geschichte.echo(2)
	Spiel.wahl = {"1": "isfet"}
	var e_i := Geschichte.echo(2)
	check("Rückbezug: Merit weiß, was mit Mahafs Ruder geschah", e_m.size() == 1 and "Ruder" in e_m[0] and e_i.size() == 1 and "Rauch" in e_i[0])
	var alle := true
	for st in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]:
		for w in ["maat", "isfet"]:
			Spiel.wahl = {str(st): w}
			var e := Geschichte.echo(st + 1)
			if e.size() != 1 or "{lt}" in e[0]:
				alle = false
	Spiel.wahl = {}
	check("Rückbezug: jede Entscheidung kehrt im Gespräch der nächsten Stunde wieder, ohne Wahl schweigt sie", alle and Geschichte.echo(2).is_empty())
	Spiel.wahl = {"1": "maat", "2": "isfet", "3": "maat", "4": "isfet"}
	# bewegte Bilder (Zier.video): Titel und Tor des Auftakts haben ein Video, ein Bild ohne Video bleibt stehen
	var vt := Zier.video("res://ui/titel.webp", true)
	var vz := Zier.video("res://ui/szenen/sz_auftakt_4.webp", false)
	check("Bewegte Bilder: Titel als Schleife, Tor des Auftakts einmal, Bild ohne Video bleibt stehen",
		vt is AspectRatioContainer and vt.get_child(0).loop and vz != null and not vz.get_child(0).loop
		and Zier.video("res://ui/szenen/sz_h03_krug.webp", false) == null)
	for v in [vt, vz]:
		if v:
			v.free()
	var rb := Geschichte.akt1_rueckblick()
	check("Ende des ersten Aktes: Rückblick auf alle vier Entscheidungen und Nebets Krug", rb.size() == 2 and "Ruder liegt" in rb[1] and "gegessen" in rb[1] and "weiß wieder" in rb[1] and "zwei Herzen" in rb[1] and "Nebets Krug" in rb[1])
	# Bilder der Entscheidungen: Namensform stimmt, ohne Datei oder ohne Wahl kommt ""
	var wb_ok: bool = Geschichte.wahl_bild_pfad(3, "isfet") == "res://ui/szenen/wahl_03_isfet.webp" and Geschichte.wahl_bild_pfad(12, "maat") == "res://ui/szenen/wahl_12_maat.webp"
	Spiel.wahl = {}
	wb_ok = wb_ok and Geschichte.wahl_bild(1) == "" and Geschichte.akt1_bilder().is_empty()
	Spiel.wahl = {"1": "maat", "2": "isfet"}
	for st in [1, 2, 7]:
		var wp: String = Geschichte.wahl_bild(st)
		wb_ok = wb_ok and (wp == "" or (wp == Geschichte.wahl_bild_pfad(st, Geschichte.gewaehlt(st)) and ResourceLoader.exists(wp)))
	wb_ok = wb_ok and Geschichte.wahl_bild(7) == ""
	check("Bilder der Entscheidungen: Namensform wahl_NN_maat/isfet, ohne Wahl oder ohne Datei bleibt es leer", wb_ok)
	Spiel.max_fall = 3
	Spiel.wahl = {}
	var vor := Geschichte.ba_wer(3)
	Spiel.max_fall = 9
	Spiel.wahl = {"6": "isfet"}
	var bleibt := Geschichte.ba_wer(8)
	Spiel.wahl = {"6": "maat"}
	var still := Geschichte.ba_wer(7)
	var still_satz := Geschichte.ba_satz(7)
	Spiel.wahl = {"6": "maat", "8": "maat"}
	var eigen := Geschichte.ba_wer(9)
	var eigen_satz := Geschichte.ba_satz(9)
	check("Begleiter: erst „dein Ba“, nach der Mitte Nebet oder Stille, später der eigene Ba (%s, %s, „%s“, %s)" % [vor, bleibt, still, eigen],
		vor == "Dein Ba" and bleibt == "Nebet" and still == "" and still_satz == "" and eigen == "Dein eigener Ba" and eigen_satz == Geschichte.H[8].ba_eigen)
	Spiel.herz = 40.0
	Spiel.wahl = {"6": "maat", "4": "maat"}
	var heim := Geschichte.urteil(12)
	Spiel.wahl = {"6": "isfet"}
	var fliegt := Geschichte.urteil(12)
	Spiel.herz = -40.0
	var schwer := Geschichte.urteil(12)
	check("Ende: Nebet ist schon heim oder fliegt erst jetzt; das Urteil folgt dem Herzen",
		"WAHR AN STIMME" in heim and "setzt sich ein Mädchen" in heim and "Stern" in heim and "fliegt mit dem ersten Licht" in fliegt and "ZU SCHWER" in schwer and "Noch nicht" in schwer)
	Spiel.cls = "jaegerin"
	var a_w: String = Geschichte.def(5).gruss[0]
	Spiel.cls = "ermittler"
	var a_m: String = Geschichte.def(5).gruss[0]
	check("Anrede folgt der Klasse (Laternenträgerin, Laternenträger)", "Laternenträgerin" in a_w and "Laternenträger." in a_m and not "{lt}" in a_m)
	Spiel.cls = cls0
	Spiel.wahl = {"6": "maat"}
	var b_heim := Worte.bisher(7)
	Spiel.wahl = {"6": "isfet"}
	var b_bleibt := Worte.bisher(7)
	check("Rückblick der Tafel: zwei Fassungen nach der Entscheidung der sechsten Stunde", "heimgeschickt" in b_heim and "geblieben" in b_bleibt)
	check("Neue Texte: ihre alte Aufnahme spielt nicht mehr (…_epi2), unveränderte Ansagen schon",
		Stunden.vo_name(1, "epi") == "vo_h01_epi2" and Stunden.vo_name(1, "lead") == "vo_h01_lead" and Stunden.vo_name(7, "epi") == "vo_h07_epi2" and Stunden.vo_name(12, "epi") == "vo_h12_epi")
	Spiel.wahl = wv
	Spiel.max_fall = mf
	Spiel.herz = hz

# Die Waage misst Entscheidungen (4.8): Nebengewichte haben je Stunde einen Deckel, der unter jeder Wahl liegt, zählen
# über Neuladen und Wiederholen nur einmal und drehen das Ende der Nacht nicht um
func waage() -> void:
	var merk := [Spiel.fall, Spiel.max_fall, Spiel.herz, Spiel.neben.duplicate()]
	var O: Orte = g().orte
	Spiel.neben = {}
	Spiel.fall = 2
	Spiel.max_fall = 2
	Spiel.herz = 0.0
	for v in [1.5, 1.5, 1.5, 4.0, 4.0, 4.0, 3.0, 6.0]:
		O._weigh(v)
	var voll := Spiel.herz
	var satz_voll := Geschichte.neben_satz()
	Spiel.speichern()
	Spiel.neben = {}
	Spiel.laden()
	for v in [1.5, 4.0, 6.0]:
		O._weigh(v)
	check("Waage: Nebengewichte zählen je Stunde nur bis zum Deckel (%.1f), auch nach dem Neuladen (%.1f)" % [voll, Spiel.herz],
		voll == Spiel.NEBEN_DECKEL and Spiel.herz == voll and "nicht mehr leichter" in satz_voll)
	O._weigh(-5.0)
	var geraubt := Spiel.herz
	for i in 4:
		O._weigh(-5.0)
	check("Waage: ein geplünderter Krug wiegt auch nach allen Schalen, mehrere nur bis zum Deckel (%.1f, %.1f)" % [geraubt, Spiel.herz],
		geraubt < voll and Spiel.herz == -Spiel.NEBEN_DECKEL and "nicht mehr schwerer" in Geschichte.neben_satz())
	Spiel.max_fall = 3
	var vor := Spiel.herz
	O._weigh(4.0)
	Spiel.neben = {}
	O._weigh(4.0)
	check("Waage: eine vollendete Stunde wiegt beim Wiederholen nicht", Spiel.herz == vor and "hinter dir" in Geschichte.neben_satz())
	# alle Wahlen schlecht und nebenbei alles gut, und umgekehrt: mit den Gewichten aus der Geschichte
	var enden := []
	var leichteste := 99.0
	for gut in [false, true]:
		Spiel.neben = {}
		Spiel.herz = 0.0
		for st in range(1, 13):
			Spiel.fall = st
			Spiel.max_fall = st
			for i in 20:
				O._weigh(-5.0 if gut else 4.0)
			Spiel.wiegen(Geschichte.H[st - 1].wahl[0 if gut else 1][2])
			leichteste = minf(leichteste, absf(Geschichte.H[st - 1].wahl[0 if gut else 1][2]))
		enden.append(Geschichte.ende_art())
	check("Waage: alles Gute nebenbei hebt zwölf schlechte Wahlen nicht auf, alles Schlechte nicht zwölf gute (%s)" % [enden],
		enden[0] != "leicht" and enden[1] != "schwer" and Spiel.NEBEN_DECKEL < leichteste)
	Spiel.neben = {}
	Spiel.herz = 0.0
	for st in [1, 2, 3]:
		Spiel.fall = st
		Spiel.max_fall = st
		for i in 20:
			O._weigh(4.0)
		Spiel.wiegen(Geschichte.H[st - 1].wahl[0][2])
	check("Waage: nach drei guten Stunden ist noch Platz bis zum Anschlag (%.0f von 100)" % Spiel.herz, Spiel.herz < 60.0)
	Spiel.fall = merk[0]
	Spiel.max_fall = merk[1]
	Spiel.herz = merk[2]
	Spiel.neben = merk[3]
	Spiel.calc()
	g().hero.apply_stats()
	Spiel.speichern()

# Widersprüche der Geschichte (4.8): eine Nacht ohne Jahreszeit, Nebets Krug verschwindet nicht stumm, und in der
# fünften Stunde liegt das Herz noch in der Laterne (es war „die ganze Nacht dort“, Finale)
func widersprueche() -> void:
	var alles := str(Worte.T) + str(Worte.BISHER) + str(Geschichte.H) + str(Geschichte.LEUTE) + str(Stunden.ACT) + str(Stunden.OPEN)
	check("Geschichte: niemand spricht vom Herbst, es ist eine einzige Nacht", not "Herbst" in alles)
	check("Geschichte: Nebets Krug ist erst in der Tasche, dann sagt eine Tafel, dass er fort ist",
		"liegt in deiner Tasche" in Stunden.def(4).brief and "Jetzt ist er fort" in Stunden.def(5).brief and "nicht unter den Scherben" in Stunden.def(5).epi)
	var h0 := Spiel.herz
	var vorpruefung := true
	for h in [40.0, 0.0, -40.0]:
		Spiel.herz = h
		var u := Geschichte.urteil(5)
		vorpruefung = vorpruefung and "Laterne" in u and "Tuch" in u and "nicht auf" in u and not "Dein Herz liegt" in u and not "deinem Herzen" in u
	Spiel.herz = h0
	check("Geschichte: nach der fünften Stunde nur eine Vorprüfung, das Herz bleibt in der Laterne", vorpruefung and not "gewogen" in Worte.bisher(6))

# Jeder Hüter spricht für sich (4.8): Wer ab der sechsten Stunde ein Kampfmuster leiht, leiht nicht dessen Sätze
const HUETER_WORTE := {1: ["Mahaf", "Fährmann", "Überfahrt", "Übersetzen"], 2: ["Mutter", "zwölfte Haut"], 3: ["König", "Grabwache", "Goldschwert"],
	4: ["Türhüter"], 5: ["Sammler", "Zweiundvierzig", "sein Verzeichnis"], 6: ["Osiris"], 7: ["Apophis", "Windung"], 8: ["ohne Stimme"],
	9: ["Ruderer"], 10: ["Ertrunkene"], 11: ["Entronnene", "Grube"], 12: ["Nebet"]}

func hueter_worte() -> void:
	var fremd := []
	var krumm := []
	for st in range(1, 13):
		if st == 4:
			continue   # der Türhüter kämpft nach seinem eigenen Ablauf (foe.gd)
		var boss: Dictionary = Stunden.def(st).boss
		var look: String = {"apophis": "mutter"}.get(boss.look, boss.look)
		var grund: Dictionary = Hueter.MUSTER[look]
		var M: Dictionary = Hueter.muster(look, st)
		var eigen: Dictionary = Hueter.EIGEN.get(st, {})
		var texte: Array = M.pnamen + M.ptexte + M.angriffe.map(func(a): return a.name) + [M.beiname]
		if look == "koenig" or look == "wisp":
			for k in Hueter.WORTE:
				texte.append(eigen.get("worte", {}).get(k, Hueter.WORTE[k]))
		for andere in HUETER_WORTE:
			for w in HUETER_WORTE[andere]:
				if andere != st and not w in boss.name and texte.any(func(t): return w in t):
					fremd.append("%d: %s" % [st, w])
		if M.pnamen.size() != M.phasen.size() + 1 or M.ptexte.size() != M.pnamen.size() or M.ptexte[0] != "":
			krumm.append("%d: Zahl der Phasen" % st)
		if st >= 6 and st != 8 and M.ptexte.slice(1).any(func(t): return t in grund.ptexte):
			krumm.append("%d: geliehener Phasentext" % st)
		for id in eigen.get("angriffe", {}):
			if not grund.angriffe.any(func(a): return a.id == id):
				krumm.append("%d: Angriff %s gibt es nicht" % [st, id])
		for k in eigen.get("worte", {}):
			if eigen.worte[k].count("%d") != Hueter.WORTE.get(k, "").count("%d"):
				krumm.append("%d: Satz %s" % [st, k])
	check("Hüter: keiner spricht die Sätze eines anderen (%s)" % ", ".join(fremd), fremd.is_empty())
	check("Hüter: geliehene Muster haben eigene, vollständige Worte (%s)" % ", ".join(krumm), krumm.is_empty())
	# im Kampf: Mahafs Muster in der neunten Stunde
	var f0 := Spiel.fall
	var b: Foe = g().boss
	Spiel.fall = 9
	var k9 := Hueter.fuer(b)
	Spiel.fall = f0
	if k9:
		k9.phase = 2
		check("Hüter der neunten Stunde: Phase zwei heißt „%s“" % k9.phasen_name(), k9.phasen_name() == Hueter.EIGEN[9].pnamen[1] and k9.wort("licht_zurueck") == Hueter.EIGEN[9].worte.licht_zurueck and k9.wort("schild") == Hueter.WORTE.schild)

# Zwischensequenzen (4.3): Daten vollständig, Tests zeigen keine, eine erzwungene läuft, pausiert, lässt sich weiterschalten
# und überspringen (Taste und Gamepad), gilt danach als gesehen und steht unter den Erinnerungen
func zwischensequenzen() -> void:
	var ids := {}
	var daten_ok := true
	var n_z := 0
	for p in Szenen.LISTE:
		var d: Dictionary = Szenen.baue(p[0])
		if d.einstellungen.is_empty():
			daten_ok = false
			print("  leer: " + p[0])
		for e in d.einstellungen:
			for z in e.get("zeilen", []):
				n_z += 1
				var vo := str(z.get("vo", ""))
				if vo == "" or str(z.t) == "" or "{lt}" in str(z.t) or (ids.has(vo) and ids[vo] != z.t):
					daten_ok = false
					print("  Zeile ohne Klangnamen oder doppelt: %s · %s" % [p[0], z.t])
				ids[vo] = z.t
	check("Zwischensequenzen: alle %d bauen sich, %d Zeilen mit Text und eigenem Klangnamen" % [Szenen.LISTE.size(), n_z], daten_ok)
	check("Testläufe zeigen keine Sequenz", Szene.test_lauf() and not Szene.offen("auftakt"))
	var G := g()
	if get_tree().paused:
		G.hud._close()
		get_tree().paused = false
	var fertig := [false]
	Spiel.wissen.erase("sz_h03_nach")
	Szene.spielen(G, "h03_nach", func(): fertig[0] = true, true)
	await wait(0.6)
	check("Sequenz läuft auf eigener Ebene, das Spiel steht, die Anzeige tritt zurück", Szene.laeuft() and get_tree().paused and not G.hud.root.visible)
	var s: Szene = Szene.jetzt
	var ersatz_ok: bool = s != null and s._bildart({"bild": "gibt_es_nicht", "ersatz": ["zeichen:krug"]}) == ["zeichen", "krug"] \
		and s._bildart({"bild": "gibt_es_nicht", "ersatz": ["portrait:P05"]})[0] == "portrait" and s._bildart({"bild": "gibt_es_nicht"})[0] == "zeichen"
	check("ohne gemaltes Bild: Ersatz (Porträt, sonst Zierfläche mit Zeichen)", ersatz_ok)
	shot("szene")
	var vorher: int = s.e_i * 100 + s.z_i if s else 0
	await key(KEY_SPACE)
	await wait(0.4)
	check("Leertaste zeigt die nächste Zeile", s != null and is_instance_valid(s) and s.e_i * 100 + s.z_i > vorher)
	await key(KEY_ESCAPE)
	await wait(1.0)
	check("Esc überspringt: Spiel läuft weiter, die Anzeige ist zurück, die Sequenz gilt als gesehen", not Szene.laeuft() and fertig[0] and not get_tree().paused and G.hud.root.visible and Szene.gesehen("h03_nach"))
	check("Erinnerungen führen die gesehene Sequenz", Szene.erinnerungen().any(func(p): return p[0] == "h03_nach"))
	Szene.spielen(G, "auftakt", Callable(), true)
	await wait(0.6)
	await pad_knopf(JOY_BUTTON_B)
	await wait(1.0)
	check("Gamepad: B überspringt die Sequenz", not Szene.laeuft() and not get_tree().paused)

# Lesbarkeit (4.7): Untergrenze der Schrift, Rollen der Schrift, Tastenkappen je Gerät
func pruef_lesbarkeit(G: Node) -> void:
	var H: Hud = G.hud
	var mind: int = Zier.MIN_TOUCH if G.touch else Zier.MIN_RECHNER
	check("Schrift: Untergrenze %d E, in verkleinerten Teilen entsprechend mehr (10 → %d, 17 bei 75 %% → %d)" % [mind, Zier.gr(10), Zier.gr(17, 0.75)],
		Zier.gr(10) == mind and Zier.gr(30) == 30 and Zier.gr(17, 0.75) * 0.75 >= mind and Zier.gr(17, 0.9) * 0.9 >= mind and Zier.gr(17, 0.75) <= mind / 0.75 + 1.0)
	var war: bool = Zier.beruehrung
	Zier.beruehrung = true
	var touch_ok: bool = Zier.gr(12) == Zier.MIN_TOUCH
	Zier.beruehrung = war
	check("Schrift: am Handy gilt die größere Untergrenze (17 E)", touch_ok and Zier.MIN_TOUCH == 17 and Zier.MIN_RECHNER == 15)
	var stempel: Label = H._label("HINWEIS", 11, Hud.GOLD)
	var titel: Label = H._label("Das Tor des Westens", 24, Hud.PARCH)
	var text: Label = H._label("Ein ganzer Satz.", 12, Hud.PARCH)
	var zahl: Label = H._label("448", 12, Hud.PARCH, "zahl")
	check("Schrift: Rollen (Stempel Etikett, Titel Almendra, Text Alegreya, Zahlen mit gleich breiten Ziffern), nichts unter der Untergrenze",
		stempel.get_theme_font("font") == Zier.schrift("zier") and titel.get_theme_font("font") == Zier.schrift("fett")
		and text.get_theme_font("font") == Zier.schrift("text") and zahl.get_theme_font("font") == Zier.schrift("zahl")
		and stempel.get_theme_font_size("font_size") == mind and text.get_theme_font_size("font_size") == mind and titel.get_theme_font_size("font_size") == 24)
	for l in [stempel, titel, text, zahl]:
		l.free()
	# Tastenkappe auf einem Knopf: an der Tastatur E, am Gamepad A, am Handy nichts
	var d_pad: bool = G.pad
	var d_touch: bool = G.touch
	G.pad = false
	await wait(0.1)
	var b: Button = H._button("  Probe  [E]  ", true, func(): pass)
	H.root.add_child(b)
	await wait(0.1)
	var k: Control = b.get_node_or_null("Tastenkappe")
	var tast: String = k.zeigt() if k else "?"
	G.pad = true
	await wait(0.15)
	var am_pad: String = k.zeigt() if k else "?"
	G.pad = false
	await wait(0.15)
	check("Tastenkappe: aus „[E]“ im Knopftext wird eine Kappe („%s“), am Gamepad zeigt sie „%s“, zurück an der Tastatur „%s“" % [tast, am_pad, k.zeigt() if k else "?"],
		k != null and not b.text.contains("[") and "Probe" in b.text and tast == "E" and am_pad == "A" and k.zeigt() == "E" and k.groesse >= mind)
	b.text = "  Probe  [Esc]  "   # später gesetzter Text (wie „Die Stunde entsteht …“ und zurück) bringt keine Klammer zurück
	await wait(0.15)
	check("Tastenkappe: später gesetzter Text verliert die Klammer wieder („%s“)" % b.text, not b.text.contains("["))
	b.queue_free()
	G.touch = true
	var t_touch: String = H._taste("Weiterspielen  [Esc]")
	var t_touch2: String = H._taste("  Alles nehmen  [E]  ")
	G.touch = d_touch
	G.pad = d_pad
	check("Tastenkappe: am Handy steht keine Taste im Knopf („%s“, „%s“)" % [t_touch, t_touch2], t_touch == "Weiterspielen" and t_touch2 == "  Alles nehmen  ")

# Leiste unten (4.7), auf Stufe 1 mit zwei freien Punkten: Schrift nie unter der Untergrenze (auch verkleinert),
# Tastenkappen je Gerät, der lernbare Platz öffnet den Baum bei seinem Knoten, langer Druck zeigt den Namen
func pruef_leiste(G: Node) -> void:
	var H: Hud = G.hud
	var h: Hero = G.hero
	var mind: int = Zier.MIN_TOUCH if G.touch else Zier.MIN_RECHNER
	var hatte: bool = Spiel.einst.has("leiste")
	var alt: float = float(Spiel.einst.get("leiste", 0.9))
	var klein: Array = []
	var zahl := 0
	for s in [0.6, 0.75, 0.9, 1.0]:
		Spiel.einst["leiste"] = s
		H.leiste_skalieren()
		var gilt: float = H.leiste.scale.x
		for e in H.leiste_schriften():
			zahl += 1
			if float(e[1]) * gilt < float(mind) - 0.01:
				klein.append("%s %d bei %d %%" % [e[0], e[1], int(s * 100.0)])
	Spiel.einst.erase("leiste")
	H.leiste_skalieren()
	var vorgabe: float = H.leiste.scale.x
	Spiel.einst["leiste"] = alt
	H.leiste_skalieren()
	check("Leiste unten: keine Beschriftung unter %d E, auch verkleinert auf 60 und 75 %% (%d Größen geprüft%s)" % [mind, zahl, "" if klein.is_empty() else "; zu klein: " + ", ".join(klein)],
		klein.is_empty() and zahl >= 4 * 20)
	check("Leiste unten: Vorgabe 90 %% (ohne gespeicherte Größe: %d %%), gespeicherte Größen gelten weiter (%d %%)" % [int(round(vorgabe * 100.0)), int(round(H.leiste.scale.x * 100.0))],
		is_equal_approx(vorgabe, 1.0 if G.touch else 0.9) and (G.touch or not hatte or is_equal_approx(H.leiste.scale.x, clampf(alt, 0.5, 1.0))))
	# Tastenkappen: an der Tastatur 1, rechte Maustaste, Q; am Gamepad X, RT, LT
	var d_pad: bool = G.pad
	var k1: Control = H.skill_ui[h.ORDER[0]].key
	var k5: Control = H.skill_ui[h.ORDER[4]].key
	var kq: Control = H.skill_ui["potion"].key
	G.pad = false
	await wait(0.12)
	var tast := [k1.zeigt(), k5.zeigt(), kq.zeigt()]
	G.pad = true
	await wait(0.15)
	var am_pad := [k1.zeigt(), k5.zeigt(), kq.zeigt()]
	G.pad = false
	await wait(0.15)
	check("Leiste unten: Tastenkappen wechseln mit dem Gerät (%s, am Gamepad %s)" % [tast, am_pad],
		tast == ["1", "RM", "Q"] and am_pad == ["X", "RT", "LT"] and k1.zeigt() == "1" and k1.is_visible_in_tree() and k1.size.x > 10.0)
	G.pad = d_pad
	# lernbarer Platz: Klick und Taste öffnen den Baum, der Knoten ist gewählt; ein gesperrter Platz tut das nicht
	var klick := InputEventMouseButton.new()
	klick.button_index = MOUSE_BUTTON_LEFT
	klick.pressed = true
	H.skill_ui["whirl"].panel.gui_input.emit(klick)
	await wait(0.2)
	var offen_klick: bool = H.tree_open and H.baum_ui != null and H.baum_ui.wahl == "s:whirl" and get_tree().paused
	if H.tree_open:
		H.close_bag()
	await wait(0.2)
	await key(KEY_1)
	await wait(0.2)
	var offen_taste: bool = H.tree_open and H.baum_ui != null and H.baum_ui.wahl == "s:whirl"
	if H.tree_open:
		H.close_bag()
	await wait(0.2)
	H.skill_ui["dash"].panel.gui_input.emit(klick)
	await wait(0.15)
	var gesperrt_zu: bool = not H.tree_open and H.overlay == null and not get_tree().paused
	check("Leiste unten: der lernbare Platz öffnet den Baum bei seinem Knoten (Klick %s, Taste 1 %s), ein gesperrter nicht" % [offen_klick, offen_taste],
		offen_klick and offen_taste and gesperrt_zu and not Spiel.gelernt("whirl"))
	# langer Druck mit dem Finger: Name und Beschreibung über dem Platz
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	H.skill_ui["dash"].panel.gui_input.emit(finger)
	await wait(0.75)
	# die Leiste misst den Druck mit der Wanduhr (ein Finger liegt echte Zeit): läuft der Test mit fester Bildrate
	# schneller als die Uhr (--fixed-fps auf dem Bau-Server), auf die halbe Sekunde der Uhr warten
	var t_druck := Time.get_ticks_msec()
	while H.druck_id != "" and Time.get_ticks_msec() - t_druck < 3000:
		await get_tree().process_frame
	var tt := ""
	if H.leisten_tipp != null and is_instance_valid(H.leisten_tipp):
		for l in H.leisten_tipp.find_children("*", "Label", true, false):
			tt += (l as Label).text + " "
	var los := InputEventScreenTouch.new()
	H.skill_ui["dash"].panel.gui_input.emit(los)
	check("Leiste unten: langer Druck zeigt Namen und Beschreibung („%s“)" % tt.strip_edges().left(60), str(h.SK["dash"].name) in tt and str(h.SK["dash"].txt) in tt and H.druck_id == "")
	if H.leisten_tipp != null and is_instance_valid(H.leisten_tipp):
		H.leisten_tipp.queue_free()
	await wait(0.1)

# Einführung (B4): Hinweise erscheinen im passenden Moment, verschwinden nach dem Erfüllen, abgeschaltet erscheint nichts
func einfuehrung() -> void:
	var G := g()
	var E: Einfuehrung = G.einf
	var h: Hero = G.hero
	var pos0 := h.global_position
	check("Einführung: angelegt und eingeschaltet", E != null and Einfuehrung.an() and E.panel != null)
	var alle := func(bis: String):
		for id in Einfuehrung.REIHE:
			if id == bis:
				Spiel.wissen.erase("ef_" + id)
			else:
				Spiel.wissen["ef_" + id] = 1
		E._verbergen()
		E.pause_t = 0.0
	# 1. Laufen: erscheint, ist weg, sobald die Figur ein Stück gelaufen ist
	alle.call("laufen")
	E.start_pos = Vector3.INF
	# 4.7: solange eine Ankündigung in der Mitte steht, wartet der Hinweis (nie zwei übereinander)
	G.hud.announce(null, "HINWEIS", "Probe", "Eine Ankündigung steht.", 0.1)
	E.tick(0.1)
	check("Einführung: wartet, solange eine Ankündigung steht", is_instance_valid(G.hud.ann_box) and not E.panel.visible)
	# die Ankündigungen von selbst vergehen lassen (nicht entfernen: ihr Ablauf hängt am HUD, Gegenprüfung T12)
	G.hud.ann_queue.clear()
	for i in 80:
		if not is_instance_valid(G.hud.ann_box):
			break
		await wait(0.2)
	E.pause_t = 0.0
	E.tick(0.1)
	check("Einführung: zuerst „Laufen“, mit Tasten für Tastatur und Maus", E.aktuell == "laufen" and E.panel.visible and "W A S D" in E.l_text.text)
	await wait(0.6)
	shot("einfuehrung")
	# 4.7: unten mittig wie ein Untertitel, über der kurzen Meldung; nicht über den Aufgaben und nicht über den Fundzeilen
	var er: Rect2 = E.panel.get_global_rect()
	var mitte: float = G.hud.root.size.x / 2.0
	check("Einführung: steht unten mittig (%.0f bis %.0f E), über der kurzen Meldung, frei von Aufgaben und Fundzeilen" % [er.position.x, er.end.x],
		absf(er.get_center().x - mitte) < 30.0 and er.end.y <= G.hud.l_toast.get_global_rect().position.y + 2.0
		and not er.intersects(G.hud.aufgaben.get_global_rect()) and not er.intersects(G.hud.toasts.get_global_rect())
		and E.l_text.get_theme_font_size("font_size") >= 18)
	# am Handy steht unten die Figur: dort oben mittig, unter dem Kopf, über der Bildmitte (Gegenprüfung T2)
	var t_vorher: bool = G.touch
	G.touch = true
	E._lage()
	var hr: Rect2 = E.panel.get_global_rect()
	G.touch = t_vorher
	E._lage()
	check("Einführung: am Handy oben mittig, frei von der Figur in der Bildmitte (%.0f bis %.0f E)" % [hr.position.y, hr.end.y],
		absf(hr.get_center().x - mitte) < 30.0 and hr.position.y >= 50.0 and hr.end.y < 600.0 * 0.45 and E.panel.z_index > G.hud.erfahrung.z_index)
	# Kurzknöpfe oben rechts statt der blassen Tastenzeile (am Rechner)
	if not G.touch:
		var tb: Button = G.hud.tree_btn
		check("Kurzknöpfe oben rechts: Fähigkeiten mit Tastenkappe, über der kleinen Karte",
			tb != null and tb.get_node_or_null("Tastenkappe") != null and G.hud.tasche_btn != null
			and tb.get_global_rect().end.y < G.karte_ui.get_global_rect().position.y)
	h.global_position = pos0 + Vector3(6, 0, 0)
	E.tick(0.1)
	check("Einführung: nach dem Laufen verschwindet er und gilt für diese Figur als gesagt", E.aktuell == "" and E.fertig("laufen") and Spiel.gesehen("ef_laufen"))
	h.global_position = pos0
	E.tick(0.1)
	check("Einführung: nicht alle auf einmal (nach einem erfüllten Hinweis kurz Ruhe)", E.aktuell == "")
	# Geräte: Gamepad-Zeichen und Berührung
	var d_pad: bool = G.pad
	var d_touch: bool = G.touch
	G.pad = true
	var t_pad: String = E._def("laufen").text
	G.pad = false
	G.touch = true
	var t_touch: String = E._def("laufen").text
	var t_trank: String = E._def("trank").text
	G.touch = false
	G.pad = true
	var t_trank_pad: String = E._def("trank").text
	G.pad = d_pad
	G.touch = d_touch
	check("Einführung: Gamepad nennt den Stick, Handy die Berührung, Rotbier mit Q, LT oder Symbol",
		"Stick" in t_pad and "Finger" in t_touch and "antippen" in t_trank and "LT" in t_trank_pad and "Taste Q" in E._def("trank").text)
	# 2. Rotbier: erscheint bei wenig Leben, endet mit dem Trinken
	alle.call("trank")
	var hp0: float = h.hp
	var pots0: int = Spiel.pots
	h.hp = h.max_hp * 0.3
	Spiel.pots = maxi(pots0, 1)
	E.pots_zuletzt = Spiel.pots
	E.tick(0.1)
	check("Einführung: Rotbier-Hinweis bei wenig Leben", E.aktuell == "trank" and "Q" in E.l_text.text)
	Spiel.pots -= 1
	E.tick(0.1)
	check("Einführung: nach dem Trinken ist der Rotbier-Hinweis weg", E.aktuell == "" and E.fertig("trank"))
	h.hp = hp0
	Spiel.pots = pots0
	# 3. Beute und Tasche: die Tasche folgt erst auf die erste Beute und endet mit dem Öffnen
	alle.call("tasche")
	Spiel.wissen.erase("ef_beute")
	E.tick(0.1)
	check("Einführung: die Tasche kommt nicht vor der ersten Beute", E.aktuell == "")
	Spiel.wissen["ef_beute"] = 1
	E.pause_t = 0.0
	E.tick(0.1)
	check("Einführung: danach der Hinweis zur Tasche", E.aktuell == "tasche" and ("I" in E.l_text.text))
	G.hud.bag_open = true
	E.tick(0.1)
	G.hud.bag_open = false
	check("Einführung: Tasche geöffnet, Hinweis weg", E.aktuell == "" and E.fertig("tasche"))
	alle.call("beute")
	E.ereignis("beute")
	check("Einführung: erste aufgehobene Beute erledigt ihren Hinweis", E.fertig("beute"))
	# 3b. kein Hinweis kehrt ständig wieder (4.8.1): zweimal in Ruhe gelesen genügt, sonst höchstens viermal gezeigt
	var herz0: float = Spiel.herz
	var kommt_und_geht := func(steht: float) -> bool:
		Spiel.herz = 5.0
		E.pause_t = 0.0
		E.tick(0.1)
		var da: bool = E.aktuell == "waage"
		E.tick(steht)
		Spiel.herz = 0.0
		E.tick(0.1)
		return da
	var lesen: float = Einfuehrung.lesezeit(E._def("waage").text) + 0.1
	var male: Array = []
	for steht in [lesen, 0.2]:
		alle.call("waage")
		for k in Spiel.wissen.keys():
			if str(k).begins_with("ef_waage_"):
				Spiel.wissen.erase(k)
		var n := 0
		for i in 8:
			if kommt_und_geht.call(steht):
				n += 1
		male.append(n)
		male.append(E.fertig("waage"))
	Spiel.herz = herz0
	check("Einführung: ein Hinweis kommt höchstens zweimal, wenn man ihn lesen konnte (%.1f s), sonst höchstens viermal (%s)" % [lesen, male],
		male == [2, true, 4, true] and lesen > 4.0)
	E._verbergen(true)
	# 3c. lange Erklärzeilen brechen um, bleiben im Bild und über der Leiste; der Hinweis rückt darüber (4.8.1)
	var lang := ""
	for e in Lexikon.W:
		if str(e.txt).length() > lang.length():
			lang = "%s: %s" % [e.name, e.txt]
	G.hud.toast(lang, 3.0)
	await wait(0.4)
	alle.call("laufen")
	E.start_pos = Vector3.INF
	E.tick(0.1)
	E.tick(0.1)
	await wait(0.1)
	var tr: Rect2 = G.hud.l_toast.get_global_rect()
	var pr: Rect2 = E.panel.get_global_rect()
	check("Meldung: die längste Erklärung (%d Zeichen, %d Zeilen) bleibt im Bild und über der Leiste, der Hinweis darüber" % [lang.length(), G.hud.l_toast.get_line_count()],
		G.hud.l_toast.get_line_count() > 1 and tr.size.x <= 740.0 and tr.position.x >= 0.0 and tr.end.x <= G.hud.root.size.x
		and tr.end.y <= G.hud._bild_rect(G.hud.leiste).position.y and pr.end.y <= tr.position.y + 2.0)
	shot("erklaerzeile")
	G.hud.toast("", 0.1)
	E._verbergen(true)
	# 3d. die Akttafel wartet, bis der Name der Stunde verklungen ist (4.8.1)
	var dran := [false]
	G.hud.banner("Probe", "", 0.2)
	G.hud.nach_banner(func(): dran[0] = G.hud.banner_box.modulate.a < 0.05)
	await wait(0.4)
	var gewartet: bool = not dran[0]
	await wait(1.6)
	check("Akttafel: erst, wenn der Schriftzug der Stunde fort ist", gewartet and dran[0])
	# 4. abgeschaltet: es erscheint nichts, auch nicht der erste Hinweis
	for id in Einfuehrung.REIHE:
		Spiel.wissen.erase("ef_" + id)
	E._verbergen()
	E.umschalten()
	E.pause_t = 0.0
	E.start_pos = Vector3.INF
	E.tick(0.1)
	E.tick(0.1)
	await wait(0.5)
	check("Einführung: abgeschaltet erscheint nichts", not Einfuehrung.an() and E.aktuell == "" and not E.panel.visible)
	E.umschalten()
	check("Einführung: wieder einschaltbar, der Stand der Figur bleibt", Einfuehrung.an())
	# 5. eine Figur, die schon weit ist, bekommt keine Einführung
	var mf: int = Spiel.max_fall
	Spiel.max_fall = 3
	Spiel.wissen.erase("ef_start")
	for id in Einfuehrung.REIHE:
		Spiel.wissen.erase("ef_" + id)
	E._stand_pruefen()
	var weit: bool = Einfuehrung.REIHE.all(func(id): return E.fertig(id))
	Spiel.max_fall = mf
	check("Einführung: eine weit gekommene Figur sieht sie nicht mehr", weit)
	# aufräumen: nichts bleibt für die späteren Prüfungen stehen
	for id in Einfuehrung.REIHE:
		Spiel.wissen["ef_" + id] = 1
	E._verbergen()
	h.global_position = pos0

func run() -> void:
	await wait(1.6)
	var G := g()
	check("Startbildschirm liegt über dem Spiel, Spiel steht", G.hud.overlay != null and get_tree().paused and not G.started)
	check("ohne Spielstand: Startbildschirm im Modus „Neue Figur“", G.hud.intro_new and not Spiel.hat_stand)
	# Titel (titelbuehne.gd): erst der Vorhang, E öffnet die Wahl der Figur, ein zweites E betritt die Nacht
	check("Titel: zuerst nur der Vorhang über dem bewegten Bild", G.hud.intro_stufe == 0 and G.hud.root.get_node_or_null("Titelbuehne") != null)
	await key(KEY_E)
	await wait(0.4)
	check("Titel: E öffnet die Wahl der Figur", G.hud.intro_stufe == 1 and G.hud.overlay != null and not G.started)
	# 4.7: die Fähigkeiten der gewählten Klasse stehen als fünf Zeichen da, nicht als Namenszeile
	var zeichen := []
	for c in G.hud.overlay.find_children("*", "Control", true, false):
		if c.has_meta("faehigkeit"):
			zeichen.append(c)
	if not G.touch:
		var ids := zeichen.map(func(c): return c.get_meta("faehigkeit"))
		var soll := Klassen.order(G.hud.intro_cls).filter(func(id): return id != "potion")
		check("Titel: die Fähigkeiten der Klasse als %d Zeichen mit Name unter der Maus" % zeichen.size(),
			ids == soll and zeichen.size() == 5 and zeichen.all(func(c): return c.tooltip_text.begins_with(Klassen.SK[c.get_meta("faehigkeit")].name) and c.is_visible_in_tree()))
	await key(KEY_E)
	await wait(2.0)
	G = g()
	G.auto_low_done = true   # die Grafik-Automatik bei Ruckeln würde der Prüfung von G zuvorkommen
	G.leben.stumm = true   # die lebendige Welt (3.2) hat eigene Prüfungen; hier soll kein Fundstück dazwischenfallen
	check("neue Figur angelegt und gespeichert (Stufe 1, Normal)", Spiel.hat_stand and Spiel.lvl == 1 and Spiel.diff == 0)
	check("danach die Tafel der Stunde", G.hud.overlay != null and get_tree().paused and not G.started)
	await wait(1.0)
	await key(KEY_E)
	await wait(0.4)
	check("E gibt das Spiel frei", G.started and not get_tree().paused and G.hud.overlay == null)
	# Meldetaste (meldung.gd): F9 öffnet das Fenster und hält das Spiel an, Speichern schreibt Text (und Foto), Esc schließt
	var mel: Meldung = G.get_node_or_null("Meldung")
	await key(KEY_F9)
	await wait(0.3)
	check("Meldetaste: F9 öffnet das Fenster, das Spiel steht", mel != null and mel.offen and get_tree().paused)
	shot("meldung")
	if mel and mel.offen:
		mel.eingabe.text = "Prüfung"
		mel._speichern()
		await wait(1.5)
		shot("meldung_gespeichert")
		var rm: Dictionary = mel.zuletzt
		var dat := FileAccess.open("%s/%s.txt" % [Meldung.ORDNER, rm.get("name", "?")], FileAccess.READ)
		var mt := dat.get_as_text() if dat else ""
		check("Meldung: Text mit Fassung, Stunde, Klasse, Stufe, Ort und Leben", Spiel.fassung_txt() in mt and Stunden.hour_txt(Spiel.fall) in mt and "Klasse:" in mt and "Position:" in mt and "Leben:" in mt and "Hüter wach:" in mt and "Prüfung" in mt)
		# Ein Foto gibt es nur mit Bildschirm; im Lauf ohne Bildschirm (headless) wird ehrlich nur der Text geprüft.
		if DisplayServer.get_name() == "headless":
			check("Meldung: ohne Bildschirm kein Foto, Text trotzdem da", not rm["foto"] and mt != "")
		else:
			var png := Image.load_from_file("%s/%s.png" % [Meldung.ORDNER, rm["name"]])
			check("Meldung: Foto gespeichert und nicht leer", rm["foto"] and png != null and png.get_width() > 100)
		await key(KEY_ESCAPE)
		await wait(0.3)
		check("Meldung: Esc schließt, das Spiel läuft weiter", not mel.offen and not get_tree().paused and G.hud.overlay == null)
	var h: Hero = G.hero
	G.orte.auto = false   # Orte lösen erst im eigenen Abschnitt aus, damit das Umsetzen der Figur nichts anstößt
	check("Lebens- und Kraftkugel zeigen die Werte", is_equal_approx(G.hud.orb_hp.value, h.hp / h.max_hp) and G.hud.orb_hp.text == str(int(ceil(h.hp))))
	check("Questbuch zeigt die Aufgaben der Stunde (%d)" % G.orte.quests.size(), G.orte.quests.size() >= 3 and G.hud.quest_box.get_child_count() >= 6)
	await einfuehrung()
	var p0 := h.global_position
	await key(KEY_D, 0.9)
	check("D läuft (%.1f m)" % p0.distance_to(h.global_position), p0.distance_to(h.global_position) > 1.5)
	# Bewegungsgefühl: zwei Sekunden laufen in eine Richtung mit freier Bahn, dabei rutschen die Füße kaum
	await wait(0.4)
	var bahn := [KEY_D]
	for tasten in [[KEY_D], [KEY_S], [KEY_A], [KEY_W], [KEY_S, KEY_D], [KEY_W, KEY_A], [KEY_W, KEY_D], [KEY_S, KEY_A]]:
		var v := Vector2((1 if tasten.has(KEY_D) else 0) - (1 if tasten.has(KEY_A) else 0), (1 if tasten.has(KEY_S) else 0) - (1 if tasten.has(KEY_W) else 0))
		var r := (Vector3(1, 0, -1) * v.x + Vector3(1, 0, 1) * v.y).normalized()
		if G.walkable(h.global_position, h.global_position + r * 15.0):
			bahn = tasten
			break
	for k in bahn:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = true
		Input.parse_input_event(e)
	await wait(0.3)   # anlaufen
	var s0: int = h.schritte
	fussaufsaetze(h, 2.0)
	var rh: Vector2 = await fussrutschen(h, 2.0)
	var klang: int = h.schritte - s0
	await get_tree().physics_frame
	var auf: int = auf_zahl
	# vor dem Abgleich der Schrittlänge (4.0) rutschten die Füße beim Laufen mit 6,0 m/s, also fast so schnell wie die Figur lief
	# seit dem Trab (Sprint mit dem Gehen gemischt, 2,5 m je Schritt) passt das Abspieltempo bei vollem Tempo zur Schrittlänge:
	# gemessen 0,5 m/s; mit dem Sprint auf mindestens 0,9-fach gehalten waren es 1,7 (Grenze damals 2,5)
	check("Laufen: die Füße rutschen kaum (%.2f m/s bei %.2f m/s)" % [rh.x, rh.y], rh.y > 4.0 and rh.x < 1.0)
	check("Körperschicht: läuft mit dem Profil der Klasse (%s)" % h.cls, h.koerper != null and h.koerper.active and is_equal_approx(float(h.koerper.P.feder), float(Klassen.GANG[h.cls].feder)))
	# so viele Klänge wie Fußaufsätze (Knochenhöhen), gleich in welchem Tempo die Bewegung läuft
	check("Laufen: der Schrittklang kommt mit den Füßen (%d Klänge, %d Aufsätze in 2 s)" % [klang, auf], auf >= 3 and absi(klang - auf) <= 1)
	# Gehen: langsamer, mit der Bewegung zum Gehen
	var tempo0: float = Spiel.S.speed
	Spiel.S.speed = tempo0 * 0.25
	await wait(0.5)
	s0 = h.schritte
	var gehen := h.cur_anim
	fussaufsaetze(h, 2.5)
	await wait(2.5)
	await get_tree().physics_frame
	var klang_g: int = h.schritte - s0
	Spiel.S.speed = tempo0
	check("Gehen: der Schrittklang kommt mit den Füßen (%d Klänge, %d Aufsätze in 2,5 s, %s)" % [klang_g, auf_zahl, gehen], auf_zahl >= 2 and absi(klang_g - auf_zahl) <= 1)
	for k in bahn:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		Input.parse_input_event(e)
	await wait(0.3)
	p0 = h.global_position
	var vs := get_viewport().get_visible_rect().size
	mouse(vs * Vector2(0.35, 0.62), MOUSE_BUTTON_LEFT, true)
	await wait(1.0)
	mouse(vs * Vector2(0.35, 0.62), MOUSE_BUTTON_LEFT, false)
	check("gehaltene linke Maustaste läuft (%.1f m)" % p0.distance_to(h.global_position), p0.distance_to(h.global_position) > 1.5)
	shot("laufen")
	# Fähigkeiten und Schalter
	# Ausweichschritt
	await wait(0.3)
	p0 = h.global_position
	await key(KEY_SPACE)
	await wait(0.35)
	check("Leertaste: Ausweichschritt (%.1f m), kurz unverwundbar" % p0.distance_to(h.global_position), p0.distance_to(h.global_position) > 1.5 and h.dodge_cd > 0.0)
	# seit 4.3.5 liegt die Aufgabenliste auf einem dunklen Schleier statt auf Papyrus: im Spiel steht dann kein Blatt
	check("Schriften geladen, Aufgabenliste steht", G.hud.f_text != null and G.hud.aufgaben != null and G.hud.aufgaben.is_visible_in_tree())
	# Gestaltungssystem (4.3): Zierwerk ist da, Leiste und Kugeln tragen es, Fenster und Knöpfe nutzen es
	var zier_fehlt: Array = ["tafel_dunkel", "tafel_klein", "knoepfe", "kartusche", "trenner_linie", "fluegelsonne", "faehnchen", "kugel_fassung", "platz", "platz_rahmen",
		"leiste_platte", "bildrahmen", "bedienteile", "schriftzug", "medaillon", "raute", "sterne", "windrose", "udjat", "lotos", "skarabaeus"].filter(func(n): return Zier.tex(n) == null)
	check("Zierwerk vollständig (fehlt: %s)" % ", ".join(zier_fehlt), zier_fehlt.is_empty())
	check("Leiste unten: Platte aus Leder und Gold, Kugeln in Goldfassung, Abklingbogen", G.hud.leiste.get_child(1).get_child(2).get_theme_stylebox("panel") is StyleBoxTexture and G.hud.leiste.get_child(1).get_child(2) == G.hud.platte and G.hud.orb_hp.fassung != null and G.hud.skill_ui["whirl"].cd is Hud.Abklang)
	var probe := Zier.knopf("Probe", "haupt")
	check("Knöpfe aus getriebenem Gold mit vier Zuständen", probe.get_theme_stylebox("normal") is StyleBoxTexture and probe.get_theme_stylebox("disabled") is StyleBoxTexture and probe.get_theme_stylebox("hover") != probe.get_theme_stylebox("normal"))
	probe.free()
	await pruef_lesbarkeit(G)
	# Fähigkeiten werden mit den Stufen gelernt und groß angekündigt
	# seit 3.0: nichts wirkt von selbst. Zwei Punkte zum Einstand, die Leiste zeigt „LERNEN“ oder die Stufe
	# seit 4.7 als Zustand des Platzes statt als Wort in Großbuchstaben: lernbar (Rand atmet, goldenes Plus) oder
	# gesperrt mit Siegel und „St. 2“
	check("auf Stufe 1 ist nichts gelernt: zwei Punkte, Leiste zeigt lernbar und Stufen", not h.can("whirl") and Spiel.tree_points() == 2
		and G.hud.skill_ui["whirl"].stand == "lernbar" and G.hud.skill_ui["whirl"].platz.stand == "lernbar" and G.hud.skill_ui["whirl"].lock.text == ""
		and G.hud.skill_ui["dash"].stand == "stufe" and G.hud.skill_ui["dash"].lock.text == "St. 2")
	await pruef_leiste(G)
	check("Lernen geht erst ab der Stufe der Fähigkeit", not Spiel.tree_rank_up("dash") and Spiel.tree_rank_up("whirl") and Spiel.tree_rank_up("beam"))
	await wait(0.2)
	check("gelernt: Falkenkreis und Strahl wirken, die Leiste ist frei", h.can("whirl") and h.can("beam") and G.hud.skill_ui["whirl"].stand == "" and G.hud.skill_ui["whirl"].lock.text == "" and not h.can("dash"))
	var tipp: Control = G.hud.leisten_tipp
	var tipp_text := ""
	if tipp != null and is_instance_valid(tipp):
		for l in tipp.find_children("*", "Label", true, false):
			tipp_text += (l as Label).text + " "
	check("gelernt: die Namen stehen kurz über den Plätzen („%s“), darunter gibt es keine Namenszeile mehr" % tipp_text.strip_edges(),
		str(h.SK["whirl"].name) in tipp_text and str(h.SK["beam"].name) in tipp_text and "GELERNT" in tipp_text
		and G.hud.skill_ui["whirl"].panel.get_parent() is HBoxContainer and G.hud.skill_ui["whirl"].panel.find_children("*", "Label", true, false).size() == 2)
	while Spiel.lvl < 5:
		if Spiel.xp_gain(Daten.xp_need(Spiel.lvl)):
			G._level_up()
	await wait(0.3)
	check("Aufstieg: Schriftzug statt Fenster, weitere stehen an (%d)" % G.hud.schrift_queue.size(), G.hud.schrift_jetzt != null and G.hud.ann_box == null and G.hud.schrift_queue.size() >= 3)
	# lang „4 Fähigkeitenpunkte frei“ oder, wenn neben der Herzwaage zu wenig Platz ist, kurz „4 Punkte frei“ (4.7)
	var schild: String = G.hud.punkt_btn.text
	check("freie Punkte: goldenes Schild über der Leiste („%s“, sichtbar: %s)" % [schild.strip_edges(), G.hud.punkt_btn.visible],
		G.hud.punkt_btn.visible and (("%d Fähigkeitenpunkt" % Spiel.tree_points()) in schild or ("%d Punkt" % Spiel.tree_points()) in schild) and Spiel.tree_points() >= 4)
	check("freie Punkte: Goldsiegel mit der Zahl am Erfahrungsbalken (%d)" % G.hud.erfahrung.punkte, G.hud.punkt_siegel.visible and G.hud.erfahrung.punkte == Spiel.tree_points()
		and G.hud.punkt_siegel.get_parent() == G.hud.erfahrung and G.hud.erfahrung.zahlen_t > 0.0)
	G.hud.punkt_bis = 0   # sechs Sekunden später: das Schild geht, das Siegel bleibt
	await wait(0.15)
	check("freie Punkte: das Schild steht nur kurz nach dem Aufstieg, das Siegel bleibt", not G.hud.punkt_btn.visible and G.hud.punkt_siegel.visible)
	check("auf Stufe 5: Eid neben dem Strahl ist lernbar, zum Blick des Udjat fehlt noch der Weg", G.hud.skill_ui["oath"].stand == "lernbar" and G.hud.skill_ui["udjat"].stand == "weg"
		and G.hud.skill_ui["udjat"].lock.text == "Weg fehlt" and Klassen.unlock_lvl("ermittler", "udjat") == 5)
	Spiel.auto_lernen()
	await wait(0.2)
	check("alle gelernt: keine Sperre mehr auf der Leiste", G.hud.skill_ui["udjat"].stand == "" and G.hud.skill_ui["udjat"].lock.text == "" and G.hud.skill_ui["udjat"].platz.stand == "" and Spiel.gelernt("oath"))
	# zu wenig Kraft und Abklingzeit (4.7): nichts wird durchsichtig, die Zahlen bleiben lesbar
	var uw: Dictionary = G.hud.skill_ui["whirl"]
	h.en = 0.0
	h.cd["whirl"] = 3.4
	await wait(0.12)
	check("Leiste unten: zu wenig Kraft dunkelt das Zeichen ab, die Kosten stehen in rotem Ocker, nichts wird durchsichtig; Restzeit %d s" % uw.cd.sek,
		uw.icon.modulate.r < 0.6 and is_equal_approx(uw.icon.modulate.a, 1.0) and is_equal_approx(uw.panel.modulate.a, 1.0)
		and (uw.sub as Label).get_theme_color("font_color").is_equal_approx(Hud.OCKER) and uw.sub.text != "" and uw.cd.sek >= 3 and uw.cd.sek <= 4)
	h.cd["whirl"] = 0.0
	h.en = 100.0
	await wait(0.12)
	check("Leiste unten: mit Kraft steht das Zeichen wieder hell, die Kosten in der Farbe der Kraft", uw.icon.modulate == Color.WHITE and (uw.sub as Label).get_theme_color("font_color").is_equal_approx(uw.kfarbe) and uw.cd.sek == 0)
	shot("aufstieg")
	h.en = 100.0
	for k in [[KEY_1, "whirl"], [KEY_2, "dash"], [KEY_3, "oath"], [KEY_4, "udjat"]]:
		# Abwarten, bis die Figur wieder handeln darf (kein Hieb, keine Betäubung): sonst prüft der Test den Zufall
		var warte := 0.0
		while not h.can(k[1]) and warte < 3.0:
			await wait(0.1)
			warte += 0.1
		await key(k[0])
		check("Taste %s löst %s aus" % [OS.get_keycode_string(k[0]), h.SK[k[1]].name], h.cd[k[1]] > 0.0)
		await wait(0.7)
	var en0 := h.en
	mouse(vs * Vector2(0.6, 0.4), MOUSE_BUTTON_RIGHT, true)
	await wait(0.1)
	mouse(vs * Vector2(0.6, 0.4), MOUSE_BUTTON_RIGHT, false)
	check("rechte Maustaste: Strahl des Re", h.en < en0)
	h.hp = 50.0
	await wait(0.5)
	await key(KEY_Q)
	check("Q trinkt Rotbier", h.hp > 60.0 and h.pots == 3)
	await key(KEY_F)
	check("F zeigt die Bildrate", G.hud.l_fps.visible)
	# die Grafik-Automatik kann auf diesem Prüfrechner schon vorher gegriffen haben: von „Hoch“ aus prüfen
	G.auto_low_done = true
	G.set_low(false, true)
	await key(KEY_G)
	check("G schaltet auf niedrige Grafik", G.low_gfx and not h.lantern.shadow_enabled and not G.moon.shadow_enabled)
	await key(KEY_G)
	check("G schaltet zurück", not G.low_gfx and (G.moon.shadow_enabled or h.lantern.shadow_enabled))   # ein Licht mit Schatten (bildrate.gd)
	check("Musik der ersten Stunde läuft (Thema des ersten Aktes, Grund und Melodie)", G.sfx.satz == "mus_a1" and G.sfx.schicht_spielt("grund") and G.sfx.lage_name in ["erkunden", "spannung", "kampf", "stille"])
	await key(KEY_M)
	check("M schaltet den Ton aus", G.sfx.muted)
	await key(KEY_M)
	# Angriff mit der Maus auf einen Gegner (mit Treffer-Stillstand)
	# Beute, Tasche, Anlegen, Aufwerten
	var opfer: Foe = G.foes.filter(func(f): return f.kind != "boss")[1]
	var xp0 := Spiel.xp + Spiel.lvl * 100000.0
	opfer.hit(99999.0, h.global_position)
	await wait(0.6)
	check("ein besiegter Gegner gibt Erfahrung", Spiel.xp + Spiel.lvl * 100000.0 > xp0)
	G.drop_item(h.global_position, Spiel.new_item(1, 2, {"slot": "ring"}), h.global_position + Vector3(0.5, 0, 0))
	G.drop("shard", h.global_position, 5, "", h.global_position + Vector3(0, 0, 0.5))
	G.drop("mat", h.global_position, 20, "staub", h.global_position + Vector3(-0.5, 0, 0))
	var sh0 := Spiel.shards
	# warten, bis bei der Figur nichts mehr liegt (höchstens fünf Sekunden): Der eben besiegte Gegner lässt je nach Karte
	# selbst noch etwas fallen, das einen Augenblick später landet; eine feste Wartezeit schwankte von Lauf zu Lauf
	var liegt: Array = []
	for i in 25:
		await wait(0.2)
		liegt = G.loot.filter(func(b): return is_instance_valid(b) and Vector2(b.global_position.x - h.global_position.x, b.global_position.z - h.global_position.z).length() < 1.2)
		if liegt.is_empty() and Spiel.shards >= sh0 + 5 and i >= 4:
			break
	check("Beute wird beim Darüberstehen aufgehoben (Scherben %d -> %d, bei der Figur liegen noch %d: %s)" % [sh0, Spiel.shards, liegt.size(), ", ".join(liegt.map(func(b): return str(b.kind)))], Spiel.shards >= sh0 + 5 and liegt.is_empty())
	check("ein Ring für den leeren Platz wird direkt angelegt", Spiel.eq.has("ring"))
	var ring: Dictionary = Spiel.eq.ring
	Spiel.bag.append(Spiel.new_item(1, 1, {"slot": "ruestung"}))
	await key(KEY_I)
	await wait(0.3)
	check("I öffnet die Tasche, Spiel steht", G.hud.bag_open and get_tree().paused and G.hud.overlay != null)
	shot("tasche")
	Spiel.equip(Spiel.bag.size() - 1)
	h.apply_stats()
	check("Anlegen einer Rüstung erhöht die Rüstung", Spiel.S.armor > 0)
	var st0: int = Spiel.mats.staub
	Spiel.shards = 200
	check("Aufwerten kostet Fayencestaub und eine Gebühr in Scherben", Spiel.upgrade(ring) and int(ring.up) == 1 and Spiel.mats.staub == st0 - 3 and Spiel.shards == 194)
	# Werkstatt des Ptah (3.0): Gebühr in Scherben, Neu-Fassen mit Auswahl; in der Tasche gibt es beides nicht mehr
	Spiel.shards = 200
	Spiel.mats.staub = 20
	var wsh := Spiel.shards
	var aff0: String = ring.aff.keys()[0] if ring.aff.size() > 0 else ""
	var wopts := Spiel.reroll_angebot(ring) if aff0 != "" else []
	check("Neu fassen: Gebühr vorab, zwei Fassungen zur Wahl", aff0 == "" or (wopts.size() == 2 and Spiel.shards == wsh - Daten.reroll_fee(ring) and ring.aff.has(aff0)))
	if not wopts.is_empty():
		Spiel.reroll_setzen(ring, aff0, wopts[0])
		check("Neu fassen: die gewählte Eigenschaft ersetzt die alte", ring.aff.has(wopts[0].k) and not ring.aff.has(aff0))
	check("Werkstatt des Ptah steht in der Stunde, nahe am Eingang", not G.orte.werk.is_empty() and G.orte.werk.pos.distance_to(G.start_pos) < 30.0)
	var tb: Tasche = G.hud.overlay.find_children("*", "Tasche", true, false)[0]
	tb.sel = {"eq": "ring"}
	tb.render()
	await wait(0.1)
	var knoepfe := tb.find_children("*", "Button", true, false).map(func(b): return b.text)
	check("Tasche: kein Aufwerten, kein Neu-Fassen mehr", not knoepfe.any(func(t): return "Aufwerten" in t or "neu fassen" in t))
	G.hud.close_bag()
	G.hud.show_werkstatt()
	await wait(0.2)
	tb = G.hud.overlay.find_children("*", "Tasche", true, false)[0]
	tb.sel = {"eq": "ring"}
	tb.render()
	await wait(0.1)
	knoepfe = tb.find_children("*", "Button", true, false).map(func(b): return b.text)
	check("Werkstatt: Aufwerten mit Gebühr, Neu-Fassen, Fundkiste", knoepfe.any(func(t): return "Aufwerten" in t and "Scherben" in t) and knoepfe.any(func(t): return "Fundkiste" in t))
	shot("werkstatt")
	G.hud.close_bag()
	get_tree().paused = true
	G.hud.show_bag()
	await wait(0.2)
	await key(KEY_I)
	await wait(0.3)
	check("I schließt die Tasche, Spiel läuft", not G.hud.bag_open and not get_tree().paused and G.hud.overlay == null)
	await key(KEY_I)
	await wait(0.3)
	await key(KEY_ESCAPE)
	await wait(0.3)
	check("Esc schließt die Tasche", not G.hud.bag_open and not get_tree().paused and G.hud.overlay == null)
	# Truhe: öffnet sich bei Berührung, „Alles nehmen“ (E)
	var ch: Dictionary = G.chests[0]
	var bag0 := Spiel.bag.size() + Spiel.eq.size()
	var sh_truhe := Spiel.shards   # seit 4.4 (B2) haben kleine Truhen oft kein Teil, aber immer Scherben
	h.global_position = ch.pos + Vector3(1.4, 0, 0)
	await wait(0.6)
	check("Truhe öffnet sich bei Berührung und zeigt den Fund", ch.open and G.hud.overlay != null and get_tree().paused)
	shot("truhe")
	await key(KEY_E)
	await wait(0.4)
	check("„Alles nehmen“ legt den Fund in die Tasche", (Spiel.bag.size() + Spiel.eq.size() > bag0 or Spiel.shards > sh_truhe) and not get_tree().paused)
	check("Spielstand liegt vor und enthält die Ausrüstung", FileAccess.file_exists(Spiel.DATEI) and FileAccess.get_file_as_string(Spiel.DATEI).contains(String(ring.name)))
	# Fassung 2.0: Feuerschale, Schrein, Seelenkrüge, Figur der Stunde, Fundstück, Herzwaage
	var O: Orte = G.orte
	var site := func(kind: String, n := 0) -> Dictionary:
		var l: Array = O.sites.filter(func(s): return s.kind == kind)
		return l[n] if n < l.size() else {}
	Spiel.herz = 0.0
	Spiel.neben = {}
	O.auto = true
	O.helfer_talked = true   # der Mensch am Eingang spricht erst in seinem eigenen Abschnitt
	var fs: Dictionary = site.call("feuer")
	var lights: int = G.torches.size()
	h.global_position = fs.pos + Vector3(1.3, 0, 0)
	await wait(0.5)
	check("Feuerschale entzündet sich bei Berührung, das Herz wird leichter", fs.done and G.torches.size() == lights + 1 and Spiel.herz > 0.0)
	# gemalte Bilder (zierwelt.gd): ohne die Dateien wie früher, mit ihnen Glut über der Schale und Zeichen am Boden
	var glut_da: bool = fs.vis.n.find_children("*", "CPUParticles3D", true, false).size() > 0
	check("Feuerschale: Glut aus dem Effektbild genau dann, wenn es vorliegt", glut_da == Zierwelt.fx_da("glut"))
	check("Arena: Bodenzeichen des Hüters (%s) genau dann, wenn es gemalt ist" % Zierwelt.hueter_zeichen(1),
		(G.arena_zeichen != null) == Zierwelt.zeichen_da(Zierwelt.hueter_zeichen(1)) and (G.arena_zeichen == null or G.arena_zeichen.material_override is ShaderMaterial))
	var vor_kinder: int = G.get_child_count()
	G.zeichen_fx(h.global_position, 3.0, Color(1.0, 0.85, 0.3), "waage")
	check("Zauberkreis: Zeichen oder Ring entsteht", G.get_child_count() == vor_kinder + 1)
	check("Hüter 9 bis 12: eigenes Bild, sonst das geliehene (%s)" % Stunden.def(9).boss.get("bild", ""),
		Stunden.def(9).boss.get("bild", "") == ("h09" if ResourceLoader.exists("res://ui/hueter/h09.webp") else "h01")
		and Stunden.def(12).boss.get("bild", "") == ("h12" if ResourceLoader.exists("res://ui/hueter/h12.webp") else "h05"))
	check("Porträts der Geschichte: Nebet, Haremhab und der Ba stehen als Ersatz in den Sequenzen",
		"portrait:P25" in Szenen.baue("auftakt").einstellungen[1].ersatz and "portrait:P26" in Szenen.baue("h07_nach").einstellungen[0].ersatz
		and "portrait:P27" in Szenen.baue("mitte").einstellungen[1].ersatz)
	var sr: Dictionary = site.call("schrein")
	h.global_position = sr.pos + Vector3(1.4, 0, 0)
	await wait(0.5)
	check("Schrein gibt den Segen der Gottheit (%s)" % sr.gott.name, sr.done and O.buffs.has(sr.gott.id) and Spiel.segen.has(sr.gott.id))
	var k1: Dictionary = site.call("krug", 0)
	var hz := Spiel.herz
	h.global_position = k1.pos + Vector3(1.3, 0, 0)
	await wait(0.5)
	check("Seelenkrug fragt, was geschehen soll", G.hud.overlay != null and get_tree().paused and G.hud.dialog_opts.size() == 3)
	shot("krug")
	await key(KEY_1)
	await wait(0.3)
	check("Taste 1 lässt das Herz frei: leichter", k1.done and Spiel.herz > hz and not get_tree().paused)
	var k2: Dictionary = site.call("krug", 1)
	hz = Spiel.herz
	var nl: int = G.loot.size()
	var sh1: int = Spiel.shards
	h.global_position = k2.pos + Vector3(1.3, 0, 0)
	await wait(0.5)
	await key(KEY_2)
	await wait(0.3)
	check("Taste 2 plündert den Krug: schwerer, Beute fällt", k2.done and Spiel.herz < hz and (G.loot.size() > nl or Spiel.shards > sh1))
	var k3: Dictionary = site.call("krug", 2)
	h.global_position = k3.pos + Vector3(1.3, 0, 0)
	await wait(0.5)
	await key(KEY_ESCAPE)
	await wait(0.3)
	check("Esc lässt den Krug stehen", not k3.done and not get_tree().paused and G.hud.overlay == null)
	h.global_position = O.npc.pos + Vector3(2.0, 0, 0)
	await wait(0.5)
	check("die Figur der Stunde spricht dich an (%s)" % O.G.wer, G.hud.overlay != null and get_tree().paused and G.hud.dialog_opts.size() == 3)
	shot("gespraech")
	await key(KEY_1)
	await wait(0.3)
	check("eine Frage führt zur Antwort, die andere Frage bleibt", G.hud.overlay != null and G.hud.dialog_opts.size() == 2)
	await key(KEY_ESCAPE)
	await wait(0.3)
	check("nach dem Gespräch steht der Auftrag im Questbuch", O.talked and not get_tree().paused and O.quest("relikt").text == O.G.auftrag)
	var rl: Dictionary = site.call("relikt")
	var boss_hp: float = G.boss.hp
	hz = Spiel.herz
	h.global_position = rl.pos + Vector3(1.3, 0, 0)
	await wait(0.5)
	check("das Fundstück stellt vor die Wahl", G.hud.overlay != null and G.hud.dialog_opts.size() == 3)
	shot("fundstueck")
	await key(KEY_1)
	await wait(0.3)
	check("nach der Entscheidung steht, was sie bewirkt", G.hud.overlay != null and G.hud.dialog_opts.size() == 1 and rl.done)
	await key(KEY_E)
	await wait(0.3)
	check("Entscheidung für Maat: Herz leichter, Hüter geschwächt, gemerkt", Spiel.herz > hz and G.boss.hp < boss_hp and Spiel.wahl.get("1", "") == "maat" and not get_tree().paused)
	# 4.6.5: wer die Stunde wiederholt, steht zu seiner Wahl; in der zweiten Nacht ist dieselbe Stunde eine neue Wahl
	check("Waage: dieselbe gespielte Stunde wiegt kein zweites Mal", O._frueher_gewogen() == "maat")
	var fall0: int = Spiel.fall
	Spiel.fall += Stunden.HOURS
	check("Waage: in der zweiten Nacht ist dieselbe Stunde eine neue Wahl", O._frueher_gewogen() == "")
	Spiel.fall = fall0
	# Leute und ihre Sorgen: der Hirte und seine drei Schafe
	O.helfer_talked = false
	h.global_position = O.helfer.pos + Vector3(2.0, 0, 0)
	await wait(0.8)
	# 4.8.1: wer um etwas bittet, spricht einen nicht mehr von selbst an; sein Schild nennt die Taste
	check("wer um etwas bittet, wartet, bis man ihn anspricht (Schild „%s“)" % O.helfer.label2.text,
		G.hud.overlay == null and not get_tree().paused and O.helfer.label.visible and O.helfer.label2.visible and "Taste E" in O.helfer.label2.text)
	await key(KEY_E)
	await wait(0.3)
	check("ein Mensch am Eingang bittet um Hilfe (%s, %s)" % [O.L.wer, O.L.was], G.hud.overlay != null and get_tree().paused and G.hud.dialog_opts.size() == 1)
	shot("hirte")
	await key(KEY_E)
	await wait(0.3)
	check("danach steht die Suche im Questbuch", O.helfer_talked and not get_tree().paused and "0 von 3" in O.quest("leute").text)
	hz = Spiel.herz
	for i in 3:
		var su: Dictionary = site.call("such", i)
		h.global_position = su.pos + Vector3(1.2, 0, 0)
		await wait(0.5)
	check("alle drei gefunden: Aufgabe erledigt, Herz leichter", O.quest("leute").done and O.count("such", true) == 3 and Spiel.herz > hz)
	nl = G.loot.size()
	sh1 = Spiel.shards
	var bag1: int = Spiel.bag.size() + Spiel.eq.size()
	h.global_position = O.helfer.pos + Vector3(2.0, 0, 0)
	await wait(0.4)
	await key(KEY_E)
	await wait(0.4)
	check("E beim Menschen: Dank im Gespräch", G.hud.overlay != null and G.hud.dialog_opts.size() == 1)
	await key(KEY_E)
	await wait(0.3)
	check("zum Dank gibt es Lohn", O.helfer_paid and (G.loot.size() > nl or Spiel.shards > sh1 or Spiel.bag.size() + Spiel.eq.size() > bag1) and not get_tree().paused)
	Spiel.herz = 30.0
	Spiel.calc()
	var cone: float = Spiel.S.cone
	Spiel.herz = -30.0
	Spiel.calc()
	check("leichtes Herz: Laterne weiter · schweres Herz: mehr Schaden und Scherben", cone > 1.0 and Spiel.S.shard > 1.0 and Spiel.S.cone == 1.0)
	Spiel.herz = 0.0
	Spiel.calc()
	O.auto = false
	h.global_position = G.start_pos
	var foe: Foe = G.foes.filter(func(f): return f.kind != "boss" and f.K.ai != "swarm")[0]
	h.global_position = frei_neben(G, foe.global_position, 2.6)
	G.cam_pos = h.global_position
	await wait(0.6)
	var sp: Vector2 = G.cam.unproject_position(foe.global_position + Vector3(0, 1.0, 0))
	mouse(sp, MOUSE_BUTTON_LEFT, true)
	# wie ein Mensch: der Zeiger folgt dem Gegner (seit 4.0 kreisen Nahkämpfer ein und bleiben nicht stehen)
	for i in 25:
		await wait(0.1)
		if foe.state != Foe.St.DEAD:
			sp = G.cam.unproject_position(foe.global_position + Vector3(0, 1.0, 0))
			mouse(sp)
	mouse(sp, MOUSE_BUTTON_LEFT, false)
	check("Klick auf Gegner schlägt zu (Leben %d von %d)" % [int(foe.hp), int(foe.max_hp)], foe.hp < foe.max_hp)
	await wait(0.25)   # der Trefferstopp dauert 0,07 s und darf beim Prüfen vorbei sein
	# Handy: ein Fingertipp, der im selben Bild losgelassen wird, muss trotzdem treffen
	G.touch = true
	# ein unverletzter Gegner, der stillhält und frei zu sehen ist (der vorige kann schon gefallen sein; Schwärme huschen weg).
	# Bis zu drei Versuche: Auf zufälligen Karten steht der Erste manchmal an einer Mauer.
	var kandidaten: Array = G.foes.filter(func(f): return f.kind != "boss" and f != foe and f.state != Foe.St.DEAD and f.hp >= f.max_hp and f.K.ai != "swarm")
	if kandidaten.is_empty():
		# auf dieser Karte steht kein passender Gegner mehr: einen eigenen hinstellen
		var neu: Foe = G._spawn("lance", h.global_position + Vector3(3.0, 0, 0.5), 96)
		await wait(0.3)
		kandidaten = [neu]
	var ziel: Foe = kandidaten[0]
	var hp_vor := ziel.hp
	for versuch in mini(3, kandidaten.size()):
		ziel = kandidaten[versuch]
		hp_vor = ziel.hp
		h.global_position = frei_neben(G, ziel.global_position, 2.6)
		G.cam_pos = h.global_position
		await wait(0.6)
		var tp: Vector2 = G.cam.unproject_position(ziel.global_position + Vector3(0, 1.0, 0))
		mouse(tp, MOUSE_BUTTON_LEFT, true)
		mouse(tp, MOUSE_BUTTON_LEFT, false)
		await wait(1.0)
		if ziel.hp < hp_vor:
			break
	G.touch = false
	check("Handy: kurzer Fingertipp auf einen Gegner schlägt zu", ziel.hp < hp_vor)
	# die Figur greift von selbst weiter an, darum kann gerade ein neuer Trefferstopp laufen: kurz darauf muss er vorbei sein
	var ts_ok := false
	for i in 10:
		if is_equal_approx(Engine.time_scale, 1.0):
			ts_ok = true
			break
		await wait(0.03)
	check("Zeit läuft nach dem Treffer normal weiter", ts_ok)
	shot("angriff")
	# Niederlage und Rückkehr
	h.pots = 0
	h.inv = 0.0
	h.hp = 3.0
	# ein Gegner, der den Auto-Angriff der Figur überlebt, steht direkt daneben und ist wach
	var cand: Array = G.foes.filter(func(f): return f.kind != "boss" and f.state != Foe.St.DEAD and f.K.ai == "melee" and not f.hidden)
	if cand.is_empty():
		cand = G.foes.filter(func(f): return f.kind != "boss" and f.state != Foe.St.DEAD)
	var killer: Foe = cand[0]
	killer.max_hp = 1e6
	killer.hp = 1e6
	h.global_position = frei_neben(G, killer.global_position, 1.6)
	G.cam_pos = h.global_position
	G.wake_pack(killer.pack)
	var gewartet := 0.0   # in Spielzeit: auf dem Bau-Server läuft das Spiel langsamer als die Uhr (großzügig)
	while not h.dead and gewartet < 70.0:
		h.inv = 0.0
		h.hp = minf(h.hp, 3.0)   # ein Stufenaufstieg durch den Auto-Angriff heilt sonst
		await wait(0.2)
		gewartet += 0.2
	check("die Figur kann fallen (nach %d s: Gegner %s, Zustand %s, Abstand %.1f m, Leben %.1f, Figur geschützt %.2f, gesperrt %.2f)" % [int(gewartet), killer.K.get("name", "?"), str(killer.state), killer.global_position.distance_to(h.global_position), h.hp, h.inv, h.busy], h.dead)
	await wait(2.6)
	check("Fenster nach der Niederlage erscheint", G.hud.overlay != null and get_tree().paused)
	shot("niederlage")
	await key(KEY_E)
	await wait(0.5)
	var awake: int = G.foes.filter(func(f): return f.state == Foe.St.FIGHT or f.state == Foe.St.WAKING).size()
	# seit 3.4: am Eingang oder an einer entzündeten Feuerschale, an der kein Gegner wartet
	var an_schale: bool = O.sites.any(func(s): return s.kind == "feuer" and s.done and s.pos.distance_to(h.global_position) < 2.5)
	check("Rückkehr: Figur lebt, steht am Eingang oder an einer entzündeten Feuerschale, Spiel läuft", not h.dead and h.hp == h.max_hp and not get_tree().paused and (h.global_position.distance_to(G.start_pos) < 1.0 or an_schale) and h.global_position.distance_to(G.rueck_pos) < 1.0)
	check("Rückkehr: kein Gegner ist mehr wach (%d)" % awake, awake == 0)
	await wait(2.0)
	check("zwei Sekunden später greift am Start niemand an", h.hp == h.max_hp)
	shot("rueckkehr")
	# Hüter fällen, Pforte, „Noch bleiben“, dann durchgehen mit Mausklick, Ende, Neustart
	var lag_schon: Array = G.loot.duplicate()
	var hueter_pos: Vector3 = G.boss.global_position
	G.boss.hit(99999.0, h.global_position)
	# nur, was aus ihm springt (mit ihm fallen auch andere, die ihre eigene Beute lassen)
	var beute: Array = G.loot.filter(func(b): return not lag_schon.has(b) and b.von.distance_to(hueter_pos) < 0.1)
	await wait(3.6)
	check("Pforte steht", G.gate != null)
	# 4.8.1: die Beute des Hüters liegt vor den Stufen der Pforte, auf freiem Boden, nicht darin oder dahinter
	var tor: Vector3 = G.gate.global_position
	var tor_v: Vector3 = G.pforte_vorn(tor)
	var schlecht: Array = []
	for b in beute:
		if not is_instance_valid(b):
			continue   # schon aufgehoben
		var bd: Vector3 = b.global_position - tor
		if bd.dot(tor_v) < 2.6 or bd.length() > 11.0 or G.astar.is_point_solid(G._sub(b.global_position)):
			schlecht.append("%s %s" % [b.kind, bd])
	var teile: Array = beute.filter(func(b): return is_instance_valid(b) and b.kind == "item")
	var eng := 99.0
	for i in teile.size():
		for j in i:
			eng = minf(eng, teile[i].global_position.distance_to(teile[j].global_position))
	check("Hüterbeute: %d Stücke liegen frei vor der Pforte, die Schilder mit Platz (daneben: %s)" % [beute.size(), schlecht], beute.size() >= 4 and schlecht.is_empty() and eng > 1.2)
	check("nach dem Hüter wieder die Musik der Stunde", G.sfx.satz == "mus_a1")
	check("an der Pforte: Hüter-Aufgabe erledigt", G.orte.quest("hueter").done or G.gate != null)
	h.global_position = G.gate.global_position + Vector3(0.5, 0, 1.0)
	await wait(0.8)
	check("Pforte fragt", G.hud.overlay != null and get_tree().paused)
	shot("pforte")
	await key(KEY_ESCAPE)
	await wait(0.4)
	check("Esc: noch bleiben, Spiel läuft weiter", G.hud.overlay == null and not get_tree().paused)
	await wait(0.8)
	check("die Pforte fragt nicht sofort wieder", G.hud.overlay == null)
	h.global_position = G.gate.global_position + Vector3(9, 0, 9)
	await wait(0.5)
	h.global_position = G.gate.global_position + Vector3(0.5, 0, 1.0)
	await wait(0.8)
	check("nach dem Weggehen fragt sie wieder", G.hud.overlay != null)
	var b: Button = G.hud.primary_btn
	var c := b.get_global_rect().get_center()
	mouse(c, MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	mouse(c, MOUSE_BUTTON_LEFT, false)
	await wait(2.5)
	var G2 := g()
	check("Mausklick auf „Durch die Pforte gehen“ führt in die zweite Stunde", G2 != null and G2 != G and Spiel.fall == 2 and Spiel.max_fall >= 2)
	check("die zweite Stunde ist ein Dungeon mit eigener Karte", G2 != null and G2.karte.indoor and G2.karte.kind == "ruin" and G2.hdef.name == "Die Felder von Wernes")
	check("Kapiteltafel der zweiten Stunde steht", G2 != null and not G2.started and G2.hud.overlay != null)
	shot("stunde2")
	await key(KEY_ENTER)
	await wait(1.0)
	check("Eintreten startet die zweite Stunde", G2.started and not get_tree().paused and G2.foes.size() > 10 and G2.chests.size() > 0)
	check("Hüter der zweiten Stunde ist die Mutter der Häute", G2.boss.K.name == "Die Mutter der Häute")
	check("Schrein des Thot steht auch in der zweiten Stunde (Dungeon)", not G2.orte.thot.is_empty())
	var fries_n := 0
	for n in G2.get_children():
		if n is MeshInstance3D and n.material_override != null and n.material_override == Zierwelt.cache.get("fries_lotos"):
			fries_n += 1
	check("Friese an den Mauern der Felder (%d Abschnitte) genau dann, wenn das Band gemalt ist" % fries_n, (fries_n > 0) == Zierwelt.fries_da("lotos"))
	G2.go_hour(1)
	await wait(2.5)
	var G3 := g()
	check("Stundenwahl: zurück in die erste Stunde (Freiland)", G3 != null and G3 != G2 and Spiel.fall == 1 and Spiel.max_fall == 2 and not G3.karte.indoor)
	# Champions verschwinden ganz: Ring und Name blieben früher stehen, wenn ein Irrender Ba oder Skorpion fiel
	if get_tree().paused:
		await key(KEY_E)   # die Stunde betreten: auf der Tafel steht das Spiel, dort laufen keine Animationen
		await wait(0.6)
	for art in ["wisp", "skorp", "guard"]:
		var champ: Foe = G3._spawn(art, G3.hero.global_position + Vector3(30, 0, 30), 97, "zaeh")
		champ.die()
		await wait(0.8)
		# 4.1: dazu Krone, Aura, Licht und was die Eigenschaften zeigen; alles muss mit ihm verschwinden
		check("Champion (%s, %s) besiegt: Aura, Krone und Name sind weg" % [art, ", ".join(champ.affixe)], champ.elite_teile.size() >= 3 and not champ.affixe.is_empty() and champ.elite_teile.all(func(n): return not is_instance_valid(n) or not n.visible))
	# Tuch der Gewogenen: erst nach dem Urteil der fünften Stunde (sechste Stunde erreicht)
	var mf := Spiel.max_fall
	Spiel.max_fall = 5
	var vorher := Geschichte.hat_tuch()
	Spiel.max_fall = 6
	check("Tuch der Gewogenen erst ab der sechsten Stunde", not vorher and Geschichte.hat_tuch() and Geschichte.urteil(5).contains("Tuch"))
	Spiel.max_fall = mf
	# Ende „In der Schwebe“: das Ruder am Ufer folgt der Entscheidung der ersten Stunde
	var w0: Variant = Spiel.wahl.get("1")
	var hz0 := Spiel.herz
	Spiel.herz = 0.0
	Spiel.wahl["1"] = "maat"
	var ende_maat := Geschichte.urteil(12)
	Spiel.wahl["1"] = "isfet"
	var ende_isfet := Geschichte.urteil(12)
	check("Ende „In der Schwebe“: Ruder aus Zedernholz nur, wenn es aufgehoben wurde", ende_maat.contains("Du kennst es") and not ende_maat.contains("verbrannt") and ende_isfet.contains("verbrannt") and not ende_isfet.contains("Du kennst es"))
	if w0 == null:
		Spiel.wahl.erase("1")
	else:
		Spiel.wahl["1"] = w0
	Spiel.herz = hz0
	# Tuchfarbe: das festgehaltene Urteil gilt, auch wenn sich das Herz danach ändert
	var u0 := Spiel.urteil5
	var h0 := Spiel.herz
	Spiel.urteil5 = ""
	var frei := Geschichte.urteil_art(30.0) == "leicht" and Geschichte.urteil_art(-30.0) == "schwer" and Geschichte.urteil_art(0.0) == "schwebe"
	Spiel.urteil5 = "schwer"
	Spiel.herz = 40.0
	check("Tuchfarbe folgt dem Urteil der fünften Stunde", frei and Geschichte.urteil_art() == "schwer" and ResourceLoader.exists("res://models/chars/tuch_schwer.webp") and ResourceLoader.exists("res://models/chars/tuch_schwebe.webp"))
	Spiel.urteil5 = u0
	Spiel.herz = h0
	# Spielmenü (3.0): Esc hält an, Unterseiten, Esc zurück, Esc weiter
	if get_tree().paused:
		G3.hud._close()
		get_tree().paused = false
	await wait(0.3)
	await key(KEY_ESCAPE)
	await wait(0.3)
	check("Esc öffnet das Spielmenü, Spiel steht", G3.hud.menu_open and get_tree().paused)
	shot("menue")
	G3.hud.menue.geh("lexikon")
	await wait(0.2)
	var eintraege: Array = G3.hud.menue.find_children("*", "Label", true, false).map(func(l): return l.text)
	check("Lexikon erklärt Ba, Duat und Maat", eintraege.has("Ba") and eintraege.has("Duat") and eintraege.has("Maat"))
	shot("lexikon")
	await key(KEY_ESCAPE)
	await wait(0.2)
	check("Esc auf einer Unterseite führt zurück ins Menü", G3.hud.menu_open and G3.hud.menue.seite == "")
	# 4.7.2: Pflichthinweise, ohne die das Spiel nicht öffentlich stehen dürfte
	G3.hud.menue.geh("mitwirkende")
	await wait(0.2)
	var hinweise := " ".join(PackedStringArray(G3.hud.menue.find_children("*", "Label", true, false).map(func(l): return l.text)))
	check("Mitwirkende: Gomo Sounds, ElevenLabs, Schriften und der Lizenztext von Godot stehen da",
		["gomosounds.com", "ElevenLabs", "Almendra", "Permission is hereby granted", "FreeType"].all(func(t): return hinweise.contains(t)))
	G3.hud.menue.geh("einstellungen")
	await wait(0.2)
	shot("einstellungen")
	G3.hud.menue.geh("")
	await key(KEY_ESCAPE)
	await wait(0.3)
	check("Esc schließt das Menü, Spiel läuft", not G3.hud.menu_open and not get_tree().paused)
	# Begriffe werden beim ersten Auftauchen erklärt, danach nicht mehr
	Spiel.wissen.erase("lex_ba")
	var fn1: Array = Lexikon.neu_in(["Dein Ba flüstert etwas über die Barke."], 2)
	var fn2: Array = Lexikon.neu_in(["Dein Ba flüstert."], 2)
	check("Lexikon: Ba wird einmal erklärt (nicht in „Barke“ verwechselt), dann nicht wieder", fn1.any(func(e): return e.id == "ba") and not fn2.any(func(e): return e.id == "ba"))
	# wechselnde Texte: ein Stapel wiederholt sich erst, wenn alle Sätze dran waren
	Worte.stapel.erase("ba_frei")
	var gezogen := {}
	for i2 in Worte.T["ba_frei"].size():
		gezogen[Worte.zieh("ba_frei")] = 1
	check("wechselnde Texte: %d verschiedene Sätze hintereinander" % gezogen.size(), gezogen.size() == Worte.T["ba_frei"].size())
	# Der Ba ohne Namen (2.9): Stück finden, zurückbringen, er kehrt heim und flüstert den ersten Satz
	var BO: Orte = G3.orte
	if not BO.hat_namenlos():
		BO.namenlos(G3.hero.global_position + Vector3(20, 0, 0), G3.hero.global_position + Vector3(-20, 0, 0), 98)
	var bh := Spiel.ba_heim
	var herz0 := Spiel.herz
	BO._stueck_finden()
	var weichen := BO.traegt_kartusche()
	BO._heimkehr()
	await wait(8.0)
	check("Ba ohne Namen: Stück tragen, heimführen, Herz leichter (%s %s %s %s %s %s, Pause %s, Fenster %s)" % [weichen, Spiel.ba_heim == bh + 1, not BO.traegt_kartusche(), BO.quest("namenlos").get("done", "-"), Spiel.herz >= herz0, not BO.nl.n.visible, get_tree().paused, G3.hud.l_title.text if G3.hud.overlay and "l_title" in G3.hud else str(G3.hud.overlay != null)], weichen and Spiel.ba_heim == bh + 1 and not BO.traegt_kartusche() and BO.quest("namenlos").done and Spiel.herz >= herz0 and not BO.nl.n.visible)
	var reigen: Array = G3.foes.filter(func(f): return f.style == "reigen")
	check("Reigen: reine Irrlicht-Schwärme tanzen und tragen eine Lichtspur", reigen.is_empty() or reigen.all(func(f): return f.has_meta("spur")))
	# Schrein des Thot (3.3): steht in jeder Stunde, dort wird kostenlos umgelernt, danach öffnet sich der Baum
	check("Schrein des Thot steht in der ersten Stunde (Freiland)", not G3.orte.thot.is_empty())
	if not G3.orte.thot.is_empty():
		G3.hero.global_position = frei_neben(G3, G3.orte.thot.pos, 2.0)
		Spiel.auto_lernen()
		var sp_vor := Spiel.tree_spent()
		await wait(0.2)
		G3.orte.thot_reden()
		await wait(0.3)
		G3.hud.press_option(0)
		await wait(0.5)
		check("Thot: Umlernen gibt alle %d Punkte zurück und öffnet den Baum" % sp_vor, sp_vor > 0 and Spiel.tree_spent() == 0 and G3.hud.tree_open)
		if G3.hud.tree_open:
			G3.toggle_tree()
		await wait(0.3)
		Spiel.auto_lernen()
	# Gamepad (4.0): Stick läuft, B weicht aus, X wirkt Fähigkeit 1, Start öffnet das Menü, Zurück die große Karte
	await pad_achse(JOY_AXIS_LEFT_X, 1.0)
	var p_vor: Vector3 = G3.hero.global_position
	await wait(0.6)
	check("Gamepad: linker Stick läuft (%.1f m)" % p_vor.distance_to(G3.hero.global_position), p_vor.distance_to(G3.hero.global_position) > 1.0)
	await pad_achse(JOY_AXIS_LEFT_X, 0.0)
	await pad_knopf(JOY_BUTTON_B)
	check("Gamepad: B weicht aus", G3.hero.dodge_cd > 0.0)
	var id1: String = G3.hero.ORDER[0]
	G3.hero.cd[id1] = 0.0
	G3.hero.en = 100.0
	for i in 20:
		if G3.hero.dash_t <= 0.0:
			break
		await wait(0.05)   # das Ausweichen muss erst enden (unter Last dauert es ein paar Bilder länger)
	await pad_knopf(JOY_BUTTON_X)
	check("Gamepad: X wirkt die erste Fähigkeit (%s)" % id1, G3.hero.cd[id1] > 0.0)
	await wait(0.6)
	await pad_knopf(JOY_BUTTON_START)
	check("Gamepad: Start öffnet das Menü", G3.hud.menu_open)
	# B8: Menü, Einstellungen, Tasche, Gespräch, Truhe und Klassenwahl sind mit Steuerkreuz, A und B bedienbar
	var fo0 := get_viewport().gui_get_focus_owner()
	check("Gamepad: das Menü gibt einem Knopf den Fokus", fo0 is Button and G3.hud.menue.is_ancestor_of(fo0))
	check("Gamepad: der Fokusrand des Menüknopfs ist sichtbar (Goldrand, kein leerer Stil)", fo0 is Button and fo0.get_theme_stylebox("focus") is StyleBoxFlat and not (fo0.get_theme_stylebox("focus") as StyleBoxFlat).draw_center)
	await pad_knopf(JOY_BUTTON_DPAD_DOWN)
	check("Gamepad: Steuerkreuz unten bewegt den Fokus", get_viewport().gui_get_focus_owner() != fo0 and G3.hud.menue.is_ancestor_of(get_viewport().gui_get_focus_owner()))
	for i in 10:   # bis zum Knopf „Einstellungen“ (die Zahl der Knöpfe davor ändert sich mit dem Menü)
		var fo_e := get_viewport().gui_get_focus_owner()
		if fo_e is Button and "Einstellungen" in (fo_e as Button).text:
			break
		await pad_knopf(JOY_BUTTON_DPAD_DOWN)
	await pad_knopf(JOY_BUTTON_A)
	check("Gamepad: A öffnet die Einstellungen", G3.hud.menue.seite == "einstellungen")
	var regler: Array = G3.hud.menue.find_children("*", "HSlider", true, false)
	check("Einstellungen: Regler für gesamt, Musik, Geräusche und Stimmen", regler.size() == 4)
	var bus_db := func(n: String) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(n))
	var bm0: float = bus_db.call("Musik")
	var bs0: float = bus_db.call("Stimmen")
	var bw0 := AudioServer.get_bus_volume_db(0)
	for i in 12:   # bis zum Geräusche-Regler (Ton-Schalter, gesamt, Musik, Geräusche; davor stehen je nach Fassung weitere Zeilen)
		var fo_r := get_viewport().gui_get_focus_owner()
		if fo_r is HSlider and regler.find(fo_r) == 2:
			break
		await pad_knopf(JOY_BUTTON_DPAD_DOWN)
	var fr := get_viewport().gui_get_focus_owner()
	check("Gamepad: Fokus liegt auf dem Geräusche-Regler", fr is HSlider and regler.find(fr) == 2)
	await pad_knopf(JOY_BUTTON_DPAD_LEFT)
	check("Gamepad: Steuerkreuz links stellt den Geräusche-Regler (%.2f)" % float(Spiel.einst.gera), float(Spiel.einst.gera) < 1.0 and float(Spiel.einst.musik) == 1.0 and float(Spiel.einst.stimme) == 1.0)
	check("Geräusche-Regler ändert nur den Geräusche-Bus", bus_db.call("Geraeusche") < -0.1 and is_equal_approx(bus_db.call("Musik"), bm0) and is_equal_approx(bus_db.call("Stimmen"), bs0) and is_equal_approx(AudioServer.get_bus_volume_db(0), bw0))
	Spiel.einst["musik"] = 0.5
	G3.sfx.einst_anwenden()
	check("Musik-Regler stellt nur den Musik-Bus", bus_db.call("Musik") < -5.0 and bus_db.call("Geraeusche") > -2.0 * 3.0 and is_equal_approx(bus_db.call("Stimmen"), bs0))
	check("Geräusche, Musik und Stimmen liegen auf eigenen Bussen", G3.sfx.pool[0].bus == "Geraeusche" and G3.sfx.pool3[0].bus == "Geraeusche" and G3.sfx.voice.bus == "Stimmen" and AudioServer.get_bus_index("Musik") > 0)
	Spiel.einst["musik"] = 1.0
	Spiel.einst["gera"] = 1.0
	G3.sfx.einst_anwenden()
	Spiel.einst_speichern()
	await pad_knopf(JOY_BUTTON_B)
	check("Gamepad: B geht von den Einstellungen zurück ins Menü", G3.hud.menu_open and G3.hud.menue.seite == "")
	await pad_knopf(JOY_BUTTON_B)
	check("Gamepad: B schließt das Menü", not G3.hud.menu_open and not get_tree().paused)
	await pad_knopf(JOY_BUTTON_DPAD_DOWN)
	check("Gamepad: Steuerkreuz unten öffnet die Tasche, ein Feld hat den Fokus", G3.hud.bag_open and get_viewport().gui_get_focus_owner() is Button and G3.hud.overlay.is_ancestor_of(get_viewport().gui_get_focus_owner()))
	var fk0: int = G3.hud.fokus_index(G3.hud.overlay)
	await pad_knopf(JOY_BUTTON_DPAD_DOWN)
	check("Gamepad: in der Tasche bewegt das Steuerkreuz den Fokus, statt sie zu schließen", G3.hud.bag_open and G3.hud.fokus_index(G3.hud.overlay) != fk0)
	await pad_knopf(JOY_BUTTON_A)
	var tb3: Tasche = G3.hud.overlay.find_children("*", "Tasche", true, false)[0]
	check("Gamepad: A wählt das Feld, der Fokus bleibt nach dem Neuzeichnen im Fenster", not tb3.sel.is_empty() and get_viewport().gui_get_focus_owner() is Button and G3.hud.overlay.is_ancestor_of(get_viewport().gui_get_focus_owner()))
	await pad_knopf(JOY_BUTTON_B)
	check("Gamepad: B schließt die Tasche", not G3.hud.bag_open and not get_tree().paused)
	# Gespräch: Steuerkreuz wählt die Antwort, A nimmt sie
	var antwort := [-1]
	G3.hud.show_dialog("", "Probe", "", ["Text"], [["Erste", func(): antwort[0] = 0], ["Zweite", func(): antwort[0] = 1]])
	await wait(0.2)
	check("Gamepad: das Gespräch gibt der ersten Antwort den Fokus", get_viewport().gui_get_focus_owner() == G3.hud.antwort_btns[0])
	await pad_knopf(JOY_BUTTON_DPAD_DOWN)
	check("Gamepad: Steuerkreuz unten wählt die zweite Antwort", get_viewport().gui_get_focus_owner() == G3.hud.antwort_btns[1])
	await pad_knopf(JOY_BUTTON_A)
	check("Gamepad: A nimmt die Antwort mit dem Fokus", antwort[0] == 1 and G3.hud.overlay == null)
	# Truhe: A nimmt, Steuerkreuz rechts und A lässt liegen
	var truhe := [""]
	G3.hud.show_chest("Fund", "Probe", [], "", func(): truhe[0] = "nehmen", func(): truhe[0] = "liegen")
	await wait(0.2)
	await pad_knopf(JOY_BUTTON_DPAD_RIGHT)
	await pad_knopf(JOY_BUTTON_A)
	check("Gamepad: in der Truhe wählt das Steuerkreuz „Liegen lassen“, A bestätigt", truhe[0] == "liegen")
	G3.hud.show_chest("Fund", "Probe", [], "", func(): truhe[0] = "nehmen", func(): truhe[0] = "liegen")
	await wait(0.2)
	await pad_knopf(JOY_BUTTON_A)
	check("Gamepad: A in der Truhe nimmt den Fund", truhe[0] == "nehmen")
	# Klassenwahl auf dem Titel
	G3.hud.show_intro(true)
	await wait(0.3)
	G3.hud.fokus_setze(G3.hud.overlay, 0)
	await wait(0.1)
	var karte0 := get_viewport().gui_get_focus_owner()
	check("Gamepad: die Klassenkarten sind anwählbar, der Fokusrand ist ein Goldrand", karte0 is Button and (karte0.get_theme_stylebox("focus") as StyleBoxFlat) != null)
	await pad_knopf(JOY_BUTTON_DPAD_RIGHT)
	await pad_knopf(JOY_BUTTON_A)
	check("Gamepad: Steuerkreuz rechts und A wählen die zweite Klasse (%s)" % G3.hud.intro_cls, G3.hud.intro_cls == Klassen.ORDER[1])
	check("Gamepad: nach der Klassenwahl bleibt der Fokus auf der Karte", G3.hud.fokus_index(G3.hud.overlay) == 1)
	await pruef_titel(G3)
	G3.hud._close()
	get_tree().paused = false
	await pad_knopf(JOY_BUTTON_START)
	check("Gamepad: Start öffnet das Menü noch einmal", G3.hud.menu_open)
	await pad_knopf(JOY_BUTTON_START)
	check("Gamepad: Start schließt es wieder", not G3.hud.menu_open and not get_tree().paused)
	await pad_knopf(JOY_BUTTON_BACK)
	check("Gamepad: Zurück öffnet die große Karte", G3.hud.karte_open)
	await pad_knopf(JOY_BUTTON_B)
	check("Gamepad: B schließt sie", not G3.hud.karte_open and not get_tree().paused)
	G3.pad = false
	# Bewegungsgefühl: ein Krieger läuft aus 13 m auf die stehende Figur zu, dabei rutschen seine Füße kaum
	var hh: Hero = G3.hero
	var anlauf := Vector3(13, 0, 0)
	for i in 8:
		var r := Vector3(13, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
		if G3.walkable(hh.global_position, hh.global_position + r):
			anlauf = r
			break
	var krieger: Foe = G3._spawn("lance", hh.global_position + anlauf, 95)
	await wait(0.2)
	krieger.wake()
	await wait(0.5)
	var rk: Vector2 = await fussrutschen(krieger, 2.0)
	# vorher 6,2 m/s; der Rest kommt aus der Gehbewegung der Skelette selbst (schlurft auch beim besten Tempo)
	check("Gegner geht heran: die Füße rutschen kaum (%.2f m/s bei %.2f m/s)" % [rk.x, rk.y], rk.y > 1.0 and rk.x < 2.0)
	# Treffer-Zucken: kurz gekippt, danach wieder gerade
	krieger.hit(1.0, hh.global_position)
	await wait(0.06)
	# seit 4.2 federt vor allem der Oberkörper (Körperschicht), die ganze Figur kippt nur noch wenig
	var gekippt := absf(krieger.model.rotation.x) + absf(krieger.model.rotation.z) + (krieger.koerper.stoss.length() if krieger.koerper else 0.0)
	await wait(0.6)
	check("Treffer: der Gegner zuckt kurz (%.2f) und steht danach wieder gerade" % gekippt, gekippt > 0.05 and absf(krieger.model.rotation.x) + absf(krieger.model.rotation.z) < 0.001 and (krieger.koerper == null or krieger.koerper.stoss.length() < 0.03))
	# 3D-Physik (4.2): der Besiegte fällt als Gliederpuppe in Schlagrichtung, liegt danach still, die Körper sind fort
	var tief_vor: bool = G3.low_gfx
	G3.low_gfx = false
	var faelle0: int = Physik.gezaehlt.faelle
	var stand0 := krieger.global_position
	krieger.hit(krieger.hp + 1.0, krieger.global_position - anlauf.normalized(), 9.0)
	await wait(0.5)
	var sim := krieger.skel.get_node_or_null("Fall")
	var huefte := krieger.skel.global_transform * krieger.skel.get_bone_global_pose(krieger.skel.find_bone("hips"))
	check("Physik: der Besiegte fällt als Gliederpuppe (%d Körper, Becken %.2f m hoch)" % [sim.get_child_count() if sim else 0, huefte.origin.y - stand0.y], sim != null and sim.get_child_count() == Physik.GLIEDER.size() and Physik.gezaehlt.faelle >= faelle0 + 1)
	await wait(Physik.FALL_DAUER + 0.3)
	# auf einem langsamen Rechner (Bau-Server) läuft die Simulation später aus: bis zu vier Sekunden zugeben
	for i in 14:
		if krieger.skel.get_node_or_null("Fall") == null and Physik.faelle == 0 and not krieger.ap.active:
			break
		await wait(0.3)
	await wait(0.3)
	huefte = krieger.skel.global_transform * krieger.skel.get_bone_global_pose(krieger.skel.find_bone("hips"))
	check("Physik: danach liegt er still und die Körper sind fort (Becken %.2f m hoch, %.1f m weit)" % [huefte.origin.y - stand0.y, Vector2(huefte.origin.x - stand0.x, huefte.origin.z - stand0.z).length()], krieger.skel.get_node_or_null("Fall") == null and Physik.faelle == 0 and not krieger.ap.active and huefte.origin.y - stand0.y < 0.6)
	G3.foes.erase(krieger)
	krieger.queue_free()
	# Krüge und Kisten zerspringen in Scherben, die nach gut zwei Sekunden fort sind
	if not G3.breakables.is_empty():
		var br: Dictionary = G3.breakables[0]
		var sch0: int = Physik.gezaehlt.scherben
		G3.smash_around(br.pos, 0.2)
		await wait(0.3)
		check("Physik: der Krug zerspringt in Scherben (%d)" % Physik.scherben_n, Physik.scherben_n >= 6 and Physik.gezaehlt.scherben > sch0)
		await wait(2.6)
		check("Physik: die Scherben räumen sich auf", Physik.scherben_n == 0)
	G3.low_gfx = tief_vor
	# Schnittstellen für Hüter (4.2): gedimmte Laterne bleibt gedimmt, auch wenn die Werte neu berechnet werden
	var hl: Hero = G3.hero
	hl.laterne_dimmen(0.5, 0.05)
	await wait(0.2)
	hl.apply_stats()
	check("Laterne: gedimmt bleibt gedimmt (%.1f m)" % hl.lantern.omni_range, is_equal_approx(hl.lantern.omni_range, Hero.LATERNE_WEITE * Spiel.S.cone * 0.5))
	hl.laterne_dimmen(1.0, 0.01)
	await wait(0.1)
	# Lebendige Welt (3.2): Leute und Tiere sind da, ein Fundstück lässt sich aufheben, ein verlorenes Stück findet heim
	var LB: Leben = G3.leben
	check("Leben: Leute (%d) und Tiere (%d) sind unterwegs" % [LB.leute.size(), LB.tiere.size()], LB.leute.size() >= 2 and LB.tiere.size() >= 5)
	var offen: Array = LB.funde.filter(func(f): return not f.done and not f.has("fuer"))
	if not offen.is_empty():
		var sp0 := Spiel.shards
		G3.hero.global_position = offen[0].pos
		await wait(1.5)
		check("Fundstück: im Vorbeigehen aufgehoben, Splitter fallen", offen[0].done and (G3.loot.size() > 0 or Spiel.shards > sp0))
	var bitter: Array = LB.leute.filter(func(p): return not p.auftrag.is_empty())
	if not bitter.is_empty():
		var bp: Dictionary = bitter[0]
		bp.auftrag.stand = "gefragt"
		LB._fund({"art": bp.auftrag.art, "name": bp.auftrag.ding, "text": "", "fuer": bp}, G3.hero.global_position + Vector3(3, 0, 0))
		G3.hero.global_position += Vector3(3, 0, 0)
		await wait(1.0)
		check("Bitte: das verlorene Stück wird gefunden und gemeldet", bp.auftrag.stand == "gefunden")
	await pruef_natur(G3)
	await pruef_baukunst(G3)
	await pruef_oberflaeche_a()
	await pruef_wirtschaft()
	await pruef_kampfbild(G3)
	await pruef_gelaende(G3)
	await pruef_sand(G3)
	await pruef_feinschliff(G3)
	await pruef_leistung(G3)
	await pruef_verlaesslich(G3)
	await pruef_gruft(G3)
	await pruef_technik()
	await pruef_start()
	await pruef_web()
	await geschichte()
	waage()
	hueter_worte()
	widersprueche()
	await zwischensequenzen()
	await pruef_grafik()   # zuletzt: öffnet Fenster (die würfeln ihren Gruß) und soll den Zufall der übrigen Prüfungen nicht verschieben
	print("SPIELTEST: %d ok, %d Fehler" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)   # Fehlercode für die Prüfung beim Bauen (bauen.yml)

# Natur, Tiere, Requisiten (4.4, Gruppe D der Befunde): Pflanzen statt Kegel, Standbilder statt Quader, Tiere
# verschwinden glaubwürdig (Spalt, Sand, Heimweg), die Dinge der Bitten haben ihre Gestalt und ihr Zeichen.
func pruef_natur(G: Node) -> void:
	# D4: jedes Ding der Bitten hat ein eigenes, flach liegendes Modell und ein eigenes Zeichen im Questbuch
	var dinge_ok := true
	for a in Fundstuecke.ARTEN:
		var m: ArrayMesh = Fundstuecke.netz(a)
		var bb := m.get_aabb()
		var flach: bool = bb.size.y < (0.26 if a == "samen" else 0.2)
		var img := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 32 32">%s</svg>' % String(Fundstuecke.ZEICHEN.get("bitte_" + a, "")).replace("§", 'stroke="#5a3a12" stroke-width="2.2" fill="none"')
		var zeichen_ok := Fundstuecke.ZEICHEN.has("bitte_" + a) and img.load_svg_from_string(svg, 1.0) == OK
		if m.get_surface_count() == 0 or maxf(bb.size.x, bb.size.z) < 0.2 or not flach or not zeichen_ok:
			dinge_ok = false
			print("  Ding %s: %d Flächen, Maße %s, Zeichen %s" % [a, m.get_surface_count(), bb.size, zeichen_ok])
	check("Bitten: jedes Ding hat Gestalt (liegt flach, gut zu sehen) und ein Zeichen im Questbuch", dinge_ok)
	var kelle := Fundstuecke.netz("kelle").get_aabb()
	check("Bitten: die Kelle ist lang mit runder Schale (%.2f × %.2f m)" % [kelle.size.z, kelle.size.x], kelle.size.z > 0.5 and kelle.size.x > 0.25 and kelle.size.x < 0.35)
	# D2: Standbilder bleiben in ihren alten Maßen (Kollision, Platz an der Pforte), sind aber keine Quader mehr
	var an := Standbilder.anubis(G).get_aabb()
	var ko := Standbilder.koloss(G).get_aabb()
	var ob := Standbilder.obelisk(G).get_aabb()
	check("Standbilder: Anubis liegt auf seinem Schrein (%.1f m hoch, %.1f m lang, %.1f m breit mit Sandwehen)" % [an.end.y, an.size.z, an.size.x], an.end.y > 2.1 and an.end.y < 3.0 and an.size.z < 3.6 and an.size.x < 2.3)
	check("Standbilder: Koloss (%.1f m) und Obelisk (%.1f m) in alter Größe" % [ko.end.y, ob.end.y], ko.end.y > 3.0 and ko.end.y < 4.0 and ob.end.y > 6.0 and ob.end.y < 7.0)
	var dreiecke := 0
	for i in Standbilder.anubis(G).get_surface_count():
		dreiecke += Standbilder.anubis(G).surface_get_array_len(i) / 3
	check("Standbilder: der Schakal ist geformt, nicht geklotzt (%d Dreiecke)" % dreiecke, dreiecke > 1500 and dreiecke < 12000)
	# D1: Pflanzen mit einem Stoff (ein Zeichenaufruf), Palmen hoch, alle Spielarten bauen sich
	var pfl_ok := true
	for art in Pflanzen.SPIELARTEN:
		for v in Pflanzen.SPIELARTEN[art]:
			var pm := Pflanzen.netz(art, v)
			if pm.get_surface_count() != 1 or pm.get_aabb().size.y < 0.6:
				pfl_ok = false
				print("  Pflanze %s/%d: %d Flächen, %s" % [art, v, pm.get_surface_count(), pm.get_aabb().size])
	check("Pflanzen: jede Spielart ist ein Körper mit einem Stoff", pfl_ok)
	var dp := Pflanzen.netz("dattel", 0).get_aabb()
	check("Pflanzen: die Dattelpalme ist hoch und breit, kein Kegel (%.1f m hoch, Krone %.1f m)" % [dp.end.y, dp.size.x], dp.end.y > 4.5 and dp.size.x > 3.5)
	var kegel := 0
	for mi in G.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh is CylinderMesh and ((mi as MeshInstance3D).mesh as CylinderMesh).top_radius < 0.05:
			kegel += 1
	check("Pflanzen: keine spitzen Kegel mehr in der Stunde (%d)" % kegel, kegel == 0)
	# D3: Eidechse an einer Mauer: sie flieht hin, schlüpft hinein (Schnitt an der Mauerfläche) und kommt wieder hervor
	var LB: Leben = G.leben
	var ei: Tier = null
	for e in LB.tiere:
		if e.art == "eidechse" or e.art == "maus":
			ei = e
			break
	var platz := Vector2i(-1, -1)
	for y in range(2, Karte.GH - 2):
		for x in range(2, Karte.GW - 3):
			if not G.karte.wall(x, y) and not G.astar.is_point_solid(Vector2i(x, y)) and not G.astar.is_point_solid(Vector2i(x - 1, y)) and not G.astar.is_point_solid(Vector2i(x - 2, y)) and G.karte.wall(x + 1, y) and G.karte.height(x + 1, y) >= 50:
				platz = Vector2i(x, y)
				break
		if platz.x >= 0:
			break
	if ei and platz.x >= 0:
		var mitte := Vector3(platz.x * Karte.CELL + 1.0, 0, platz.y * Karte.CELL + 1.0)
		ei.n.global_position = mitte
		ei.zustand = "sonnt"
		ei.sichtbar = true
		await get_tree().physics_frame
		var held := mitte - Vector3(1.5, 0, 0)
		var stufen := {}
		for i in 120:
			ei.tick(0.05, held)
			stufen[ei.zustand] = true
		var hinter: bool = not ei.spalt.is_empty() and (ei.n.global_position - ei.spalt.p).dot(ei.spalt.n) < 0.0
		check("Tiere: die %s schlüpft in die Mauer, nicht in den Sand (%s)" % [ei.art, ", ".join(stufen.keys())], stufen.has("zoegert") and stufen.has("schluepft") and ei.zustand == "versteckt" and ei.spalt.get("mauer", false) and hinter)
		check("Tiere: am Spalt bleibt ein dunkler Riss in der Mauer", ei.spalt_bild != null and ei.spalt_bild.visible)
		stufen.clear()
		var weit := mitte - Vector3(12, 0, 0)
		for i in 400:
			ei.tick(0.05, weit)
			stufen[ei.zustand] = true
			if ei.zustand == "ruht":
				break
		check("Tiere: sie lugt hervor und kommt wieder heraus (%s)" % ", ".join(stufen.keys()), stufen.has("lugt") and stufen.has("kommt") and ei.zustand == "ruht" and ei.sichtbar)
	else:
		check("Tiere: eine Eidechse oder Maus und ein Platz an einer Mauer für die Prüfung", false)
	# Käfer graben sich ein und kommen wieder
	var kf: Tier = null
	for e in LB.tiere:
		if e.art == "skarabaeus" or e.art == "schwarzkaefer":
			kf = e
			break
	if kf:
		var kp: Vector3 = kf.n.global_position
		var stufen := {}
		for i in 80:
			kf.tick(0.05, kp + Vector3(0.6, 0, 0))
			stufen[kf.zustand] = true
		check("Tiere: der Käfer gräbt sich ein (%s)" % ", ".join(stufen.keys()), stufen.has("graebt") and kf.zustand == "eingegraben" and not kf.sichtbar)
		for i in 400:
			kf.tick(0.05, kp + Vector3(20, 0, 0))
			if kf.zustand in ["haelt", "schiebt"]:
				break
		check("Tiere: und wühlt sich wieder heraus (%s)" % kf.zustand, kf.zustand in ["haelt", "schiebt"] and kf.sichtbar and is_zero_approx(kf.mi.position.y))
	# Tier eines Auftrags: trottet heim, schrumpft nicht
	var start: Vector3 = G.start_pos
	var schaf := Tier.neu(G, "schaf", start + Vector3(0.5, 0, 0.5))
	schaf.fest = true
	var gr := schaf.n.scale.x
	var ziel := Vector3.INF
	for r in [8.0, 6.0, 10.0, 5.0]:
		for i in 12:
			var q: Vector3 = start + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * r
			if not G.astar.is_point_solid(G._sub(q)) and not G.find_path(start, q).is_empty():
				ziel = q
				break
		if ziel != Vector3.INF:
			break
	if ziel != Vector3.INF:
		schaf.heimkehr(ziel)
		for i in 300:
			schaf.tick(0.05, start + Vector3(30, 0, 30))
			if schaf.zustand != "heim":
				break
		check("Tiere: das gefundene Schaf trottet zum Hirten und bleibt sichtbar (%.1f m vor dem Ziel)" % schaf.n.global_position.distance_to(ziel), schaf.n.global_position.distance_to(ziel) < 2.6 and is_equal_approx(schaf.n.scale.x, gr) and schaf.sichtbar)
	schaf.entfernen()
# was von der Spielfläche über dem offenen Fenster (oder dem Titel) liegt: Namen, leer ist richtig. Gezählt wird die
# wirksame Ebene (z_index samt Eltern); „Bitte das Gerät quer halten“ darf darüber.
func _ueber_fenster(H) -> Array:
	var drueber := []
	if H.overlay == null:
		return drueber
	var b: Node = H.root.get_node_or_null("Titelbuehne")
	for c in H.root.find_children("*", "CanvasItem", true, false):
		var ci := c as CanvasItem
		if ci == H.overlay or H.overlay.is_ancestor_of(ci) or (b != null and (ci == b or b.is_ancestor_of(ci))) or not ci.is_visible_in_tree() or ci == H.l_quer:
			continue
		var z := 0
		var k: Node = ci
		while k is CanvasItem:
			z += (k as CanvasItem).z_index
			if not (k as CanvasItem).z_as_relative:
				break
			k = k.get_parent()
		if z >= H.overlay.z_index:
			drueber.append(ci.name)
	return drueber

# Titel und bewegte Bilder (Gruppe H, 4.4): die Bühne bleibt beim Neuzeichnen stehen, das Video läuft auf jeder Stufe
# außer „Minimal“ (auf dem Titel auch dort), B führt von der Wahl zurück zum Vorhang, ohne Titel ist die Bühne fort.
func pruef_titel(G3: Node) -> void:
	var H = G3.hud
	var b: Titelbuehne = H.root.get_node_or_null("Titelbuehne")
	check("Titel: die Bühne liegt gleich unter dem Fenster", b != null and b.get_index() == H.overlay.get_index() - 1)
	var ueber := _ueber_fenster(H)
	check("Titel: nichts aus der Leiste liegt über Bild und Wahl (%s)" % ", ".join(ueber.slice(0, 3)), ueber.is_empty())
	var vp: VideoStreamPlayer = b.spieler() if b else null
	check("Titel: das Titelvideo läuft als Schleife", vp != null and vp.loop and vp.is_playing())
	await wait(0.3)
	var pos := vp.stream_position if vp else 0.0
	H.intro_cls = Klassen.ORDER[2]
	H._render_intro()
	await wait(0.3)
	var b2: Titelbuehne = H.root.get_node_or_null("Titelbuehne")
	check("Titel: eine andere Klasse wählen lässt das Video weiterlaufen (%.2f s → %.2f s)" % [pos, vp.stream_position if vp else 0.0],
		b2 == b and vp != null and is_instance_valid(vp) and vp.stream_position > pos)
	await pad_knopf(JOY_BUTTON_B)
	await wait(0.2)
	check("Titel: B führt von der Wahl zurück zum Vorhang", H.intro_stufe == 0 and H.overlay != null and H.overlay.has_meta("titel"))
	var g0 = G3.guete
	G3.guete = 3
	var aus := not Zier.videos_an(G3) and Zier.videos_an(G3, true)
	G3.guete = 2
	aus = aus and Zier.videos_an(G3)
	G3.guete = g0
	check("Bewegte Bilder: aus nur auf der Stufe „Minimal“, auf dem Titel immer", aus)
	var vz := Zier.video("res://ui/szenen/sz_auftakt_4.webp", false)
	var lang := (vz.get_child(0) as VideoStreamPlayer).get_stream_length() if vz else 0.0
	check("Bewegte Bilder: das Tor des Auftakts trägt die Einstellung (%.1f s)" % lang, lang > 7.5)
	if vz:
		vz.free()
	H._close()
	await wait(0.1)
	check("Titel: ohne Titel räumt die Bühne sich ab", H.root.get_node_or_null("Titelbuehne") == null)
	H.show_intro(true)
	await wait(0.3)
# ---------------------------------------------------------------- Baukunst (4.5, Gruppe E)
# Jedes Haus der ersten Stunde hat eine Tür, und durch jede kommt man: Die Wegsuche (Gegner) findet von draußen hinein,
# die Figur läuft den Weg wirklich (Körper der Physik), und auch schräg auf die Tür zu (wie mit Maus oder Stick) bleibt
# sie nicht hängen. Die Säulen im Raum des Hüters stehen als Gang an den Wänden, die Mitte bleibt frei.
func lauf_zu(G: Node, h: Hero, ziel: Vector3, zeit: float, mit_weg: bool) -> bool:
	var weg: PackedVector3Array = G.find_path(h.global_position, ziel) if mit_weg else PackedVector3Array()
	var t := 0.0
	while t < zeit:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if G.hud.overlay != null:
			G.hud._close()   # eine Truhe am Weg öffnet ihr Fenster: zu und weiter
			get_tree().paused = false
		var p := h.global_position
		if Vector2(ziel.x - p.x, ziel.z - p.z).length() < 0.8:
			stick(Vector3.ZERO)
			return true
		while weg.size() > 0 and Vector2(weg[0].x - p.x, weg[0].z - p.z).length() < 0.6:
			weg.remove_at(0)
		var z: Vector3 = weg[0] if weg.size() > 0 else ziel
		var d := z - p
		d.y = 0
		stick(d.normalized())
	stick(Vector3.ZERO)
	return false

# linker Stick in Weltrichtung (main.gd dreht ihn zur Kamera: x nach (1, 0, -1), y nach (1, 0, 1))
func stick(d: Vector3) -> void:
	var v := Vector2(d.dot(Vector3(1, 0, -1).normalized()), d.dot(Vector3(1, 0, 1).normalized()))
	for a in 2:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = JOY_AXIS_LEFT_X if a == 0 else JOY_AXIS_LEFT_Y
		e.axis_value = v.x if a == 0 else v.y
		Input.parse_input_event(e)

func pruef_baukunst(G: Node) -> void:
	var k: Karte = G.karte
	var C := Karte.CELL
	check("Baukunst: jedes Haus hat eine Tür (%d Häuser, %d Türen)" % [k.bauten.size(), k.tueren.size()], k.bauten.size() >= 4 and k.tueren.size() == k.bauten.size())
	var arten := {}
	for b in k.bauten:
		arten[b.art] = true
	check("Baukunst: Wohnhaus, Hof, Speicher und Kapelle (%s)" % ", ".join(arten.keys()), arten.has("haus") and arten.has("werk") and arten.has("speicher") and arten.has("kapelle"))
	var zweck := 0
	for b in k.bauten:
		var drin := k.hausrat.filter(func(q): return q.p.x > b.x and q.p.x < b.x + b.w and q.p.y > b.y and q.p.y < b.y + b.h)
		if b.art == "kapelle" or not drin.is_empty():
			zweck += 1
	check("Baukunst: in jedem Haus steht, wozu es da war (%d von %d)" % [zweck, k.bauten.size()], zweck == k.bauten.size())
	# Gegner aus dem Weg: Die Figur würde sonst stehen bleiben und angreifen
	var weg_damit := []
	for f in G.foes:
		if is_instance_valid(f) and f.state != Foe.St.DEAD:
			weg_damit.append([f, f.global_position, f.process_mode])
			f.global_position = Vector3(-200, 0, -200)
			f.process_mode = Node.PROCESS_MODE_DISABLED
	var h: Hero = G.hero
	h.inv = 9999.0
	if G.hud.overlay != null:
		G.hud._close()
	get_tree().paused = false
	var wege := 0
	var gelaufen := 0
	var schraeg := 0
	var fehl := []
	for b in k.bauten:
		var td: Dictionary = k.tueren[b.tuer]
		var innen: Vector2 = td.innen
		var aussen := Vector3((td.p.x - innen.x * 2.0) * C, 0, (td.p.y - innen.y * 2.0) * C)
		var drin := Vector3((td.p.x + innen.x * 1.6) * C, 0, (td.p.y + innen.y * 1.6) * C)
		var mitte := Vector3((b.x + b.w / 2.0) * C, 0, (b.y + b.h / 2.0) * C)
		if G.hud.overlay != null:
			G.hud._close()   # ein Fenster (Fund, Ort) hielte das Spiel an
		get_tree().paused = false
		h.hp = h.max_hp
		var w1: PackedVector3Array = G.find_path(aussen, drin)
		var w2: PackedVector3Array = G.find_path(aussen, mitte)
		if not w1.is_empty() and not w2.is_empty():
			wege += 1
		else:
			fehl.append("%s bei %d,%d: kein Weg" % [b.art, b.x, b.y])
		h.global_position = aussen
		h.vel = Vector3.ZERO
		await get_tree().physics_frame
		if await lauf_zu(G, h, drin, 6.0, true):
			gelaufen += 1
		else:
			fehl.append("%s bei %d,%d: Figur steckt bei %s (Ziel %s, Pause %s, Fenster %s, tot %s, busy %.1f)" % [b.art, b.x, b.y, h.global_position, drin, get_tree().paused, G.hud.overlay != null, h.dead, h.busy])
		# schräg von der Seite auf die Tür zu, ohne Wegsuche (Maus, Stick, Finger)
		var quer := Vector3(innen.y, 0, -innen.x) * 2.2
		h.global_position = aussen + quer
		h.vel = Vector3.ZERO
		await get_tree().physics_frame
		if await lauf_zu(G, h, drin, 5.0, false):
			schraeg += 1
		else:
			fehl.append("%s bei %d,%d: schräg hängen geblieben bei %s" % [b.art, b.x, b.y, h.global_position])
	for f in fehl:
		print("    ", f)
	var n := k.bauten.size()
	check("Baukunst: die Wegsuche findet in jedes Haus (%d von %d)" % [wege, n], wege == n)
	check("Baukunst: die Figur läuft durch jede Tür hinein (%d von %d)" % [gelaufen, n], gelaufen == n)
	check("Baukunst: auch schräg auf die Tür zu bleibt sie nicht hängen (%d von %d)" % [schraeg, n], schraeg == n)
	for w in weg_damit:
		if is_instance_valid(w[0]):
			w[0].global_position = w[1]
			w[0].process_mode = w[2]
	h.global_position = G.start_pos
	# Säulengang der Kapelle: an den Längswänden, nah am Platz des Hüters keine Säule
	var saeulen := k.obst.filter(func(o): return o.kind == "d" and o.v == 9)
	var nah := saeulen.filter(func(o): return o.p.distance_to(k.lair) < 3.0)
	check("Baukunst: Säulengang in der Kapelle (%d Säulen), die Arena ist frei (%d zu nah)" % [saeulen.size(), nah.size()], saeulen.size() >= 4 and nah.is_empty())
	# Gruft: der Raum des Hüters ohne Pfeiler in der Mitte
	var kd := Karte.new()
	kd.gen_dungeon("tomb")
	var boss: Dictionary = kd.rooms.filter(func(r): return r.kind == "boss")[0]
	var pfeiler := 0
	for y in range(boss.y, boss.y + boss.h):
		for x in range(boss.x, boss.x + boss.w):
			if kd.wall(x, y):
				pfeiler += 1
	var gs := kd.obst.filter(func(o): return o.kind == "d" and o.v == 9 and o.p.distance_to(kd.lair) < 3.0)
	check("Baukunst: im Raum des Hüters der Gruft keine Pfeiler in der Arena (%d Mauerzellen, %d Säulen zu nah)" % [pfeiler, gs.size()], pfeiler == 0 and gs.is_empty())
# Gruppe A (4.3.5): Grafik-Automatik, Aufgabenliste, Erfahrungsbalken, Herzwaage, Lohn der Feuerschalen
func pruef_oberflaeche_a() -> void:
	var G := g()
	if get_tree().paused and G.hud.overlay != null:
		G.hud._close()
		get_tree().paused = false
	var H: Hud = G.hud
	var O: Orte = G.orte
	# Grafik-Automatik: senkt bei Ruckeln, stellt nach langer Ruhe wieder hoch, wartet nach einem Fehlschlag länger
	var q := Guete.new()
	q.basis = 0
	q.setze(0)
	for i in 60:
		q.schritt(20.0, 0.1)
	var gesenkt := q.stufe
	for i in 100:
		q.schritt(60.0, 0.1)
	var noch := q.stufe
	for i in 300:
		q.schritt(60.0, 0.1)
	var zurueck := q.stufe
	for i in 60:
		q.schritt(20.0, 0.1)
	check("Grafik-Automatik: senkt bei Ruckeln (%d), wartet (%d), stellt wieder hoch (%d), danach längere Ruhe (%.0f s)" % [gesenkt, noch, zurueck, q.ruhe],
		gesenkt == 1 and noch == 1 and zurueck == 0 and q.stufe == 1 and q.ruhe > Guete.RUHE_START)
	var von_hand: bool = Protokoll.guete_von_hand
	G.guete_von_hand(-1)
	G.guete_setzen(2, "Prüfung", true)
	var t_selbst: String = G.guete_text()
	G.guete_von_hand(1)
	var t_hand: String = G.guete_text()
	check("Grafik: im Menü steht, ob von selbst oder von Hand (%s / %s); Prüfläufe speichern nichts" % [t_selbst, t_hand],
		"von selbst" in t_selbst and "von Hand" in t_hand and G.low_gfx and Guete.hand_laden() == -1)
	G.guete_von_hand(0)
	Protokoll.guete_von_hand = von_hand
	G.auto_low_done = true
	# Aufgabenliste: tritt zurück und meldet sich, wenn sich etwas ändert
	H.aufgaben.wach_t = 0.0
	await wait(0.8)
	var ruhe_a: float = H.aufgaben.modulate.a
	var kq: Dictionary = O.quest("krug")
	if kq.is_empty():
		kq = O.quest("hueter")
	var kurz0: String = kq.get("kurz", "")
	kq["kurz"] = "9/9"
	H.aufgaben.aktualisieren(O.quests)
	await wait(0.15)
	var z: Dictionary = H.aufgaben.zeilen[kq.id]
	check("Aufgaben: in Ruhe halb durchsichtig (%.2f), bei einer Änderung deckend mit leuchtender Zeile und Satz" % ruhe_a,
		ruhe_a < 0.75 and H.aufgaben.wach_t > 0.0 and z.glanz.color.a > 0.2 and z.satz.visible and H.aufgaben.modulate.a > ruhe_a)
	kq["kurz"] = kurz0
	var fq: Dictionary = O.quest("feuer")
	if not fq.is_empty() and not fq.done:
		check("Aufgaben: der Lohn der Feuerschalen steht vorher da (%s)" % fq.get("lohn", ""), "Lohn" in str(fq.get("lohn", "")) and "Schaden" in str(fq.get("lohn", "")))
	# Erfahrungsbalken: Gewinn blitzt, Zahlen beim Überfahren
	Spiel.xp = 0.0
	H.erfahrung.pruefen(0)
	Spiel.xp = Daten.xp_need(Spiel.lvl) * 0.3
	H.erfahrung.pruefen(0)
	check("Erfahrungsbalken: ein Gewinn blitzt auf und die Füllung läuft nach", H.erfahrung.blitz > 0.5 and absf(H.erfahrung.ziel - 0.3) < 0.02)
	# Herzwaage: Wort, Ausschlag mit Satz, Erklärung
	var hz := Spiel.herz
	Spiel.herz = 0.0
	await wait(0.1)
	Spiel.wiegen(-10.0)
	await wait(0.35)
	check("Herzwaage: Ausschlag mit Satz („%s“) und Wort (%s)" % [H.herzwaage.l_satz.text, Herzwaage.wort(Spiel.herz)],
		H.herzwaage.leuchten > 0.3 and "Isfet" in H.herzwaage.l_satz.text and H.herzwaage.l_satz.modulate.a > 0.3 and absf(H.herzwaage.schwung) + absf(H.herzwaage.winkel) > 0.05)
	# seit 4.7: das Wort steht nur drei Sekunden nach der Änderung (lesbar groß), so lange schweigen die Zahlen der Erfahrung
	var wort_an: bool = H.herzwaage.wort_t > 2.0 and H.herzwaage.wort_gr() * H.leiste.scale.x >= Zier.MIN_RECHNER - 0.01
	H.erfahrung.zahlen_t = 2.0
	await wait(0.1)
	var zahlen_still: bool = not H.erfahrung.zahlen_sichtbar()
	H.herzwaage.wort_t = 0.01
	await wait(0.15)
	check("Herzwaage: das Wort kommt nur nach einer Änderung und geht wieder, die Zahlen der Erfahrung warten so lange", wort_an and zahlen_still and H.herzwaage.wort_t == 0.0 and H.erfahrung.zahlen_sichtbar())
	H.erfahrung.zahlen_t = 0.0
	H.herzwaage.tipp_t = 3.0
	await wait(0.1)
	check("Herzwaage: antippen zeigt die Erklärung mit der jetzigen Wirkung", H.herzwaage.tafel != null and H.herzwaage.erklaert and G.einf._def("waage").erfuellt)
	H.herzwaage.tipp_t = 0.0
	Spiel.herz = 0.0
	Spiel.calc()
	# Lohn der Feuerschalen: alle brennen, der Hüter verliert ein Stück, Glut des Re
	var feuer: Array = O.sites.filter(func(s): return s.kind == "feuer" and not s.done)
	if feuer.is_empty() or G.boss == null:
		check("Feuerschalen: diese Stunde hat offene Schalen und einen Hüter", false)
	else:
		var weak0: int = O.boss_weak
		for s in feuer:
			O._light(s)
		await wait(0.3)
		Spiel.segen.erase("re")
		Spiel.calc()
		var d0: float = Spiel.S.dmg
		Spiel.segen["re"] = true
		Spiel.calc()
		var d1: float = Spiel.S.dmg
		G.hero.apply_stats()
		var abzug: float = O.hueter_abzug()
		check("Feuerschalen: alle brennen, Hüter −%d %%, Glut des Re (Schaden ×%.2f), Schriftzug, Lohn erledigt" % [int(abzug * 100.0), d1 / d0],
			O.quest("feuer").done and O.boss_weak == weak0 + 1 and abzug > 0.0 and G.boss.hp <= G.boss.max_hp * (1.0 - abzug) + 0.01
			and absf(d1 / d0 - 1.0 - Feuerlohn.SCHADEN) < 0.01 and (H.schrift_jetzt != null) and str(O.quest("feuer").get("lohn", "x")) == ""
			and "Glut des Re" in H.l_buff.text)
		H.boss_show(G.boss)
		await wait(0.2)
		check("Hüter-Leiste zeigt das genommene Stück", H.boss_box.visible and O.hueter_abzug() > 0.0)
		H.boss_hide()
	Spiel.herz = hz
	Spiel.calc()
# Wirtschaft und Beute (4.4, Befunde B1 bis B3): Beutemenge der Stunde, Händler mit Kaufen, Verkaufen, Rückkauf,
# zu wenig Scherben, voller Tasche, festem Sortiment, Erweiterung der Tasche; Fundstücke kommen in die Sammlung.
func pruef_wirtschaft() -> void:
	var G := g()
	var e := Beuteplan.schaetzen(G)
	check("Beute: höchstens %.1f Teile in dieser Stunde, kaum Graues (%.1f Teile, grau %.1f, %.0f Scherben)" % [Beuteplan.ZIEL, e.teile, e.rar[0], e.scherben],
		e.teile <= Beuteplan.ZIEL and e.rar[0] < 1.0 and e.scherben > 200.0)
	_durststrecken(G)
	var hs: Array = G.orte.sites.filter(func(s): return s.kind == "haendler")
	check("Händler steht in der Stunde nahe am Eingang (%s)" % (Haendler.fuer(Spiel.fall).name), hs.size() == 1 and hs[0].pos.distance_to(G.start_pos) < 40.0)
	if hs.is_empty():
		return
	G.hud._close()
	get_tree().paused = false
	G.hero.global_position = frei_neben(G, hs[0].pos, 2.6)
	await wait(0.3)
	check("am Stand ist der Händler nah genug zum Handeln", not Haendler.nah(G).is_empty())
	var bag0: Array = Spiel.bag.duplicate(true)
	var sh_vor := Spiel.shards
	var drin: bool = G.karte.indoor
	Haendler.oeffnen(G)
	await wait(0.3)
	var hw: Array = G.hud.overlay.find_children("*", "Haendler", true, false) if G.hud.overlay else []
	check("Händlerfenster öffnet sich, das Spiel steht", hw.size() == 1 and get_tree().paused and G.hud.bag_open)
	var a1: Array = Haendler.angebot(Spiel.fall, drin).map(func(o): return "%s:%s" % [o.id, Daten.item_name(o.it) if o.has("it") else ""])
	await key(KEY_ESCAPE)
	await wait(0.3)
	check("Esc schließt das Händlerfenster", not G.hud.bag_open and not get_tree().paused)
	var a2: Array = Haendler.angebot(Spiel.fall, drin).map(func(o): return "%s:%s" % [o.id, Daten.item_name(o.it) if o.has("it") else ""])
	check("Sortiment bleibt nach dem Schließen gleich (%d Angebote, besonderes Stück dabei)" % a1.size(), a1 == a2 and a1.any(func(x): return x.begins_with("besonders:")))
	# kaufen
	Spiel.shards = 1000
	var o: Dictionary = Haendler.angebot(Spiel.fall, drin).filter(func(x): return x.art == "teil")[0]
	var nb := Spiel.bag.size()
	var r := Haendler.kaufen(G, o)
	check("Kaufen zieht Scherben ab und legt das Teil in die Tasche (%s, %d)" % [r, int(o.preis)], r == "ok" and Spiel.shards == 1000 - int(o.preis) and Spiel.bag.size() == nb + 1 and Spiel.bag[-1].name == o.it.name)
	check("Gekauftes ist aus dem Sortiment verschwunden, auch nach dem Laden", not Haendler.angebot(Spiel.fall, drin).any(func(x): return x.id == o.id) and FileAccess.get_file_as_string(Spiel.DATEI).contains("\"handel\""))
	Spiel.shards = 3
	var o2: Dictionary = Haendler.angebot(Spiel.fall, drin).filter(func(x): return x.art == "teil")[0]
	check("zu wenig Scherben: kein Kauf", Haendler.kaufen(G, o2) == "scherben" and Spiel.shards == 3)
	Spiel.shards = 5000
	while Spiel.bag.size() < Spiel.platz():
		Spiel.bag.append(Spiel.new_item(1, 0, {"slot": "ring"}))
	check("volle Tasche: kein Kauf, keine Scherben weg", Haendler.kaufen(G, o2) == "voll" and Spiel.shards == 5000)
	# verkaufen und zurückkaufen
	var sh0 := Spiel.shards
	var n0 := Spiel.bag.size()
	var it0: Dictionary = Spiel.bag[0]
	var w := Haendler.verkaufen(0)
	check("Verkaufen gibt Scherben (+%d) und nimmt das Teil aus der Tasche" % w, w > 0 and Spiel.shards == sh0 + w and Spiel.bag.size() == n0 - 1 and Spiel.rueck.it == it0)
	check("Rückkauf zum selben Preis", Haendler.rueckkauf() and Spiel.shards == sh0 and Spiel.bag.size() == n0 and Spiel.rueck.is_empty())
	var grau := Spiel.bag.filter(func(x): return int(x.rar) == 0).size()
	var rg := Haendler.gewoehnliches_verkaufen()
	check("Alles Gewöhnliche auf einmal verkauft (%d Teile, +%d)" % [rg[0], rg[1]], rg[0] == grau and grau > 0 and not Spiel.bag.any(func(x): return int(x.rar) == 0))
	var p0 := Spiel.platz()
	var ot: Array = Haendler.angebot(Spiel.fall, drin).filter(func(x): return x.id == "tasche")
	check("größere Tasche: vier Plätze mehr, gespeichert", not ot.is_empty() and Haendler.kaufen(G, ot[0]) == "ok" and Spiel.platz() == p0 + 4 and Spiel.taschen == 1)
	# Fenster: Knöpfe zum Kaufen und Verkaufen sind da
	Haendler.oeffnen(G)
	await wait(0.2)
	hw = G.hud.overlay.find_children("*", "Haendler", true, false) if G.hud.overlay else []
	if not hw.is_empty():
		hw[0].sel = {"bag": 0}
		hw[0].render()
		await wait(0.1)
		var knoepfe: Array = hw[0].find_children("*", "Button", true, false).map(func(b): return b.text)
		check("Fenster: Kaufen, Verkaufen und Zurückkaufen stehen als Knöpfe da", knoepfe.any(func(t): return t.begins_with("Kaufen")) and knoepfe.any(func(t): return t.begins_with("Verkaufen")) and knoepfe.any(func(t): return "Gewöhnliche" in t))
	G.hud.close_bag()
	# Fundstück in die Sammlung
	Spiel.funde = {}
	Spiel.calc()
	var xp0: float = Spiel.S.xp_mul
	var LB: Leben = G.leben
	LB.stumm = false
	LB._fund({"art": "papyrus", "name": "Papyrusrolle", "text": "Eine versiegelte Rolle."}, G.hero.global_position + Vector3(2.0, 0, 0))
	G.hero.global_position += Vector3(2.0, 0, 0)
	await wait(1.0)
	check("Fundstück: die Papyrusrolle liegt in der Sammlung und gibt ihre Gabe (+%d %% Erfahrung)" % int(round((Spiel.S.xp_mul - xp0) * 100.0)), Sammlung.zahl("papyrus") == 1 and Spiel.S.xp_mul > xp0 and FileAccess.get_file_as_string(Spiel.DATEI).contains("papyrus"))
	Spiel.funde["papyrus"] = 2
	var shf := Spiel.shards
	check("doppeltes Fundstück: Händler kaufen es, eines bleibt", Sammlung.verkaufen("papyrus") > 0 and Spiel.shards > shf and Sammlung.zahl("papyrus") == 1)
	get_tree().paused = true
	G.hud.show_bag()
	await wait(0.2)
	var texte: Array = G.hud.overlay.find_children("*", "Label", true, false).map(func(l): return l.text)
	check("Tasche zeigt die Sammlung der Fundstücke mit Text", texte.any(func(t): return t.begins_with("FUNDSTÜCKE (1 VON")) and texte.any(func(t): return "Papyrusrolle" in t))
	G.hud.close_bag()
	Spiel.bag = bag0
	Spiel.shards = sh_vor
	Spiel.taschen = 0
	Spiel.calc()
	await wait(0.2)
# Kampfbild (4.4, Befunde C1 bis C6, wirkung.gd und beute.gd): Strahl, Pfeile, Seelenlicht, Krüge unter Beschuss, Beute
func pruef_kampfbild(G: Node) -> void:
	var h: Hero = G.hero
	h.inv = 9999.0
	var weg := Vector3(1, 0, 0)
	for k in 16:
		var r := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
		if G.walkable(h.global_position, h.global_position + r * 10.0):
			weg = r
			break
	h.face = atan2(weg.x, weg.z)
	# Strahl des Re: ein Strahl, der gehalten derselbe bleibt und danach vergeht
	var n0: int = Wirkung.gezaehlt.strahl
	G.hero_beam(h, 0.0)
	var s1 = h.get_meta("strahl") if h.has_meta("strahl") else null
	await wait(0.15)
	G.hero_beam(h, 0.0)
	var s2 = h.get_meta("strahl") if h.has_meta("strahl") else null
	check("Strahl des Re: ein lebender Strahl, gehalten bleibt er derselbe", Wirkung.gezaehlt.strahl == n0 + 2 and s1 != null and s1 == s2 and is_instance_valid(s1))
	await wait(1.0)
	check("Strahl des Re: nach dem Nachglühen ist er fort", not is_instance_valid(s1) and not h.has_meta("strahl"))
	# Pfeile: Schaft, Spitze, Federn; ein Pfeil ins Leere bleibt im Boden stecken und vergeht
	var schuesse: int = G.shots.size()
	G.spawn_shot(h, weg, {"speed": 28.0, "r": 0.16, "life": 0.3, "mult": 0.0, "pierce": 0, "kind": "arrow"})
	var pf: Node3D = G.shots[-1].n if G.shots.size() > schuesse else null
	var mi: MeshInstance3D = pf.get_node_or_null("Pfeil") if pf else null
	check("Pfeil: ein echter Pfeil (Schaft, Spitze, Federn) statt eines Leuchtbalkens", mi != null and mi.mesh.get_surface_count() == 3)
	var st0: int = Wirkung.gezaehlt.steckt
	await wait(0.7)
	check("Pfeil: am Ende des Fluges steckt er im Boden (%d)" % Wirkung.steckende, Wirkung.gezaehlt.steckt > st0 and Wirkung.steckende > 0)
	# Seelenlicht: wer fällt, gibt ein Licht frei, das zur Laterne fliegt und dort vergeht
	var se0: int = Wirkung.gezaehlt.seele
	var opfer: Foe = G._spawn("lance", h.global_position + weg * 3.0, 95, "", G.hdef)
	await wait(0.2)
	opfer.hit(1e9, h.global_position)
	await wait(0.3)
	check("Seelenlicht: der Gefallene gibt ein Licht frei (%d unterwegs)" % Wirkung.lichter, Wirkung.gezaehlt.seele >= se0 + 1 and Wirkung.lichter >= 1)   # >=: ein Gegner in der Nähe kann im selben Augenblick fallen (schwankte)
	for i in 30:   # unter Last dauert der Flug zur Laterne länger als im Leerlauf: warten, bis beide fort sind
		if Wirkung.lichter == 0 and Wirkung.steckende == 0:
			break
		await wait(0.4)
	check("Seelenlicht: es ist bei der Laterne angekommen und fort; der gesteckte Pfeil auch", Wirkung.lichter == 0 and Wirkung.steckende == 0)
	G.foes.erase(opfer)
	opfer.queue_free()
	# Krüge zerspringen auch unter Pfeilen
	if not G.breakables.is_empty():
		var br: Dictionary = G.breakables[0]
		var wo := Vector3.INF
		for k in 16:
			var r := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
			if G.walkable(br.pos + r * 1.3, br.pos + r * 5.0):
				wo = br.pos + r * 5.0
				break
		if wo != Vector3.INF:
			h.global_position = wo
			var nb: int = G.breakables.size()
			G.spawn_shot(h, (br.pos - wo).normalized(), {"speed": 28.0, "r": 0.16, "life": 0.6, "mult": 0.0, "pierce": 0, "kind": "arrow"})
			await wait(0.5)
			check("Krug: ein Pfeil zerschlägt ihn (%d → %d)" % [nb, G.breakables.size()], G.breakables.size() < nb)
	# Beute: springt im Bogen heraus, landet, liegt klein; Isisblut ist eine Phiole; Schilder überdecken sich nicht
	var wo2: Vector3 = h.global_position + weg * 4.0
	for b in G.loot:
		if is_instance_valid(b):
			b.queue_free()
	G.loot.clear()
	var pick: float = Spiel.S.pick
	Spiel.S.pick = 0.0
	for rar in [1, 2, 3]:
		G.drop_item(wo2 + weg, Spiel.new_item(Spiel.fall, rar), wo2)
	var blut: Beute = G.drop("blood", wo2 + weg, 1, "", wo2 + Vector3(0.6, 0, 0))
	var eigene: Array = G.loot.duplicate()   # nur diese vier zählen; was ringsum fällt (Gegner, Krüge), bleibt außen vor
	await wait(0.2)
	var it: Beute = G.loot[0]
	var im_flug: bool = not it.gelandet and it.spr.scale.x > 1.2
	await wait(1.2)
	check("Beute: springt groß im Bogen heraus und liegt dann klein am Boden", im_flug and it.gelandet and absf(it.spr.scale.x - 1.0) < 0.05 and it.schild.visible)
	check("Isisblut: eine Phiole mit Trank statt einer grellen Kugel", blut.gelandet and not (blut.spr is Sprite3D) and blut.spr.find_children("*", "MeshInstance3D", true, false).size() >= 1)
	# die Teile landen ein Stück gestreut; für die Prüfung liegen alle drei genau an einer Stelle
	for b in eigene:
		if is_instance_valid(b) and b.schild:
			b.global_position = wo2
	await wait(0.1)
	Beute.schilder_ordnen(get_tree())
	var ziele := []
	for b in eigene:
		if is_instance_valid(b) and b.schild:
			ziele.append(snappedf(b.schild_ziel, 1.0))
	ziele.sort()
	var getrennt: bool = ziele.size() == 3 and ziele[0] != ziele[1] and ziele[1] != ziele[2]
	check("Beute: drei Schilder an einer Stelle rücken auseinander (%s)" % str(ziele), getrennt)
	Spiel.S.pick = pick
# Gelände (4.4, gelaende.gd): Hügel im Freiland, eben an allem Gebauten, und wer steht oder geht, steht auf dem Boden
func pruef_gelaende(G: Node) -> void:
	if G == null or G.karte.indoor:
		return
	var k: Karte = G.karte
	var C := Karte.CELL
	check("Gelände: im Freiland an", Gelaende.an)
	# Hügel: deutlich mehr als ein Meter Unterschied, und ein guter Teil der freien Fläche liegt nicht auf null
	var lo := 1e9
	var hi := -1e9
	var hoch := 0
	var alle := 0
	var steil := 0.0
	for z in range(0, int(Karte.GH * C), 2):
		for x in range(0, int(Karte.GW * C), 2):
			var y := Gelaende.hoehe(x, z)
			lo = minf(lo, y)
			hi = maxf(hi, y)
			var cx := int(x / C)
			var cz := int(z / C)
			if not k.wall(cx, cz) and k.flr[Karte.gi(cx, cz)] == 0:   # nur freier Sand: Bauten und Wege sind eben
				alle += 1
				if absf(y) > 0.3:
					hoch += 1
			steil = maxf(steil, absf(Gelaende.hoehe(x + 1, z) - y))
			steil = maxf(steil, absf(Gelaende.hoehe(x, z + 1) - y))
	check("Gelände: Hügel und Senken (%.1f bis %.1f m, %d %% nicht eben)" % [lo, hi, 100 * hoch / maxi(alle, 1)], hi - lo > 1.5 and hoch * 4 > alle)
	# Leehänge echter Dünen stehen bei gut 30 Grad (0,6 m je Meter); bis 0,85 bleibt es ein Hang, keine Kante
	check("Gelände: keine Klippen (steilster Meter %.2f m)" % steil, steil < 0.85)
	# eben, wo gebaut ist: Eingang, Arena des Hüters, Orte, Truhen, Becken, Mauern und Pflaster
	var schief := []
	var stellen := [["Eingang", k.start], ["Arena", k.lair]]
	for st in k.sites:
		stellen.append([st.kind, st.p])
	for c in k.chests:
		stellen.append(["Truhe", c.p])
	for p in k.pools:
		stellen.append(["Becken", p.p])
	for st in stellen:
		var w: Vector2 = st[1] * C
		if absf(Gelaende.hoehe(w.x, w.y)) > 0.05:
			schief.append("%s %.2f" % [st[0], Gelaende.hoehe(w.x, w.y)])
	for y in Karte.GH:
		for x in Karte.GW:
			if (k.wall(x, y) and k.height(x, y) >= 50) or k.flr[Karte.gi(x, y)] >= 2:
				var h := Gelaende.hoehe((x + 0.5) * C, (y + 0.5) * C)
				if h > 0.32 or h < -0.02:
					schief.append("Zelle %d,%d %.2f" % [x, y, h])
	check("Gelände: eben an Eingang, Arena, Orten, Truhen, Becken, Mauern und Pflaster%s" % ("" if schief.is_empty() else " (" + ", ".join(schief.slice(0, 4)) + ")"), schief.is_empty())
	# Netz in Stücken, das der Höhe folgt
	var stuecke := 0
	for n in G.get_children():
		if n is MeshInstance3D and n.has_meta("gelaende_fest"):
			stuecke += 1
	check("Gelände: Bodennetz in Stücken (%d)" % stuecke, stuecke >= 12)
	# die Figur steht an vielen Stellen auf dem Boden, nicht darunter und nicht darüber
	var h: Hero = G.hero
	var fehl := 0
	var huegel := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 24:
		var p := Vector3(rng.randf_range(6, Karte.GW * C - 6), 0, rng.randf_range(6, Karte.GH * C - 6))
		if G.astar.is_point_solid(G._sub(p)):
			continue
		if G.gruft and not G.gruft.eingang.is_empty() and Vector2(p.x - G.gruft.eingang.vorn.x, p.z - G.gruft.eingang.vorn.z).length() < 8.0:
			continue   # auf der Treppe zur Nebengruft fragt ein Fenster, und das Spiel steht: dann folgte die Figur dem Boden nicht
		h.global_position = p
		await get_tree().physics_frame
		await get_tree().physics_frame
		var q := h.global_position
		if absf(q.y - Gelaende.stand(q.x, q.z)) > 0.03:   # am Hang etwas eingesunken (4.5)
			fehl += 1
		if Gelaende.hoehe(q.x, q.z) > 0.5:
			huegel += 1
	check("Gelände: die Figur steht auf dem Boden (%d Abweichungen, %d Stellen auf Hügeln)" % [fehl, huegel], fehl == 0 and huegel >= 2)
	# Gegner: wer läuft, folgt dem Boden; wer schläft, wurde beim Aufbau daraufgestellt
	fehl = 0
	var n_f := 0
	for f in G.live_foes():
		if f.kind == "boss" or f.get("proc") != null:
			continue
		n_f += 1
		var q: Vector3 = f.global_position
		if minf(absf(q.y - Gelaende.hoehe(q.x, q.z)), absf(q.y - Gelaende.stand(q.x, q.z))) > 0.05:
			fehl += 1
	check("Gelände: Gegner stehen auf dem Boden (%d von %d weichen ab)" % [fehl, n_f], n_f > 5 and fehl == 0)
	# Leute, Truhen, Beute
	fehl = 0
	for p in G.leben.leute:
		var q: Vector3 = p.n.global_position
		if absf(q.y - Gelaende.hoehe(q.x, q.z)) > 0.4:
			fehl += 1
	for c in G.chests:
		var q: Vector3 = c.n.global_position
		if q.y > Gelaende.hoehe(q.x, q.z) + 0.05:
			fehl += 1
	check("Gelände: Leute und Truhen schweben nicht (%d)" % fehl, fehl == 0)
	var hp := h.global_position
	var b: Beute = G.drop("shard", hp, 1, "", hp + Vector3(0.7, 0, 0.4))
	await wait(0.1)
	check("Gelände: Beute liegt auf dem Boden", is_instance_valid(b) and absf(b.global_position.y - Gelaende.hoehe(b.global_position.x, b.global_position.z)) < 0.02)
	# Mauszeiger: der Strahl aus der Kamera trifft das Gelände, nicht die Ebene darunter
	var cam: Camera3D = G.cam
	var mitte := get_viewport().get_visible_rect().size * 0.5
	var ziel := Gelaende.strahl(cam.project_ray_origin(mitte), cam.project_ray_normal(mitte))
	check("Gelände: Mauszeiger trifft den Boden (%.2f m daneben)" % absf(ziel.y - Gelaende.hoehe(ziel.x, ziel.z)), absf(ziel.y - Gelaende.hoehe(ziel.x, ziel.z)) < 0.05)

# Feinschliff (4.5, Kritik von außen): Strahl schlank, Dumpalme ohne Wagenrad, Pflaster nur bis zur Mauer, Mauern auf
# der Karte als Striche, Fehlbetrag im Händlerfenster, Aufgabenliste in Ruhe knapp, Krüge im Weg zerbrechlich ohne
# Beute, warmer Lehm und helleres Holz, Figur am Hang eingesunken, Esel in Eselsgröße
func pruef_feinschliff(G: Node) -> void:
	if G == null:
		return
	var h: Hero = G.hero
	var k: Karte = G.karte
	var C := Karte.CELL
	# Strahl: schlanker Kern, Mantel mit Fäden, kleines Aufblitzen an der Hand
	G.hero_beam(h, 0.0)
	var s = h.get_meta("strahl") if h.has_meta("strahl") else null
	await wait(0.3)
	if s != null and is_instance_valid(s):
		check("Strahl des Re: schlank (Kern %.2f m, Mantel %.2f m, Hand %.1f m)" % [s.kern_mi.scale.x, s.halo_mi.scale.x if s.halo_mi else 0.0, s.hand.mesh.size.x],
			s.kern_mi.scale.x <= 0.12 and (s.halo_mi == null or s.halo_mi.scale.x <= 0.35) and s.hand.mesh.size.x <= 1.0)
	else:
		check("Strahl des Re: steht nach dem Wirken", false)
	# Dumpalme: Fächer in mehreren Ebenen (Spitzen über 2 m Höhe verteilt), nicht alle auf einer Höhe wie ein Rad
	var spannen := []
	for v in Pflanzen.SPIELARTEN.dum:
		var a: Array = Pflanzen.netz("dum", v).surface_get_arrays(0)
		var lo := 1e9
		var hi := -1e9
		for i in a[Mesh.ARRAY_VERTEX].size():
			if a[Mesh.ARRAY_COLOR][i].g > 0.5:   # Fächerspitzen (Flattern)
				lo = minf(lo, a[Mesh.ARRAY_VERTEX][i].y)
				hi = maxf(hi, a[Mesh.ARRAY_VERTEX][i].y)
		spannen.append(snappedf(hi - lo, 0.1))
	check("Dumpalme: Fächer in mehreren Ebenen (Höhenspanne der Spitzen %s m)" % [spannen], spannen.all(func(x): return x > 2.0))
	if not k.indoor and Gelaende.an:
		# Pflaster: außen an der dünnen Hausmauer kein Pflaster, auf der Linie ein Hauch, innen voll
		var gepr := 0
		var falsch := 0
		for b in k.bauten:
			for cy in range(b.y + 1, b.y + b.h - 1):
				if not k.wall(b.x, cy) or k.flr[Karte.gi(b.x + 1, cy)] != 2 or k.wall(b.x + 1, cy):
					continue
				var z: int = int(cy * C + 1)
				var aussen := Gelaende.maske_bild.get_pixel(int(b.x * C - Gelaende.x0), int(z - Gelaende.z0)).r
				var linie := Gelaende.maske_bild.get_pixel(int(b.x * C + 1 - Gelaende.x0), int(z - Gelaende.z0)).r
				var innen := Gelaende.maske_bild.get_pixel(int(b.x * C + 2 - Gelaende.x0), int(z - Gelaende.z0)).r
				gepr += 1
				if aussen > 0.02 or linie > 0.2 or innen < 0.9:
					falsch += 1
		check("Pflaster endet an der dünnen Mauer (%d Stellen geprüft, %d falsch)" % [gepr, falsch], gepr >= 3 and falsch == 0)
		# Karte: dünne Mauern als Striche, die Zellen selbst nicht mehr goldene Klötze
		var mk: KarteAnzeige = G.karte_ui
		var klotz := 0
		for y in Karte.GH:
			for x in Karte.GW:
				if k.wall(x, y) and Baukunst.duenn(k.stil_von(x, y)) and mk.img.get_pixel(x, y).a > 0.5:
					klotz += 1
		check("Karte: dünne Mauern als Striche (%d Striche, %d Klötze)" % [mk.striche.size(), klotz], mk.striche.size() > 20 and klotz == 0)
		# Hang: die Figur sinkt ein wenig ein, auf ebenem Grund nicht
		var steil_p := Vector3.INF
		for z in range(4, int(Karte.GH * C) - 4, 3):
			for x in range(4, int(Karte.GW * C) - 4, 3):
				var n := Gelaende.normale(x, z)
				if n.y < 0.93:
					steil_p = Vector3(x, 0, z)
					break
			if steil_p != Vector3.INF:
				break
		var eben_ok := absf(Gelaende.stand(G.start_pos.x, G.start_pos.z) - Gelaende.hoehe(G.start_pos.x, G.start_pos.z)) < 0.01
		check("Hang: die Figur steht etwas eingesunken, auf ebenem Grund genau auf dem Boden", eben_ok and steil_p != Vector3.INF and Gelaende.stand(steil_p.x, steil_p.z) < Gelaende.hoehe(steil_p.x, steil_p.z) - 0.03)
	# Leiste unten: sitzt am unteren Bildrand, statt ein Fünftel darüber zu schweben
	var le: Control = G.hud.leiste
	var unten: float = le.position.y + le.size.y
	check("Leiste unten sitzt am Bildrand (%.0f von %.0f)" % [unten, le.get_parent().size.y], unten > le.get_parent().size.y - 40.0)
	# Lehm warm, Holz nicht schwarz
	var tl: Color = Baukunst.schnitt(G, "lehm").get_shader_parameter("tint")
	check("Lehm warm getönt, Holz heller (Lehm %s, Holz %s)" % [tl, Baukunst.holz().albedo_color], tl.r > tl.g and tl.g > tl.b and tl.r - tl.b > 0.2 and Baukunst.holz().albedo_color.r > 1.4)
	# Krüge im Weg: zerbrechlich, aber ohne Ausrüstung
	var karg: Array = G.breakables.filter(func(br): return br.get("karg", false))
	if not karg.is_empty():
		var br: Dictionary = karg[0]
		var n_loot: int = G.loot.size()
		var n_br: int = G.breakables.size()
		G.smash_around(br.pos, 0.1)
		await wait(0.1)
		var neu: Array = G.loot.slice(n_loot)
		check("Krüge im Weg zerbrechen, ohne Ausrüstung (%d im Weg, %d neue Beute)" % [karg.size(), neu.size()], G.breakables.size() < n_br and not G.astar.is_point_solid(br.sub) and neu.all(func(b): return b.kind == "shard"))
	else:
		check("Krüge im Weg: in dieser Stunde stehen welche (Freiland)", k.indoor)
	# Esel in Eselsgröße
	if G.leben:
		var esel: Array = G.leben.tiere.filter(func(t): return t.art == "esel")
		if not esel.is_empty():
			check("Esel: größer als ein Schaf (%.2f)" % esel[0].gross, esel[0].gross > 1.15)
	# Aufgabenliste in Ruhe: schmal, nur Titelzeilen, kein Satz und kein Lohn
	var A: Aufgaben = G.hud.aufgaben
	A.wach_t = 0.0
	A.tipp_t = 0.0
	for id in A.zeilen:
		A.zeilen[id].satz_t = 0.0
	await wait(0.2)
	var sichtbar := 0
	for id in A.zeilen:
		var z: Dictionary = A.zeilen[id]
		if z.satz.visible or z.lohn.visible:
			sichtbar += 1
	check("Aufgabenliste in Ruhe: halb so breit, nur Titel und Zähler (%.0f × %.0f, %d Sätze sichtbar)" % [A.size.x, A.size.y, sichtbar], A.size.x < 236.0 and sichtbar == 0 and not A.l_kopf.visible)
	# Händler: ohne genug Scherben steht der Fehlbetrag im Knopf
	var hs: Array = G.orte.sites.filter(func(st): return st.kind == "haendler")
	if not hs.is_empty():
		var sh := Spiel.shards
		Spiel.shards = 0
		G.hud._close()
		get_tree().paused = false
		G.hero.global_position = frei_neben(G, hs[0].pos, 2.6)
		await wait(0.3)
		Haendler.oeffnen(G)
		await wait(0.3)
		var knoepfe: Array = G.hud.overlay.find_children("*", "Button", true, false) if G.hud.overlay else []
		var fehl: Array = knoepfe.filter(func(b): return b.has_meta("fehlt"))
		check("Händler: ohne Scherben zeigt der Knopf den Fehlbetrag (%d Knöpfe, „%s“)" % [fehl.size(), fehl[0].text.replace("\n", " / ") if not fehl.is_empty() else ""],
			not fehl.is_empty() and fehl[0].text.contains("es fehlen %d" % int(fehl[0].get_meta("fehlt"))))
		await key(KEY_ESCAPE)
		await wait(0.3)
		Spiel.shards = sh
# Nebengrüfte und Lichtkreis (4.6, Befund G1): Eingang in den Stunden 1 bis 4, hinab, jede Kammer erreichbar, Tür und
# Siegel mit Hebel, Falle löst aus und ist ausweichbar, Kleinhüter fällt, Schatz, hinauf mit erhaltenem Zustand,
# gleiche Gruft bei gleichem Samen. Wartet auf Zustände, setzt Stellen selbst.
func pruef_gruft(G: Node) -> void:
	if G == null or G.gruft == null:
		check("Gruft: Knoten der Nebengruft vorhanden", false)
		return
	if get_tree().paused:
		G.hud._close()
		get_tree().paused = false
	var gr: Gruft = G.gruft
	var h: Hero = G.hero
	check("Gruft: Grabeingang in Stunde 1 (%s)" % gr.titel, gr.hat_eingang())
	if not gr.hat_eingang():
		return
	check("Gruft: Eingang vom Anfang der Stunde erreichbar", not G.find_path(G.start_pos, gr.eingang.vorn).is_empty())
	check("Gruft: freiwilliger Eintrag in der Aufgabenliste", not G.orte.quest("gruft").is_empty())
	# gleicher Samen, gleiche Gruft; anderer Samen, andere
	var gw0 := Karte.GW
	var gh0 := Karte.GH
	Karte.GW = Karte.GRUFT_W
	Karte.GH = Karte.GRUFT_H
	var ks := []
	for s in [gr.samen, gr.samen, gr.samen + 1]:
		seed(s)
		var kk := Karte.new()
		kk.gen_gruft(gr.art)
		ks.append(kk)
	Karte.GW = gw0
	Karte.GH = gh0
	randomize()
	check("Gruft: zweimal derselbe Samen, zweimal dieselbe Gruft", ks[0].grid == ks[1].grid and ks[0].plan.start == ks[1].plan.start)
	check("Gruft: anderer Samen, andere Gruft", ks[0].grid != ks[2].grid)
	# Zustand draußen merken: ein besiegter Gegner, eine offene Truhe, die Zahl der Gegner, Gelände an
	# ein gewöhnlicher Gegner ohne Eigenschaften: Ein Champion kann im Tod zerfallen oder rufen, dann kämen draußen
	# zwei Gegner dazu, und die Zählung stimmte nicht (je nach Karte, schwankte)
	var lebend: Array = G.foes.filter(func(f): return f.state != Foe.St.DEAD and f.kind != "boss" and f.affixe.is_empty() and f.elite == "")
	var opfer: Foe = lebend[0] if not lebend.is_empty() else null
	if opfer:
		opfer.die()
	var truhe: Dictionary = G.chests[0] if not G.chests.is_empty() else {}
	if not truhe.is_empty():
		truhe.open = true
	var n_foes: int = G.foes.size()
	var foes0: Array = G.foes.duplicate()
	var karte0: Karte = G.karte
	await wait(0.3)
	var kills0: int = G.kills   # erst nach der Wartezeit: der Tod des Opfers zählt je nach Last ein Bild später (schwankte)
	h.global_position = gr.eingang.vorn
	await gr.hinab(false)
	await wait(0.4)
	var k: Karte = G.karte
	check("Gruft: hinab, eigene Karte (%d × %d, %s)" % [Karte.GW, Karte.GH, gr.art], gr.innen and k != karte0 and Karte.GW == Karte.GRUFT_W and k.plan.has("treppe"))
	check("Gruft: die Welt der Stunde ist beiseitegelegt", opfer == null or not opfer.is_inside_tree())
	check("Gruft: unten ist es dunkel (Lichtkreis)", G.dunkel.stufe == "gruft" and G.env.ambient_light_energy < float(G.dunkel.vorher.amb_e) * 0.6 and G.moon.light_energy == 0.0 and not Gelaende.an)
	# 4.6.5: ein Segen läuft auch unten ab (die Stunde ruht, Orte.tick läuft in der Gruft nicht)
	G.orte.buffs["sachmet"] = 0.25
	Spiel.segen["sachmet"] = true
	await wait(0.7)
	check("Gruft: ein Segen läuft auch in der Nebengruft ab", not G.orte.buffs.has("sachmet") and not Spiel.segen.has("sachmet"))
	# jede Kammer liegt im Raster am Weg, nur die Siegeltür und das Tor sperren
	var f0: PackedInt32Array = k.flood(int(k.plan.start.x), int(k.plan.start.y))
	var alle := true
	for r in k.plan.raeume:
		if f0[Karte.gi(int(r.cx), int(r.cy))] < 0:
			alle = false
	check("Gruft: jede Kammer ist erreichbar (%d Kammern)" % k.plan.raeume.size(), alle and k.plan.raeume.size() >= 8)
	var raum := func(rolle: String) -> Dictionary:
		for r in k.plan.raeume:
			if r.rolle == rolle:
				return r
		return {}
	var start: Vector3 = G.start_pos
	var schatz_p := Welt.cell_pos(k.plan.schatz)
	check("Gruft: die Siegeltür sperrt den Weg zum Schatz", G.find_path(start, schatz_p).is_empty())
	for f in G.foes:
		if f != gr.kleinhueter:
			f.die()   # die Rudel haben ihre eigenen Prüfungen; hier geht es um Türen, Fallen und den Kleinhüter
	await wait(0.3)
	h.inv = 0.0
	h.hp = h.max_hp
	# Holztür: geht auf, wenn man davorsteht
	var holz: Array = gr.tueren.filter(func(d): return d.art == "holz")
	if not holz.is_empty():
		h.global_position = holz[0].pos - Vector3(2.0, 0, 2.0).normalized() * 2.6 + Vector3(0, 0, 0)
		h.global_position = holz[0].pos + (start - holz[0].pos).normalized() * 2.4
		for i in 20:
			await wait(0.1)
			if holz[0].offen:
				break
		check("Gruft: die Holztür geht auf", holz[0].offen)
	# Hebel: das Siegel löst sich
	h.global_position = gr.hebel.pos + Vector3(0.6, 0, 0.6)
	var siegel: Dictionary = gr.tueren.filter(func(d): return d.art == "siegel")[0]
	for i in 40:
		await wait(0.1)
		if siegel.offen:
			break
	check("Gruft: der Hebel löst das Siegel", gr.hebel.gezogen and siegel.offen and not G.find_path(start, schatz_p).is_empty())
	# Druckplatte: wer weitergeht, entkommt; wer stehen bleibt, wird getroffen
	var platte: Dictionary = {}
	for e in gr.fallen.liste:
		if e.art == "pfeil":
			platte = e
	gr.fallen.ruhe = 0.0
	var aus0: int = gr.fallen.ausgeloest
	var traf0: int = gr.fallen.getroffen
	h.global_position = platte.pos
	for i in 20:
		await get_tree().physics_frame
		if platte.bis > 0.0:
			break
	var dd: Vector2 = platte.dir
	h.global_position = platte.pos + Vector3(-dd.y, 0, dd.x) * 2.6   # quer aus dem Streifen, den Gang entlang
	for i in 30:
		await wait(0.05)
		if gr.fallen.ausgeloest > aus0:
			break
	check("Gruft: die Druckplatte löst aus, wer weitergeht, entkommt", gr.fallen.ausgeloest > aus0 and gr.fallen.getroffen == traf0)
	platte.sperre = 0.0
	h.global_position = platte.pos
	h.inv = 0.0
	for i in 40:
		await wait(0.05)
		if gr.fallen.getroffen > traf0:
			break
	check("Gruft: wer stehen bleibt, wird getroffen", gr.fallen.getroffen > traf0)
	h.hp = h.max_hp
	# Kleinhüter: das Tor geht auf, er erwacht, sagt an und fällt
	var tor: Dictionary = gr.tueren.filter(func(d): return d.art == "hueter")[0]
	var zum_schatz: Vector3 = Welt.cell_pos(k.plan.schatz) - tor.pos
	h.global_position = tor.pos + (Vector3(signf(zum_schatz.x), 0, 0) if k.plan.tueren.filter(func(d): return d.art == "hueter")[0].achse == 0 else Vector3(0, 0, signf(zum_schatz.z))) * 2.2
	for i in 30:
		await wait(0.1)
		if tor.offen:
			break
	check("Gruft: das Tor des Kleinhüters geht auf", tor.offen)
	var kh: Foe = gr.kleinhueter
	h.inv = 9999.0
	kh.wake()
	h.global_position = Welt.cell_pos(k.plan.hueter) + Vector3(2.5, 0, 0)
	for i in 120:
		await wait(0.1)
		if gr.kh.phase == "ansage":
			break
	check("Gruft: %s sagt seinen Angriff am Boden an" % kh.disp_name, gr.kh.phase == "ansage")
	kh.hit(1e9, kh.global_position - kh.forward() * 3.0)   # von hinten und über 1e8: Schilde der Eigenschaften halten nicht
	for i in 30:
		await wait(0.1)
		if gr.fertig:
			break
	check("Gruft: der Kleinhüter fällt, der Schacht öffnet sich, der Spielstand merkt es", gr.fertig and gr.schacht.offen and Spiel.gesehen("gruft_%d" % Spiel.fall))
	# Schatz: die Prunktruhe und das Sichere dazu
	var loot0: int = G.loot.size()
	var habe0: int = Spiel.bag.size() + Spiel.eq.size() + Spiel.shards   # was davon gleich aufgehoben wird, zählt auch
	var funde0 := 0
	for a in Spiel.funde:
		funde0 += int(Spiel.funde[a])
	G._open_chest(gr.schatz.truhe)
	await wait(0.2)
	G.hud.press_primary()
	for i in 20:
		if gr.schatz.extra:
			break
		await wait(0.1)
	await wait(0.2)
	var funde1 := 0
	for a in Spiel.funde:
		funde1 += int(Spiel.funde[a])
	check("Gruft: Schatz mit sicherem Teil und Fundstück (Beute %d → %d, Funde %d → %d)" % [loot0, G.loot.size(), funde0, funde1], gr.schatz.extra and (G.loot.size() > loot0 or Spiel.bag.size() + Spiel.eq.size() + Spiel.shards > habe0) and funde1 == funde0 + 1)
	Bauwerk.kruege_entscheiden(gr, true)
	check("Gruft: die Krüge mit den Herzen von Sandtor sind entschieden", gr.kruege.done)
	if get_tree().paused:
		G.hud._close()
		get_tree().paused = false
	# hinauf durch den Schacht: draußen ist alles, wie es war
	h.global_position = gr.schacht.pos
	for i in 60:
		await wait(0.1)
		if not gr.innen and not gr.wechsel:
			break
	check("Gruft: durch den Schacht hinauf", not gr.innen and G.karte == karte0 and Karte.GW == gw0 and G.dunkel.stufe == "")
	var neue: Array = G.foes.filter(func(f): return not foes0.has(f)).map(func(f): return "%s/%s%s bei %s" % [f.typ, f.kind, " beschworen" if f.summoned else "", str(f.global_position.round())])
	check("Gruft: draußen erhalten (Gegner %d von %d, neu: %s, Besiegte %d von %d, der Besiegte liegt: %s, Truhe offen: %s, Gelände an: %s)" % [G.foes.size(), n_foes, str(neue), G.kills, kills0,
		str(opfer == null or (is_instance_valid(opfer) and opfer.state == Foe.St.DEAD and opfer.is_inside_tree())), str(truhe.is_empty() or truhe.open), str(Gelaende.an)],
		# alle von vorher sind noch da; dazugekommen sein darf nur, was ein wacher Champion draußen gerufen hat
		foes0.all(func(f): return G.foes.has(f)) and G.foes.all(func(f): return foes0.has(f) or f.summoned) and G.kills == kills0
		and (opfer == null or (opfer.state == Foe.St.DEAD and opfer.is_inside_tree())) and (truhe.is_empty() or truhe.open) and Gelaende.an)
	check("Gruft: die Figur steht vor dem Eingang", h.global_position.distance_to(gr.eingang.vorn) < 2.0)
	h.inv = 0.0
	# Stunden 2 bis 4: Eingang vorhanden und erreichbar, dort der Lichtkreis der Stunde
	for st in [2, 3, 4]:
		var alt := g()
		Spiel.max_fall = maxi(Spiel.max_fall, st)
		alt.go_hour(st)
		var neu: Node = null
		for i in 120:
			await wait(0.25)
			neu = g()
			if neu != null and neu != alt and neu.get("gruft") != null and neu.get("dunkel") != null:
				break
		var ok: bool = neu != null and neu != alt and neu.gruft != null and neu.gruft.hat_eingang()
		check("Gruft: Grabeingang in Stunde %d vorhanden und erreichbar" % st, ok and not neu.find_path(neu.start_pos, neu.gruft.eingang.vorn).is_empty())
		check("Gruft: Lichtkreis in der Gruft der Stunde %d" % st, neu != null and neu.dunkel.stufe == "stunde")
	var alt2 := g()
	alt2.go_hour(1)
	for i in 120:
		await wait(0.25)
		if g() != alt2 and g() != null and g().get("gruft") != null:
			break
	if get_tree().paused:
		await key(KEY_E)
		await wait(0.4)

# 4.7.2: was die Gegenprüfung gefunden hat. Eine frisch gebaute Stunde 1, deren Krugträger pruef_gruft schon besiegt hat
func pruef_technik() -> void:
	var G: Node = await _stunde_neu(g())
	if G == null or G.get("gruft") == null or not G.started:
		check("Technik: Stunde 1 läuft", false)
		return
	var h: Hero = G.hero
	h.inv = 9999.0
	await _technik_fenster(G)
	await _technik_sichern(G)
	await _technik_beute(G)
	await _technik_gruft(G)
	await _technik_hardcore()

func _stand() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(Spiel.DATEI)) if FileAccess.file_exists(Spiel.DATEI) else null
	return d if d is Dictionary else {}

func _alles_zu(G: Node) -> void:
	await wait(0.1)   # ein eben geöffnetes Fenster richtet sich noch ein
	G.hud._close()
	get_tree().paused = false
	await wait(0.2)

# Esc und B in Fenstern, die Pforte wartet auf die Sequenz, der König beginnt den neuen Versuch ohne altes Fenster
func _technik_fenster(G: Node) -> void:
	var wahl := [-1]
	var antworten := [["Hinab", func(): wahl[0] = 0], ["Später", func(): wahl[0] = 1]]
	G.hud.show_dialog("", "Probe", "", ["Text"], antworten)
	await wait(0.2)
	await pad_knopf(JOY_BUTTON_B)
	check("Technik: B am Gamepad nimmt die letzte Antwort, wie Esc", wahl[0] == 1 and G.hud.overlay == null)
	await _alles_zu(G)
	var teile: int = Spiel.eq.size() + Spiel.bag.size()
	G._aktende_lohn()
	await wait(0.4)
	check("Technik: der Lohn des Aktes bietet drei Stücke", G.hud.overlay != null and G.hud.dialog_opts.size() == 3)
	await key(KEY_ESCAPE)
	await pad_knopf(JOY_BUTTON_B)
	check("Technik: Esc und B nehmen beim Lohn des Aktes kein Stück", G.hud.overlay != null and Spiel.eq.size() + Spiel.bag.size() == teile and not Spiel.gesehen(G._akt_lohn_key()))
	G.akt_lohn_genommen = false
	await _alles_zu(G)
	G.pad = false
	var B: Foe = G.boss
	if B.kampf:
		B.kampf.fenster_t = 9.0
		B.kampf.zuruecksetzen()
	check("Technik: nach einer Niederlage ist das Fenster des Königs zu", B.kampf != null and B.kampf.fenster_t == 0.0)
	# Pforte: solange die Sequenz nach dem Hüter aussteht, fragt sie nicht
	var ort: Vector3 = G.hero.global_position
	G._build_gate(ort)
	G.nach_offen = true
	G.gate_t = 4.0
	for i in 10:
		G.hero.global_position = ort
		await wait(0.05)
	var still: bool = G.hud.overlay == null
	G._nach_szene(Szenen.nach(1))   # im Testlauf wird nichts gezeigt: sie gilt gleich als vorbei
	for i in 20:
		if G.hud.overlay != null:
			break
		G.hero.global_position = ort
		await wait(0.05)
	check("Technik: die Pforte wartet, bis die Sequenz nach dem Hüter vorbei ist", still and not G.nach_offen and G.hud.overlay != null)
	G.gate.queue_free()
	G.gate = null
	await _alles_zu(G)

# Zwischendurch sichern und anhalten: in Prüfläufen ruht beides, hier wird es eingeschaltet
func _technik_sichern(G: Node) -> void:
	check("Technik: in Prüfläufen sichert und hält nichts von selbst an", not G.waechter)
	Spiel.speichern()
	G.waechter = true
	Spiel.shards += 7
	Spiel.xp += 1.0
	G.sicher_t = 0.0
	await wait(0.2)
	check("Technik: Scherben und Erfahrung werden im Takt gesichert", int(_stand().get("shards", -1)) == Spiel.shards and absf(float(_stand().get("xp", -1.0)) - Spiel.xp) < 0.01 and G.sicher_t > 10.0)
	Spiel.shards += 7
	G.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	check("Technik: beim Schließen wird gesichert", int(_stand().get("shards", -1)) == Spiel.shards)
	Spiel.shards += 7
	G.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check("Technik: verliert das Fenster den Fokus, wird gesichert", int(_stand().get("shards", -1)) == Spiel.shards)
	await wait(0.7)
	check("Technik: ohne Fokus geht das Menü auf, mit Fokus nicht (Fokus: %s)" % DisplayServer.window_is_focused(), G.hud.menu_open != DisplayServer.window_is_focused())
	await _alles_zu(G)
	Spiel.tab_verborgen.emit()
	check("Technik: ein verborgener Tab hält das Spiel an, das Menü ist offen", G.hud.menu_open and get_tree().paused)
	await _alles_zu(G)
	G.toggle_bag()
	Spiel.tab_verborgen.emit()
	check("Technik: über einem offenen Fenster geht kein Menü auf", G.hud.bag_open and not G.hud.menu_open)
	await _alles_zu(G)
	G.waechter = false
	Spiel.tab_verborgen.emit()
	check("Technik: im Prüflauf bleibt das Spiel dabei an", not G.hud.menu_open and not get_tree().paused)

# Sonnenrichter erst beim Aufheben gemerkt; das besondere Stück des Händlers ist nie legendär
func _technik_beute(G: Node) -> void:
	var hd: Dictionary = G.hdef
	var stunde := 1
	for i in range(1, 13):
		if str(Stunden.def(i).boss.get("look", "")) == "koenig":
			stunde = i
	G.hdef = Stunden.def(stunde)
	Spiel.wissen.erase("legende_sun")
	var weit: Vector3 = G.hero.global_position + Vector3(30, 0, 0)
	var sonne := func() -> Array: return G.loot.filter(func(b): return b.kind == "item" and str(b.item.get("leg", "")) == "sun")
	Beuteplan.hueter(G, weit)
	Beuteplan.hueter(G, weit)
	var liegen: Array = sonne.call()
	check("Technik: liegen gelassen fällt der Sonnenrichter beim nächsten Mal wieder (%d)" % liegen.size(), liegen.size() == 2 and not Spiel.gesehen("legende_sun"))
	if not liegen.is_empty():
		var tasche: Array = Spiel.bag
		var it: Dictionary = liegen[0].item
		Spiel.bag = []
		var wo := Spiel.take_item(it)
		if wo == "angelegt":
			Spiel.eq.erase(it.slot)
			Spiel.calc()
		Spiel.bag = tasche
		Beuteplan.hueter(G, weit)
		check("Technik: aufgehoben und verkauft fällt er nicht noch einmal", Spiel.gesehen("legende_sun") and not Beuteplan.hat_legende("sun") and sonne.call().size() == 2)
	G.hdef = hd
	for b in G.loot.filter(func(x): return x.global_position.distance_to(weit) < 8.0):
		G.loot.erase(b)
		b.queue_free()
	var saat := Spiel.saat
	var handel := Spiel.handel
	Spiel.handel = {}   # auch schon Gekauftes wieder anbieten
	var leg := 0
	var anders := 0
	var zahl := 0
	for i in 150:
		Spiel.saat = i * 2 + 1
		for fall in [1, 4, 9]:
			for o in Haendler.angebot(fall):
				if o.id == "besonders":
					zahl += 1
					leg += 1 if o.it.has("leg") or int(o.it.rar) == 3 else 0
					anders += 0 if Daten.clean_item(JSON.parse_string(JSON.stringify(o.it))).get("name", "") == o.it.name else 1
	Spiel.saat = saat
	Spiel.handel = handel
	check("Technik: das besondere Stück des Händlers ist nie legendär und nach dem Laden dasselbe (%d Angebote)" % zahl, zahl == 450 and leg == 0 and anders == 0)

# Nebengruft: ein früherer Sieg nimmt nichts vorweg, während der Blende geht kein Fenster auf, die Oberwelt hört unten
# nicht zu, und mit der Stunde vergeht auch die beiseitegelegte Welt
func _technik_gruft(G: Node) -> void:
	var gr: Gruft = G.gruft
	var h: Hero = G.hero
	check("Technik: Gruft in einer früheren Stunde geschafft, in dieser noch offen", gr.frueher and not gr.fertig and not G.orte.quest("gruft").done)
	h.global_position = gr.eingang.vorn
	await wait(0.2)
	await _alles_zu(G)
	gr.hinab(true)
	await wait(0.05)
	var gedrueckt := 0
	var auf := 0
	for t in [KEY_I, KEY_K, KEY_TAB, KEY_ESCAPE, KEY_F9]:
		if gr.wechsel:   # die Blende dauert 0,7 s
			await key(t, 0.03)
			gedrueckt += 1
			auf += 1 if G.hud.overlay != null or G.get_node("Meldung").offen else 0
	check("Technik: während der Blende zur Gruft öffnet keine Taste ein Fenster (%d Tasten)" % gedrueckt, gedrueckt == 5 and auf == 0)
	for i in 100:
		if gr.innen and not gr.wechsel:
			break
		await wait(0.1)
	check("Technik: unten läuft das Spiel, kein Fenster ist offen", gr.innen and not get_tree().paused and G.hud.overlay == null)
	for f in G.foes:
		f.process_mode = Node.PROCESS_MODE_DISABLED
	# ein Klick auf die Stelle, an der oben die Figur der Stunde steht
	G.orte.talked = true
	h.process_mode = Node.PROCESS_MODE_DISABLED
	h.global_position = G.orte.npc.pos + Vector3(1.0, 0, 0)
	h.reset_physics_interpolation()
	G._place_cam(0.0, true)
	await wait(1.0)   # die Kamera muss stehen: sonst liegt unter dem Zeiger beim Klick schon ein anderer Ort
	var nah: bool = G.orte.near_npc()
	var ziel: Vector2 = G.cam.unproject_position(G.orte.npc.pos)
	await mouse(ziel, MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	var getroffen: bool = G.mouse_ground().distance_to(G.orte.npc.pos) < 1.8
	await mouse(ziel, MOUSE_BUTTON_LEFT, false)
	await wait(0.1)
	check("Technik: ein Klick unten spricht nicht mit den Leuten der Oberwelt (%s %s)" % [nah, getroffen], nah and getroffen and G.hud.overlay == null)
	h.process_mode = Node.PROCESS_MODE_INHERIT
	# Krüge: erst nach dem Krugträger, der auch diesmal erst fallen muss
	h.global_position = gr.kruege.pos + Vector3(0, 0, 2.0)
	await wait(0.4)
	check("Technik: die Krüge fragen erst, wenn der Krugträger in dieser Stunde gefallen ist", G.hud.overlay == null and not gr.kruege.done)
	await _alles_zu(G)
	h.global_position = Welt.cell_pos(gr.karte.plan.start)
	gr.kleinhueter.process_mode = Node.PROCESS_MODE_INHERIT
	gr.kleinhueter.hit(1e9, gr.kleinhueter.global_position - gr.kleinhueter.forward() * 3.0)
	for i in 30:
		if gr.fertig:
			break
		await wait(0.1)
	check("Technik: auch beim zweiten Mal öffnet sein Fall den Schacht", gr.fertig and gr.schacht.offen)
	# Stunde von unten verlassen, und ein Champion ist eben erst gefallen
	var ids := []
	for n in gr.draussen.knoten:
		if is_instance_valid(n):   # was beim Hinabsteigen gerade verging (Funken, Ringe), ist schon fort
			ids.append(n.get_instance_id())
	var spaet := [0]
	Affixe._spaeter(G, 0.3, func(): spaet[0] += 1)
	Affixe.zerfall(gr.champion)
	var neu := await _stunde_neu(G)
	await wait(2.2)   # so lange lief der Zeitgeber des Zerfalls: Ein Fehler stünde als SCRIPT ERROR im Protokoll
	var uebrig := ids.filter(func(i): return is_instance_id_valid(i)).size()
	check("Technik: mit der Stunde vergeht die beiseitegelegte Welt (%d Knoten, übrig %d)" % [ids.size(), uebrig], neu != null and ids.size() > 50 and uebrig == 0)
	check("Technik: was ein Champion später tun wollte, vergeht mit der Stunde", spaet[0] == 0)

func _stunde_neu(alt: Node) -> Node:
	alt.go_hour(1)
	for i in 160:
		await wait(0.25)
		var n := g()
		if n != alt and n != null and n.get("aufbau_fertig"):
			await _alles_zu(n)
			n.begin()
			await wait(0.3)
			return n
	return null

# Hardcore: Nach dem Tod schreibt nichts den Stand neu, bis es eine neue Figur gibt
func _technik_hardcore() -> void:
	var G: Node = g()
	Spiel.speichern()
	var sicher := FileAccess.get_file_as_string(Spiel.DATEI)
	Spiel.hc = true
	Spiel.speichern()
	G.waechter = true
	Spiel.wissen.erase("vo_death")
	G.hero.inv = 0.0
	for i in 5:
		if not G.hero.dead:
			G.hero.hurt(1e9, G.hero.global_position + Vector3(1, 0, 0))
	await wait(2.2)
	Spiel.merke("probe_nach_dem_tod")
	G.stand_sichern()
	G.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	Spiel.speichern()
	check("Technik: eine gefallene Hardcore-Figur wird nie neu gespeichert, auch nicht als Sicherung", G.hero.dead and G.hud.overlay != null and Spiel.gesehen("vo_death")
		and [Spiel.DATEI, Spiel.SICHERUNG, Spiel.DATEI + ".neu"].all(func(p): return not FileAccess.file_exists(p)))
	Spiel.neue_figur("ermittler", 0, false)
	check("Technik: die nächste Figur wird wieder gespeichert", FileAccess.file_exists(Spiel.DATEI) and not Spiel.gefallen)
	_datei_schreiben(Spiel.DATEI, sicher)
	Spiel.laden()
	Spiel.calc()
	await _stunde_neu(G)

# Bildrate (4.6.2, bildrate.gd): höchstens ein Licht mit Schatten, kurzer Mondschatten, Wirkungen ohne Schatten,
# Teilchen fern vom Bild ruhen, die Karte malt nur bei Neuem, die Waage zeichnet nur, wenn sie sich bewegt,
# im Browser eine Grenze der 3D-Bildpunkte je Stufe. (Zeichenaufrufe zählt nur der Messlauf mit Bild: --leistung.)
# 4.6.5: vier Fehler, die der Auftraggeber vermutet und der Code bestätigt hat
func pruef_verlaesslich(G: Node) -> void:
	if G == null or G.get("hud") == null:
		check("Verlässlich: Spiel vorhanden", false)
		return
	# ein Fenster antwortet nur einmal, auch bei zwei Drücken im selben Bild: einmal der einzelne Knopf, einmal eine Antwort
	var n := [0]
	G.hud.show_dialog("PROBE", "Doppelter Druck", "", ["Zwei Klicks im selben Bild."], [["Nehmen", func(): n[0] += 1]])
	await wait(0.2)
	var kn: Button = G.hud.primary_btn
	if kn == null:
		check("Verlässlich: das Probefenster hat einen Knopf", false)
		G.hud._close()
	else:
		kn.pressed.emit()
		kn.pressed.emit()
		check("Verlässlich: zwei Drücke im selben Bild lösen den Knopf nur einmal aus (%d)" % n[0], n[0] == 1 and G.hud.overlay == null)
	n[0] = 0
	G.hud.show_dialog("PROBE", "Doppelter Druck", "", ["Zwei Antworten."], [["Die eine", func(): n[0] += 1], ["Die andere", func(): n[0] += 10]])
	await wait(0.2)
	var an: Array = G.hud.antwort_btns.duplicate()
	if an.size() < 2:
		check("Verlässlich: das Probefenster hat zwei Antworten", false)
		G.hud._close()
	else:
		an[0].pressed.emit()
		an[1].pressed.emit()
		an[0].pressed.emit()
		check("Verlässlich: nach der ersten Antwort zählt keine zweite mehr (%d)" % n[0], n[0] == 1 and G.hud.overlay == null)
	get_tree().paused = false
	await wait(0.2)
	# „Ton aus“ überlebt den Wechsel der Stunde (der Ton-Knoten entsteht dort neu und liest die Einstellungen)
	G.sfx.set_muted(true)
	var neu_sfx := Sfx.new()
	G.add_child(neu_sfx)
	await wait(0.1)
	check("Verlässlich: „Ton aus“ gilt auch für den nächsten Ton-Knoten", neu_sfx.muted and AudioServer.is_bus_mute(0))
	neu_sfx.queue_free()
	G.sfx.set_muted(false)
	check("Verlässlich: „Ton an“ stellt den Ton wieder her", not AudioServer.is_bus_mute(0) and float(Spiel.einst.stumm) == 0.0)
	# der Sonnenrichter fällt beim König ohne Namen, einmal je Figur
	var koenig := -1
	for i in Stunden.ACT.size():
		if str(Stunden.ACT[i].boss.get("look", "")) == "koenig":
			koenig = i
	_spielstand_netz()
	check("Verlässlich: es gibt die Stunde des Königs ohne Namen", koenig >= 0)
	check("Verlässlich: die Figur hat den Sonnenrichter noch nicht", not Beuteplan.hat_legende("sun"))
	var probe := Spiel.new_item(4, 3, {"slot": "waffe", "leg": "sun"})
	check("Verlässlich: der Sonnenrichter lässt sich erzeugen (%s)" % str(probe.get("name", "?")), str(probe.get("leg", "")) == "sun")
	Spiel.bag.append(probe)
	check("Verlässlich: wer ihn hat, bekommt keinen zweiten", Beuteplan.hat_legende("sun"))
	Spiel.bag.erase(probe)
	# Steuerung: die Tasche liegt auf I, Tab öffnet die Karte (die Hilfe nannte bis 4.6.4 beide für die Tasche)
	await key(KEY_TAB)
	await wait(0.3)
	check("Verlässlich: Tab öffnet die Karte, nicht die Tasche", G.hud.karte_open and not G.hud.bag_open)
	await key(KEY_TAB)
	await wait(0.3)

func pruef_leistung(G: Node) -> void:
	if get_tree().paused:
		G.hud._close()
		get_tree().paused = false
	var vor: bool = G.low_gfx
	G.auto_low_done = true
	G.set_low(false, true)
	var schattig := func() -> int:
		return G.find_children("*", "Light3D", true, false).filter(func(l): return l.is_visible_in_tree() and l.shadow_enabled).size()
	check("Bildrate: draußen wirft nur der Mond Schatten (%d Lichter mit Schatten)" % schattig.call(), Bildrate.LATERNE_DRAUSSEN or (schattig.call() == 1 and G.moon.shadow_enabled and not G.hero.lantern.shadow_enabled))
	check("Bildrate: der Mondschatten reicht so weit wie das Bild (%.0f m)" % G.moon.directional_shadow_max_distance, G.moon.directional_shadow_max_distance <= 50.0)
	G.dunkel.setzen("gruft")
	check("Bildrate: in der Gruft wirft nur die Laterne Schatten", schattig.call() == 1 and G.hero.lantern.shadow_enabled and not G.moon.shadow_enabled)
	G.dunkel.setzen("")
	check("Bildrate: zurück im Freiland wieder der Mond", G.moon.shadow_enabled and G.hero.lantern.shadow_enabled == Bildrate.LATERNE_DRAUSSEN)
	G.set_low(true, true)
	check("Bildrate: auf niedriger Stufe kein Schatten", schattig.call() == 0)
	G.set_low(false, true)
	# was im Kampf entsteht, wirft keinen Schatten
	var probe := [CPUParticles3D.new(), Label3D.new(), Sprite3D.new()]
	var leucht := MeshInstance3D.new()
	leucht.mesh = SphereMesh.new()
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	leucht.material_override = lm
	probe.append(leucht)
	var fest := MeshInstance3D.new()
	fest.mesh = BoxMesh.new()
	probe.append(fest)
	for n in probe:
		G.add_child(n)
	check("Bildrate: Teilchen, Schilder, Bildtafeln und Leuchtendes ohne Schatten, Festes mit", probe.slice(0, 4).all(func(n): return n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) and fest.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for n in probe:
		n.queue_free()
	var boden: Array = G.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.get_meta("gelaende_fest", false))
	check("Bildrate: das Gelände wirft keinen Schatten (%d Stücke), was darauf steht, schon" % boden.size(),
		not boden.is_empty() and boden.all(func(n): return n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	# Teilchen der Welt: fern vom Bild ruhen sie, nah laufen sie
	var feuer := CPUParticles3D.new()
	G.add_child(feuer)
	feuer.global_position = G.cam_pos + Vector3(80, 0, 0)
	Bildrate._teilchen.append(feuer)
	Bildrate.ferne(G)
	var fern_ruht: bool = feuer.process_mode == Node.PROCESS_MODE_DISABLED
	feuer.global_position = G.cam_pos + Vector3(3, 0, 0)
	Bildrate.ferne(G)
	check("Bildrate: Teilchen fern vom Bild ruhen, nahe laufen", fern_ruht and feuer.process_mode == Node.PROCESS_MODE_INHERIT)
	feuer.queue_free()
	# Karte und Waage: in Ruhe kein neues Malen
	var ku: KarteAnzeige = G.karte_ui
	var m0: int = ku.malzahl
	var w: Herzwaage = G.hud.herzwaage
	await wait(0.6)
	var z0: int = w.zeichnungen
	await wait(1.0)
	check("Bildrate: die Karte malt ihr Bild in Ruhe nicht neu (%d mal)" % (ku.malzahl - m0), ku.malzahl - m0 <= 1)
	check("Bildrate: die Waage zeichnet in Ruhe nicht neu (%d mal in 1 s)" % (w.zeichnungen - z0), w.zeichnungen - z0 <= 2)
	ku.seen[0] = 1 - ku.seen[0]
	await wait(0.5)
	check("Bildrate: deckt sich etwas auf, malt die Karte neu", ku.malzahl > m0)
	ku.seen[0] = 1 - ku.seen[0]
	# Browser: große Bildschirme rechnen die 3D-Welt mit begrenzten Bildpunkten, jede Stufe mit weniger
	var px := 3440.0 * 1440.0
	var mp := []
	for st in 4:
		var a: float = Bildrate.anteil(st, G.GUETE_3D[st], px, true)
		mp.append(px * a * a / 1000000.0)
	check("Bildrate: im Browser bei 3440 × 1440 je Stufe weniger 3D-Bildpunkte (%s Mio.)" % ", ".join(mp.map(func(x): return "%.1f" % x)),
		mp[0] <= 2.9 and mp[1] < mp[0] * 0.6 and mp[2] < mp[1] and mp[3] < mp[2] and is_equal_approx(Bildrate.anteil(0, 1.0, 1280.0 * 720.0, true), 1.0) and is_equal_approx(Bildrate.anteil(0, 1.0, px, false), 1.0))
	# Automatik: ruckelt es (jedes dritte Bild über 40 ms), obwohl die Rate im Mittel noch über 30 liegt, senkt sie
	var q := Guete.new()
	q.basis = 0
	q.setze(0)
	var bilder := [0.016, 0.016, 0.06]
	var t := 0.0
	var i := 0
	while t < 7.0:
		var b: float = bilder[i % 3]
		q.schritt(36.0, b, b)
		t += b
		i += 1
	var ruckelnd := q.stufe
	var q2 := Guete.new()
	q2.basis = 0
	q2.setze(0)
	t = 0.0
	while t < 7.0:
		q2.schritt(36.0, 0.028, 0.028)
		t += 0.028
	check("Bildrate: die Automatik senkt auch bei Ruckeln mit ordentlicher Rate (Stufe %d), gleichmäßige 36 Bilder/s bleiben (Stufe %d)" % [ruckelnd, q2.stufe], ruckelnd == 1 and q2.stufe == 0)
	G.set_low(vor, true)
# Sand ohne Kanten (4.6.2): glatte Normalen über das ganze Netz, auch über Stückgrenzen; jede Ecke von ihren Dreiecken
# geteilt (keine flache Schattierung); Rippel und Korn im Shader statt des wiederholten Sandfotos; Korn mit Mipmaps;
# warme Farbe; auf jeder Grafikstufe derselbe Sand-Weg; Rechenzeit des Aufbaus gemessen.
func pruef_sand(G: Node) -> void:
	if G == null or G.karte.indoor:
		return
	var mat: ShaderMaterial = G.boden_mat("sand_aussen", true)
	var netze := []
	for c in G.get_children():
		if c is MeshInstance3D and c.has_meta("gelaende_fest") and c.mesh is ArrayMesh and c.mesh.surface_get_material(0) == mat:
			netze.append(c.mesh)
	# Normalen: an jeder Ecke wie aus dem Höhenraster, an Nähten in beiden Stücken gleich; keine doppelten Ecken
	var gesehen := {}
	var naht := 0
	var naht_schief := 0
	var doppelt := 0
	var falsch := 0
	var ecken := 0
	for am in netze:
		var arr: Array = am.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		ecken += v.size()
		var hier := {}
		for i in v.size():
			var key := Vector2i(roundi(v[i].x), roundi(v[i].z))
			if hier.has(key):
				doppelt += 1
			hier[key] = true
			if gesehen.has(key):
				naht += 1
				if (gesehen[key] as Vector3).dot(nr[i]) < 0.9999:
					naht_schief += 1
			else:
				gesehen[key] = nr[i]
			var innen: bool = v[i].x > Gelaende.x0 + 1.5 and v[i].z > Gelaende.z0 + 1.5 and v[i].x < Gelaende.x0 + Gelaende.nx - 2.5 and v[i].z < Gelaende.z0 + Gelaende.nz - 2.5
			if innen and nr[i].dot(Gelaende.normale(v[i].x, v[i].z)) < 0.995:
				falsch += 1
		if idx.size() < v.size() * 3:   # ein Gitter teilt jede innere Ecke unter sechs Dreiecken
			doppelt += 1
	check("Sand: Bodennetz da (%d Stücke, %d Ecken)" % [netze.size(), ecken], netze.size() > 10 and ecken == Gelaende.ecken)
	# Lichter je Stück: Der Kompatibilitäts-Renderer nimmt höchstens acht Lichter je Ding; mehr fallen weg, und das
	# Licht endet dann als gerade Kante an der Stückgrenze. Gezählt wird um den Eingang (Feuerschalen, Werkstatt).
	var lichter_max := 0
	var c0: Vector3 = G.start_pos
	for c in G.get_children():
		if not (c is MeshInstance3D and c.has_meta("gelaende_fest") and c.mesh is ArrayMesh and c.mesh.surface_get_material(0) == mat):
			continue
		var bx: AABB = c.mesh.get_aabb()
		if bx.get_center().distance_to(c0) > 30.0:
			continue
		lichter_max = maxi(lichter_max, Gelaende.lichter_an(G, bx))
	check("Sand: höchstens acht Lichter je Stück um den Eingang (%d)" % lichter_max, lichter_max <= 8)
	check("Sand: Normalen an den Stücknähten gleich (%d Nahtecken, %d abweichend)" % [naht, naht_schief], naht > 100 and naht_schief == 0)
	check("Sand: geteilte Ecken, keine flache Schattierung (%d doppelt), Normalen wie das Gelände (%d abweichend)" % [doppelt, falsch], doppelt == 0 and falsch == 0)
	# Shader: Rippel und Korn selbst gerechnet, Korn mit Mipmaps und linearer Filterung, keine nächste-Nachbar-Filter
	var code: String = mat.shader.code
	var korn: Texture2D = mat.get_shader_parameter("tex_korn")
	var imp := ConfigFile.new()
	var mip := imp.load("res://textures/sandkorn.png.import") == OK and bool(imp.get_value("params", "mipmaps/generate", false))
	check("Sand: Rippel im Shader, Korn mit Mipmaps (%s)" % ("ja" if mip else "nein"),
		mat.get_shader_parameter("gelaende") == true and korn != null and mip and "rippel(" in code and "fwidth(" in code
		and "uniform sampler2D tex_korn : filter_linear_mipmap" in code and not "filter_nearest" in code)
	# Farbe: warm (rot vor grün vor blau) und hell genug für die Nacht
	var sf: Color = mat.get_shader_parameter("sand_farbe")
	check("Sand: warme Farbe %s" % str(sf), sf.r > sf.g and sf.g > sf.b and sf.b > 0.3 and sf.get_luminance() > 0.6)
	# jede Grafikstufe: derselbe Sand-Weg, das Netz bleibt (keine gröbere Schattierung), nur der Aufwand sinkt
	var von_hand: bool = Protokoll.guete_von_hand
	var stufe0: int = G.guete
	var stufen_ok := true
	for st in 4:
		G.guete_von_hand(st)
		await wait(0.1)
		var ecken_jetzt := 0
		for c in G.get_children():
			if c is MeshInstance3D and c.has_meta("gelaende_fest") and c.mesh is ArrayMesh and c.mesh.surface_get_material(0) == mat:
				ecken_jetzt += c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
		stufen_ok = stufen_ok and ecken_jetzt == ecken and mat.get_shader_parameter("gelaende") == true and mat.get_shader_parameter("use_normal") == (st == 0)
		# ohne Schatten scheint der Mond heller (main.gd › MOND_OHNE_SCHATTEN), sonst wäre der Sand braungrau
		stufen_ok = stufen_ok and G.moon.light_color == (G.MOND if st == 0 else G.MOND_OHNE_SCHATTEN)
	if von_hand:
		G.guete_von_hand(stufe0)
	else:
		G.guete_von_hand(-1)
	check("Sand: auf jeder Grafikstufe dasselbe Netz, derselbe Sand-Weg und der Mond ausgeglichen", stufen_ok)
	var z: Dictionary = Gelaende.zeiten
	var summe := 0.0
	for t in z.values():
		summe += t
	check("Sand: Aufbau in Schritten gemessen (%.0f ms: %s)" % [summe, str(z)], z.size() == Gelaende.SCHRITTE.size() and summe < 4000.0)
# Start und Laden (4.6.2, Helfer M): Die Stunde entsteht in Schritten hinter der Tafel (aufbau.gd), der Knopf wartet
# auf die Welt, das Überspringen des Auftakts führt sofort zurück, die Porträts behalten auf breiten Karten das Gesicht.
func pruef_start() -> void:
	# a) Aufbau in Schritten: dieselbe Stunde noch einmal, diesmal so, wie sie im Spiel entsteht
	var alt := g()
	var fall := Spiel.fall
	Aufbau.gestuft_erzwingen = true
	alt.go_hour(fall)
	var G: Node = null
	for i in 200:
		await get_tree().process_frame
		G = g()
		if G != null and G != alt and G.get("hud") != null and G.hud.overlay != null:
			break
	var frueh: bool = G != null and G != alt and not G.aufbau_fertig
	var knopf_frueh: Button = G.hud.primary_btn if G != null and G.get("hud") != null else null
	var text_frueh := knopf_frueh.text if knopf_frueh else ""
	check("Start: die Tafel steht, bevor die Welt fertig ist (%s)" % ("ja" if frueh else "nein"), frueh and G.hud.overlay != null)
	check("Start: der Knopf wartet und zeigt den Fortschritt („%s“)" % text_frueh.strip_edges(), knopf_frueh != null and knopf_frueh.disabled and "entsteht" in text_frueh)
	check("Start: „Eintreten“ geht nicht, solange die Welt entsteht", frueh and not G.hud.press_primary() and not G.started)
	var t0 := Time.get_ticks_msec()
	while G != null and not G.welt_bereit() and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Aufbau.gestuft_erzwingen = false
	check("Start: die Welt steht nach %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0), G != null and G.welt_bereit())
	# Jedes Bild des Aufbaus bleibt kurz; nur der Sand (gelaende.gd, eigenes Revier) rechnet noch am Stück.
	# Die Grenze ist großzügig (unter Last rechnen mehrere Läufe zugleich): Vorher stand alles in einem einzigen Bild.
	var laengstes := 0.0
	var wo := ""
	for b in Aufbau.bild_zeiten:
		if b[1] != "boden" and b[0] > laengstes:
			laengstes = b[0]
			wo = b[1]
	check("Start: Aufbau in %d Bildern, das längste ohne den Sand %.0f ms (bei %s)" % [Aufbau.bild_zeiten.size(), laengstes, wo], Aufbau.bild_zeiten.size() >= 8 and laengstes < 400.0)
	await wait(1.2)
	var knopf: Button = G.hud.primary_btn
	check("Start: danach ist „Eintreten“ frei und heißt wieder so", knopf != null and not knopf.disabled and "Eintreten" in knopf.text)
	check("Start: dieselbe Karte wie im Zug gebaut (Gegner %d, Truhen %d)" % [G.foes.size(), G.chests.size()], G.foes.size() > 10 and G.chests.size() > 0 and G.karte != null)
	# b) Überspringen: Esc beendet den Auftakt sofort (Ausblenden 0,45 s), danach steht wieder die Tafel
	var fertig := [false]
	Szene.spielen(G, "auftakt", func(): fertig[0] = true, true)
	await wait(1.5)
	# gemessen in Spielzeit (Summe der Bildschritte): unter Last läuft die Uhr dem Spiel davon, das Ausblenden nicht
	var dauer := 0.13   # so lange hält key() die Taste samt Nachlauf
	await key(KEY_ESCAPE)
	while not fertig[0] and dauer < 5.0:
		await get_tree().process_frame
		dauer += get_process_delta_time()
	check("Start: Überspringen des Auftakts ist nach %.2f s durch" % dauer, fertig[0] and dauer < 1.2 and not Szene.laeuft())
	check("Start: nach dem Überspringen steht die Tafel, das Spiel wartet", G.hud.overlay != null and not G.started)
	await key(KEY_E)
	await wait(0.5)
	check("Start: E betritt die Stunde", G.started and not get_tree().paused)
	# c) Porträts: breite Karte (Ultrabreitbild) und schmale; der Ausschnitt beginnt über dem Kopf und schließt die Augen ein
	var ts := Vector2(540, 723)
	for karte in [Vector2(260, 108), Vector2(200, 108), Vector2(240, 150)]:
		var r := Titelbuehne.teil(ts, karte, Titelbuehne.PORTRAET_FOKUS)
		var oben := r.position.y / ts.y
		var unten := r.end.y / ts.y
		check("Titel: Porträt auf %dx%d zeigt Kopf und Augen (Bild %.0f–%.0f %% der Höhe)" % [karte.x, karte.y, oben * 100.0, unten * 100.0], oben <= 0.12 and unten >= 0.36)

# Webfassung auf dem Prozessor (4.6.3): Rechenzeit zerteilt, Animationen nur im Bild, die Karte erst mit dem Eintreten,
# der Sand des Aufbaus in kleinen Stücken, Titelvideo im Browser als HTML-Video, Rechentempo des Browsers.
func pruef_web() -> void:
	# a) Rechenzeit: jedes Bild in Teile zerlegt, Animationen in ihrem eigenen Band
	Protokoll.rechenzeit.abholen()
	for i in 6:
		await get_tree().process_frame
	var rz: Dictionary = Protokoll.rechenzeit.abholen()
	check("Web: Rechenzeit zerteilt jedes Bild (%d Bilder, %s)" % [rz.bilder, Rechenzeit.text(rz)], rz.bilder >= 5 and rz.has("Physik") and rz.has("Animationen") and rz.has("Zeichnen"))
	# b) die Karte liegt nicht über der Tafel, solange die Stunde entsteht; der Sand rechnet nicht mehr am Stück
	var alt := g()
	Aufbau.gestuft_erzwingen = true
	alt.go_hour(Spiel.fall)
	var G: Node = null
	var karte_zu_frueh := false
	var karte_gesehen := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		G = g()
		if G == null or G == alt or G.get("hud") == null:
			continue
		if G.karte_ui != null:
			karte_gesehen = true
			if G.karte_ui.is_visible_in_tree() and not G.started:
				karte_zu_frueh = true
		if G.welt_bereit():
			break
	Aufbau.gestuft_erzwingen = false
	check("Web: die Karte bleibt verborgen, solange die Stunde entsteht", G != null and karte_gesehen and not karte_zu_frueh)
	var laengstes := 0.0
	var wo := ""
	for b in Aufbau.bild_zeiten:
		if b[0] > laengstes:
			laengstes = b[0]
			wo = b[1]
	var sand_schritte := Aufbau.bild_zeiten.filter(func(b): return str(b[1]).begins_with("boden:")).size()
	check("Web: der Sand entsteht über viele Bilder (%d), das längste Bild des Aufbaus %.0f ms (bei %s)" % [sand_schritte, laengstes, wo], sand_schritte >= 4 and laengstes < 300.0)
	await wait(1.4)
	await key(KEY_E)
	await wait(0.6)
	check("Web: mit dem Eintreten ist die Karte da", G.started and G.karte_ui.is_visible_in_tree())
	# c) Animationen und Skelette ruhen außer Sicht, im Bild laufen sie
	G.freeze_foes = true
	var fern: Foe = null
	var nah: Foe = null
	var ebenen: Array[Plane] = G.cam.get_frustum()
	for f in G.foes:
		if f.ap == null or f.skel == null or f.state == Foe.St.DEAD:
			continue
		var c: Vector3 = f.global_position + Vector3(0, Sichtruhe.MITTE, 0)
		var drin := true
		for e in ebenen:
			if e.distance_to(c) > Sichtruhe.RAND:
				drin = false
		if not drin and fern == null:
			fern = f
		elif drin and nah == null:
			nah = f
	if nah == null and fern != null:
		for f in G.foes:
			if f != fern and f.ap != null and f.skel != null and f.state != Foe.St.DEAD:
				nah = f
				break
		nah.global_position = G.hero.global_position + Vector3(2.5, 0, 0)
	Sichtruhe.tick(G)
	check("Web: Animation und Skelett eines Gegners außer Sicht ruhen", fern != null and fern.ap.process_mode == Node.PROCESS_MODE_DISABLED and fern.skel.process_mode == Node.PROCESS_MODE_DISABLED)
	check("Web: Animation und Skelett eines Gegners im Bild laufen (%d ruhen)" % Sichtruhe.ruhend, nah != null and nah.ap.process_mode == Node.PROCESS_MODE_INHERIT and nah.skel.process_mode == Node.PROCESS_MODE_INHERIT and nah.ap.process_priority == Rechenzeit.BAND_ANIM)
	check("Web: die Figur selbst animiert immer", G.hero.ap.process_mode == Node.PROCESS_MODE_INHERIT)
	if fern:
		var war: Vector3 = fern.global_position
		fern.global_position = G.hero.global_position + Vector3(-2.5, 0, 1.0)
		Sichtruhe.tick(G)
		check("Web: kommt er ins Bild, läuft seine Animation weiter", fern.ap.process_mode == Node.PROCESS_MODE_INHERIT and not fern.ap.has_meta("sichtruhe"))
		fern.global_position = war
	G.freeze_foes = false
	var probe: Node3D = G.get_node_or_null("Vorratsprobe")
	check("Web: die Probe-Schale des Vorwärmens steht verborgen und ruht (ihre Bilder bleiben geladen)", probe != null and not probe.visible and probe.process_mode == Node.PROCESS_MODE_DISABLED and probe.get_child_count() >= 2)
	# d) Physik: der Zeiger wird einmal je Bild mit dem Gelände geschnitten
	var m1: Vector3 = G._maus_im_bild()
	check("Web: Bodenpunkt unter dem Zeiger je Bild einmal (gleich wie direkt gerechnet)", m1.distance_to(G.mouse_ground()) < 0.01)
	# e) was nur im Browser gilt, lässt den Rechner, wie er war
	check("Web: Spielfläche mit Alphakanal nur im Browser", ProjectSettings.has_setting("display/window/per_pixel_transparency/allowed.web") and not bool(ProjectSettings.get_setting("display/window/per_pixel_transparency/allowed", false)))
	check("Web: auf dem Rechner kein HTML-Video und keine Tempomessung (Godot spielt das Titelvideo)", not Webfilm.moeglich() and Webtempo.messen() == "" and not Webtempo.ohne_jit)
	check("Web: auf dem Rechner bleibt die Engine bei 8 Physikschritten je Bild", Engine.max_physics_steps_per_frame == 8 and Webtempo.WEB_SCHRITTE < 8)
	var loch := Webfilm.Filmloch.new()
	check("Web: das Filmloch schreibt Durchsicht (blend_disabled), auf dem Rechner gibt es keins", "blend_disabled" in (loch.material as ShaderMaterial).shader.code and Webfilm.loch("res://ui/titel.webp", null, true) == null)
	loch.free()
	var css := Webfilm.Filmloch.css([1.12, 0.0, 1.0], 0.5)
	check("Web: Fahrt über den Film als CSS wie szene.gd (Zoom 1,12 mit Tiefe 0,5, unten: %s)" % css, "scale(1.06)" in css and ", 3.0%)" in css)
	check("Web: Hinweis für Browser ohne Beschleunigung nennt den Weg", "Sicherheit" in Webtempo.text() or "Optimierung" in Webtempo.text())

# Grafik und Art Direction (4.7): Basalt statt Fell (gekachelt, nie gestreckt), Einlagen und Zeilen statt Goldrahmen
# in Goldrahmen, gemalte Bilder an ihrem Platz, Fenster passen ins Bild.
func pruef_grafik() -> void:
	var G := g()
	var H: Hud = G.hud
	H._close()
	get_tree().paused = false
	await wait(0.1)
	# --- der Grund der dunklen Fenster
	var grund := Zier.stil("dunkel") as StyleBoxTexture
	check("Fenstergrund: gemalter Basalt, gekachelt statt gestreckt (%d Punkte je Kachel)" % (grund.texture.get_width() if grund and grund.texture else 0),
		grund != null and grund.texture != null and Zier.gemalt("grund_dunkel")
		and grund.axis_stretch_horizontal == StyleBoxTexture.AXIS_STRETCH_MODE_TILE and grund.axis_stretch_vertical == StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		and grund.texture.get_width() >= 512 and grund.texture.get_width() == grund.texture.get_height())
	# die Kachel ist dunkel und ruhig genug für Schrift: kein Punkt heller als matter Text, kein Braun
	var gi: Image = grund.texture.get_image() if grund and grund.texture else null
	if gi:
		if gi.is_compressed():
			gi.decompress()
		var hellster := 0.0
		var summe := Color(0, 0, 0)
		var n := 0
		for y in range(0, gi.get_height(), 7):
			for x in range(0, gi.get_width(), 7):
				var c := gi.get_pixel(x, y)
				hellster = maxf(hellster, c.get_luminance())
				summe += c
				n += 1
		var mittel := summe / float(n)
		check("Basalt: dunkel und blauschwarz (Mittel %.2f/%.2f/%.2f), kein greller Punkt (hellster %.2f)" % [mittel.r, mittel.g, mittel.b, hellster],
			mittel.get_luminance() < 0.16 and mittel.b > mittel.r and hellster < 0.3)
	var einlage := Zier.stil("einlage") as StyleBoxFlat
	var zeile := Zier.stil("zeile") as StyleBoxFlat
	var gewaehlt := Zier.stil("zeile_gewaehlt") as StyleBoxFlat
	check("Stile „einlage“ und „zeile“: flach, ohne Gold; gewählt Lapis mit Goldbalken",
		einlage != null and einlage.border_color == Zier.FUGE and zeile != null and zeile.bg_color.a == 0.0 and zeile.border_width_bottom == 1
		and gewaehlt != null and gewaehlt.border_width_left == 3 and gewaehlt.border_color == Zier.GOLD and Zier.stil("zeile_ueber") != zeile)
	check("Fassung: schmale Tafeln schlicht, breite mit Lotosecken",
		Zier.tex("rahmen_fenster") != null and Zier.tex("rahmen_schlicht") != null and Zier.fassung_stil(500.0) != Zier.fassung_stil(900.0)
		and Zier.fassung_stil(500.0).texture == Zier.tex("rahmen_schlicht"))
	# --- höchstens zwei Goldebenen: in den Arbeitsfenstern steckt keine kleine Goldtafel mehr im Fenster
	var klein: Texture2D = Zier.tex("tafel_klein")
	var fenster := {"Tasche": func(): H.show_bag(), "Werkstatt": func(): H.show_werkstatt(), "Baum": func(): H.show_tree(),
		"Händler": func(): Haendler.oeffnen(G), "Karte": func(): H.show_karte(), "Menü": func(): H.show_menu()}
	for name in fenster:
		H._close()
		get_tree().paused = name != "Händler"
		fenster[name].call()
		await wait(0.25)
		if H.overlay == null:
			check("%s: Fenster öffnet sich" % name, false)
			continue
		var gold_in_gold := 0
		for p in H.blatt.find_children("*", "PanelContainer", true, false):
			var sb := (p as PanelContainer).get_theme_stylebox("panel") as StyleBoxTexture
			if sb and sb.texture == klein:
				gold_in_gold += 1
		check("%s: keine Goldtafel im Goldrahmen (%d)" % [name, gold_in_gold], gold_in_gold == 0)
		# das Fenster passt ins Bild; ist der Inhalt länger, rollt er innen, der Kopf mit „Schließen“ steht fest darüber
		var vs := get_viewport().get_visible_rect().size
		var kopf_fest: bool = H.kopf_platz.visible and H.kopf_platz.get_child_count() == 2 and not H.blatt_rollen.is_ancestor_of(H.kopf_platz)
		if name == "Menü":
			kopf_fest = not H.kopf_platz.visible   # die Hauptseite des Menüs hat keinen Kopf
		check("%s: Fenster passt ins Bild (%.0f von %.0f E hoch, Inhalt %.0f E), Kopf steht fest" % [name, H.blatt.size.y, vs.y, H.blatt_inhalt.size.y],
			_im_bild(H.blatt) and kopf_fest and H.blatt_rollen.size.y >= 119.0)
		# nichts von der Spielfläche liegt über dem Fenster (4.7: der Erfahrungsbalken mit z_index 1 lag über der Tasche)
		var drueber := _ueber_fenster(H)
		check("%s: nichts von der Spielfläche liegt darüber (%s)" % [name, ", ".join(drueber.slice(0, 3))], drueber.is_empty())
	# Einstellungen: die längste Seite des Menüs
	H._close()
	get_tree().paused = true
	H.show_menu()
	await wait(0.1)
	if H.menue:
		H.menue.geh("einstellungen")
	await wait(0.3)
	check("Einstellungen: Fenster passt ins Bild (%.0f E hoch, Inhalt %.0f E), „Zurück“ steht fest" % [H.blatt.size.y, H.blatt_inhalt.size.y],
		_im_bild(H.blatt) and H.kopf_platz.visible and not H.kopf_platz.find_children("*", "Button", true, false).is_empty())
	if H.menue:
		H.menue.geh("")
	await wait(0.2)
	check("Menü: zurück auf der Hauptseite ist der Kopf der Unterseite fort", H.menue != null and not H.kopf_platz.visible and H.kopf_platz.get_child_count() == 0)
	# ein sehr langer Inhalt rollt innen, das Blatt wächst nicht über das Bild
	var lang := H._sheet(0.8, 600, false, "", "dunkel", "sonne", false)
	H.fenster_kopf(lang, "Probe", "  Schließen  ", func(): pass)
	for i in 40:
		lang.add_child(H._label("Zeile %d" % i, 18, Color.WHITE))
	await wait(0.3)
	check("Langes Fenster: bleibt im Bild (%.0f E), der Inhalt (%.0f E) rollt innen" % [H.blatt.size.y, H.blatt_inhalt.size.y],
		_im_bild(H.blatt) and H.blatt_inhalt.size.y > H.blatt_rollen.size.y + 100.0 and H.blatt_rollen.get_v_scroll_bar().max_value > H.blatt_rollen.size.y)
	H._close()
	# --- gemalte Bilder (4.7): Flügelsonne in festen Maßen, Pforte und Niederlage mit ihrem Bild, voller Symbolbogen
	var fs: Texture2D = Zier.tex("fluegelsonne")
	check("Flügelsonne: feiner gemalt (%d Punkte breit), gezeichnet in festen 200 × 48 Einheiten" % (fs.get_width() if fs else 0),
		fs != null and fs.get_width() >= 200 and Zier.mass("fluegelsonne") == Vector2(200, 48))
	var nichts := func(): pass
	get_tree().paused = true
	H.show_gate("ERSTE STUNDE · VOLLENDET", "Probe", "Hinter dir schließt sich der Sand.", [["12:40", "Zeit"], ["84", "Gegner"]], "HINTER DER PFORTE", "Probe", "Vor dir liegt Wasser.", nichts, nichts)
	await wait(0.25)
	check("Pforte: gemaltes Tor hinter der Tafel, Tafel ganz im Bild", _bild_hinter(H, Hud.BILD_PFORTE) and _im_bild(H.blatt))
	# die Knöpfe stehen fest unter dem Rollbereich: auch wenn am Handy der Inhalt rollt, bleiben sie sichtbar (Gegenprüfung T1)
	check("Pforte: „Durch die Pforte gehen“ steht fest unter dem Rollbereich und im Bild",
		H.fuss_platz.visible and H.fuss_platz.is_ancestor_of(H.primary_btn) and not H.blatt_rollen.is_ancestor_of(H.primary_btn) and _im_bild(H.primary_btn))
	H.show_dead("Die Schatten haben dich zu Boden gezogen.", nichts)
	await wait(0.25)
	check("Niederlage: erloschene Laterne hinter der Tafel, Tafel ganz im Bild", _bild_hinter(H, Hud.BILD_NIEDERLAGE) and _im_bild(H.blatt))
	H._close()
	get_tree().paused = false
	var bogen: Texture2D = load("res://ui/icons.webp")
	var bi: Image = bogen.get_image()
	if bi.is_compressed():
		bi.decompress()
	var feld := bi.get_width() / Daten.ICON_N
	var leer := []
	var am_rand := []
	for i in Daten.ICON_N * Daten.ICON_N:
		var x0 := (i % Daten.ICON_N) * feld
		var y0 := (i / Daten.ICON_N) * feld
		var voll := 0
		var rand := 0
		for y in range(0, feld, 3):
			for x in range(0, feld, 3):
				if bi.get_pixel(x0 + x, y0 + y).a > 0.5:
					voll += 1
					if x < 3 or y < 3 or x >= feld - 3 or y >= feld - 3:
						rand += 1
		if voll < 120:
			leer.append(i)
		if rand > 6:
			am_rand.append(i)
	check("Symbolbogen: 36 Felder, keines leer %s, keines am Feldrand beschnitten %s, mit Mipmaps" % [leer, am_rand],
		bogen.get_width() == bogen.get_height() and leer.is_empty() and am_rand.is_empty() and bi.has_mipmaps())
	await wait(0.1)

# liegt hinter dem offenen Fenster das genannte Bild?
func _bild_hinter(H: Hud, pfad: String) -> bool:
	if H.overlay == null:
		return false
	for c in H.overlay.get_children():
		if c is TextureRect and c.texture and c.texture.resource_path == pfad:
			return true
	return false

# steht die Fläche ganz im sichtbaren Bild?
func _im_bild(c: Control) -> bool:
	if c == null:
		return false
	var vs := get_viewport().get_visible_rect().size
	var r := c.get_global_rect()
	return r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= vs.x + 0.5 and r.end.y <= vs.y + 0.5

# Spielstand (4.7.2): ein kaputter Stand wird nicht überschrieben, die Sicherung springt ein, Löschen löscht beides
func _spielstand_netz() -> void:
	var vorher := {}
	for pfad in [Spiel.DATEI, Spiel.SICHERUNG, Spiel.UNLESBAR]:
		if FileAccess.file_exists(pfad):
			vorher[pfad] = FileAccess.get_file_as_string(pfad)
	var scherben := Spiel.shards
	Spiel.speichern()
	Spiel.speichern()
	check("Spielstand: neben dem Stand liegt der Stand davor", FileAccess.file_exists(Spiel.SICHERUNG) and not FileAccess.file_exists(Spiel.DATEI + ".neu"))
	_datei_schreiben(Spiel.DATEI, "{\"v\":1,\"cls\":\"")   # mitten im Schreiben abgebrochen
	Spiel.shards = -1
	Spiel.laden()
	check("Spielstand: ist er unlesbar, springt die Sicherung ein", Spiel.hat_stand and Spiel.shards == scherben)
	check("Spielstand: der unlesbare ist beiseitegelegt, nicht überschrieben", FileAccess.file_exists(Spiel.UNLESBAR) and FileAccess.get_file_as_string(Spiel.UNLESBAR).length() < 40)
	Spiel.speichern()
	Spiel.speichern()
	Spiel.loeschen()
	Spiel.laden()
	check("Spielstand: gelöscht bleibt gelöscht, auch die Sicherung (Hardcore)", not Spiel.hat_stand and not FileAccess.file_exists(Spiel.SICHERUNG))
	for pfad in [Spiel.DATEI, Spiel.SICHERUNG, Spiel.UNLESBAR]:
		if vorher.has(pfad):
			_datei_schreiben(pfad, vorher[pfad])
		elif FileAccess.file_exists(pfad):
			DirAccess.remove_absolute(pfad)
	Spiel.shards = scherben
	Spiel.laden()
	Spiel.speichern()

func _datei_schreiben(pfad: String, inhalt: String) -> void:
	var f := FileAccess.open(pfad, FileAccess.WRITE)
	f.store_string(inhalt)
	f.close()

func _durststrecken(G: Node) -> void:
	# 4.8.2: Durststrecken enden. Dreimal dieselbe Lage: nackte Figur, wenig an, gut ausgerüstet; sonst fällt hier nichts
	var eq0: Dictionary = Spiel.eq
	var bag0: Array = Spiel.bag
	var opfer: Array = G.foes.filter(func(f): return f != G.boss and f.elite == "" and not f.summoned)
	var find0: float = Spiel.S.find
	Spiel.S.find = 0.0
	var gezaehlt := []
	for an in [0, 2, 6]:
		Spiel.eq = {}
		Spiel.bag = []
		for s in Daten.SLOTS.slice(0, an):
			Spiel.eq[s] = Spiel.new_item(1, 1, {"slot": s})
		Spiel.durst = 0
		var n := 0
		while n < 40 and not opfer.is_empty():
			n += 1
			var vor: int = G.loot.filter(func(b): return is_instance_valid(b) and b.kind == "item").size()
			Beuteplan.gegner(G, opfer[0])
			if G.loot.filter(func(b): return is_instance_valid(b) and b.kind == "item").size() > vor:
				break
		gezaehlt.append(n)
	Spiel.eq = eq0
	Spiel.bag = bag0
	Spiel.S.find = find0
	for b in G.loot:
		if is_instance_valid(b):
			b.queue_free()
	G.loot.clear()
	check("Beute: jede Durststrecke endet (nach %s Gegnern)" % str(gezaehlt), gezaehlt == [Beuteplan.DURST_ERSTES, Beuteplan.DURST_WENIG, Beuteplan.DURST_SONST])
