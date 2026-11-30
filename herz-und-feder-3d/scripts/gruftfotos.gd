extends Fotos
# Fotoweg der Nebengrüfte (4.6, Befund G1): „-- --neu --gruftfotos --seed=1“ (auch „--gruftfotos=2“ für die Gruft
# der zweiten Stunde). Bilder nach test_out/fotos/gruft_*.png: Eingang (nah und in Spielsicht), Abstieg, Gang im
# Lichtkreis, Fallenstrecke, Schatzkammer, Kleinhüter, Minikarte mit Nebel, zurück oben; dazu der Lichtkreis in
# einer Gruft der Stunden vorher und nachher (Stunde 3, „licht_vorher“ und „licht_nachher“).

func _stunde() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gruftfotos="):
			return clampi(int(a.substr(13)), 1, 12)
	return 1

# Nahaufnahme: die Kamera blickt enger (das Bild entsteht, bevor sie zurückgleitet)
func nah(G: Node, name: String, fov := 17.0) -> void:
	G.cam.fov = fov
	for i in 2:
		await get_tree().process_frame
	shot(name)
	G.cam.fov = 30.0

func hin(G: Node, p: Vector3, warte := 1.2) -> void:
	G.hero.global_position = p
	G.cam_pos = p
	G._place_cam(0.0, true)
	ruhig(G)
	await wait(warte)

