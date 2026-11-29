extends Node
# Nahaufnahmen der Kampfwirkungen (Start mit „-- --neu --klasse=<id> --wirkfotos=<motiv> --seed=1“, braucht einen
# Bildschirm wie fotos.gd). Motive, auch mehrere mit Komma:
#   strahl  Strahl des Re (Eidträger), eine Bildfolge vom Auslösen bis zum Nachglühen, dazu die schlichte Fassung
#   pfeil   Schuss, Fächer, Durchschuss und Pfeilregen der Jägerin, im Flug und danach (Pfeile im Ziel und im Boden)
#   tod     jede Gegnerart und ein Champion fallen vor der Kamera: was beim Tod aufsteigt
#   krug    Krüge und Kisten unter Beschuss (Pfeil, Strahl, Funke)
#   beute   Gegenstände jeder Seltenheit, Isisblut, Scherben fallen: Bogen, Landen, Liegen
# Bilder nach test_out/wirk/<motiv>_<nn>_<was>.png. Die Kamera steht dafür nah und schräg neben der Figur.

const AUS := "res://test_out/wirk"

var bilder := 0
var cam: Camera3D
var ziel_cam := Vector3.ZERO   # worauf die Nahkamera blickt
var cam_off := Vector3(4.2, 3.6, 5.2)

func g() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	run.call_deferred()

static func motive() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wirkfotos="):
			return Array(a.substr(12).split(",", false))
	return []

func shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AUS))
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("  FEHLER kein Bild: ", name)
		return
	img.save_png("%s/%s.png" % [AUS, name])
	bilder += 1
	print("  Bild ", name, "  Kamera ", get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else "-", " eigene ", cam.global_position if cam else "-", " pausiert ", get_tree().paused)

func _process(_d: float) -> void:
	# nach main.gd › _place_cam (process_priority): die Spielkamera an die Nahstelle setzen
	var G := g()
	if aktiv and G != null and G.get("cam") != null:
		cam = G.cam
		cam.global_position = ziel_cam + cam_off
		cam.look_at(ziel_cam, Vector3.UP)
		cam.fov = 40.0 if cam_off.length() < 20.0 else 30.0

var aktiv := false

func nah(G: Node, wo: Vector3, off := Vector3(4.2, 3.6, 5.2)) -> void:
	aktiv = true
	cam_off = off
	ziel_cam = wo
	_process(0.0)
	if G.cam:
		G.cam.reset_physics_interpolation()

func frei(G: Node) -> void:
	if G.hud.overlay != null and not G.hud.menu_open:
		G.hud._close()
	get_tree().paused = false

func ruhig(G: Node) -> void:
	G.hero.inv = 9999.0
	G.hero.hp = G.hero.max_hp
	G.hero.en = 100.0

# ein freier Fleck mit freier Bahn nach richtung (Länge l)
func freie_bahn(G: Node, von: Vector3, l: float) -> Vector3:
	for k in 16:
		var r := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
		if G.walkable(von, von + r * l):
			return r
	return Vector3(1, 0, 0)

# alle Gegner weit weg (sie sollen das Bild nicht stören); nur die, die das Motiv selbst stellt, bleiben
func gegner_fort(G: Node) -> void:
	for f in G.foes:
		if f.kind != "boss" and f.state != Foe.St.DEAD and f.global_position.distance_to(G.hero.global_position) < 30.0:
			f.global_position += Vector3(200, 0, 200)
			f.process_mode = Node.PROCESS_MODE_DISABLED

func gegner(G: Node, art: String, wo: Vector3, elite := "") -> Foe:
	var f: Foe = G._spawn(art, wo, 96, elite, G.hdef)
	f.state = Foe.St.FIGHT
	f.lying = false
	f.spd = 0.0
	return f

func run() -> void:
	await wait(1.5)
	var G := g()
	Spiel.merke("akt_1_n1")   # die große Akttafel würde das Bild verdecken
	while not G.started:
		G.hud.press_primary()
		await wait(1.6)
		G = g()
	G.orte.auto = false
	for c in G.chests:
		c.open = true
	Spiel.lvl = 12
	Spiel.auto_lernen()
	Spiel.calc()
	G.hero.apply_stats(true)
	G.guete_von_hand(0)
	for i in 8:
		await wait(0.3)
		frei(G)
	G.hud.visible = false   # nur die Welt im Bild
	ruhig(G)
	# auf einen freien Platz fern vom Eingang (dort stehen Leute mit Namensschildern)
	var weit: Array = G.foes.filter(func(f): return f.kind != "boss" and f.global_position.distance_to(G.start_pos) > 25.0)
	weit.sort_custom(func(a, b): return a.global_position.distance_to(G.start_pos) < b.global_position.distance_to(G.start_pos))
	for f in weit:
		var q: Vector3 = f.global_position
		var ok := true
		for k in 8:
			if not G.walkable(q, q + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 9.0):
				ok = false
		if ok:
			G.hero.global_position = q
			G.cam_pos = q
			break
	await wait(0.5)
	for m in motive():
		print("WIRKFOTOS: ", m)
		match m:
			"strahl": await strahl(G)
			"pfeil": await pfeil(G)
			"tod": await tod(G)
			"krug": await krug(G)
			"beute": await beute(G)
	print("WIRKFOTOS: %d Bilder" % bilder)
	get_tree().quit(0)

