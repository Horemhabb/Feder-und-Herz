class_name Fotos extends Node
# Bildschirmfotos (Start mit „-- --neu --fotos --seed=1“, oder „--fotos=1,5,7“ für eine Auswahl, auch „--fotos=3-6“):
# legt eine neue Figur an, besucht die gewählten Stunden und speichert nach test_out/fotos/ je Stunde drei Bilder
# (stunde_NN_start.png am Eingang, stunde_NN_rudel.png vor dem ersten Rudel, stunde_NN_hueter.png mit Pforte und Beute), dazu Titelbild, Fähigkeitenbaum und Tasche.
# Gedacht für den Pull Request: Der Auftraggeber sieht alle Stunden, ohne zu spielen, und die Entwickler-KI sieht,
# ob etwas kaputt aussieht. Braucht einen Bildschirm (unter Linux: xvfb-run -a … --rendering-driver opengl3).
# Ein schwarzes oder leeres Bild zählt als Fehler. Ausgabe am Ende: „FOTOS: n Bilder“, Rückgabewert 0 oder 1.

const AUS := "res://test_out/fotos"

var bilder := 0
var bad := 0
var t_start := 0

# Läuft dieser Start als Fotolauf? (main.gd fragt, ohne etwas zu laden)
static func laeuft() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--fotos" or a.begins_with("--fotos="):
			return true
	return false

func g() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
	# ohne Grafikkarte rechnet ein Bild bis zu einer Zehntelsekunde: ein paar Bilder abwarten, damit Überblendungen
	# der Oberfläche (Fenster entfalten sich) fertig sind, bevor ein Foto entsteht
	for i in 4:
		await get_tree().process_frame

func fehler(was: String) -> void:
	bad += 1
	print("  FEHLER  " + was)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

# welche Stunden: „--fotos“ alle zwölf, „--fotos=1,5,7“ oder „--fotos=3-6“ eine Auswahl
func stunden() -> Array:
	if nur_ui():
		return [1]
	var out: Array = []
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--fotos="):
			continue
		for teil in a.substr(8).split(",", false):
			if "-" in teil:
				var ab: PackedStringArray = teil.split("-")
				for n in range(int(ab[0]), int(ab[1]) + 1):
					out.append(n)
			else:
				out.append(int(teil))
	if out.is_empty():
		for n in range(1, Stunden.HOURS + 1):
			out.append(n)
	return out.filter(func(n): return n >= 1 and n <= Stunden.HOURS)

# Bild speichern und prüfen: nicht schwarz, nicht einfarbig
func shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AUS))
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		fehler("%s: kein Bild vom Fenster (läuft die Prüfung ohne Bildschirm?)" % name)
		return
	var klein: Image = img.duplicate()
	klein.resize(32, 18, Image.INTERPOLATE_BILINEAR)
	var summe := 0.0
	var quad := 0.0
	var n := 0
	for y in klein.get_height():
		for x in klein.get_width():
			var c: Color = klein.get_pixel(x, y)
			var l: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			summe += l
			quad += l * l
			n += 1
	var mittel := summe / n
	var streu := sqrt(maxf(0.0, quad / n - mittel * mittel))
	var pfad := "%s/%s.png" % [AUS, name]
	img.save_png(pfad)
	bilder += 1
	var leer := mittel < 0.03 or streu < 0.015
	print("  %s  %s (%dx%d, Helligkeit %.2f, Streuung %.2f)" % ["FEHLER  leer:" if leer else "ok     ", name, img.get_width(), img.get_height(), mittel, streu])
	if leer:
		bad += 1

# warten, bis eine neue Szene steht und die Kapiteltafel der Stunde darüberliegt (die Stunde ist dann gebaut)
func auf_tafel(alt: Node, max_s := 90.0) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < max_s * 1000.0:
		await wait(0.25)
		var G := g()
		if G != null and G != alt and G.get("hud") != null and G.hud.overlay != null:
			return G
	fehler("die Stunde wurde nicht in %.0f Sekunden gebaut" % max_s)
	return null

