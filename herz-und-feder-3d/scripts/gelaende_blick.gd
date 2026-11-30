extends Fotos
# Fotos vom Gelände (Start mit „-- --neu --fotos=1,4 --gelaende“): je Freilandstunde dieselben Stellen in
# Spielsicht und mit einer eigenen Kamera aus der Nähe und flach über dem Boden. So lässt sich vorher und nachher
# vergleichen, ob der Sand nach Wüste aussieht oder nach Teppich: Kachelgrenzen, Ränder an Pflaster und Becken,
# Hügel im Streiflicht, das Ende der Karte. Bilder nach test_out/fotos/gelaende_NN_<stelle>_<blick>.png.

var cam2: Camera3D

func run() -> void:
	t_start = Time.get_ticks_msec()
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
		G.freeze_foes = true
		ruhig(G)
		await wait(1.0)
		freimachen(G)
		for st in stellen(G):
			await stelle(G, h, st[0], st[1])
	ende()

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
	shot("gelaende_%02d_%s_spiel" % [h, name])
	var fuss: Vector3 = G.hero.global_position
	# nah und schräg: halb so weit wie die Spielkamera, flacher
	await eigene(fuss + Vector3(5.0, 5.5, 7.0), fuss + Vector3(-1.0, 0.4, -1.5))
	shot("gelaende_%02d_%s_nah" % [h, name])
	# flach über dem Boden: Hügel, Rippel und Ränder im Streiflicht
	await eigene(fuss + Vector3(9.0, 2.4, 11.0), fuss + Vector3(-8.0, 0.2, -10.0))
	shot("gelaende_%02d_%s_flach" % [h, name])
	if name == "frei":
		await eigene(fuss + Vector3(28.0, 46.0, 28.0), fuss)
		shot("gelaende_%02d_%s_hoch" % [h, name])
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
