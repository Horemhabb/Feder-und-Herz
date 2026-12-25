class_name Gruft extends Node
# Nebengrüfte (4.6, Befund G1): In jeder Stunde führt ein freiwilliger Grabeingang hinab. Dahinter liegt eine Gruft
# aus dem Samen von Spielstand und Stunde (karte.gd › gen_gruft): Vorraum, Halle, Kammer, Siegeltür mit Hebel,
# Fallenstrecke, Schatzkammer mit Champion, die Kammer des Krugträgers (Kleinhüter) und ein Schacht zurück ans Licht.
# Unten ist es dunkel (dunkel.gd). Man kann, man muss nicht, und es lohnt sich.
#
# Wechsel hinein und hinaus: Die Welt der Stunde wird nicht abgebaut, sondern samt ihrem Zustand beiseitegelegt.
# Alle 3D-Knoten der Stunde verlassen den Baum (sie rechnen, zeichnen und stoßen nichts mehr), die Felder von main.gd
# (Karte, Wegnetz, Gegner, Beute, Truhen, Lichter …) werden gegen die der Gruft getauscht. Beim Hinaufsteigen kehrt
# alles genau so zurück: besiegte Gegner, entzündete Schalen, offene Truhen, Aufgaben, die Stelle am Eingang.
# Die Gruft bleibt ebenso liegen, solange die Stunde läuft: Wer zurückkehrt, findet sie, wie er sie verlassen hat.
# Ist der Krugträger gefallen, merkt sich das der Spielstand (Spiel.wissen „gruft_<Stunde>“). Das heißt nur „schon einmal
# geschafft“: Beginnt die Stunde neu, steht auch er wieder da, und Krüge und Schacht warten, bis er fällt (4.7.2).
#
# Einhängepunkte: main.gd (_ready, Takt von Orten und Leben, interagieren, Niederlage), karte_anzeige.gd (Zeichen),
# einfuehrung.gd (Hinweis am ersten Eingang), Fallen in fallen.gd.

const ARTEN := ["fels", "katakombe", "flut"]
const NAMEN := ["Ipi", "Kaa", "Nachtmin", "Senenmut", "Merit-ites", "Neferhotep", "Bak", "Iuni", "Henut-ta", "Sat-hathor", "Amenemope", "Tia"]
const ART_NAME := {"fels": "Das Felsengrab", "katakombe": "Die Katakombe", "flut": "Die überflutete Kammer"}
const ART_SATZ := {"fels": "Lange Gänge, in den Fels geschlagen. Die Luft ist kalt und steht still.",
	"katakombe": "Nische an Nische. Wer hier liegt, wartet darauf, dass jemand seinen Namen liest.",
	"flut": "Das Wasser des Nun ist eingedrungen. Es steht knietief und spiegelt deine Laterne."}
const KLEINHUETER := {
	"haut": {"name": "Der Krugträger", "mit": "dem Krugträger", "satz": "Er trägt die Krüge hinab, wo niemand sucht."},
	"guard": {"name": "Der Siegelwächter", "mit": "dem Siegelwächter", "satz": "Er bewacht ein Siegel, dessen Namen er vergessen hat."},
	"fahl": {"name": "Der Namenschaber", "mit": "dem Namenschaber", "satz": "Er kratzt Namen von den Wänden, einen nach dem anderen."},
}

var game: Node
var samen := 0
var art := ""
var titel := ""
var verstorbener := ""
var eingang := {}          # {pos, vorn, n, label, licht}
var innen := false
var gebaut := false
var wechsel := false       # Blende läuft
var draussen := {}         # die Stunde, solange man unten ist
var drinnen := {}          # die Gruft, solange man oben ist
var karte: Karte
var fallen: Fallen
var tueren: Array = []     # {art, zellen, pos, n, body, offen, label, gesagt}
var saerge: Array = []     # {pos, n, lid, offen, erwacht}
var schalen: Array = []    # {pos, vis, an}
var hebel := {}
var schrein := {}
var bruch := {}
var kruege := {}           # {n: [Deko.krug …], namen, done, gefragt}
var schacht := {}
var treppe := {}
var schatz := {}           # {truhe, extra}
var kleinhueter: Foe
var champion: Foe
var kh := {"t": 3.0, "phase": "ruhe", "zug": 0, "kreise": []}
var fluch := false
var t := 0.0
var schwarz: ColorRect
var raus_gefragt := false
var weg_von_treppe := false
var klang_alt := {}
var fertig := false        # Krugträger gefallen, in dieser gespielten Stunde
var frueher := false       # schon in einer früheren gespielten Stunde (Spielstand)

static func einhaengen(g: Node) -> Gruft:
	var gr := Gruft.new()
	gr.name = "Gruft"
	gr.game = g
	g.add_child(gr)
	gr.vorbereiten()
	return gr

static func samen_fuer(fall: int) -> int:
	return hash([Spiel.saat, fall, "gruft"]) & 0x7fffffff