# Ausgangsstellung: Figur auf freiem Feld, Blick in eine freie Richtung, zwei Gegner im Weg
func stellung(G: Node, n_gegner := 2, abstand := 6.0, art := "lance") -> Vector3:
	var h: Hero = G.hero
	gegner_fort(G)
	var r := freie_bahn(G, h.global_position, 16.0)
	h.face = atan2(r.x, r.z)
	h.model.rotation.y = h.face
	for i in n_gegner:
		var f := gegner(G, art, h.global_position + r * (abstand + i * 2.2) + Vector3(r.z, 0, -r.x) * (0.6 if i % 2 == 0 else -0.6))
		f.max_hp = 1e7
		f.hp = 1e7
	h.aim = h.global_position + r * 10.0
	return r

func strahl(G: Node) -> void:
	var h: Hero = G.hero
	for low in [false, true]:
		G.set_low(low, true)
		var r := stellung(G, 2, 5.0)
		var seite := Vector3(r.z, 0, -r.x)
		nah(G, h.global_position + r * 4.0 + Vector3(0, 1.2, 0), seite * 6.5 + Vector3(0, 3.2, 0) - r * 1.5)
		await wait(1.0)
		ruhig(G)
		var tag := "_schlicht" if low else ""
		h.cd["beam"] = 0.0
		h.busy = 0.0
		h.cast("beam")
		var zeiten := [0.1, 0.17, 0.25, 0.34]
		var t := 0.0
		for i in zeiten.size():
			await wait(zeiten[i] - t)
			t = zeiten[i]
			shot("strahl%s_%02d" % [tag, i])
		# gehalten: die Taste bleibt unten, der Strahl wird immer neu gewirkt
		for k in 6:
			ruhig(G)
			h.cd["beam"] = 0.0
			h.busy = 0.0
			h.cast("beam")
			await wait(0.18)
			if k == 2 or k == 5:
				shot("strahl%s_gehalten_%d" % [tag, k])
		await wait(0.25)
		shot("strahl%s_ende" % tag)
		await wait(0.5)
		shot("strahl%s_nachher" % tag)
		# von oben, wie im Spiel
		nah(G, h.global_position + r * 4.0, Vector3(14.5, 27.0, 14.5) * 0.82)
		ruhig(G)
		h.cd["beam"] = 0.0
		h.busy = 0.0
		h.cast("beam")
		await wait(0.2)
		shot("strahl%s_spielsicht" % tag)
		await wait(0.6)
	G.set_low(false, true)

func pfeil(G: Node) -> void:
	var h: Hero = G.hero
	var r := stellung(G, 2, 7.0)
	var seite := Vector3(r.z, 0, -r.x)
	nah(G, h.global_position + r * 3.0 + Vector3(0, 1.2, 0), seite * 5.5 + Vector3(0, 2.6, 0) - r * 0.8)
	await wait(1.0)
	ruhig(G)
	h.busy = 0.0
	h.attack()
	for i in 5:
		await wait(0.07)
		shot("pfeil_schuss_%02d" % i)
	await wait(0.3)
	nah(G, h.global_position + r * 7.0 + Vector3(0, 1.2, 0), seite * 3.5 + Vector3(0, 2.2, 0) - r * 1.0)
	await wait(0.05)
	shot("pfeil_im_ziel")
	# Fächer
	ruhig(G)
	nah(G, h.global_position + r * 3.5 + Vector3(0, 1.0, 0), seite * 4.0 + Vector3(0, 6.0, 0) - r * 2.0)
	await wait(0.4)
	h.cd["salve"] = 0.0
	h.busy = 0.0
	h.cast("salve")
	for i in 3:
		await wait(0.08)
		shot("pfeil_faecher_%02d" % i)
	await wait(0.8)
	ruhig(G)
	# Durchschuss
	h.cd["pierce"] = 0.0
	h.busy = 0.0
	nah(G, h.global_position + r * 4.0 + Vector3(0, 1.2, 0), seite * 6.0 + Vector3(0, 2.8, 0) - r * 1.0)
	h.cast("pierce")
	for i in 4:
		await wait(0.07)
		shot("pfeil_durchschuss_%02d" % i)
	await wait(0.8)
	ruhig(G)
	# Pfeilregen
	h.cd["rain"] = 0.0
	h.busy = 0.0
	h.aim = h.global_position + r * 7.0
	nah(G, h.global_position + r * 7.0, seite * 7.0 + Vector3(0, 6.0, 0) - r * 3.0)
	h.cast("rain")
	for i in 5:
		await wait(0.25)
		shot("pfeil_regen_%02d" % i)
	await wait(1.0)
	shot("pfeil_regen_nachher")
	# Spielsicht
	nah(G, h.global_position + r * 3.0, Vector3(14.5, 27.0, 14.5) * 0.82)
	ruhig(G)
	h.busy = 0.0
	h.attack()
	await wait(0.18)
	shot("pfeil_spielsicht")
	await wait(0.4)

