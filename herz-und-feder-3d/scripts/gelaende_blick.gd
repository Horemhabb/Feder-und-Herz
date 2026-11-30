extends Fotos
# Fotos vom Gelände (Start mit „-- --neu --fotos=1,4 --gelaende“): je Freilandstunde dieselben Stellen in
# Spielsicht und mit einer eigenen Kamera aus der Nähe und flach über dem Boden. So lässt sich vorher und nachher
# vergleichen, ob der Sand nach Wüste aussieht oder nach Teppich: Kachelgrenzen, Ränder an Pflaster und Becken,
# Hügel im Streiflicht, das Ende der Karte. Bilder nach test_out/fotos/gelaende_NN_<stelle>_<blick>.png.
# „--stufe=0,1,2,3“ fotografiert dieselben Stellen auf jeder Grafikstufe (Hoch, Niedrig, Sparsam, Minimal; 4.6.2),
# „--stellen=frei,start“ nur diese Stellen. Name dann gelaende_NN_<stelle>_<blick>_s<stufe>.png.

var cam2: Camera3D

func run() -> void:
	t_start = Time.get_ticks_msec()
	await wait(1.6)
	var G := g()
	# erst der Vorhang, dann die Wahl der Figur (titelbuehne.gd): zweimal drücken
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
	for h in stunden():
		if Spiel.fall != h:
			G.go_hour(h)
			G = await auf_tafel(G)
			if G == null:
				return ende()
		Spiel.merke("akt_%d_n%d" % [Stunden.akt(Spiel.fall), Stunden.night_of(Spiel.fall)])
		await wait(0.3)
		G.hud.press_primary()
		G.orte.auto = false
		G.freeze_foes = true
		ruhig(G)
		await wait(1.0)
		freimachen(G)
		for stufe in stufen():
			G.guete_von_hand(stufe)
			endung = "" if stufen().size() == 1 and stufe == 0 else "_s%d" % stufe
			for st in stellen(G):
				if nur_stellen().is_empty() or st[0] in nur_stellen():
					await stelle(G, h, st[0], st[1])
		G.guete_von_hand(-1)
	ende()

var endung := ""

func stufen() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stufe="):
			return Array(a.substr(8).split(",")).map(func(t): return int(t))
	return [0]

func nur_stellen() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stellen="):
			return Array(a.substr(10).split(","))
	return []

# Stellen: Eingang, offenes Land, Oase, Mauerfuß, Kartenrand
func stellen(G: Node) -> Array:
	var k: Karte = G.karte
	var out := [["start", G.start_pos]]
	# offenes Land: die freie Zelle, die am weitesten von allem Gebauten liegt (grob gesucht)
	var best := Vector3.INF
	var bd := -1.0
	for y in range(4, Karte.GH - 4, 3):
		for x in range(4, Karte.GW - 4, 3):
			var p := Welt.cell_pos(Vector2(x + 0.5, y + 0.5))
			if G.astar.is_point_solid(G._sub(p)):
				continue
			var d := 99.0
			for yy in range(-6, 7):
				for xx in range(-6, 7):
					if k.wall(x + xx, y + yy) or (Karte.in_grid(x + xx, y + yy) and k.flr[Karte.gi(x + xx, y + yy)] != 0):
						d = minf(d, Vector2(xx, yy).length())
			if d > bd:
				bd = d
				best = p
	if best != Vector3.INF:
		out.append(["frei", best])
	if not k.pools.is_empty():
		var pp: Vector3 = Welt.cell_pos(k.pools[0].p)
		out.append(["oase", pp + Vector3((k.pools[0].r + 2.0) * Karte.CELL, 0, 0)])
	# Mauerfuß: eine freie Zelle südöstlich einer Mauer (die Kamera schaut von dort auf die Mauer)
	for y in range(4, Karte.GH - 4):
		var gef := false
		for x in range(Karte.GW / 3, Karte.GW - 4):
			if k.wall(x, y) and not k.wall(x + 1, y) and not k.wall(x + 1, y + 1) and k.flr[Karte.gi(x + 1, y)] == 0 and k.height(x, y) >= 90:
				out.append(["mauer", Welt.cell_pos(Vector2(x + 2.0, y + 1.5))])
				gef = true
				break
		if gef:
			break
	out.append(["rand", Welt.cell_pos(Vector2(Karte.GW - 2.5, Karte.GH - 2.5))])
	return out

