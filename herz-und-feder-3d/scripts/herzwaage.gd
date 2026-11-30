class_name Herzwaage extends Control
# Herzwaage über der Fähigkeitenleiste (4.3.5, Befund A4). Links die Feder der Maat, rechts das Herz der Figur:
# ein leichtes Herz steigt, ein schweres sinkt (Spiel.herz, −100 bis 100). Darunter ein Wort (leicht, in der Schwebe,
# schwer). Maus darüber oder antippen: eine kleine Tafel sagt, was die Waage ist und was sie gerade bewirkt.
# Bewegt sie sich, schwingt der Balken sichtbar nach, die Schale leuchtet, und ein Satz steigt auf.

const GOLD := Color("d9a94e")
const GOLD_HELL := Color("f6dc9a")
const GOLD_DUNKEL := Color("7a5a26")
const FEDER := Color("f3ead2")
const HERZ := Color("c22a22")
const LEICHT_FARBE := Color("9fe0d8")
const SCHWER_FARBE := Color("e07a5a")
const HOEHE := 46.0          # Waage; darunter das Wort

var hud: Node
var winkel := 0.0            # gezeigter Winkel des Balkens
var schwung := 0.0           # Winkelgeschwindigkeit (der Balken federt nach)
var herz_alt := 999.0
var leuchten := 0.0          # Schale leuchtet nach einer Bewegung (1 bis 0)
var leuchten_seite := 1.0    # −1 Feder, 1 Herz
var ueber := false
var tipp_t := 0.0
var erklaert := false        # die Tafel war schon einmal offen (Einführung, einfuehrung.gd)
var tafel: PanelContainer
var l_satz: Label
var satz_tw: Tween
var t := 0.0
var gezeichnet := Vector4.INF   # Stand beim letzten Zeichnen
var zeichnungen := 0            # so oft gezeichnet (Spieltest)

func _ready() -> void:
	custom_minimum_size = Vector2(150, HOEHE + 20.0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = ""
	mouse_entered.connect(func(): ueber = true)
	mouse_exited.connect(func(): ueber = false)
	gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
			tipp_t = 0.0 if tipp_t > 0.0 else 6.0
			accept_event())
	winkel = _ziel()
	herz_alt = Spiel.herz
	# der Satz, der bei einer Bewegung aufsteigt
	l_satz = Label.new()
	l_satz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_satz.custom_minimum_size = Vector2(360, 0)
	l_satz.position = Vector2(75.0 - 180.0, -30.0)
	l_satz.add_theme_font_override("font", hud.f_text)
	l_satz.add_theme_font_size_override("font_size", 19)
	l_satz.add_theme_constant_override("outline_size", 6)
	l_satz.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l_satz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_satz.modulate.a = 0.0
	add_child(l_satz)

func _ziel() -> float:
	return clampf(-Spiel.herz / 100.0, -1.0, 1.0) * 0.42

static func wort(h: float) -> String:
	return Geschichte.herz_name(h)

static func farbe(h: float) -> Color:
	if h >= Geschichte.LEICHT:
		return LEICHT_FARBE
	if h <= Geschichte.SCHWER:
		return SCHWER_FARBE
	return Color("cfc4a8")

func _process(delta: float) -> void:
	t += delta
	# hat sich das Herz bewegt?
	if Spiel.herz != herz_alt:
		var d := Spiel.herz - herz_alt
		var erste := herz_alt > 900.0
		herz_alt = Spiel.herz
		if not erste:
			bewegt(d)
	# Feder: Balken schwingt zum Ziel und federt nach
	var ziel := _ziel()
	schwung += (ziel - winkel) * 60.0 * delta
	schwung *= pow(0.02, delta)
	winkel += schwung * delta
	leuchten = maxf(0.0, leuchten - delta * 0.6)
	tipp_t = maxf(0.0, tipp_t - delta)
	_tafel_zeigen(ueber or tipp_t > 0.0)
	# nur neu zeichnen, wenn sich etwas bewegt (4.6.2): in Ruhe steht die Waage still und kostet nichts
	var stand := Vector4(snappedf(winkel, 0.0005), leuchten, 1.0 if ueber else 0.0, Spiel.herz)
	if stand != gezeichnet:
		gezeichnet = stand
		queue_redraw()

