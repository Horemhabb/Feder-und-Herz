class_name Rechenzeit extends Node
# Wohin geht die Zeit eines Bildes? (4.6.3, Webfassung auf dem Prozessor) Die Webfassung rechnet alles auf einem
# Strang: Physik, Skripte, Animationen, Videos, Teilchen, Zeichnen. Die Zahl „Verarbeitung“ der Engine ist das
# schlechteste Bild der letzten Sekunde, samt Zeichnen; woraus es besteht, sagt sie nicht. Hier wird jedes Bild an
# festen Marken zerteilt:
#   Physik        alle Physikschritte des Bildes (Skripte in _physics_process, dazu die Physik selbst)
#   Skripte       _process aller Knoten (Spiel, Oberfläche, Kamera …)
#   Animationen   alle AnimationPlayer und AnimationTree (laufen als eigene Gruppe hinter den Skripten)
#   Videos        VideoStreamPlayer (Ogg Theora entschlüsseln und als Bild hochladen)
#   Teilchen      CPUParticles (2D und 3D, auf dem Prozessor gerechnet)
#   Skelette      was aufgeschoben ist und nach den Knoten läuft (vor allem die Skelette der Figuren, Körperschicht)
#   Tweens        Tweens, Zeitgeber, Aufräumen
#   Zeichnen      die Grafik: 3D, Oberfläche, Schatten (im Browser: die WebGL-Aufrufe)
#   Browser       zwischen zwei Bildern (der Browser setzt das Bild zusammen, wartet auf den Bildschirm, rechnet Ton)
# Die Gruppen entstehen über process_priority: Jeder Animationsspieler, jedes Video und jedes Teilchensystem bekommt
# beim Eintreten eine Zahl in seinem Band, und zwischen den Bändern stehen Marken. Das ändert nur die Reihenfolge
# innerhalb eines Bildes: Animationen laufen nach den Skripten (die Körperschicht in koerper.gd sitzt im Skelett und
# kommt ohnehin danach).
# Einhängepunkt: protokoll.gd (_ready legt diesen Knoten an, _abschnitt holt die Summen).

const BAND_ANIM := 1000000
const BAND_VIDEO := 2000000
const BAND_TEILCHEN := 3000000
const TEILE := ["Physik", "Skripte", "Animationen", "Videos", "Teilchen", "Skelette", "Tweens", "Zeichnen", "Browser"]

var summe := {}           # Teil → µs seit dem letzten Abholen
var seit := {}            # Teil → µs seit dem letzten Bild des Protokolls (für die Zeile RUCKLER)
var bilder := 0
var _t_phys := 0          # erster Physikschritt dieses Bildes
var _t_marke := 0         # letzte Marke
var _t_bild_ende := 0     # Ende des Zeichnens im letzten Bild
var _offen := false       # seit process_frame laufen die Marken

class Marke extends Node:
	var rz
	var teil := ""        # was seit der vorigen Marke lief
	func _process(_d: float) -> void:
		rz._marke(teil)

func _ready() -> void:
	name = "Rechenzeit"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for t in TEILE:
		summe[t] = 0
		seit[t] = 0
	var tree := get_tree()
	tree.physics_frame.connect(_physik_beginnt)
	tree.process_frame.connect(_knoten_beginnen)
	tree.node_added.connect(_einordnen)
	RenderingServer.frame_pre_draw.connect(_zeichnen_beginnt)
	RenderingServer.frame_post_draw.connect(_zeichnen_endet)
	# Marken zwischen den Bändern: die erste ganz vorn, die letzte ganz hinten
	for m in [[-2000000000, "Skripte"], [BAND_ANIM - 1, "Skripte"], [BAND_VIDEO - 1, "Animationen"], [BAND_TEILCHEN - 1, "Videos"], [2000000000, "Teilchen"]]:
		var k := Marke.new()
		k.rz = self
		k.teil = m[1]
		k.process_priority = m[0]
		k.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(k)

# Animationen, Videos und Teilchen in ihr Band (die Reihenfolge untereinander bleibt, wie sie war)
static func band(n: Node) -> int:
	if n is AnimationMixer:
		return BAND_ANIM
	if n is VideoStreamPlayer:
		return BAND_VIDEO
	if n is CPUParticles3D or n is CPUParticles2D:
		return BAND_TEILCHEN
	return 0

func _einordnen(n: Node) -> void:
	var b := band(n)
	if b != 0 and n.process_priority == 0:
		n.process_priority = b

func _physik_beginnt() -> void:
	var jetzt := Time.get_ticks_usec()
	if _t_phys == 0:
		_t_phys = jetzt
		_browser_bis(jetzt)

func _browser_bis(jetzt: int) -> void:
	if _t_bild_ende > 0:
		_dazu("Browser", jetzt - _t_bild_ende)
		_t_bild_ende = 0

func _knoten_beginnen() -> void:
	var jetzt := Time.get_ticks_usec()
	if _t_phys > 0:
		_dazu("Physik", jetzt - _t_phys)
		_t_phys = 0
	else:
		_browser_bis(jetzt)
	_t_marke = jetzt
	_offen = true
	bilder += 1

func _marke(teil: String) -> void:
	var jetzt := Time.get_ticks_usec()
	if _offen:
		_dazu(teil, jetzt - _t_marke)
	_t_marke = jetzt
	if teil == "Teilchen":
		# was jetzt aufgeschoben wird, läuft nach allem, was die Knoten aufgeschoben haben (Skelette, Körperschicht)
		_nach_aufgeschobenem.call_deferred()

func _nach_aufgeschobenem() -> void:
	var jetzt := Time.get_ticks_usec()
	if _offen:
		_dazu("Skelette", jetzt - _t_marke)
	_t_marke = jetzt

func _zeichnen_beginnt() -> void:
	var jetzt := Time.get_ticks_usec()
	if _offen:
		_dazu("Tweens", jetzt - _t_marke)
	_t_marke = jetzt
	_offen = false

func _zeichnen_endet() -> void:
	var jetzt := Time.get_ticks_usec()
	_dazu("Zeichnen", jetzt - _t_marke)
	_t_bild_ende = jetzt

func _dazu(teil: String, us: int) -> void:
	summe[teil] += us
	seit[teil] += us

# Was ein langes Bild gekostet hat (Teile ab 5 ms), und neu beginnen: protokoll.gd ruft das jedes Bild
func seit_text(leeren := true) -> String:
	var teile := []
	for t in TEILE:
		if seit[t] >= 5000:
			teile.append("%s %.0f" % [t, seit[t] / 1000.0])
		if leeren:
			seit[t] = 0
	return ", ".join(teile)

# Summen seit dem letzten Abholen, in ms je Bild, und neu beginnen
func abholen() -> Dictionary:
	var n := maxf(1.0, bilder)
	var r := {}
	for t in TEILE:
		r[t] = summe[t] / 1000.0 / n
		summe[t] = 0
	r["bilder"] = bilder
	bilder = 0
	return r

static func text(r: Dictionary) -> String:
	var teile := []
	var ges := 0.0
	for t in TEILE:
		if t != "Browser":
			ges += r[t]
		if r[t] >= 0.05:
			teile.append("%s %.1f" % [t, r[t]])
	return "RECHENZEIT (ms je Bild) gerechnet %.1f: %s" % [ges, ", ".join(teile)]