func stelle(G: Node, h: int, name: String, p: Vector3) -> void:
	G.hero.global_position = p
	G.cam_pos = p
	ruhig(G)
	await wait(0.8)
	shot("gelaende_%02d_%s_spiel%s" % [h, name, endung])
	if "--lichtprobe" in OS.get_cmdline_user_args():
		var e0: float = G.hero.lantern.light_energy
		var ls0: bool = G.hero.lantern.shadow_enabled
		for f in [[true, true], [false, true], [true, false], [false, false], [true, true, false], [false, true, false]]:
			G.moon.shadow_enabled = f[0]
			G.hero.lantern.light_energy = e0 if f[1] else 0.0
			G.hero.lantern.shadow_enabled = f[2] if f.size() > 2 else ls0
			await wait(0.4)
			shot("probe_%s_s%d_mondschatten%d_laterne%d%s" % [name, G.guete, int(f[0]), int(f[1]), "_ohneschatten" if f.size() > 2 else ""])
		G.hero.lantern.light_energy = e0
		G.hero.lantern.shadow_enabled = ls0
		G.moon.shadow_enabled = not G.low_gfx
	# Lichter je Bodenstück in der Nähe (höchstens acht nimmt der Renderer, gelaende.gd › lichter_an)
	var meist := 0
	for c in G.get_children():
		if c is MeshInstance3D and c.has_meta("gelaende_fest") and c.mesh is ArrayMesh and c.mesh.get_aabb().get_center().distance_to(p) < 30.0:
			meist = maxi(meist, Gelaende.lichter_an(G, c.mesh.get_aabb()))
	# Zeit je Bild an dieser Stelle (ohne Grafikkarte rechnet der Prozessor jeden Bildpunkt: ein grobes Maß für die
	# Kosten der Shader, gut zum Vergleichen vorher und nachher)
	var t0 := Time.get_ticks_usec()
	for i in 30:
		await get_tree().process_frame
	print("FOTOS: %s Stufe %d: höchstens %d Lichter je Bodenstück, %.1f ms je Bild" % [name, G.guete, meist, (Time.get_ticks_usec() - t0) / 30000.0])
	var fuss: Vector3 = G.hero.global_position
	# nah und schräg: halb so weit wie die Spielkamera, flacher
	await eigene(fuss + Vector3(5.0, 5.5, 7.0), fuss + Vector3(-1.0, 0.4, -1.5))
	shot("gelaende_%02d_%s_nah%s" % [h, name, endung])
	# flach über dem Boden: Hügel, Rippel und Ränder im Streiflicht
	await eigene(fuss + Vector3(9.0, 2.4, 11.0), fuss + Vector3(-8.0, 0.2, -10.0))
	shot("gelaende_%02d_%s_flach%s" % [h, name, endung])
	if name == "frei":
		await eigene(fuss + Vector3(28.0, 46.0, 28.0), fuss)
		shot("gelaende_%02d_%s_hoch%s" % [h, name, endung])
	cam2.queue_free()
	cam2 = null
	G.cam.make_current()

func eigene(von: Vector3, nach: Vector3) -> void:
	if cam2 == null:
		cam2 = Camera3D.new()
		cam2.fov = 50.0
		cam2.far = 220.0
		g().add_child(cam2)
	cam2.global_position = von
	cam2.look_at(nach, Vector3.UP)
	cam2.make_current()
	await wait(0.4)