# ---------------------------------------------------------------- Eingang
func vorbereiten() -> void:
	samen = samen_fuer(Spiel.fall)
	var rng := RandomNumberGenerator.new()
	rng.seed = samen
	art = ARTEN[rng.randi() % ARTEN.size()]
	verstorbener = NAMEN[rng.randi() % NAMEN.size()]
	titel = "%s des %s" % [ART_NAME[art], verstorbener] if art != "flut" else "%s des %s" % [ART_NAME[art], verstorbener]
	frueher = Spiel.gesehen(_schluessel())
	var p := _eingang_platz()
	if p == Vector3.INF:
		return
	_eingang_bauen(p)
	var q := {"id": "gruft", "titel": "Nebengruft (freiwillig)", "text": "", "done": fertig}
	game.orte.quests.append(q)
	_quest()

func _schluessel() -> String:
	return "gruft_%d" % Spiel.fall

func hat_eingang() -> bool:
	return not eingang.is_empty()

func _quest(text := "") -> void:
	var q: Dictionary = game.orte.quest("gruft")
	if q.is_empty():
		return
	q.done = fertig
	q["kurz"] = "geplündert" if fertig else ("unten" if innen else "frei")
	q.text = text if text != "" else ("%s ist gefallen. Die Toten schlafen wieder." % kh_name() if fertig else "Ein Grabeingang führt in die Tiefe: %s. Man kann, man muss nicht.%s" % [titel, " Du warst schon unten, doch mit der Stunde stehen auch die Toten wieder auf." if frueher else ""])
	game.orte.dirty = true

# eine freie, ebene Stelle, erreichbar vom Eingang der Stunde, nicht am Hüter, nicht an anderen Orten
func _eingang_platz() -> Vector3:
	var k: Karte = game.karte
	var rng := RandomNumberGenerator.new()
	rng.seed = samen + 17
	var kand := []
	for cy in range(3, Karte.GH - 4):
		for cx in range(3, Karte.GW - 3):
			var ok := true
			for dy in range(-1, 3):
				for dx in range(-1, 2):
					var x := cx + dx
					var y := cy + dy
					if k.wall(x, y) or k.frei.has(Vector2i(x, y)) or game.astar.is_point_solid(Vector2i(x, y)) or (not k.indoor and k.flr[Karte.gi(x, y)] != 0):
						ok = false
			if not ok:
				continue
			var p := Vector3((cx + 0.5) * Karte.CELL, 0, (cy + 0.5) * Karte.CELL)
			if p.distance_to(game.start_pos) < 16.0 or p.distance_to(Welt.cell_pos(k.lair)) < 20.0:
				continue
			if game.orte.sites.any(func(s): return s.pos.distance_to(p) < 7.0) or game.chests.any(func(c): return c.pos.distance_to(p) < 4.0):
				continue
			if game.foes.any(func(f): return f.global_position.distance_to(p) < 8.0):
				continue
			if not k.indoor:
				if k.mauer_nah(Vector2(cx + 0.5, cy + 0.5), 2):
					continue
				var h0 := Gelaende.hoehe(p.x, p.z)
				var eben := true
				for d in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 3), Vector2(2, 3), Vector2(0, 4.5)]:
					if absf(Gelaende.hoehe(p.x + d.x, p.z + d.y) - h0) > 0.45:
						eben = false
				if not eben:
					continue
			kand.append(p)
	if kand.is_empty():
		return Vector3.INF
	# lieber weit weg vom Eingang der Stunde, aber nicht in der hintersten Ecke
	kand.sort_custom(func(a, b): return a.distance_to(game.start_pos) < b.distance_to(game.start_pos))
	var lo := kand.size() / 3
	for i in 20:
		var p: Vector3 = kand[rng.randi_range(lo, kand.size() - 1)]
		var vorn := p + Vector3(0, 0, 2.6)
		if not game.find_path(game.start_pos, vorn).is_empty():
			return p
	return Vector3.INF

