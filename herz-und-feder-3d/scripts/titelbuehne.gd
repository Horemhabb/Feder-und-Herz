class_name Titelbuehne
extends Control

# Titelbildschirm (4.4, H2): Das Titelbild in Bewegung füllt den ganzen Schirm, darüber nur so viel Schleier, wie die
# Schrift braucht. Zuerst der „Vorhang“: Schriftzug und Startknopf unten in der Mitte, sonst nichts. Die Wahl der Figur
# (Klasse, Schwierigkeit, Stunde) kommt danach als schmale Tafel an den rechten Rand, wo im Bild nur Nebel liegt; die
# Gestalt mit der Laterne und die Waage bleiben frei. Die Inhalte der Tafel baut weiter hud.gd (_intro_rest).
#
# Die Bühne (Bild, Video, Schleier) liegt in hud.root gleich unter dem Fenster und bleibt stehen, wenn das Fenster neu
# gezeichnet wird: Ein Klick auf eine Klasse lässt das Video weiterlaufen. Sie räumt sich selbst ab, sobald kein Titel
# mehr offen ist. In der Webfassung beginnt das Video an der Stelle, an der das der Ladeseite gerade war
# (web/huelle.html › hfTitelZeit), und sagt der Seite Bescheid, sobald das eigene Bild steht (hfTitelDa): Erst dann
# blendet die Ladeseite aus, und der Wechsel fällt nicht auf.

const BILD := "res://ui/titel.webp"
# Ausschnitt des Titelbilds, wenn das Fenster eine andere Form hat als das Bild (4.6.2): wie object-position in CSS
# (0 = oben/links bündig, 0,5 = Mitte). Auf Ultrabreit bleibt so der Kopf der Waage im Bild, die Treppe unten wird
# beschnitten; im Hochformat (Handy) bleiben die Gestalt mit der Laterne und die Waage zu sehen. Die Ladeseite
# (web/huelle.html › #film) schneidet ihr Video genauso zu, damit der Wechsel nicht springt.
const BILD_FOKUS := Vector2(0.25, 0.15)
# Porträts der Klassen: Die Gesichter sitzen im oberen Drittel. Mittig zugeschnitten fehlte auf breiten Karten die
# Stirn (Befund 4.6.1 am Ultrabreitbild); so beginnt der Ausschnitt knapp über dem Kopf.
const PORTRAET_FOKUS := Vector2(0.5, 0.15)

var hud                       # Hud (untypisiert wie überall: die Skripte kennen einander zur Laufzeit)
var unten: TextureRect        # Schleier unten: trägt Schriftzug und Knöpfe
var rechts: TextureRect       # Schleier rechts: liegt hinter der Tafel der Wahl
var video: Control
var bild: Control             # das stehende Bild; im Browser geht es, sobald der Film dahinter läuft (webfilm.gd)
var filmloch: Webfilm.Filmloch   # im Browser: dahinter spielt der Browser selbst das Video (webfilm.gd)
var _t := 0.0
var _gemeldet := false

# ---------------------------------------------------------------- Bühne
static func holen(h) -> Titelbuehne:
	var b: Titelbuehne = null
	for c in h.root.get_children():
		if c is Titelbuehne and not c.is_queued_for_deletion():
			b = c
	if b == null:
		b = Titelbuehne.new()
		b.hud = h
		b.set_anchors_and_offsets_preset(PRESET_FULL_RECT)   # vor dem Einhängen, wie das Fenster: sonst bleibt sie 0 × 0
		h.root.add_child(b)
	# gleich unter das Fenster: über der Leiste und der Karte des Spiels, unter den Knöpfen des Titels
	h.root.move_child(b, -1)
	b.z_index = 40   # wie jedes Fenster über allem, was sich aus der Leiste hebt (Erfahrungsbalken, hud.gd › _sheet)
	h.root.move_child(h.overlay, -1)
	return b