func tod(G: Node) -> void:
	var h: Hero = G.hero
	var arten := ["wisp", "skorp", "lance", "seer", "haut", "guard", "fahl", "hohl"]
	for i in arten.size() + 1:
		gegner_fort(G)
		var r := freie_bahn(G, h.global_position, 8.0).rotated(Vector3.UP, i * 0.7)
		if not G.walkable(h.global_position, h.global_position + r * 4.5):
			r = freie_bahn(G, h.global_position, 8.0)
		var wo := h.global_position + r * 3.5
		var art: String = arten[i] if i < arten.size() else "lance"
		var f: Foe
		if i < arten.size():
			f = gegner(G, art, wo)
		else:
			Affixe.vorgabe = ["glut", "sprung"]
			f = gegner(G, art, wo, "zaeh")
			Affixe.vorgabe = []
			art = "champion"
		nah(G, wo + Vector3(0, 1.4, 0), Vector3(3.5, 2.6, 4.6))
		await wait(1.0)
		ruhig(G)
		f.hit(1e9, h.global_position)
		for k in [0.25, 0.8, 1.6, 3.0]:
			await wait(k - (0.0 if k == 0.25 else [0.25, 0.8, 1.6][[0.8, 1.6, 3.0].find(k)]))
			shot("tod_%s_%.1f" % [art, k])
		for b in G.loot:
			if is_instance_valid(b):
				b.queue_free()
		G.loot.clear()

func krug(G: Node) -> void:
	var h: Hero = G.hero
	if G.breakables.is_empty():
		print("  keine Krüge in dieser Stunde")
		return
	var n := 0
	for br in G.breakables.duplicate():
		if n >= 2:
			break
		n += 1
		var p: Vector3 = br.pos
		var wo := Vector3.INF
		for k in 16:
			var rr := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
			var q: Vector3 = p + rr * 6.0
			if G.walkable(p + rr * 1.3, q) and not G.astar.is_point_solid(G._sub(q)):
				wo = q
				break
		if wo == Vector3.INF:
			continue
		gegner_fort(G)
		h.global_position = wo
		h.aim = p
		h.look_to(p)
		h.model.rotation.y = h.face
		var seite := Vector3((p - wo).normalized().z, 0, -(p - wo).normalized().x)
		nah(G, p + Vector3(0, 0.8, 0), seite * 4.0 + Vector3(0, 2.8, 0) - (p - wo).normalized() * 1.5)
		await wait(0.8)
		shot("krug_%d_vorher" % n)
		ruhig(G)
		h.busy = 0.0
		if h.cls == "ermittler":
			h.cd["beam"] = 0.0
			h.cast("beam")
		else:
			h.attack()
		for i in 4:
			await wait(0.12)
			shot("krug_%d_%02d" % [n, i])
		await wait(1.0)
		shot("krug_%d_nachher" % n)

func beute(G: Node) -> void:
	var h: Hero = G.hero
	gegner_fort(G)
	Spiel.S.pick = 0.0
	var r := freie_bahn(G, h.global_position, 6.0)
	var wo := h.global_position + r * 4.0
	nah(G, wo + Vector3(0, 0.6, 0), Vector3(3.0, 3.4, 4.0))
	await wait(0.6)
	for rar in [0, 1, 2, 3]:
		G.drop_item(wo, Spiel.new_item(Spiel.fall, rar))
	G.drop("blood", wo)
	G.drop("blood", wo)
	G.drop("shard", wo, 3)
	G.drop("mat", wo, 1, "staub")
	for k in [0.12, 0.3, 0.55, 1.2, 2.5]:
		await wait(k - [0.0, 0.12, 0.3, 0.55, 1.2][[0.12, 0.3, 0.55, 1.2, 2.5].find(k)])
		shot("beute_%.2f" % k)
	nah(G, wo, Vector3(14.5, 27.0, 14.5) * 0.82)
	await wait(0.3)
	shot("beute_spielsicht")
	nah(G, wo + Vector3(0, 0.3, 0), Vector3(1.4, 1.2, 1.8))
	await wait(0.3)
	shot("beute_ganz_nah")
