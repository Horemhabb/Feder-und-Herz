class_name Sichtruhe extends RefCounted
# Animationen nur, wo man sie sieht (4.6.3). Jede Figur (Gegner, Leute, Begleiter, Hüter) hat einen AnimationPlayer
# und ein Skelett mit Körperschicht (koerper.gd); beide rechnen jedes Bild, auch wenn die Figur gar nicht im Bild ist.
# Gegner jenseits von 48 m ruhen schon ganz (main.gd › _foes_sleep_far); dazwischen, am Rand und hinter der Kamera,
# lief bisher alles weiter. Im Browser rechnet das auf demselben Strang wie das Spiel selbst.
# Hier ruhen AnimationPlayer und Skelett jeder Figur, deren Umriss (Kugel um die Mitte) ganz außerhalb des Bildes der
# Kamera liegt: process_mode DISABLED nur für diese beiden Knoten, die Figur selbst denkt und läuft weiter. Kommt sie
# ins Bild, geht es an der Stelle weiter, an der es stand. Geprüft alle 0,3 s (main.gd › _spar_tick); der Rand ist so
# breit, dass eine Figur, die hereinkommt, schon vorher wieder läuft.
# Nur Knoten, die selbst auf INHERIT stehen, werden angefasst (Fotos, Szenen und Schaukasten setzen eigene Werte).

const RAND := 3.5          # Halbmesser der Kugel um eine Figur (m): große Hüter, ausgestreckte Arme, Waffen
const MITTE := 1.2         # Mitte der Kugel über dem Boden der Figur

static var _verbunden := false
static var _knoten: Array = []       # AnimationMixer und Skeleton3D der Welt
static var ruhend := 0               # so viele ruhen gerade (Protokoll, Spieltest)
static var aus := false              # zum Vergleichen und für Fotos: alles läuft wie früher

static func einhaengen(g: Node) -> void:
	_knoten.clear()
	for n in g.find_children("*", "AnimationMixer", true, false):
		_knoten.append(n)
	for n in g.find_children("*", "Skeleton3D", true, false):
		_knoten.append(n)
	if not _verbunden:
		_verbunden = true
		g.get_tree().node_added.connect(_neu)

static func _neu(n: Node) -> void:
	if n is AnimationMixer or n is Skeleton3D:
		_knoten.append(n)

# Wo steht die Figur, zu der dieser Knoten gehört? Der AnimationPlayer hängt im Modell, das Skelett auch.
static func _ort(n: Node) -> Vector3:
	var p: Node = n if n is Node3D else n.get_parent()
	if p is Node3D:
		return (p as Node3D).global_position
	return Vector3.INF

static func tick(g: Node) -> void:
	var cam: Camera3D = g.get("cam")
	if cam == null or not cam.is_inside_tree():
		return
	var vp: Viewport = g.get_viewport()
	var ebenen: Array[Plane] = cam.get_frustum()
	var n_ruhend := 0
	for i in range(_knoten.size() - 1, -1, -1):
		var n = _knoten[i]
		if not is_instance_valid(n):
			_knoten.remove_at(i)
			continue
		if not n.is_inside_tree() or n.get_viewport() != vp:
			continue
		var m: int = n.process_mode
		if m != Node.PROCESS_MODE_INHERIT and m != Node.PROCESS_MODE_DISABLED:
			continue
		if m == Node.PROCESS_MODE_DISABLED and not n.has_meta("sichtruhe"):
			continue   # nicht von hier abgeschaltet (physik.gd, Gegner selbst)
		var sicht := true
		if not aus:
			var c := _ort(n) + Vector3(0, MITTE, 0)
			for e in ebenen:
				if e.distance_to(c) > RAND:
					sicht = false
					break
		if sicht and m == Node.PROCESS_MODE_DISABLED:
			n.process_mode = Node.PROCESS_MODE_INHERIT
			n.remove_meta("sichtruhe")
		elif not sicht:
			n_ruhend += 1
			if m == Node.PROCESS_MODE_INHERIT:
				n.process_mode = Node.PROCESS_MODE_DISABLED
				n.set_meta("sichtruhe", true)
	ruhend = n_ruhend

# alles wieder an (Messung „wie früher“, Ende der Stunde)
static func alle_an() -> void:
	for n in _knoten:
		if is_instance_valid(n) and n.has_meta("sichtruhe"):
			n.process_mode = Node.PROCESS_MODE_INHERIT
			n.remove_meta("sichtruhe")
	ruhend = 0