# alles zur Seite, was das Spiel anhält oder die Figur ablenkt
func freimachen(G: Node) -> void:
	if G.hud.overlay != null and not G.hud.menu_open:
		G.hud._close()
	if G.hud.overlay == null:
		get_tree().paused = false

func ruhig(G: Node) -> void:
	var h: Hero = G.hero
	h.inv = 9999.0      # die Gegner sollen die Figur in dieser Zeit nicht töten
	h.hp = h.max_hp

# eine Stelle mit Sicht auf die Gegner, im Abstand r: frei begehbar und nicht in einem Felsblock
func platz_vor(G: Node, ziel: Vector3, r: float) -> Vector3:
	for rr in [r, r * 0.7, r * 1.3, r * 0.5]:
		for i in 16:
			var q: Vector3 = ziel + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * rr
			if G.walkable(ziel, q) and G.sees(q, ziel) and not G.astar.is_point_solid(G._sub(q)):
				return q
	return Vector3.INF

# das erste Rudel: das nächste Rudel mit mindestens zwei Gegnern, das nicht schon am Eingang liegt
func erstes_rudel(G: Node) -> Foe:
	var liste: Array = G.foes.filter(func(f): return f.kind != "boss" and f.state != Foe.St.DEAD and not f.hidden and f.pack != 99)
	var gross: Array = liste.filter(func(f): return liste.filter(func(o): return o.pack == f.pack).size() >= 2)
	if not gross.is_empty():
		liste = gross
	var fern: Array = liste.filter(func(f): return f.global_position.distance_to(G.start_pos) > 14.0)
	if not fern.is_empty():
		liste = fern
	liste.sort_custom(func(a, b): return a.global_position.distance_to(G.start_pos) < b.global_position.distance_to(G.start_pos))
	return liste[0] if not liste.is_empty() else null