# Der Eingang: eine Treppe, die unter eine Fassade in den Fels führt. Von oben gesehen liest man die Stufen,
# die ins Schwarze sinken; dahinter die Fassade mit Türsturz, darüber das Zeichen. Kalter Dunst steigt herauf.
func _eingang_bauen(p: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Grabeingang"
	game.add_child(n)
	p.y = Gelaende.hoehe(p.x, p.z)
	n.global_position = p
	n.set_meta("gelaende_fest", true)
	var stein: StandardMaterial3D = Deko.stone(game, "gruft_eingang", "sandstein" if not game.karte.indoor else Welt.LOOK.get(game.karte.kind, Welt.LOOK[""]).wall, Color(0.58, 0.52, 0.46))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Einfassung der Treppe (links, rechts), Fassade hinten mit Pfosten und Sturz
	Deko.box(st, Vector3(0.4, 0.35, 3.0), Vector3(-1.0, 0, 0.6))
	Deko.box(st, Vector3(0.4, 0.35, 3.0), Vector3(1.0, 0, 0.6))
	Deko.box(st, Vector3(3.2, 2.9, 0.9), Vector3(0, 0, -1.35))
	Deko.box(st, Vector3(0.45, 2.2, 0.25), Vector3(-0.85, 0, -0.85))
	Deko.box(st, Vector3(0.45, 2.2, 0.25), Vector3(0.85, 0, -0.85))
	Deko.box(st, Vector3(2.3, 0.4, 0.4), Vector3(0, 2.2, -0.82))
	Deko.box(st, Vector3(3.5, 0.25, 1.1), Vector3(0, 2.9, -1.35))
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = stein
	n.add_child(mi)
	# Stufen: nach hinten immer dunkler, die Kanten heller; am Fuß nur noch Schwarz
	var stufen := SurfaceTool.new()
	stufen.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anz := 7
	for i in anz:
		var z0 := 2.0 - i * 0.42
		var f := 1.0 - float(i) / anz
		var c := Color(0.55, 0.48, 0.4) * (0.1 + 0.9 * f * f)
		c.a = 1.0
		stufen.set_color(c)
		Deko._quad(stufen, Vector3(-0.8, 0.03, z0), Vector3(0.8, 0.03, z0), Vector3(0.8, 0.03, z0 - 0.34), Vector3(-0.8, 0.03, z0 - 0.34))
		stufen.set_color(Color(0.8, 0.72, 0.6) * (0.15 + 0.85 * f * f))
		Deko._quad(stufen, Vector3(-0.8, 0.031, z0 - 0.34), Vector3(0.8, 0.031, z0 - 0.34), Vector3(0.8, 0.031, z0 - 0.42), Vector3(-0.8, 0.031, z0 - 0.42))
	stufen.set_color(Color(0.005, 0.004, 0.004))
	Deko._quad(stufen, Vector3(-0.8, 0.03, 2.0 - anz * 0.42), Vector3(0.8, 0.03, 2.0 - anz * 0.42), Vector3(0.8, 0.03, -0.9), Vector3(-0.8, 0.03, -0.9))
	# der dunkle Türschlund in der Fassade
	Deko._quad(stufen, Vector3(-0.62, 0.03, -0.71), Vector3(0.62, 0.03, -0.71), Vector3(0.62, 2.2, -0.71), Vector3(-0.62, 2.2, -0.71))
	stufen.generate_normals()
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var smi := MeshInstance3D.new()
	smi.mesh = stufen.commit()
	smi.material_override = sm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(smi)
	# kaltes Licht aus der Tiefe, Dunst und ein Zeichen über dem Sturz
	var l := OmniLight3D.new()
	l.light_color = Color(0.45, 0.6, 1.0)
	l.light_energy = 0.9
	l.omni_range = 4.5
	l.position = Vector3(0, 0.6, 0.2)
	n.add_child(l)
	game.stimmung.append(Stimmung.nebel(n, Vector3(0, 0.0, 0.6), 4.2, Color(0.55, 0.65, 0.9), 0.32, 0.25))
	# das Auge über dem Sturz: auf dem Dach der Fassade, von oben zu lesen (gemalt, ui/zeichen/udjat)
	Zierwelt.bodenzeichen(n, Vector3(0, 2.98, -1.35), 0.55, "udjat", Color(1.0, 0.78, 0.4), 0.7, 0.0)
	var lab := Label3D.new()
	lab.text = "Grabeingang"
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font_size = 40
	lab.outline_size = 10
	lab.pixel_size = 0.0055
	lab.modulate = Color(0.75, 0.82, 1.0)
	lab.position = Vector3(0, 3.6, 0)
	lab.visible = false
	Zierwelt.vorn(lab)
	n.add_child(lab)
	var body: StaticBody3D = game._box(p + Vector3(0, 0, -0.2), Vector3(3.2, 1.6, 3.2))
	body.collision_layer = 1
	game.mark_solid(p + Vector3(0, 0, -0.2), Vector3(3.0, 1.6, 3.0), 0.0)
	eingang = {"pos": p, "vorn": p + Vector3(0, 0, 2.7), "n": n, "label": lab, "licht": l}

# ---------------------------------------------------------------- Takt
func _physics_process(delta: float) -> void:
	if game == null or not game.started or wechsel or get_tree().paused:
		return
	t += delta
	if innen:
		_takt_innen(delta)
		return
	if eingang.is_empty() or game.hero == null or game.hero.dead:
		return
	var d: Vector3 = game.hero.global_position - eingang.vorn
	d.y = 0.0
	eingang.label.visible = d.length() < 12.0
	eingang.label.text = "Grabeingang (geplündert)" if fertig else "Grabeingang"
	if d.length() > 4.0:
		raus_gefragt = false
	if d.length() < 1.6 and not raus_gefragt and game.hud.overlay == null:
		raus_gefragt = true
		fragen()

func eingang_nah(r: float) -> bool:
	if eingang.is_empty() or innen or game.hero == null:
		return false
	return game.hero.global_position.distance_to(eingang.vorn) < r

func fragen() -> void:
	if game.boss_awake:
		game.hud.toast("Nicht jetzt. Der Hüter ist wach.", 2.4)
		return
	get_tree().paused = true
	game.sfx.play("ui")
	var paras := [ART_SATZ[art], "Eine Treppe führt in den Fels. Kalte Luft steigt herauf, und tief unten schlägt etwas, langsam, wie ein Herz in einem Krug."]
	if fertig:
		paras = ["%s ist gefallen. Unten schlafen die Toten wieder, und ihre Namen stehen noch an der Wand." % kh_name()]
	game.hud.show_dialog("GRABEINGANG", titel, "freiwillig", paras, [
		["Hinabsteigen", func(): get_tree().paused = false; hinab()],
		["Nicht jetzt", func(): get_tree().paused = false]])

# ---------------------------------------------------------------- Wechsel
const FELDER := ["karte", "astar", "W", "H", "foes", "bolts", "torches", "wisps", "loot", "chests", "breakables", "shots",
	"zones", "lichter", "start_pos", "stimmung", "warnungen", "gate", "kills", "total", "rueck_pos", "chests_open"]

# alle 3D-Knoten der jetzigen Welt, ohne Figur, Kamera, Fuchs, Mond, Staub um die Kamera
func _welt_knoten() -> Array:
	var out := []
	var zahlen: Array = game._zahlen.map(func(z): return z.l)   # schwebende Zahlen verfliegen von selbst
	for c in game.get_children():
		if c == game.hero or c == game.cam or c == game.pet or c == game.staub or zahlen.has(c):
			continue
		if c is Node3D and not c is DirectionalLight3D:
			out.append(c)
	return out

func _einpacken() -> Dictionary:
	var s := {"knoten": _welt_knoten(), "felder": {}, "gw": Karte.GW, "gh": Karte.GH,
		"gel": {"an": Gelaende.an, "hf": Gelaende.hf, "nx": Gelaende.nx, "nz": Gelaende.nz, "x0": Gelaende.x0, "z0": Gelaende.z0, "tex": Gelaende.hoehe_tex, "mtex": Gelaende.maske_tex, "mbild": Gelaende.maske_bild},
		"ui": {"karte": game.karte_ui.karte, "seen": game.karte_ui.seen, "img": game.karte_ui.img, "tex": game.karte_ui.tex},
		"schleifen": game.sfx.raum_schleifen.duplicate(), "held": game.hero.global_position, "sites": game.orte.sites, "thot": game.orte.thot}
	for f in FELDER:
		s.felder[f] = game.get(f)
	for n in s.knoten:
		game.remove_child(n)
	return s

func _auspacken(s: Dictionary) -> void:
	Karte.GW = s.gw
	Karte.GH = s.gh
	var gl: Dictionary = s.gel
	Gelaende.an = gl.an
	Gelaende.hf = gl.hf
	Gelaende.nx = gl.nx
	Gelaende.nz = gl.nz
	Gelaende.x0 = gl.x0
	Gelaende.z0 = gl.z0
	Gelaende.hoehe_tex = gl.tex
	Gelaende.maske_tex = gl.mtex
	Gelaende.maske_bild = gl.mbild
	if gl.an:
		Gelaende._globale(gl.tex, Vector4(gl.x0 - 0.5, gl.z0 - 0.5, 1.0 / gl.nx, 1.0 / gl.nz))
	else:
		Gelaende.aus()
	for f in FELDER:
		game.set(f, s.felder[f])
	for n in s.knoten:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			game.add_child(n)
	var ui: KarteAnzeige = game.karte_ui
	ui.karte = s.ui.karte
	ui.seen = s.ui.seen
	ui.img = s.ui.img
	ui.tex = s.ui.tex
	game.sfx.raum_schleifen = s.schleifen
	game.orte.sites = s.sites
	game.orte.thot = s.thot

# Endet die Stunde, vergeht auch die beiseitegelegte Welt (4.7.2): Ihre Knoten hängen nicht im Baum, niemand sonst gibt
# sie frei. Bis 4.7.1 blieben je Besuch über tausend im Speicher.
func _exit_tree() -> void:
	for s in [draussen, drinnen]:
		for n in s.get("knoten", []):
			if is_instance_valid(n) and not n.is_inside_tree():
				n.free()
	draussen = {}
	drinnen = {}

func _blende(an: bool, dauer: float) -> void:
	if schwarz == null:
		var ebene := CanvasLayer.new()
		ebene.layer = 20
		add_child(ebene)
		schwarz = ColorRect.new()
		schwarz.color = Color(0, 0, 0, 0)
		schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
		schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebene.add_child(schwarz)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(schwarz, "color:a", 1.0 if an else 0.0, dauer)
	await tw.finished

func hinab(blende := true) -> void:
	if innen or wechsel:
		return
	wechsel = true
	game.hero.inv = maxf(game.hero.inv, 4.0)   # während der Blende greift niemand an
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.sfx.play("tor_auf" if game.sfx._stream("tor_auf") else "ui", 0.05, -6.0)
	if blende:
		await _blende(true, 0.7)
	# fallende Gliederpuppen erst zur Ruhe kommen lassen: Sie rechnen mit der Welt, die gleich beiseitegelegt wird
	for i in 30:
		if Physik.faelle == 0:
			break
		await get_tree().create_timer(0.1, true, false, true).timeout
	get_tree().paused = true
	draussen = _einpacken()
	var neu := not gebaut
	if not gebaut:
		await _bauen()   # in Schritten hinter der Blende (aufbau.gd): der Browser friert nicht ein
	else:
		_auspacken(drinnen)
		drinnen = {}
	innen = true
	game.orte.sites = []
	game.orte.thot = {}
	game.dunkel.setzen("")
	game._set_light(karte.kind)
	game.dunkel.setzen("gruft")
	# das Dunkel trägt die Farbe der Stunde (ihre irrenden Lichter), in der überfluteten Kammer kälter
	var farbe := Color(str(game.hdef.get("mote", "#bcd0e8")))
	game.env.ambient_light_color = game.env.ambient_light_color.lerp(Color(0.35, 0.6, 0.75) if art == "flut" else farbe, 0.4)
	game.env.fog_light_color = game.env.fog_light_color.lerp(farbe * 0.08, 0.6)
	_klang(true)
	var h: Hero = game.hero
	h.global_position = Welt.cell_pos(karte.plan.start)
	h.velocity = Vector3.ZERO
	h.face = atan2(-karte.plan.treppe.dir.x, -karte.plan.treppe.dir.y)
	if game.pet:
		game.pet.global_position = h.global_position + Vector3(-1.2, 0, 1.2)
	game._place_cam(0.0, true)
	# der Abstieg: Die Kamera kommt von den Stufen herab und weitet sich langsam (main.gd › _place_cam gleitet nach)
	game.cam_pos = h.global_position + Vector3(karte.plan.treppe.dir.x, 0, karte.plan.treppe.dir.y) * 3.0 + Vector3(0, 3.5, 0)
	game.cam.fov = 22.0
	if neu:
		await Aufbau.vorwaermen(game)   # Shader der Gruft hinter Schwarz übersetzen, Stoff für Stoff (aufbau.gd)
	weg_von_treppe = false
	raus_gefragt = false
	Spiel.merke("gruft_betreten")
	_quest("Du bist unten: %s." % titel)
	get_tree().paused = false
	if blende:
		_blende(false, 1.6)
	# der Abstieg: Die Kamera sinkt mit der Figur die letzten Stufen hinab, dann der Titel der Gruft
	game.hud.banner(titel, "NEBENGRUFT · " + verstorbener.to_upper(), 4.5)
	wechsel = false
	process_mode = Node.PROCESS_MODE_INHERIT

func hinauf(blende := true) -> void:
	if not innen or wechsel:
		return
	wechsel = true
	game.hero.inv = maxf(game.hero.inv, 4.0)   # während der Blende greift niemand an
	process_mode = Node.PROCESS_MODE_ALWAYS
	if blende:
		await _blende(true, 0.6)
	for i in 30:
		if Physik.faelle == 0:
			break
		await get_tree().create_timer(0.1, true, false, true).timeout
	get_tree().paused = true
	fallen.anhalten()
	game.dunkel.setzen("")
	_klang(false)
	drinnen = _einpacken()
	_auspacken(draussen)
	draussen = {}
	innen = false
	game._set_light(game.karte.kind if game.karte.indoor else "")
	game.dunkel.setzen(Dunkel.stufe_der(game.karte))
	var h: Hero = game.hero
	h.global_position = eingang.vorn + Vector3(0, 0, 0.6)
	h.global_position.y = Gelaende.hoehe(h.global_position.x, h.global_position.z)
	h.velocity = Vector3.ZERO
	h.face = 0.0
	if game.pet:
		game.pet.global_position = h.global_position + Vector3(-1.2, 0, 1.2)
	game.cam_pos = h.global_position
	game._place_cam(0.0, true)
	raus_gefragt = true
	_quest()
	get_tree().paused = false
	if blende:
		_blende(false, 1.0)
	game.hud.toast("Du steigst hinauf. Die Stunde ist, wie du sie verlassen hast." if not fertig else "Oben ist die Luft wärmer. Unten schlafen die Toten wieder.", 3.0)
	wechsel = false
	process_mode = Node.PROCESS_MODE_INHERIT

func _klang(rein: bool) -> void:
	var k: Klang = game.klang
	if rein:
		klang_alt = {"grund": k.grund, "stunde": k.stunde, "art": k.art, "ereignisse": k.ereignisse}
		for p in [k.grund, k.stunde]:
			if p:
				p.stream_paused = true
		var ka: String = "amb_hoehle" if karte.kind == "vault" else "amb_grab"
		k.grund = k._teppich(ka)
		k.stunde = null
		k.art = karte.kind
		var ev: Array = Klang.EREIGNIS.get(karte.kind, []).duplicate()
		ev.append_array(["ev_tropfen", "ev_seufzer", "ev_knochen", "ev_fluestern"])
		if art == "flut":
			ev.append_array(["ev_platsch", "ev_tropfen"])
		k.ereignisse = ev.filter(func(nm): return game.sfx._stream(nm) != null)
		game.sfx.music_set(["mus_a%d" % mini(3, Stunden.akt(Spiel.fall) + 2)])
	else:
		if k.grund:
			k.grund.queue_free()
		k.grund = klang_alt.get("grund")
		k.stunde = klang_alt.get("stunde")
		k.art = klang_alt.get("art", "")
		k.ereignisse = klang_alt.get("ereignisse", [])
		for p in [k.grund, k.stunde]:
			if p:
				p.stream_paused = false
		game.sfx.music_set(game.area_music())

# ---------------------------------------------------------------- Bau der Gruft
func _bauen() -> void:
	gebaut = true
	Aufbau.beginn()
	Karte.GW = Karte.GRUFT_W
	Karte.GH = Karte.GRUFT_H
	Gelaende.aus()
	seed(samen)
	karte = Karte.new()
	karte.gen_gruft(art)
	var k := karte
	game.karte = k
	game.W = Karte.GW
	game.H = Karte.GH
	game.astar = AStarGrid2D.new()
	for f in ["foes", "bolts", "torches", "wisps", "loot", "chests", "breakables", "shots", "zones", "lichter", "stimmung", "warnungen"]:
		game.set(f, [])
	game.gate = null
	game.kills = 0
	game.chests_open = 0
	game.start_pos = Welt.cell_pos(k.plan.start)
	game.rueck_pos = game.start_pos
	var w := Welt.new(game, k)
	game.astar.region = Rect2i(0, 0, Karte.GW, Karte.GH)
	game.astar.cell_size = Vector2(Karte.CELL, Karte.CELL)
	game.astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	game.astar.update()
	for y in Karte.GH:
		for x in Karte.GW:
			if k.wall(x, y):
				game.astar.set_point_solid(Vector2i(x, y), true)
	Aufbau.mark("plan")
	await Aufbau.atem(game)
	w._ground()
	w._floors()
	Aufbau.mark("boden")
	await Aufbau.atem(game)
	await w._walls()
	w._friese()
	w._edges()
	w._sconces()
	Aufbau.mark("mauern")
	await Aufbau.atem(game)
	Bauwerk.bauen(self, k)
	Aufbau.mark("dinge:bauwerk")
	await Aufbau.atem(game)
	_rudel()
	Aufbau.mark("rudel")
	game.total = game.foes.size()
	# feste Lichter der Gruft (ohne Laterne und Leuchten der Gegner) für das Abschalten in der Ferne
	for l in game.find_children("*", "OmniLight3D", true, false):
		if not game.hero.is_ancestor_of(l) and not game.foes.any(func(f): return f.is_ancestor_of(l)) and not game.lichter.has(l):
			game.lichter.append(l)
	game.karte_ui.setup(game, k)
	randomize()
	Protokoll.schreib("GRUFT " + Aufbau.ende())

# Rudel: Komposition aus den Rudeln der Stunde, in der Gruft etwas kleiner; Champion und Krugträger
func _rudel() -> void:
	var pid := 200
	var plan: Dictionary = karte.plan
	for r in plan.rudel:
		pid += 1
		var comp := Stunden.expand(game.hdef.packs.pick_random())
		comp.shuffle()
		comp = comp.slice(0, mini(comp.size(), int(r.n)))
		var c := Welt.cell_pos(r.p)
		for i in comp.size():
			var pos: Vector3 = game._pack_pos(r.stil, c, 0.0, i, comp.size())
			if not game.walkable(c, pos) or game.astar.is_point_solid(game._sub(pos)):
				pos = c + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
			var f: Foe = game._spawn(comp[i], pos, pid, "", game.hdef)
			f.set_style(r.stil, [c, c + Vector3(4, 0, 0)])
	# Schläfer in den Nischen der Katakombe: Ruhelose, die aufstehen, wenn das Licht sie trifft
	for ni in plan.nischen:
		if ni.schlaefer:
			pid += 1
			var f: Foe = game._spawn("guard", Welt.cell_pos(ni.p), pid, "", game.hdef)
			f.home_face = atan2(-ni.dir.x, -ni.dir.y)
			f.face = f.home_face
			f.set_style("ruhe", [])
	# Wächter der Schatzkammer: ein Champion mit zwei Begleitern
	pid += 1
	var arten: Array = Stunden.expand(game.hdef.packs[0])
	var ck: String = arten.filter(func(a): return a != "wisp").pick_random() if arten.any(func(a): return a != "wisp") else "guard"
	var cp := Welt.cell_pos(plan.champion)
	champion = game._spawn(ck, cp, pid, Daten.ELITE.pick_random().id, game.hdef)
	champion.set_style("wache", [cp, cp])
	for i in 2:
		var b: Foe = game._spawn(arten.pick_random(), game._pack_pos("wache", cp, 0.0, i + 1, 3), pid, "", game.hdef)
		b.set_style("wache", [cp, cp])
	# der Kleinhüter
	var kk := kh_art()
	var hp := Welt.cell_pos(plan.hueter)
	kleinhueter = game._spawn(kk, hp, 250, "zaeh", game.hdef)
	kleinhueter.max_hp *= 2.2
	kleinhueter.hp = kleinhueter.max_hp
	kleinhueter.disp_name = KLEINHUETER[kk].name
	if kleinhueter.model:
		kleinhueter.model.scale *= 1.18
	for n in kleinhueter.elite_teile:
		if n is Label3D:
			n.text = KLEINHUETER[kk].name
			n.modulate = Color(1.0, 0.62, 0.35)
	kleinhueter.set_style("wache", [hp, hp])
	kleinhueter.set_meta("kleinhueter", true)

# ---------------------------------------------------------------- Takt unten
func _takt_innen(delta: float) -> void:
	var h: Hero = game.hero
	if h == null or h.dead:
		return
	var hp := h.global_position
	fallen.takt(delta)
	Bauwerk.takt(self, delta)
	_kleinhueter_takt(delta)
	# Schatz: beim Öffnen der Prunktruhe kommt das Sichere dazu (ein seltenes Stück, Scherben, ein Fundstück)
	if not schatz.is_empty() and not schatz.extra and schatz.truhe.open:
		schatz.extra = true
		_schatz_lohn(schatz.truhe.pos)
	# Treppe hinauf: erst wenn man sich einmal entfernt hat
	var dt: float = hp.distance_to(Welt.cell_pos(karte.plan.treppe.p))
	if dt > 5.0:
		weg_von_treppe = true
	if weg_von_treppe and dt < 1.9 and game.hud.overlay == null:
		weg_von_treppe = false
		get_tree().paused = true
		game.hud.show_dialog("TREPPE", "Zurück ans Licht", titel, ["Oben wartet die Stunde, wie du sie verlassen hast. Die Gruft bleibt, wie sie ist."], [
			["Hinaufsteigen", func(): get_tree().paused = false; hinauf()],
			["Bleiben", func(): get_tree().paused = false]])
	# Schacht: nach dem Krugträger führt ein Seil hinauf
	if not schacht.is_empty() and schacht.offen and hp.distance_to(schacht.pos) < 1.5:
		hinauf()

func interagieren() -> bool:
	return Bauwerk.interagieren(self)

# Niederlage unten: Man erwacht am Fuß der Treppe; die Rudel schlafen wieder ein, die Fallen ruhen kurz
func nach_niederlage() -> void:
	for f in game.foes:
		if f.state == Foe.St.FIGHT or f.state == Foe.St.WAKING:
			f.sleep_again()
		f.alarm = -1.0
	for b in game.bolts:
		b.n.queue_free()
	game.bolts.clear()
	var wo: Vector3 = Welt.cell_pos(karte.plan.start)
	for s in schalen:
		if s.an and s.pos.distance_to(game.hero.global_position) < wo.distance_to(game.hero.global_position):
			wo = s.pos + Vector3(1.6, 0, 0)
	game.hero.revive(wo)
	game.cam_pos = wo
	kh.phase = "ruhe"
	kh.t = 3.0
	fallen.anhalten()
	game.hud.toast("Du erwachst im Dunkeln. Die Laterne brennt noch.", 3.0)
	get_tree().paused = false

# ---------------------------------------------------------------- Kleinhüter
# Ein klares Muster aus dem Baukasten der Hüter: Ansage am Boden, Ausführung, Erholung (dann nimmt er mehr Schaden).
#   Zug A „Krugregen“: drei Kreise um die Figur füllen sich, dann zerschellen dort Krüge
#   Zug B „Stampfen“: ein Ring um ihn selbst, wer darin steht, wird getroffen und weggestoßen
func _kleinhueter_takt(delta: float) -> void:
	var f := kleinhueter
	if f == null or not is_instance_valid(f):
		return
	if f.state == Foe.St.DEAD:
		if not fertig:
			_krugtraeger_gefallen()
		return
	if f.state != Foe.St.FIGHT:
		return
	kh.t -= delta
	match kh.phase:
		"ruhe":
			if kh.t <= 0.0:
				kh.zug += 1
				kh.phase = "ansage"
				var h: Vector3 = game.hero.global_position
				if kh.zug % 2 == 1:
					kh.t = 1.2
					kh.kreise = [h]
					for i in 2:
						var a := randf() * TAU
						kh.kreise.append(h + Vector3(cos(a), 0, sin(a)) * randf_range(2.6, 4.0))
					for c in kh.kreise:
						game.warn_fx(c, 1.6, kh.t, "waage")
					game.hud.boss_ansage("Krugregen")
				else:
					kh.t = 1.35
					kh.kreise = [f.global_position]
					game.warn_fx(f.global_position, 4.6, kh.t, "skarabaeus")
					game.hud.boss_ansage("Er stampft")
				f.stun = kh.t
				game.sfx.play_at("hueter_ansage" if game.sfx._stream("hueter_ansage") else "ui", f.global_position, 0.05)
		"ansage":
			if kh.t <= 0.0:
				kh.phase = "erholung"
				kh.t = 1.8
				var h: Hero = game.hero
				var schlag: float = f.dmg * 1.9
				if kh.zug % 2 == 1:
					for c in kh.kreise:
						game.ring_fx(c, 1.6, Color(0.9, 0.55, 0.35))
						Wirkung.staub(game, c, 1.2)
						game.sfx.play_at("krug_bricht", c, 0.1)
						if Vector2(h.global_position.x - c.x, h.global_position.z - c.z).length() < 1.6 + h.radius * 0.5:
							h.hurt(schlag, c, f)
				else:
					var c: Vector3 = kh.kreise[0]
					game.ring_fx(c, 4.6, Color(1.0, 0.6, 0.3))
					game.shake = maxf(game.shake, 0.45)
					game.sfx.play_at("hueter_schlag" if game.sfx._stream("hueter_schlag") else "hit1", c, 0.05)
					if Vector2(h.global_position.x - c.x, h.global_position.z - c.z).length() < 4.6:
						h.hurt(schlag * 1.2, c, f)
				f.stun = kh.t
				game.float_text(f.global_position + Vector3(0, 2.6, 0), "erschöpft", Color(1.0, 0.85, 0.5), 1.2)
		"erholung":
			if kh.t <= 0.0:
				kh.phase = "ruhe"
				kh.t = randf_range(2.4, 3.4)

func kleinhueter_offen() -> bool:
	return kh.phase == "erholung"

func _krugtraeger_gefallen() -> void:
	fertig = true
	Spiel.merke(_schluessel())
	Spiel.speichern()
	game.hud.banner("%s ist gefallen. Ein Schacht führt nach oben." % kleinhueter.disp_name, "DIE GRUFT IST STILL", 5.0)
	Bauwerk.schacht_oeffnen(self)
	# Lohn des Kleinhüters: Scherben und Staub, ein Teil sicher magisch, zur Hälfte selten
	var at := kleinhueter.global_position
	game.drop("shard", at, (20 + 6 * Stunden.hour_of(Spiel.fall)) * game._shard_mul())
	game.drop("mat", at, randi_range(2, 3), "staub")
	game.drop_item(at, Beuteplan.teil(Spiel.fall + 1, 2 if randf() < 0.5 else 1), at + Vector3(2.0, 0, 1.0))
	_quest("%s ist gefallen. Hinter ihm stehen Krüge mit Namen aus Sandtor." % kh_name())

# ---------------------------------------------------------------- Lohn der Schatzkammer
# Mit Maß (die Tasche soll in Akt 1 nicht überlaufen): ein sicheres seltenes Stück statt vieler, Scherben für den
# Händler, ein Fundstück für die Sammlung (eines, das noch fehlt). Mit dem Fluch des Schreins ein Stück mehr.
func _schatz_lohn(at: Vector3) -> void:
	var n := Spiel.fall + 1
	var its := [Beuteplan.teil(n, 2)]
	if fluch:
		its.append(Beuteplan.teil(n, 3 if randf() < 0.25 else 2))
	for i in its.size():
		var a := TAU * i / its.size() + 0.8
		game.drop_item(at, its[i], at + Vector3(sin(a), 0, cos(a)) * 2.4)
	game.drop("shard", at, int((30 + 10 * Stunden.hour_of(Spiel.fall)) * (1.5 if fluch else 1.0)) * game._shard_mul())
	var fehlt: Array = Leben.FUNDE.filter(func(fd): return Sammlung.GABEN.has(fd.art) and Sammlung.zahl(fd.art) == 0)
	var fd: Dictionary = fehlt.pick_random() if not fehlt.is_empty() else Leben.FUNDE.filter(func(x): return Sammlung.GABEN.has(x.art)).pick_random()
	if not fd.is_empty():
		var erst := Sammlung.sammeln(fd.art)
		game.hud.toast_item(Daten.ICON.shard, "Fundstück: %s" % fd.name, (Sammlung.gabe_txt(fd.art) if erst else "in die Sammlung"), Color(0.95, 0.85, 0.55))

func kh_art() -> String:
	return ["haut", "guard", "fahl"][samen % 3]

func kh_name() -> String:
	return KLEINHUETER[kh_art()].name

# ---------------------------------------------------------------- Zeichen auf der Karte (karte_anzeige.gd)
func karte_zeichnen(k: KarteAnzeige, z: float) -> void:
	if not innen:
		if eingang.is_empty() or not k._seen_at(eingang.pos):
			return
		# Grabeingang: dunkles Feld mit Stufen, darum ein kalter Ring
		var q: Vector2 = k._to_px(eingang.pos)
		k.draw_rect(Rect2(q - Vector2(3.5, 3.5) * z, Vector2(7, 7) * z), Color(0.06, 0.07, 0.14, 0.95))
		for i in 3:
			k.draw_line(q + Vector2(-2.5, -2.0 + i * 1.8) * z, q + Vector2(2.5, -2.0 + i * 1.8) * z, Color(0.7, 0.8, 1.0, 0.9 - i * 0.25), 1.0 * z)
		k.draw_arc(q, 5.5 * z, 0.0, TAU, 16, Color(0.55, 0.68, 1.0, 0.5 if fertig else 0.95), 1.2 * z)
		return
	var tp: Vector3 = Welt.cell_pos(karte.plan.treppe.p)
	if k._seen_at(tp):
		var q: Vector2 = k._to_px(tp)
		k.draw_rect(Rect2(q - Vector2(3, 3) * z, Vector2(6, 6) * z), Color(0.55, 0.68, 1.0, 0.9), false, 1.2 * z)
	for d in tueren:
		if not d.offen and k._seen_at(d.pos):
			var q: Vector2 = k._to_px(d.pos)
			k.draw_rect(Rect2(q - Vector2(2.5, 2.5) * z, Vector2(5, 5) * z), Color(1.0, 0.75, 0.35) if d.art == "siegel" else Color(0.7, 0.5, 0.3))
	for s in schalen:
		if k._seen_at(s.pos):
			var q: Vector2 = k._to_px(s.pos)
			if s.an:
				k.draw_circle(q, 2.5 * z, Color(1.0, 0.62, 0.25))
			else:
				k.draw_arc(q, 2.5 * z, 0.0, TAU, 12, Color(1.0, 0.62, 0.25), 1.0 * z)
	if not hebel.is_empty() and not hebel.gezogen and k._seen_at(hebel.pos):
		var q: Vector2 = k._to_px(hebel.pos)
		k.draw_line(q + Vector2(-2, 3) * z, q + Vector2(2, -3) * z, Color(1.0, 0.75, 0.35), 1.5 * z)
	if not schacht.is_empty() and schacht.offen:
		k.draw_arc(k._to_px(schacht.pos), 4.5 * z, 0.0, TAU, 16, Color(0.75, 0.85, 1.0), 1.5 * z)
	if kleinhueter and is_instance_valid(kleinhueter) and kleinhueter.state != Foe.St.DEAD and k._seen_at(kleinhueter.global_position):
		k.draw_circle(k._to_px(kleinhueter.global_position), 3.5 * z, Color(1.0, 0.45, 0.25))
