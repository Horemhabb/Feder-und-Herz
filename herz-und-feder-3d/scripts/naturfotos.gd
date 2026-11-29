extends Fotos
# Nahaufnahmen der Natur und der Requisiten (4.4): Palmen, Standbilder, Glasnadeln, Tiere auf der Flucht, die
# Fundstücke der Bitten. Start mit „-- --neu --naturfotos=1,4 --seed=1“ (mit Bildschirm, wie --fotos).
# Je Motiv ein Bild aus der Spielsicht und eines aus der Nähe; Tiere in einer Bildfolge während der Flucht.
# Bilder nach test_out/fotos/natur_*.png. Gedacht zum Vergleichen vorher und nachher, nicht für den Spieltest.

var nah: Camera3D

static func laeuft_natur() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--naturfotos"):
			return true
	return false

func stunden() -> Array:
	var out: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--naturfotos="):
			for teil in a.substr(13).split(",", false):
				out.append(int(teil))
	return out if not out.is_empty() else [1]

# Kamera aus der Nähe: steht bei „von“ und blickt auf „auf“
func nahbild(G: Node, name: String, auf: Vector3, von: Vector3, fov := 40.0) -> void:
	if nah == null or not is_instance_valid(nah):
		nah = Camera3D.new()
		G.add_child(nah)
	nah.fov = fov
	nah.global_position = von
	nah.look_at(auf, Vector3.UP)
	nah.current = true
	await wait(0.15)
	shot(name)
	G.cam.current = true

func spielbild(G: Node, name: String, wo: Vector3) -> void:
	var q: Vector3 = platz_vor(G, wo, 3.5)
	if q == Vector3.INF:
		q = wo + Vector3(2.5, 0, 2.5)
	G.hero.global_position = q
	G.cam_pos = wo.lerp(q, 0.3)
	ruhig(G)
	await wait(0.7)
	shot(name)

func run() -> void:
	await wait(1.6)
	var G := g()
	if not G.hud.press_primary():
		fehler("der Startknopf ließ sich nicht drücken")
		return ende()
	G = await auf_tafel(G)
	if G == null:
		return ende()
	for h in stunden():
		if Spiel.fall != h:
			G.go_hour(h)
			G = await auf_tafel(G)
			if G == null:
				return ende()
		G.guete_von_hand(0)
		Spiel.merke("akt_%d_n%d" % [Stunden.akt(Spiel.fall), Stunden.night_of(Spiel.fall)])
		await wait(0.3)
		G.hud.press_primary()
		G.orte.auto = false
		ruhig(G)
		await wait(1.0)
		for i in 3:
			freimachen(G)
			await wait(0.3)
		nah = null
		await kulisse(G, h)
		await funde(G, h)
		await tiere(G, h)
	ende()

func kulisse(G: Node, h: int) -> void:
	var gesehen := {}
	for d in G.karte.deko:
		if gesehen.has(d.kind):
			continue
		gesehen[d.kind] = true
		var p: Vector3 = Welt.cell_pos(d.p)
		var hoch: float = {"palme": 3.2, "obelisk": 3.5, "koloss": 2.0, "anubis": 1.4}.get(d.kind, 1.5)
		await spielbild(G, "natur_%02d_%s_spiel" % [h, d.kind], p)
		var w: float = d.get("face", 0.0) + 0.6
		var weit: float = {"palme": 7.5, "obelisk": 9.0, "koloss": 6.5, "anubis": 4.6}.get(d.kind, 5.0)
		await nahbild(G, "natur_%02d_%s_nah" % [h, d.kind], p + Vector3(0, hoch, 0), p + Vector3(sin(w) * weit, hoch * 0.8 + 0.8, cos(w) * weit))
	for o in G.karte.obst:
		if o.kind == "needle" and not gesehen.has("needle"):
			gesehen["needle"] = true
			var p: Vector3 = Welt.cell_pos(o.p)
			await spielbild(G, "natur_%02d_nadel_spiel" % h, p)
			await nahbild(G, "natur_%02d_nadel_nah" % h, p + Vector3(0, 1.5, 0), p + Vector3(5, 2.5, 4))
	# Palmenhain aus der Spielsicht: die Stelle mit den meisten Palmen
	var best := Vector3.INF
	var best_n := 0
	for d in G.karte.deko:
		if d.kind != "palme":
			continue
		var p: Vector3 = Welt.cell_pos(d.p)
		var nn := 0
		for e in G.karte.deko:
			if e.kind == "palme" and Welt.cell_pos(e.p).distance_to(p) < 9.0:
				nn += 1
		if nn > best_n:
			best_n = nn
			best = p
	if best != Vector3.INF and best_n >= 3:
		await spielbild(G, "natur_%02d_hain_spiel" % h, best)
		await nahbild(G, "natur_%02d_hain_nah" % h, best + Vector3(0, 1.5, 0), best + Vector3(9, 4.5, 7), 45.0)

