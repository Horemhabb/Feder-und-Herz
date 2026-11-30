class_name Vorrat extends RefCounted
# Was die Stunde erst später zum ersten Mal zeigt, schon beim Aufbau laden und übersetzen (4.6.3). Im Protokoll vom
# 30.11. stand die Physik zweimal für 0,7 s still („orte“, Spitze 698 und 779 ms), beide Male kurz nachdem die Figur an
# einer Feuerschale vorbeikam: Das erste Entzünden lädt die gemalten Funken und die Sonne am Boden (Bilder entpacken)
# und baut ihre Stoffe; gemessen am Rechner 20 ms beim ersten Mal, danach 0,5 ms. Im Browser ohne JIT wird daraus fast
# eine Sekunde, und im Bild danach übersetzt die Grafik die neuen Shader.
# Darum steht während des Vorwärmens (aufbau.gd) eine brennende Probe-Schale hinter Schwarz an der Figur: Ihre Bilder
# liegen dann im Speicher, ihre Shader sind übersetzt. Danach bleibt sie verborgen und ruhend stehen: Ginge sie, gäbe
# die Engine ihre Bilder wieder frei, und das erste Entzünden lüde sie neu.
# Einhängepunkt: main.gd (_welt_bauen, um Aufbau.vorwaermen).

static func probe(g: Node) -> Node3D:
	var n := Node3D.new()
	n.name = "Vorratsprobe"
	g.add_child(n)
	n.global_position = g.hero.global_position + Vector3(1.5, 0, 1.5)
	# wie Deko.entzuenden, ohne Licht und ohne Eintrag in die Listen des Spiels
	Deko._fire(n, Vector3(0, 1.45, 0), 1.25)
	Zierwelt.feuer_glut(n, Vector3(0, 1.4, 0), 1.0, g.low_gfx)
	Zierwelt.bodenzeichen(n, Vector3.ZERO, 1.7, "sonne", Color(1.0, 0.8, 0.6), 0.0, 0.02, true)
	return n

static func verbergen(n: Node3D) -> void:
	if is_instance_valid(n):
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED

