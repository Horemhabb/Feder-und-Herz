class_name Aufbau extends RefCounted
# Aufbau einer Stunde in Schritten (4.6.2). Die Webfassung läuft ohne Threads: Was im Hauptstrang lange rechnet, friert
# den Browser ein. Darum baut main.gd die Stunde in Schritten und gibt zwischen zwei Schritten ein Bild frei, sobald seit
# dem letzten Bild mehr als BUDGET Millisekunden vergangen sind (atem). Jeder Schritt wird gemessen und ins Protokoll
# geschrieben („AUFBAU …“), das längste Bild mit dem Schritt, in dem es lag.
#
# Danach das Vorwärmen: Der Browser übersetzt die Shader eines Stoffs erst, wenn er zum ersten Mal gezeichnet wird, und
# beim ersten Bild der Welt sind das alle zugleich (in Edge unter Windows viele Sekunden Stillstand). Darum erscheint
# die Welt hinter Schwarz Stoff für Stoff, über viele Bilder verteilt (vorwaermen). Wenn sie dann gezeigt wird, ist
# übersetzt, was das erste Bild braucht.
#
# Solange die Welt nicht steht, wacht ein kleiner Knoten (Wacht): Die 3D-Welt bleibt ungezeichnet, und der Knopf
# „Eintreten“ der Tafel zeigt den Fortschritt statt sich drücken zu lassen.

const BUDGET := 30.0          # so lange darf ein Bild rechnen, bevor der Aufbau eins freigibt (ms; 4.6.3: vorher 45)
# ungefähre Anteile der Schritte am ganzen Aufbau (für den Fortschritt auf dem Knopf)
const GEWICHT := {"plan": 0.1, "boden": 0.22, "mauern": 0.12, "baukunst": 0.06, "dinge": 0.12, "rudel": 0.14,
	"orte": 0.04, "leben": 0.08, "gelaende": 0.03, "rest": 0.06}
const ANTEIL_BAU := 0.8       # der Rest des Fortschritts gehört dem Vorwärmen

static var t_start := 0
static var t_mark := 0
static var t_bild := 0
static var schritte: Array = []      # [Name, ms]
static var laengster := 0.0
static var laengster_name := ""
static var bilder := 0               # so viele Bilder hat der Aufbau freigegeben
static var bild_zeiten: Array = []   # je Bild: [ms, Schritt, in dem es endete] (für playtest › pruef_start)
static var anteil := 0.0             # Fortschritt des Baus (0 bis 1)
static var waerme := 0.0             # Fortschritt des Vorwärmens (0 bis 1)
static var gestuft := true           # false: alles in einem Zug (Prüfläufe, die feste Wartezeiten haben)
static var gestuft_erzwingen := false   # die Prüfung des Starts (playtest › pruef_start) will die Schritte sehen
static var letzter_bericht := ""
static var waerme_bericht := ""
static var proben_zahl := 0

static func beginn() -> void:
	t_start = Time.get_ticks_usec()
	t_mark = t_start
	t_bild = t_start
	schritte.clear()
	laengster = 0.0
	laengster_name = ""
	bilder = 0
	bild_zeiten.clear()
	anteil = 0.0
	waerme = 0.0
	gestuft = gestuft_erzwingen or not Szene.test_lauf()

static func fortschritt() -> float:
	return clampf(anteil * ANTEIL_BAU + waerme * (1.0 - ANTEIL_BAU), 0.0, 1.0)

# Ende eines Schritts: Zeit merken, Fortschritt weiterzählen
static func mark(name: String) -> void:
	var jetzt := Time.get_ticks_usec()
	var ms := (jetzt - t_mark) / 1000.0
	t_mark = jetzt
	schritte.append([name, ms])
	anteil = minf(0.98, anteil + float(GEWICHT.get(name.get_slice(":", 0), 0.0)) * (0.3 if ":" in name else 1.0))

# Zwischen zwei Schritten: ein Bild freigeben, wenn das jetzige schon lange genug rechnet
static func atem(n: Node) -> void:
	if not gestuft or not n.is_inside_tree():
		return
	var jetzt := Time.get_ticks_usec()
	var im_bild := (jetzt - t_bild) / 1000.0
	if im_bild < BUDGET:
		return
	# was seit der letzten Marke lief, zählt zum laufenden Schritt; die Zeit des Bildes selbst zu keinem
	var offen := (jetzt - t_mark) / 1000.0
	if im_bild > laengster:
		laengster = im_bild
		laengster_name = schritte[-1][0] if not schritte.is_empty() else ""
	bild_zeiten.append([im_bild, schritte[-1][0] if not schritte.is_empty() else ""])
	await n.get_tree().process_frame
	bilder += 1
	t_bild = Time.get_ticks_usec()
	t_mark = t_bild - int(offen * 1000.0)