func run() -> void:
	t_start = Time.get_ticks_msec()
	await wait(1.6)
	var G := g()
	print("FOTOS: Stunden ", stunden())
	# Titelbild: der Startbildschirm der neuen Figur
	if G.hud.overlay == null:
		fehler("kein Startbildschirm da (Start ohne --neu?)")
	await wait(1.0)
	shot("00_titel")
	# erst der Vorhang, dann die Wahl der Figur (titelbuehne.gd): zweimal drücken
	if not G.hud.press_primary():
		fehler("der Startknopf ließ sich nicht drücken")
		return ende()
	await wait(0.8)
	shot("00_titel_wahl")
	if not G.hud.press_primary():
		fehler("der Startknopf der Wahl ließ sich nicht drücken")
		return ende()
	G = await auf_tafel(G)
	if G == null:
		return ende()
	var liste := stunden()
	for h in liste:
		if Spiel.fall != h:
			G.go_hour(h)
			G = await auf_tafel(G)
			if G == null:
				return ende()
		var t_h := Time.get_ticks_msec()
		# Das Spiel wählt ohne Grafikkarte die kleinste Stufe (Minimal); für die Bilder gilt die höchste
		G.guete_von_hand(0)
		# die große Akttafel (Stunden 1, 5, 9) würde die Figur verdecken: als schon gesehen vermerken
		Spiel.merke("akt_%d_n%d" % [Stunden.akt(Spiel.fall), Stunden.night_of(Spiel.fall)])
		await wait(0.3)
		if nur_ui():
			await wait(0.9)
			shot("stunde_%02d_tafel" % h)
		if not G.hud.press_primary():
			fehler("Stunde %d: die Tafel ließ sich nicht schließen" % h)
			return ende()
		G.orte.auto = false   # Orte lösen nicht aus, wenn die Figur umgesetzt wird (ein Fenster hielte das Spiel an)
		for c in G.chests:
			c.open = true
		ruhig(G)
		await wait(1.4)
		freimachen(G)
		ruhig(G)
		check_stunde(G, h)
		shot("stunde_%02d_start" % h)
		# zweite Stelle: vor dem ersten Rudel, das aufwacht und auf die Figur zuläuft
		if nur_ui():
			continue
		var f: Foe = erstes_rudel(G)
		var wo := Vector3.INF
		if f != null:
			wo = platz_vor(G, f.global_position, 7.0)
		if wo == Vector3.INF:
			fehler("Stunde %d: kein freier Platz vor einem Rudel gefunden" % h)
		else:
			G.hero.global_position = wo
			G.cam_pos = wo
			G.wake_pack(f.pack)
			await wait(1.8)
			freimachen(G)
			ruhig(G)
			shot("stunde_%02d_rudel" % h)
		await hueter_foto(G, h)
		print("  Stunde %d: %.1f s" % [h, (Time.get_ticks_msec() - t_h) / 1000.0])
	if nur_a():
		await oberflaeche_a(g())
		return ende()
	# Fähigkeitenbaum und Tasche zuletzt: mit etwas Stufe, gelernten Fähigkeiten und Beute, damit sie nicht leer aussehen
	G = g()
	freimachen(G)
	Spiel.lvl = 8
	Spiel.auto_lernen()
	for slot in ["waffe", "helm", "ruestung", "ring", "amulett", "stiefel"]:
		Spiel.bag.append(Spiel.new_item(6, 2, {"slot": slot}))
	for i in 3:   # die letzten drei gleich anlegen, die anderen bleiben in der Tasche
		Spiel.equip(Spiel.bag.size() - 1)
	Spiel.bag.append(Spiel.new_item(6, 3, {"slot": "waffe"}))
	Spiel.shards = 240
	Spiel.mats = {"staub": 12, "leder": 5, "eisen": 4, "stern": 1}
	Spiel.calc()
	G.hero.apply_stats(true)
	ruhig(G)
	# nach dem Hüter einer Aktende-Stunde steht noch der Lohn oder die Frage der Pforte im Bild: erst wegräumen
	for i in 4:
		freimachen(G)
		await wait(0.3)
	G.toggle_tree()
	await wait(0.8)
	if G.hud.tree_open:
		shot("zusatz_baum")
		G.toggle_tree()
	else:
		fehler("der Fähigkeitenbaum öffnete sich nicht")
	await wait(0.4)
	freimachen(G)
	G.toggle_bag()
	await wait(0.8)
	if G.hud.bag_open:
		shot("zusatz_tasche")
		G.toggle_bag()
	else:
		fehler("die Tasche öffnete sich nicht")
	await wait(0.3)
	await oberflaeche(g())
	ende()

# Nach dem Sieg über den Hüter: Pforte steht, Beute liegt am Boden, Kamera in normaler Spielsicht (B2).
# Hier zeigte sich einmal, dass die Pforte die Namen der Beute verdeckte.
func hueter_foto(G: Node, h: int) -> void:
	if G.boss == null or G.boss.state == Foe.St.DEAD:
		fehler("Stunde %d: kein Hüter zum Fällen" % h)
		return
	var lair: Vector3 = Welt.cell_pos(G.karte.lair)
	# die Figur steht in einigem Abstand zur Arena, wie nach dem Kampf; die Pforte fragt erst in der Nähe
	var wo := platz_vor(G, lair, 8.0)
	if wo == Vector3.INF:
		wo = G.arena_ort()
	G.hero.global_position = wo
	G.cam_pos = wo
	ruhig(G)
	await wait(0.5)
	# manche Hüter sind eine Weile unverwundbar oder stecken Schaden in Phasen weg (hueter.gd): Schild weg, und ein
	# Schlag über 1e8, den der Kampfablauf nicht abfängt (der König ohne Namen fiel sonst nicht, und es stand keine Pforte)
	G.boss.schild_t = 0.0
	G.boss.hit(1e9, G.hero.global_position)
	# warten, bis die Pforte steht und der Torblick der Kamera vorbei ist (gate_cine_t läuft ab)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 25000 and (G.gate == null or G.gate_cine_t > 0.0):
		await wait(0.2)
	if G.gate == null:
		fehler("Stunde %d: nach dem Hüter steht keine Pforte" % h)
		return
	G.cam_pos = G.hero.global_position
	await wait(0.8)
	freimachen(G)
	ruhig(G)
	var beute := 0
	for b in G.loot:
		if is_instance_valid(b):
			beute += 1
	if beute == 0:
		fehler("Stunde %d: nach dem Hüter liegt keine Beute am Boden" % h)
	shot("stunde_%02d_hueter" % h)