func _ready() -> void:
	name = "Titelbuehne"
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS   # der Titel hält das Spiel an; das Video soll trotzdem laufen
	bild = Ausschnitt.neu(load(BILD), BILD_FOKUS)
	bild.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bild)
	# im Browser spielt der Browser selbst den Film, hinter der Spielfläche (webfilm.gd); sonst Godot
	filmloch = Webfilm.loch(BILD, bild, true, BILD_FOKUS)
	if filmloch:
		add_child(filmloch)
		move_child(bild, -1)   # das stehende Bild über dem Loch, bis der Film läuft
	var rahmen: Control = Zier.video(BILD, true, _web_zeit()) if filmloch == null and Zier.videos_an(hud.game if hud else null, true) else null
	if rahmen:
		# das Video im selben Ausschnitt wie das Bild darunter
		video = Deckend.new()
		video.fokus = BILD_FOKUS
		video.set_anchors_preset(PRESET_FULL_RECT)
		var vp: Control = rahmen.get_child(0)
		rahmen.remove_child(vp)
		rahmen.free()
		video.add_child(vp)
		add_child(video)
	# unten: frei bis zur Mitte, dann zur Schrift hin dunkler; oben ein Hauch für die Fassung
	unten = _verlauf(Vector2(0, 0), Vector2(0, 1), [0.0, 0.12, 0.5, 0.78, 1.0], [0.16, 0.0, 0.0, 0.5, 0.8])
	add_child(unten)
	# rechts: hinter der Tafel der Wahl, die Mitte des Bildes bleibt hell
	rechts = _verlauf(Vector2(0, 0), Vector2(1, 0), [0.0, 0.42, 0.62, 1.0], [0.0, 0.0, 0.45, 0.72])
	rechts.modulate.a = 0.0
	add_child(rechts)
	Webtempo.hinweis(self)   # rechnet der Browser ohne Beschleunigung, steht oben, was zu tun ist (webtempo.gd)
	# hinter der Bühne muss die 3D-Welt nicht gezeichnet werden: So läuft der Titel auch auf schwachen Geräten flüssig
	# (main.gd prüft das nur, solange es selbst läuft; der Titel hält das Spiel aber an)
	get_viewport().disable_3d = true

func _exit_tree() -> void:
	get_viewport().disable_3d = false

func _verlauf(von: Vector2, nach: Vector2, stellen: Array, deckung: Array) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stellen)
	var farben := PackedColorArray()
	for a in deckung:
		farben.append(Color(0.02, 0.02, 0.04, a))
	g.colors = farben
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = von
	gt.fill_to = nach
	gt.width = 256 if nach.x > 0.0 else 4
	gt.height = 256 if nach.y > 0.0 else 4
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(PRESET_FULL_RECT)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r

# Stufe 0 Vorhang, 1 Wahl: der rechte Schleier kommt mit der Tafel, der untere tritt zurück
func stufe(n: int) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(rechts, "modulate:a", 1.0 if n == 1 else 0.0, 0.45)
	tw.tween_property(unten, "modulate:a", 0.6 if n == 1 else 1.0, 0.45)

func _process(delta: float) -> void:
	if hud == null or not is_instance_valid(hud.overlay) or not hud.overlay.has_meta("titel"):
		queue_free()   # das Spiel hat begonnen (oder ein anderes Fenster liegt da): die Bühne geht mit
		return
	_t += delta
	if not _gemeldet and (_t > 1.5 or _bild_steht()):
		_gemeldet = true
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.hfTitelDa && window.hfTitelDa()", true)

func _bild_steht() -> bool:
	if filmloch:
		return _t > 0.15 and filmloch.laeuft
	if video == null:
		return _t > 0.1
	var vp: VideoStreamPlayer = video.get_child(0)
	var tex := vp.get_video_texture()
	return tex != null and tex.get_width() > 0 and _t > 0.15

func spieler() -> VideoStreamPlayer:
	return video.get_child(0) if video else null

# Stelle des Videos der Ladeseite (Sekunden), sonst 0
static func _web_zeit() -> float:
	if not OS.has_feature("web"):
		return 0.0
	var t = JavaScriptBridge.eval("window.hfTitelZeit ? window.hfTitelZeit() : -1", true)
	return maxf(0.0, float(t)) if t != null else 0.0

# ---------------------------------------------------------------- Fenster über der Bühne
# Durchsichtige Decke wie das Fenster in Hud._sheet: fängt Klicks ab, trägt die Knöpfe, und ihr Merkmal „titel“ hält
# die Bühne am Leben
static func decke(h) -> Control:
	h._close()
	var o := ColorRect.new()
	o.color = Color(0, 0, 0, 0)
	o.set_anchors_preset(PRESET_FULL_RECT)
	o.set_meta("titel", true)
	o.z_index = 40
	h.root.add_child(o)
	h.overlay = o
	holen(h)
	# Fassung unten rechts, klein: welcher Stand läuft hier (Web oder eigener Rechner)?
	var fassung: Label = h._label(Spiel.fassung_txt(), 12, h.DIM)
	_umriss(fassung)
	fassung.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	fassung.grow_horizontal = GROW_DIRECTION_BEGIN
	fassung.grow_vertical = GROW_DIRECTION_BEGIN
	fassung.position -= Vector2(12, 8)
	o.add_child(fassung)
	h._pass_all.call_deferred(o)
	return o