static func ende() -> String:
	var jetzt := Time.get_ticks_usec()
	var im_bild := (jetzt - t_bild) / 1000.0
	if im_bild > laengster:
		laengster = im_bild
		laengster_name = schritte[-1][0] if not schritte.is_empty() else ""
	bild_zeiten.append([im_bild, schritte[-1][0] if not schritte.is_empty() else ""])
	anteil = 1.0
	var teile := []
	var summe := 0.0
	for s in schritte:
		summe += s[1]
		if s[1] >= 4.0:
			teile.append("%s %.0f" % [s[0], s[1]])
	var lange := bild_zeiten.duplicate()
	lange.sort_custom(func(x, y): return x[0] > y[0])
	var spitzen := []
	for b in lange.slice(0, 4):
		spitzen.append("%.0f (%s)" % [b[0], b[1]])
	letzter_bericht = "AUFBAU %.0f ms gerechnet in %d Bildern (%.0f ms bis fertig) · längste Bilder %s · Schritte: %s" % [
		summe, bilder + 1, (jetzt - t_start) / 1000.0, ", ".join(spitzen), ", ".join(teile)]
	return letzter_bericht

# ---------------------------------------------------------------- Wacht
# Hält die 3D-Welt ungezeichnet, bis sie gebaut und vorgewärmt ist, und lässt den Knopf der Tafel den Fortschritt
# zeigen. Geht von selbst, sobald game.welt_bereit() gilt.
class Wacht extends Node:
	var game: Node
	var knopf: Button
	var text := ""
	var seit := 0.0

	func _ready() -> void:
		name = "Aufbauwacht"
		process_mode = Node.PROCESS_MODE_ALWAYS
		# unmittelbar vor dem Zeichnen: Wer disable_3d inzwischen zurückgesetzt hat (Szene, Titel), wird überstimmt
		RenderingServer.frame_pre_draw.connect(_vor_dem_bild)

	func _exit_tree() -> void:
		if RenderingServer.frame_pre_draw.is_connected(_vor_dem_bild):
			RenderingServer.frame_pre_draw.disconnect(_vor_dem_bild)

	func _vor_dem_bild() -> void:
		if is_inside_tree() and not game.welt_bereit():
			# beim Vorwärmen zeichnet die 3D-Welt nur die Proben, hinter Schwarz; sonst gar nichts
			get_viewport().disable_3d = not Aufbau.waerme_laeuft

	func _process(d: float) -> void:
		seit += d
		var bereit: bool = game.welt_bereit()
		if knopf != null and is_instance_valid(knopf):
			if not bereit:
				knopf.disabled = true
				knopf.text = "  Die Stunde entsteht … %d %%  " % roundi(Aufbau.fortschritt() * 100.0)
			else:
				knopf.text = text
				if seit > 0.9:   # wie hud.show_chapter: nicht gleich drückbar, damit kein Doppelklick durchrutscht
					knopf.disabled = false
					knopf.grab_focus()
					knopf = null
		if bereit and knopf == null:
			# hinter einer laufenden Zwischensequenz bleibt die Welt aus (die Szene schaltet sie selbst an)
			get_viewport().disable_3d = Szene.laeuft()
			queue_free()

static func wacht(game: Node) -> Wacht:
	var w: Wacht = game.get_node_or_null("Aufbauwacht")
	if w == null:
		w = Wacht.new()
		w.game = game
		game.add_child(w)
	return w

# Nach hud.show_chapter: Der Knopf „Eintreten“ wartet auf die Welt
static func knopf_warten(game: Node) -> void:
	var b: Button = game.hud.primary_btn
	if b == null or game.welt_bereit():
		return
	var w := wacht(game)
	w.knopf = b
	w.text = b.text
	w.seit = 0.0
	b.disabled = true
	b.text = "  Die Stunde entsteht … %d %%  " % roundi(fortschritt() * 100.0)