# Nur die Oberfläche (Start mit „-- --neu --fotos=ui“): Titel, Tafel der ersten Stunde und jede Fläche einmal
static func nur_ui() -> bool:
	return "--fotos=ui" in OS.get_cmdline_user_args() or nur_a()

# Nur die Motive der Gruppe A (Start mit „-- --neu --fotos=a“): Aufgaben, Aufstieg, Erfahrung, Waage, Feuerschalen
static func nur_a() -> bool:
	return "--fotos=a" in OS.get_cmdline_user_args()

# Jede Fläche der Oberfläche einmal im Bild (4.3): Leiste mit Meldungen, Ankündigung, Champion, Hüter, Gespräch,
# Truhe, Pforte, Niederlage, Menü mit Unterseiten, große Karte, Tasche mit gewähltem Teil, Werkstatt.
func oberflaeche(G: Node) -> void:
	if G == null:
		return
	freimachen(G)
	ruhig(G)
	var H: Hud = G.hud
	var nichts := func(): pass
	# Leiste, Fundmeldungen und Banner
	H.toast_item(Daten.ICON.shard, "Truhe geleert", "3 Teile, 42 Scherben", Color(0.95, 0.85, 0.55))
	var it: Dictionary = Spiel.new_item(6, 3, {"slot": "waffe"})
	H.toast_item(Daten.icon_of(it), Daten.item_name(it), G.item_sub(it), Daten.RAR[it.rar].col)
	H.toast_item(Daten.ICON.evid, Daten.EVID[0][0], "Seite aus dem Buch des Thot.", Color(0.98, 0.9, 0.62))
	H.banner("Die Pforte der Stunde steht offen.", "DER HÜTER IST GEFALLEN", 4.0)
	H.toast("Dein Ba flüstert: Hier war schon jemand.", 4.0, Hud.TEAL)
	await wait(0.9)
	shot("ui_hud")
	# Ankündigung (neue Fähigkeit)
	var sid: String = G.hero.ORDER[1]
	H.announce(Klassen.icon(sid, 176), "JETZT LERNBAR · IM FÄHIGKEITENBAUM", Klassen.SK[sid].name, Klassen.SK[sid].txt, 3.0)
	await wait(1.0)
	shot("ui_ankuendigung")
	await wait(3.6)
	# Champion-Schild
	var art := ""
	for f in G.foes:
		if f.kind != "boss":
			art = f.kind
			break
	if art != "":
		Affixe.vorgabe = ["glut", "feder"]
		var c: Foe = G._spawn(art, G.hero.global_position + Vector3(30, 0, 30), 97, "zaeh", G.hdef)
		Affixe.vorgabe = []
		c.process_mode = Node.PROCESS_MODE_DISABLED
		H.champ_f = c
		H.champ_t = 1e12
		H._champion_fuellen(c)
		H.champ_box.visible = true
		await wait(0.5)
		shot("ui_champion")
		H.champ_t = 0.0
	# Hüter-Leiste mit Ansage
	if G.boss:
		H.boss_show(G.boss)
		H.boss_ansage("Überfahrt")
		await wait(0.5)
		shot("ui_hueter")
		H.boss_hide()
		H.champ_t = 0.0
	# Gespräch mit Porträt und drei Antworten
	get_tree().paused = true
	H.show_dialog("EINE BITTE", "Merit, Tochter des Schreibers", "am Eingang der Stunde",
		["„Mein Bruder ist vorausgegangen, mit einer Lampe und ohne Namen. Wenn du ihn findest, sag ihm, dass ich warte.“",
		"Sie hält dir ein Stück Leinen hin, auf dem ein Zeichen steht."],
		[["„Ich halte die Augen offen.“", nichts], ["„Was steht auf dem Leinen?“", nichts], ["„Jetzt nicht.“", nichts]], "P01")
	await wait(0.6)
	shot("ui_gespraech")
	# Gespräch ohne Bild (Schrein)
	H.show_dialog("SCHREIN DES THOT", "Thot, Schreiber der Götter", "", ["Der Ibis neigt den Kopf und hält dir die Tafel hin, auf der steht, was du gelernt hast."], [["Zum Fähigkeitenbaum", nichts], ["Gehen", nichts]])
	await wait(0.5)
	shot("ui_schrein")
	# Truhe
	var zeilen := []
	for r in [1, 2, 3]:
		var t: Dictionary = Spiel.new_item(6, r, {})
		zeilen.append([Daten.icon_of(t), Daten.item_name(t), G.item_sub(t), Daten.RAR[t.rar].col])
	H.show_chest("PRUNKFUND", "Truhe eines Schreibers", zeilen, "Die Truhe ist leer, sobald du alles nimmst.", nichts, nichts)
	await wait(0.5)
	shot("ui_truhe")
	# Pforte
	H.show_gate(Stunden.case_no(1) + " · VOLLENDET", G.hdef.name, "Hinter dir schließt sich der Sand. Vor dir liegt Wasser, still und schwarz.",
		[["12:40", "Zeit"], ["84", "Gegner"], ["3 / 4", "Aufgaben"]], "HINTER DER PFORTE · " + Stunden.case_no(2), Stunden.def(2).name, Stunden.def(2).lead, nichts, nichts)
	await wait(0.5)
	shot("ui_pforte")
	# Kapiteltafel
	H.show_chapter(Stunden.case_no(1), G.hdef.name, G.hdef.lead, G.hdef.get("brief", ""), "Die Stunde betreten", nichts)
	await wait(1.2)
	shot("ui_tafel")
	# Niederlage
	H.show_dead("Die Schatten haben dich zu Boden gezogen.", nichts)
	await wait(0.5)
	shot("ui_niederlage")
	H._close()
	get_tree().paused = false
	await wait(0.2)
	# Menü und Unterseiten
	G.toggle_menu()
	await wait(0.6)
	if H.menu_open:
		shot("ui_menue")
		for s in ["einstellungen", "lexikon", "steuerung", "mitwirkende"]:
			H.menue.geh(s)
			await wait(0.4)
			shot("ui_menue_" + s)
		G.toggle_menu()
	else:
		fehler("das Menü öffnete sich nicht")
	await wait(0.3)
	freimachen(G)
	# große Karte
	G.toggle_karte()
	await wait(0.6)
	if H.karte_open:
		shot("ui_karte")
		G.toggle_karte()
	else:
		fehler("die große Karte öffnete sich nicht")
	await wait(0.3)
	freimachen(G)
	# Tasche mit gewähltem Teil, dann die Werkstatt
	G.toggle_bag()
	await wait(0.5)
	if H.bag_open:
		for t in H.overlay.find_children("*", "Tasche", true, false):
			t.sel = {"bag": 0}
			t.render()
		await wait(0.4)
		shot("ui_tasche_teil")
		G.toggle_bag()
	await wait(0.3)
	get_tree().paused = true
	H.show_werkstatt()
	await wait(0.5)
	for t in H.overlay.find_children("*", "Tasche", true, false):
		t.sel = {"eq": "waffe"}
		t.render()
	await wait(0.4)
	shot("ui_werkstatt")
	H.close_bag()
	await wait(0.3)
	await haendler_fotos(G)
	# Gamepad (B8): dieselben Fenster mit sichtbarem Fokusrand und den Tasten des Gamepads auf den Knöpfen
	H.pad_aktiv = true
	G.pad = true
	G.toggle_menu()
	await wait(0.5)
	shot("ui_pad_menue")
	H.menue.geh("einstellungen")
	await wait(0.4)
	H.fokus_setze(H.menue, 3)
	await wait(0.3)
	shot("ui_pad_einstellungen")
	G.toggle_menu()
	await wait(0.3)
	G.toggle_bag()
	await wait(0.5)
	for t in H.overlay.find_children("*", "Tasche", true, false):
		t.sel = {"bag": 0}
		t.render()
	await wait(0.4)
	H.fokus_setze(H.overlay, 2)
	await wait(0.3)
	shot("ui_pad_tasche")
	G.toggle_bag()
	await wait(0.3)
	get_tree().paused = true
	H.show_dialog("EINE BITTE", "Merit, Tochter des Schreibers", "am Eingang der Stunde", ["„Mein Bruder ist vorausgegangen.“"],
		[["„Ich halte die Augen offen.“", nichts], ["„Was steht auf dem Leinen?“", nichts], ["„Jetzt nicht.“", nichts]], "P01")
	await wait(0.4)
	H.fokus_setze(H.overlay, 1)
	await wait(0.3)
	shot("ui_pad_gespraech")
	H.show_chest("PRUNKFUND", "Truhe eines Schreibers", [], "", nichts, nichts)
	await wait(0.4)
	H.fokus_setze(H.overlay, 1)
	await wait(0.3)
	shot("ui_pad_truhe")
	H._close()
	get_tree().paused = false
	H.show_intro(true)
	await wait(0.6)
	H.fokus_setze(H.overlay, 1)
	await wait(0.3)
	shot("ui_pad_klassen")
	H._close()
	H.pad_aktiv = false
	G.pad = false
	await wait(0.2)
	await oberflaeche_a(G)