# alle Dinge der Bitten in einer Reihe am Eingang, dazu ihr Zeichen im Questbuch
func funde(G: Node, h: int) -> void:
	var L: Leben = G.leben
	if L == null:
		return
	var mitte: Vector3 = G.start_pos
	var reihe := []
	var arten := ["kamm", "kelle", "udjat", "pinsel", "sistrum", "samen", "anch"]
	var quer := Vector3(1, 0, -1).normalized()
	var start := mitte + Vector3(-2.2, 0, -2.2)
	for i in arten.size():
		var p: Vector3 = start + quer * (i - 3) * 0.75
		L._fund({"art": arten[i], "name": arten[i], "text": ""}, p)
		var f: Dictionary = L.funde[-1]
		f.n.global_position = p
		f["done"] = true      # nicht aufheben, wenn die Figur danebensteht
		reihe.append(f)
	for a in arten:
		G.orte.quests.append({"id": "bitte_%s" % a, "titel": "Bitte: %s" % a, "text": "Finde es.", "done": false})
	G.orte.dirty = true
	G.hero.global_position = mitte + Vector3(1.5, 0, 1.5)
	G.cam_pos = start.lerp(G.hero.global_position, 0.3)
	ruhig(G)
	await wait(0.8)
	shot("natur_%02d_funde_spiel" % h)
	await nahbild(G, "natur_%02d_funde_nah" % h, start + Vector3(0, 0.1, 0), start + Vector3(1.6, 1.3, 1.6), 50.0)
	await nahbild(G, "natur_%02d_kelle_nah" % h, reihe[1].n.global_position + Vector3(0, 0.08, 0), reihe[1].n.global_position + Vector3(0.55, 0.45, 0.55), 40.0)
	for f in reihe:
		f.n.queue_free()
		L.funde.erase(f)

# je Art ein Tier aus der Nähe, dann eine Bildfolge seiner Flucht und wie es wiederkommt
func tiere(G: Node, h: int) -> void:
	var L: Leben = G.leben
	if L == null:
		return
	var gesehen := {}
	for e: Tier in L.tiere:
		if e.fest or gesehen.has(e.art) or not e.art in ["eidechse", "maus", "skarabaeus", "schwarzkaefer", "esel", "falke", "ibis"]:
			continue
		if e.art == "falke" and e.zustand != "sitzt":
			continue
		gesehen[e.art] = true
		await flucht(G, e, h)
	# Tiere eines Auftrags, die man findet und die heimlaufen
	for s in G.orte.sites:
		if s.kind == "such" and not s.done and s.vis.has("tierobj"):
			var tr: Tier = s.vis.tierobj
			var p: Vector3 = tr.n.global_position
			G.hero.global_position = p + Vector3(1.6, 0, 1.6)
			G.cam_pos = p
			ruhig(G)
			await wait(0.6)
			G.orte._found(s)
			for i in 8:
				await wait(1.2)
				var q: Vector3 = tr.n.global_position
				await nahbild(G, "natur_%02d_auftragstier_%d" % [h, i], q + Vector3(0, 0.5, 0), q + Vector3(4.0, 3.0, 4.0), 50.0)
			break

func flucht(G: Node, e: Tier, h: int) -> void:
	var p: Vector3 = e.n.global_position
	var fern: Vector3 = platz_vor(G, p, 9.0)
	if fern == Vector3.INF:
		return
	G.hero.global_position = fern
	G.cam_pos = p
	ruhig(G)
	await wait(1.0)
	p = e.n.global_position
	var off := Vector3(2.4, 2.0, 2.4)
	if e.art in ["esel", "ibis", "falke"]:
		off = Vector3(5.5, 3.6, 5.5)
	await nahbild(G, "natur_%02d_%s_0" % [h, e.art], p + Vector3(0, 0.1, 0), p + off, 42.0)
	# die Figur kommt von der anderen Seite nah heran: das Tier flieht
	var nah_p: Vector3 = p - Vector3(1.0, 0, 1.0)
	if G.astar.is_point_solid(G._sub(nah_p)):
		nah_p = platz_vor(G, p, 1.4)
	if nah_p == Vector3.INF:
		nah_p = p + Vector3(1.2, 0, 0)
	G.hero.global_position = nah_p
	ruhig(G)
	var blick := p
	for i in range(1, 15):
		await wait(0.22)
		var q: Vector3 = e.n.global_position
		blick = blick.lerp(q, 0.7)
		await nahbild(G, "natur_%02d_%s_%d" % [h, e.art, i], blick + Vector3(0, 0.1, 0), blick + off, 46.0)
	print("  %s: %s, sichtbar %s" % [e.art, e.zustand, e.sichtbar])
	# weggehen und warten: kommt es wieder hervor?
	G.hero.global_position = fern
	ruhig(G)
	var gesehen := {}
	for i in 40:
		await wait(0.5)
		var z: String = e.zustand
		if z in ["lugt", "kommt", "ruht", "wuehlt", "sonnt", "schnueffelt"] and not gesehen.has(z):
			gesehen[z] = true
			var q: Vector3 = e.n.global_position
			await nahbild(G, "natur_%02d_%s_zurueck_%s" % [h, e.art, z], q + Vector3(0, 0.1, 0), q + off, 42.0)
		if gesehen.has("ruht") or gesehen.has("sonnt") or (gesehen.has("schnueffelt") and gesehen.size() > 1):
			break
	print("  %s danach: %s, sichtbar %s" % [e.art, e.zustand, e.sichtbar])
