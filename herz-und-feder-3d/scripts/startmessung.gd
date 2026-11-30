extends Node
# Messung des Starts (4.6.2): Titel → „Die Nacht betreten“ → Auftakt → Tafel der Stunde → Spiel, Bild für Bild.
#   -- --neu --startmessung [--ueberspringen]       (im Browser: ?startmessung oder ?startmessung&ueberspringen)
# Schreibt „STARTMESSUNG …“: Zeit bis zur Antwort, längstes Bild, alle Bilder über 100 ms. Am Rechner ohne Bildschirm
# zählt nur die Rechenzeit der Skripte; im Browser auch das Zeichnen (und das Übersetzen der Shader).
# Fotos des Titels in jeder Fenstergröße: -- --neu --titelfotos (mit Bildschirm, --resolution BxH), Bilder nach
# test_out/titel/titel_<B>x<H>_vorhang.png und …_wahl.png.

var t0 := 0
var zuletzt := 0
var lang: Array = []        # [Zeitpunkt ms, Dauer ms, Abschnitt]
var laengstes := 0.0
var abschnitt := "titel"
var ereignisse: Array = []
var aktiv := false
var ueberspringen := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ueberspringen = "--ueberspringen" in OS.get_cmdline_user_args() or Spiel.web_frage("ueberspringen")
	if "--titelfotos" in OS.get_cmdline_user_args():
		_titelfotos()
	else:
		_ablauf()

func _process(_d: float) -> void:
	var jetzt := Time.get_ticks_usec()
	if aktiv and zuletzt > 0:
		var ms := (jetzt - zuletzt) / 1000.0
		if ms > laengstes:
			laengstes = ms
		if ms > 100.0:
			lang.append([(jetzt - t0) / 1000.0, ms, abschnitt])
	zuletzt = jetzt

func g() -> Node:
	return get_tree().current_scene

func merk(was: String) -> void:
	abschnitt = was
	ereignisse.append("%s %.0f" % [was, (Time.get_ticks_usec() - t0) / 1000.0])
	print("STARTMESSUNG: ", ereignisse[-1])

func warte(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _ablauf() -> void:
	# auf den Titel warten
	for i in 600:
		await warte(0.1)
		var G := g()
		if G and G.get("hud") and G.hud.overlay and G.hud.overlay.has_meta("titel"):
			break
	await warte(1.0)
	var G := g()
	G.hud.press_primary()     # Vorhang → Wahl
	await warte(0.8)
	G = g()
	t0 = Time.get_ticks_usec()
	zuletzt = t0
	aktiv = true
	merk("klick")
	G.hud.press_primary()     # „Die Nacht betreten“
	# auf die neue Szene warten
	var alt := G
	var auftakt_da := false
	var tafel_da := false
	var bereit_da := false
	while Time.get_ticks_usec() - t0 < 240000000:   # höchstens vier Minuten
		await get_tree().process_frame
		G = g()
		if G == null or G == alt:
			continue
		if not auftakt_da and Szene.laeuft():
			auftakt_da = true
			merk("auftakt")
			if ueberspringen:
				await warte(2.0)
				merk("überspringen")
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.physical_keycode = KEY_ESCAPE
				ev.pressed = true
				Input.parse_input_event(ev)
				var los := InputEventKey.new()
				los.keycode = KEY_ESCAPE
				los.physical_keycode = KEY_ESCAPE
				Input.parse_input_event(los)
		if not tafel_da and G.get("hud") and G.hud.overlay and not Szene.laeuft() and not G.started:
			tafel_da = true
			merk("tafel")
		if tafel_da and not bereit_da and G.has_method("welt_bereit") and G.welt_bereit():
			bereit_da = true
			merk("bereit")
		if tafel_da and bereit_da and not G.started and G.hud.primary_btn and not G.hud.primary_btn.disabled:
			merk("eintreten")
			G.hud.press_primary()
		if G.started:
			merk("spiel")
			break
	await warte(1.0)
	aktiv = false
	var zeilen := []
	for l in lang:
		zeilen.append("%.0f ms bei %.0f (%s)" % [l[1], l[0], l[2]])
	var text := "STARTMESSUNG ERGEBNIS%s · längstes Bild %.0f ms · %s · Bilder über 100 ms: %d · %s" % [
		" mit Überspringen" if ueberspringen else "", laengstes, ", ".join(ereignisse), lang.size(), "; ".join(zeilen)]
	print(text)
	print(Aufbau.letzter_bericht)
	print(Aufbau.waerme_bericht)
	Protokoll.schreib(text)
	if not OS.has_feature("web"):
		get_tree().quit()

func _foto(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_out/titel"))
	var vs := Vector2i(get_viewport().get_visible_rect().size)
	var f := "res://test_out/titel/titel_%dx%d_%s.png" % [img.get_width(), img.get_height(), name]
	img.save_png(f)
	print("TITELFOTO %s (Fenster %dx%d, sichtbar %dx%d)" % [f, img.get_width(), img.get_height(), vs.x, vs.y])

func _titelfotos() -> void:
	for i in 600:
		await warte(0.1)
		var G := g()
		if G and G.get("hud") and G.hud.overlay and G.hud.overlay.has_meta("titel"):
			break
	await warte(1.5)
	await _foto("vorhang")
	g().hud.press_primary()
	await warte(1.2)
	await _foto("wahl")
	get_tree().quit()