static func _umriss(l: Label, staerke := 5) -> void:
	l.add_theme_constant_override("outline_size", staerke)
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.01, 0.03, 0.85))

# Vorhang: nur das Bild, unten in der Mitte Schriftzug, ein Satz und die Knöpfe
static func vorhang(h) -> void:
	var o := decke(h)
	holen(h).stufe(0)
	var touch: bool = h.game.touch
	var vs: Vector2 = h.get_viewport().get_visible_rect().size
	var mc := MarginContainer.new()
	mc.set_anchors_preset(PRESET_FULL_RECT)
	mc.mouse_filter = MOUSE_FILTER_IGNORE
	for seite in ["left", "right", "top"]:
		mc.add_theme_constant_override("margin_" + seite, 16)
	mc.add_theme_constant_override("margin_bottom", int(vs.y * (0.05 if touch else 0.075)))
	o.add_child(mc)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 6 if touch else 10)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	mc.add_child(v)
	var zug := TextureRect.new()
	zug.texture = Zier.tex("schriftzug")
	zug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	zug.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	zug.custom_minimum_size = Vector2(minf(vs.x - 32.0, 900.0), 96 if touch else 132)
	zug.size_flags_horizontal = SIZE_SHRINK_CENTER
	zug.mouse_filter = MOUSE_FILTER_IGNORE
	zug.tooltip_text = "Herz und Feder"
	v.add_child(zug)
	var unter: Label = h._para("ZWÖLF STUNDEN DURCH DIE DUAT · FASSUNG " + Spiel.FASSUNG, 13, h.GOLD, true)
	_umriss(unter)
	v.add_child(unter)
	var leiste := Zier.leiste(minf(460.0, vs.x - 64.0), "lotos", 16.0)
	leiste.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(leiste)
	var satz := ""
	if h.intro_new:
		satz = "Unten steht die Waage still. Steig mit der letzten Laterne aus Sandtor hinab, Stunde um Stunde, und finde heraus, wer sie angehalten hat."
	else:
		satz = "%s%s, Stufe %d · %s · %d von %d Seiten im Buch des Thot" % [Spiel.CLS[Spiel.cls].name, " (Hardcore)" if Spiel.hc else "",
			Spiel.lvl, Stunden.hour_txt(Spiel.fall), Spiel.evid.size(), Daten.EVID.size()]
	var sl: Label = h._para(satz, 14 if touch else 16, h.PARCH if h.intro_new else h.TEAL, true)
	sl.custom_minimum_size = Vector2(minf(vs.x - 48.0, 680.0), 0)
	sl.size_flags_horizontal = SIZE_SHRINK_CENTER
	_umriss(sl, 6)
	v.add_child(sl)
	if h.chapter_note != "":
		var cn: Label = h._para(h.chapter_note, 14, h.TEAL, true)
		_umriss(cn)
		v.add_child(cn)
	var abstand := Control.new()
	abstand.custom_minimum_size = Vector2(0, 4 if touch else 8)
	v.add_child(abstand)
	var reihe := HBoxContainer.new()
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("separation", 12)
	v.add_child(reihe)
	var zur_wahl := func(neu: bool):
		h.intro_new = h.intro_new or neu
		h.intro_stufe = 1
		h._intro_anim = true
		h._render_intro()
	var los: Callable
	if h.intro_new:
		# erst die Wahl der Figur, dann die Nacht
		los = func(): zur_wahl.call(false)
		h.primary_btn = h._button(h._taste("  Die Nacht betreten  [E]  "), true, los)
	else:
		los = func(): h.game.start_game(false, h.intro_diff, h.intro_hc, h.intro_cls, h.intro_fall)
		h.primary_btn = h._button(h._taste("  Weiterspielen  [E]  "), true, los)
	h.primary_btn.custom_minimum_size = Vector2(300 if not touch else 240, 54)
	reihe.add_child(h.primary_btn)
	if not h.intro_new:
		reihe.add_child(h._button("  Stunde und Schwierigkeit  ", false, func(): zur_wahl.call(false)))
		reihe.add_child(h._button("  Neue Figur anlegen  ", false, func(): zur_wahl.call(true)))
	# Werkstatt (Fassung 2.3): Figuren aus der Figurenfabrik; nur die Darstellung ändert sich
	var sk: Button = h._button("  Schaukasten  ", false, func():
		h.get_tree().paused = false
		h.get_tree().change_scene_to_file("res://schau.tscn"))
	reihe.add_child(sk)
	h.primary = los
	h.primary_btn.grab_focus()