# Gruppe A (4.3.5): Aufgabenliste in Ruhe und beim Aufleuchten, Aufstieg mit Schild und Erfahrungsbalken,
# Herzwaage beim Ausschlag und mit Erklärung, Feuerschalen mit Lohn und die Kerbe in der Hüter-Leiste
func oberflaeche_a(G: Node) -> void:
	if G == null:
		return
	freimachen(G)
	ruhig(G)
	var H: Hud = G.hud
	G.einf._verbergen(true)   # die Hinweise am Rand stören hier
	G.einf.pause_t = 1e9
	# Aufgabenliste: erst in Ruhe (halb durchsichtig), dann meldet sich eine Zeile
	H.aufgaben.wach_t = 0.0
	H.aufgaben.deck = Aufgaben.RUHE
	await wait(0.6)
	shot("a_aufgaben_ruhe")
	var fe: Dictionary = {}
	for s in G.orte.sites:
		if s.kind == "feuer" and not s.done:
			fe = s
			break
	if not fe.is_empty():
		G.orte._light(fe)
	await wait(0.35)
	shot("a_aufgaben_meldung")
	# Erfahrung: halb voll, Zahlen beim Überfahren
	Spiel.xp = Daten.xp_need(Spiel.lvl) * 0.45
	H.herzwaage.wort_t = 0.0   # das Wort der Waage stünde sonst an der Stelle der Zahlen
	H.herzwaage.wort_c.queue_redraw()
	H.erfahrung.zahlen_t = 4.0
	await wait(1.2)
	shot("a_erfahrung")
	# Leiste (4.7): Abklingzeit mit Restsekunden, zu wenig Kraft, Tastenkappen des Gamepads
	var hh: Hero = G.hero
	hh.cd[hh.ORDER[1]] = 4.3
	hh.en = 3.0
	G.pad = true
	await wait(0.4)
	shot("a_leiste_pad")
	G.pad = false
	hh.cd[hh.ORDER[1]] = 0.0
	hh.en = 100.0
	await wait(0.2)
	# Aufstieg: nur ein Schriftzug, danach das Schild über der Leiste
	if Spiel.xp_gain(Daten.xp_need(Spiel.lvl)):
		G._level_up()
	await wait(0.7)
	shot("a_aufstieg")
	await wait(3.4)
	shot("a_aufstieg_danach")
	# Herzwaage: ein schweres Gewicht, dann die Erklärung
	Spiel.wiegen(-12.0)
	await wait(0.45)
	shot("a_waage_ausschlag")
	await wait(2.5)
	H.herzwaage.tipp_t = 5.0
	await wait(0.3)
	shot("a_waage_erklaerung")
	H.herzwaage.tipp_t = 0.0
	# alle Feuerschalen: der Moment, dann die Kerbe in der Leiste des Hüters
	for s in G.orte.sites:
		if s.kind == "feuer" and not s.done:
			G.orte._light(s)
	await wait(0.9)
	shot("a_feuerlohn")
	await wait(4.5)
	if G.boss:
		H.boss_show(G.boss)
		await wait(0.5)
		shot("a_hueter_kerbe")
		H.boss_hide()