func run() -> void:
	t_start = Time.get_ticks_msec()
	await wait(1.6)
	var G := g()
	var h := _stunde()
	print("FOTOS: Nebengruft der Stunde %d" % h)
	if not G.hud.press_primary():
		fehler("der Startknopf ließ sich nicht drücken")
		return ende()
	await wait(0.8)
	if not G.hud.press_primary():
		fehler("der Startknopf der Wahl ließ sich nicht drücken")
		return ende()
	G = await auf_tafel(G)
	if G == null:
		return ende()
	if Spiel.fall != h:
		Spiel.max_fall = maxi(Spiel.max_fall, h)
		G.go_hour(h)
		G = await auf_tafel(G)
		if G == null:
			return ende()
	G.guete_von_hand(0)
	Spiel.merke("akt_%d_n%d" % [Stunden.akt(Spiel.fall), Stunden.night_of(Spiel.fall)])
	await wait(0.3)
	G.hud.press_primary()
	Spiel.auto_lernen()   # sonst öffnet sich der Fähigkeitenbaum von selbst
	G.orte.auto = false
	ruhig(G)
	await wait(1.0)
	freimachen(G)
	var gr: Gruft = G.gruft
	if gr == null or not gr.hat_eingang():
		fehler("kein Grabeingang in Stunde %d" % h)
		return ende()
	# Eingang: Figur davor, mit Blick auf die Stufen
	await hin(G, gr.eingang.vorn + Vector3(1.2, 0, 1.6), 1.4)
	freimachen(G)
	await nah(G, "gruft_eingang_nah", 15.0)
	shot("gruft_eingang_spiel")
	# Abstieg: Blende, Titel der Gruft
	await gr.hinab()
	await wait(1.1)
	shot("gruft_abstieg")
	await wait(2.6)
	ruhig(G)
	shot("gruft_vorraum")
	var plan: Dictionary = gr.karte.plan
	var raum := func(rolle: String) -> Dictionary:
		for r in plan.raeume:
			if r.rolle == rolle:
				return r
		return {}
	# Gang im Lichtkreis: im Gang zur Kammer, das Rudel der Kammer im Dunkeln voraus
	var halle: Dictionary = raum.call("halle")
	var kammer: Dictionary = raum.call("kammer")
	var gk: Dictionary = kammer.gang
	await hin(G, Welt.cell_pos(Vector2(gk.x + gk.w / 2.0, gk.y + gk.h / 2.0)) - Vector3(kammer.d.x, 0, kammer.d.y) * 2.5, 1.6)
	shot("gruft_gang")
	await nah(G, "gruft_gang_nah", 20.0)
	await hin(G, Welt.cell_pos(Vector2(halle.cx, halle.cy)) + Vector3(2.5, 0, 2.0), 2.0)
	shot("gruft_halle")
	# Fallenstrecke: am Anfang stehen, bis eine Reihe ansagt
	for d in gr.tueren:
		Bauwerk.tuer_oeffnen(G, d)
	var fg: Dictionary = raum.call("fallen")
	var fa: Vector3 = Welt.cell_pos(Vector2(fg.cx, fg.cy)) - Vector3(fg.d.x, 0, fg.d.y) * (fg.w if fg.d.x != 0 else fg.h) * 0.6
	await hin(G, fa, 0.3)
	G.hero.inv = 9999.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
		var an := false
		for e in gr.fallen.liste:
			if e.art == "speer" and fmod(gr.fallen.t + e.phase, Fallen.SPEER_TAKT) > Fallen.SPEER_ANSAGE * 0.7 and fmod(gr.fallen.t + e.phase, Fallen.SPEER_TAKT) < Fallen.SPEER_ANSAGE + 0.3:
				an = true
		if an:
			break
	shot("gruft_falle")
	await wait(1.2)
	shot("gruft_falle_2")
	# Schatzkammer mit dem Champion
	var sk: Dictionary = raum.call("schatz")
	await hin(G, Welt.cell_pos(Vector2(sk.cx, sk.cy)) - Vector3(sk.d.x, 0, sk.d.y) * 5.0 + Vector3(1.0, 0, 1.0), 1.6)
	shot("gruft_schatz")
	# Kleinhüter: das Tor auf, er erwacht und sagt an
	var hk: Dictionary = raum.call("hueter")
	for f in G.foes:
		if f != gr.kleinhueter and f.state != Foe.St.DEAD:
			f.die()
	await hin(G, Welt.cell_pos(Vector2(hk.cx, hk.cy)) - Vector3(hk.d.x, 0, hk.d.y) * 3.5, 0.2)
	gr.kleinhueter.wake()
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000 and gr.kh.phase != "ansage":
		ruhig(G)
		await get_tree().process_frame
	await wait(0.6)
	shot("gruft_kleinhueter")
	await nah(G, "gruft_kleinhueter_nah", 22.0)
	# Krugträger fällt: Schacht und Krüge
	gr.kleinhueter.hit(1e9, gr.kleinhueter.global_position - gr.kleinhueter.forward() * 3.0)
	await wait(2.5)
	freimachen(G)
	await hin(G, Welt.cell_pos(plan.kruege[1]) - Vector3(hk.d.x, 0, hk.d.y) * 3.5, 1.2)
	freimachen(G)
	shot("gruft_kruege")
	# Minikarte mit Nebel: groß aufgeschlagen
	G.toggle_karte()
	await wait(0.8)
	shot("gruft_karte")
	G.toggle_karte()
	await wait(0.3)
	freimachen(G)
	await gr.hinauf()
	await wait(1.6)
	shot("gruft_zurueck")
	# Lichtkreis in der Gruft der dritten Stunde: vorher und nachher
	Spiel.max_fall = maxi(Spiel.max_fall, 3)
	G.go_hour(3)
	G = await auf_tafel(G)
	if G != null:
		G.guete_von_hand(0)
		G.hud.press_primary()
		G.orte.auto = false
		ruhig(G)
		await wait(1.2)
		freimachen(G)
		var f: Foe = erstes_rudel(G)
		if f:
			var wo := platz_vor(G, f.global_position, 8.0)
			if wo != Vector3.INF:
				await hin(G, wo, 1.0)
		if G.hud.tree_open:
			G.toggle_tree()
		freimachen(G)
		G.dunkel.setzen("")
		await wait(0.6)
		shot("licht_vorher")
		G.dunkel.setzen("stunde")
		await wait(0.6)
		shot("licht_nachher")
	ende()