# Wahl: schmale dunkle Tafel am rechten Rand, mit eigenem Rollen; gibt die Spalte zurück, die hud.gd füllt
static func wahl(h, anim: bool) -> VBoxContainer:
	var o := decke(h)
	holen(h).stufe(1)
	var touch: bool = h.game.touch
	var vs: Vector2 = h.get_viewport().get_visible_rect().size
	var breite := clampf(vs.x * (0.46 if touch else 0.34), 440.0, 640.0 if touch else 560.0)
	breite = minf(breite, vs.x - 32.0)
	var rand := 12.0 if touch else 24.0
	var tafel := PanelContainer.new()
	Zier.tafel(tafel, "dunkel", "", 26.0 if touch else 34.0)
	tafel.anchor_left = 1.0
	tafel.anchor_right = 1.0
	tafel.anchor_top = 0.0
	tafel.anchor_bottom = 1.0
	tafel.offset_left = -breite - rand
	tafel.offset_right = -rand
	tafel.offset_top = rand
	tafel.offset_bottom = -rand - (10.0 if touch else 22.0)   # unten bleibt Platz für die Fassung
	o.add_child(tafel)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 8)
	tafel.add_child(spalte)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.follow_focus = true   # Gamepad: der Fokus zieht die Spalte mit
	spalte.add_child(sc)
	# Fuß der Tafel: der Startknopf steht immer unten, ohne Rollen (hud.gd hängt ihn hier an)
	var fuss := MarginContainer.new()
	for s in ["left", "right"]:
		fuss.add_theme_constant_override("margin_" + s, 6 if touch else 12)
	fuss.add_theme_constant_override("margin_bottom", 4)
	spalte.add_child(fuss)
	o.set_meta("fuss", fuss)
	var m := MarginContainer.new()
	m.size_flags_horizontal = SIZE_EXPAND_FILL
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 6 if touch else 12)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6 if touch else 10)
	m.add_child(v)
	h.blatt = tafel
	if anim:
		# die Tafel gleitet von rechts herein
		tafel.modulate.a = 0.0
		var gleiten := func():
			if not is_instance_valid(tafel):
				return
			Sfx.spiele(tafel, "fenster_auf", -3.0)
			var x := tafel.position.x
			tafel.position.x = x + 60.0
			var tw := tafel.create_tween().set_parallel()
			tw.tween_property(tafel, "modulate:a", 1.0, 0.3)
			tw.tween_property(tafel, "position:x", x, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		gleiten.call_deferred()
	# zurück zum Vorhang: Esc oder B, und der Knopf unten in der Tafel
	h.secondary = func():
		h.intro_stufe = 0
		if Spiel.hat_stand:
			h.intro_new = false   # „Neue Figur anlegen“ war nur ein Blick: der Vorhang bietet wieder „Weiterspielen“
		h._render_intro()
	return v

# ---------------------------------------------------------------- Ausschnitt mit Blickpunkt
# Bildfüllend wie STRETCH_KEEP_ASPECT_COVERED, aber der Überstand wird nach „fokus“ verteilt statt halbiert
# (wie object-position in CSS). Für das Titelbild und die Porträts der Klassen.
class Ausschnitt extends Control:
	var tex: Texture2D
	var fokus := Vector2(0.5, 0.5)

	static func neu(t: Texture2D, f: Vector2) -> Ausschnitt:
		var a := Ausschnitt.new()
		a.tex = t
		a.fokus = f
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.clip_contents = true
		a.resized.connect(a.queue_redraw)
		return a

	func _draw() -> void:
		if tex == null or size.x < 1.0 or size.y < 1.0:
			return
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Titelbuehne.teil(tex.get_size(), size, fokus))

# Welcher Teil eines Bildes der Größe ts füllt eine Fläche der Größe flaeche, mit dem Überstand nach fokus verteilt?
static func teil(ts: Vector2, flaeche: Vector2, fokus: Vector2) -> Rect2:
	var k := maxf(flaeche.x / ts.x, flaeche.y / ts.y)
	var t := flaeche / k                      # so viel vom Bild passt hinein (in Bildpunkten)
	return Rect2((ts - t) * fokus, t)

# Behälter, der sein Kind (das Video) bildfüllend in 16:9 legt, mit demselben Blickpunkt
class Deckend extends Container:
	var fokus := Vector2(0.5, 0.5)
	var form := 16.0 / 9.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			var g := Vector2(maxf(size.x, size.y * form), maxf(size.y, size.x / form))
			for c in get_children():
				if c is Control:
					fit_child_in_rect(c, Rect2((size - g) * fokus, g))

# Porträt einer Klasse für die Karten der Wahl (hud.gd › _class_card)
static func portraet(t: Texture2D) -> Control:
	return Ausschnitt.neu(t, PORTRAET_FOKUS)