# Stimmt die Stunde? Name der Tafel gegen die Stunde, die verlangt war
func check_stunde(G: Node, h: int) -> void:
	if Stunden.hour_of(Spiel.fall) != h or G.hdef.name != Stunden.def(h).name:
		fehler("Stunde %d: gebaut wurde %s" % [h, G.hdef.name])
	if G.foes.is_empty():
		fehler("Stunde %d: keine Gegner gebaut" % h)

func ende() -> void:
	print("FOTOS: %d Bilder, %d Fehler, %.0f Sekunden" % [bilder, bad, (Time.get_ticks_msec() - t_start) / 1000.0])
	print("FOTOS: %d Bilder" % bilder)
	get_tree().quit(1 if (bad > 0 or bilder == 0) else 0)

# Händler und Sammlung (4.4, Befunde B1 und B3): der Stand in der Welt, das Fenster mit gewähltem Angebot und mit
# gewähltem Teil der Tasche, die Sammlung der Fundstücke und das Fenster mit Fokusrand fürs Gamepad
func haendler_fotos(G: Node) -> void:
	var H: Hud = G.hud
	var s: Dictionary = {}
	for x in G.orte.sites:
		if x.kind == "haendler":
			s = x
	if s.is_empty():
		fehler("kein Händler in der Stunde")
		return
	var zu: Vector3 = G.start_pos - s.pos
	zu.y = 0.0
	var wo: Vector3 = s.pos + zu.normalized() * 3.2
	G.hero.global_position = wo
	G.cam_pos = wo
	freimachen(G)
	ruhig(G)
	await wait(1.2)
	shot("ui_haendler_stand")
	Spiel.funde = {"papyrus": 2, "uschebti": 1, "skarabaeus": 1, "anch": 3}
	Spiel.bag.append(Spiel.new_item(Spiel.fall, 0, {"slot": "stiefel"}))
	Spiel.calc()
	Haendler.oeffnen(G)
	await wait(0.5)
	var hw: Array = H.overlay.find_children("*", "Haendler", true, false) if H.overlay else []
	if hw.is_empty():
		fehler("das Händlerfenster öffnete sich nicht")
		return
	hw[0].sel = {"o": "besonders"}
	hw[0].render()
	await wait(0.4)
	shot("ui_haendler")
	hw[0].sel = {"bag": 0}
	hw[0].meldung = "Gekauft: Krug Rotbier (−12 Scherben)."
	hw[0].render()
	await wait(0.3)
	var sc: Array = H.overlay.find_children("*", "ScrollContainer", true, false)
	if not sc.is_empty():
		sc[0].scroll_vertical = 100000
	await wait(0.3)
	shot("ui_haendler_tasche")
	H.pad_aktiv = true
	G.pad = true
	H.fokus_setze(H.overlay, 2)
	await wait(0.3)
	shot("ui_pad_haendler")
	H.pad_aktiv = false
	G.pad = false
	H.close_bag()
	await wait(0.3)
	G.toggle_bag()
	await wait(0.5)
	if H.bag_open:
		sc = H.overlay.find_children("*", "ScrollContainer", true, false)
		if not sc.is_empty():
			sc[0].scroll_vertical = 100000
		await wait(0.4)
		shot("ui_sammlung")
		G.toggle_bag()
	await wait(0.3)