# die Waage hat sich bewegt (d > 0: leichter)
func bewegt(d: float) -> void:
	leuchten = 1.0
	leuchten_seite = -1.0 if d > 0.0 else 1.0
	schwung += (-0.9 if d > 0.0 else 0.9) * clampf(absf(d) / 6.0, 0.4, 1.6)   # sichtbarer Ausschlag, auch bei kleinem Gewicht
	var satz := "Die Feder hebt dein Herz." if d > 0.0 else "Dein Herz wird schwerer."
	if absf(d) >= 8.0:
		satz = "Die Waage neigt sich zur Maat." if d > 0.0 else "Die Waage neigt sich zu Isfet."
	l_satz.text = satz
	l_satz.add_theme_color_override("font_color", LEICHT_FARBE if d > 0.0 else SCHWER_FARBE)
	if satz_tw:
		satz_tw.kill()
	l_satz.position.y = -22.0
	satz_tw = create_tween()
	satz_tw.tween_property(l_satz, "modulate:a", 1.0, 0.25)
	satz_tw.parallel().tween_property(l_satz, "position:y", -36.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	satz_tw.tween_interval(0.6)
	satz_tw.tween_property(l_satz, "modulate:a", 0.0, 0.8)

func _draw() -> void:
	zeichnungen += 1
	var sz := Vector2(size.x, HOEHE)
	var c := Vector2(sz.x / 2.0, 11.0)
	var arm := sz.x * 0.3
	var d := Vector2(cos(winkel), sin(winkel)) * arm
	var hell := GOLD.lerp(GOLD_HELL, 0.35 if ueber else 0.0)
	# Hintergrundglanz, damit sie vor hellem Sand steht
	for i in 3:
		draw_circle(Vector2(c.x, sz.y * 0.55), 30.0 - i * 8.0, Color(0, 0, 0, 0.13))
	# Ständer mit Fuß
	draw_line(Vector2(c.x, 4), Vector2(c.x, sz.y - 3), Color(0, 0, 0, 0.6), 5.0)
	draw_line(Vector2(c.x, 4), Vector2(c.x, sz.y - 3), hell, 2.5)
	draw_line(Vector2(c.x - 16, sz.y - 2), Vector2(c.x + 16, sz.y - 2), Color(0, 0, 0, 0.6), 6.0)
	draw_line(Vector2(c.x - 15, sz.y - 2), Vector2(c.x + 15, sz.y - 2), hell, 3.5)
	# Zeiger: zeigt, wohin sie sich neigt
	draw_line(c, c + Vector2(sin(-winkel), cos(-winkel)) * 16.0, GOLD_DUNKEL, 2.0, true)
	# Balken
	draw_line(c - d, c + d, Color(0, 0, 0, 0.6), 5.5, true)
	draw_line(c - d, c + d, hell, 3.0, true)
	draw_circle(c, 4.0, hell)
	draw_circle(c, 1.8, GOLD_DUNKEL)
	for side in [-1.0, 1.0]:
		var e: Vector2 = c + d * side
		var pan := e + Vector2(0, 19)
		# Schale leuchtet nach einer Bewegung
		if leuchten > 0.0 and side == leuchten_seite:
			var lf := LEICHT_FARBE if side < 0.0 else SCHWER_FARBE
			for i in 3:
				draw_circle(pan + Vector2(0, -4), (8.0 + i * 6.0) * (0.7 + leuchten * 0.5), Color(lf, 0.25 * leuchten / float(i + 1)))
		draw_line(e, pan + Vector2(-10, 0), GOLD_DUNKEL.lightened(0.2), 1.2, true)
		draw_line(e, pan + Vector2(10, 0), GOLD_DUNKEL.lightened(0.2), 1.2, true)
		draw_arc(pan, 10.5, 0.0, PI, 12, Color(0, 0, 0, 0.6), 4.5, true)
		draw_arc(pan, 10.5, 0.0, PI, 12, hell, 2.5, true)
		if side < 0.0:
			_feder(pan + Vector2(0, -2))
		else:
			_herz(pan + Vector2(0, -2))
	# das Wort darunter
	var f: FontFile = hud.f_text
	if f:
		var w := wort(Spiel.herz)
		var gr := 15
		var tw := f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
		var p := Vector2((size.x - tw.x) / 2.0, HOEHE + 15.0)
		draw_string_outline(f, p, w, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 5, Color(0, 0, 0, 0.9))
		draw_string(f, p, w, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, farbe(Spiel.herz).lerp(Color.WHITE, leuchten * 0.4))

func _feder(p: Vector2) -> void:
	# Straußenfeder der Maat: schräger Kiel, schmale Fahne
	var a := p + Vector2(-6, 3)
	var b := p + Vector2(6, -12)
	var n := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	for i in 7:
		var s := float(i) / 6.0
		pts.append(a.lerp(b, s) + n * sin(s * PI) * 4.2)
	for i in 7:
		var s := 1.0 - float(i) / 6.0
		pts.append(a.lerp(b, s) - n * sin(s * PI) * 2.6)
	draw_colored_polygon(pts, FEDER)
	draw_line(a + (a - b).normalized() * 3.0, b, Color("a89870"), 1.2, true)

func _herz(p: Vector2) -> void:
	# Herzgefäß (Ib): zwei Bögen und eine Spitze
	var pts := PackedVector2Array()
	for i in 21:
		var s := TAU * float(i) / 20.0
		var x := 16.0 * pow(sin(s), 3.0)
		var y := -(13.0 * cos(s) - 5.0 * cos(2.0 * s) - 2.0 * cos(3.0 * s) - cos(4.0 * s))
		pts.append(p + Vector2(x, y) * 0.36 + Vector2(0, -4))
	draw_colored_polygon(pts, HERZ)
	draw_circle(p + Vector2(-2.0, -7.0), 1.3, Color(1.0, 0.6, 0.55, 0.8))

# ---------------------------------------------------------------- Erklärung
func _tafel_zeigen(an: bool) -> void:
	if an and tafel == null:
		erklaert = true
		tafel = _tafel_bauen()
		hud.root.add_child(tafel)
	if tafel == null:
		return
	if not an:
		tafel.queue_free()
		tafel = null
		return
	# über der Waage, mittig; bleibt im Bild
	var r := get_global_rect()
	var ts := tafel.get_combined_minimum_size()
	var vs := get_viewport_rect().size
	tafel.size = ts
	tafel.position = Vector2(clampf(r.get_center().x - ts.x / 2.0, 8.0, vs.x - ts.x - 8.0), maxf(8.0, r.position.y - ts.y - 14.0))

func _tafel_bauen() -> PanelContainer:
	var p := PanelContainer.new()
	var st: StyleBox = Zier.stil("klein", 12.0).duplicate()
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 10
	st.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", st)
	p.set_meta("dunkel", true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 20
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	v.add_child(hud._label("HERZWAAGE", 11, Zier.GOLD))
	var h := Spiel.herz
	var kopf: Label = hud._label("Dein Herz ist %s." % wort(h), 18, farbe(h))
	kopf.add_theme_font_override("font", hud.f_fett)
	v.add_child(kopf)
	v.add_child(hud._para("Auf der Waage liegt dein Herz gegen die Feder der Maat. Was du tust, macht es leicht oder schwer: Entscheidungen, Seelenkrüge, Feuerschalen.", 13, Hud.PARCH))
	var wirkung := Geschichte.herz_wirkung(h)
	if h > Geschichte.SCHWER and h < Geschichte.LEICHT:
		wirkung = "Noch keine Wirkung. Leicht: Kraft kehrt schneller zurück, mehr Erfahrung. Schwer: mehr Schaden und Scherben."
	var lw: Label = hud._para("Jetzt: " + wirkung + ".", 13, Zier.GOLD_HELL)
	lw.text = lw.text.replace("..", ".")
	v.add_child(lw)
	v.add_child(hud._para("Am Tor des Ostens entscheidet sie, wie die Nacht für dich endet.", 13, Hud.DIM))
	for k in v.get_children():
		(k as Control).custom_minimum_size.x = 330.0
	return p