# ---------------------------------------------------------------- Vorwärmen
# Der Startblick: Die Kamera steht schon an ihrem Platz über der Figur, die Welt ist gebaut, aber alles Sichtbare ist
# noch verborgen. Hinter einer schwarzen Fläche erscheint es Gruppe für Gruppe (je Stoff eine Gruppe), so viele je Bild,
# wie gut in eine Zehntelsekunde passen. So übersetzt der Browser je Bild nur wenige Shader, und zwar genau die, die das
# erste Bild der Stunde braucht: im Licht, das dort wirklich brennt, mit den Schatten, die dort wirklich fallen.
# (Eine eigene kleine Bühne mit Proben jedes Stoffs übersetzte andere Fassungen als das echte Bild: ausprobiert, verworfen.)
static var waerme_laeuft := false   # die Wacht lässt die 3D-Welt dann zeichnen, hinter Schwarz

static func _stoff(n: GeometryInstance3D) -> int:
	var m: Material = n.material_override
	if m == null and n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0:
		m = n.get_active_material(0)
	elif m == null and n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null and n.multimesh.mesh.get_surface_count() > 0:
		m = n.multimesh.mesh.surface_get_material(0)
	elif m == null and n is CPUParticles3D and n.mesh != null and n.mesh.get_surface_count() > 0:
		m = n.mesh.surface_get_material(0)
	if m != null:
		return m.get_instance_id()
	return hash(n.get_class())

static func vorwaermen(game: Node) -> void:
	waerme = 0.0
	waerme_bericht = ""
	var immer := "--vorwaermen" in OS.get_cmdline_user_args() or Spiel.web_frage("vorwaermen")   # Messung: auch ohne Grafikkarte
	if not gestuft or DisplayServer.get_name() == "headless" or game.get("cam") == null or (Protokoll.software and not immer):
		waerme = 1.0   # Prüfläufe, ohne Bildschirm, oder ohne Grafikkarte (dort zählt nur, dass es überhaupt läuft)
		return
	var t0 := Time.get_ticks_usec()
	var gruppen := {}
	for n in game.find_children("*", "GeometryInstance3D", true, false):
		if not n.visible:
			continue
		var k := _stoff(n)
		if not gruppen.has(k):
			gruppen[k] = []
		gruppen[k].append(n)
		n.visible = false
	var liste: Array = gruppen.values()
	# Schwarz davor, falls weder Szene noch Tafel das Bild ganz decken
	var decke := CanvasLayer.new()
	decke.layer = -20
	var schwarz := ColorRect.new()
	schwarz.color = Color(0.012, 0.01, 0.02)
	schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
	schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	decke.add_child(schwarz)
	game.add_child(decke)
	game.cam.make_current()
	waerme_laeuft = true
	var je_bild := 1
	var i := 0
	var lang := 0.0
	var basis := INF
	var bilder_n := 0
	var zuletzt := Time.get_ticks_usec()
	while i < liste.size():
		var bis := mini(liste.size(), i + je_bild)
		for j in range(i, bis):
			for n in liste[j]:
				if is_instance_valid(n):
					n.visible = true
		i = bis
		waerme = float(i) / float(liste.size())
		await game.get_tree().process_frame
		var jetzt := Time.get_ticks_usec()
		var ms := (jetzt - zuletzt) / 1000.0
		zuletzt = jetzt
		lang = maxf(lang, ms)
		basis = minf(basis, ms)
		bilder_n += 1
		if immer:
			print("VORWÄRMEN Bild %d: %d von %d Gruppen, %.0f ms, je Bild %d" % [bilder_n, i, liste.size(), ms, je_bild])
		# so viele Gruppen je Bild, wie gut in eine Zehntelsekunde passen, gemessen an dem, was ein Bild ohnehin kostet
		# (mit Grafikkarte wenige Millisekunden; ohne, im Browser, fast eine Sekunde, und dann soll es nur rasch gehen)
		if ms < basis * 1.3 + 40.0:
			je_bild = mini(je_bild * 2, 64)
		elif ms > basis * 1.6 + 100.0:
			je_bild = maxi(1, je_bild / 2)
	# ein letztes Bild mit allem, dann fort mit dem Schwarz
	await game.get_tree().process_frame
	lang = maxf(lang, (Time.get_ticks_usec() - zuletzt) / 1000.0)
	waerme_laeuft = false
	decke.queue_free()
	waerme = 1.0
	waerme_bericht = "VORWÄRMEN %d Stoffgruppen in %d Bildern, %.0f ms, längstes Bild %.0f ms" % [liste.size(), bilder_n + 1, (Time.get_ticks_usec() - t0) / 1000.0, lang]
	Protokoll.schreib(waerme_bericht)
	print(waerme_bericht)
