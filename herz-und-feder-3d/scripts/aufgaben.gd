class_name Aufgaben extends PanelContainer
# Aufgabenliste oben links (4.3.5, Befund A1), nach dem Vorbild von Diablo 4: knapp und halb durchsichtig auf einem
# dunklen Schleier statt eines Papyrusblatts. Sie tritt zurück, solange nichts geschieht, und meldet sich, wenn sich
# etwas ändert: Die Liste wird deckend, die geänderte Zeile leuchtet golden auf, ihr Satz steht kurz darunter,
# ein Haken setzt sich mit einem kleinen Sprung. Maus darüber (oder antippen): alles deckend, mit allen Sätzen.
# Ein Lohn (z. B. bei den Feuerschalen) steht schon vorher klein unter der Aufgabe (Feld „lohn“ in orte.quests).
# Feinschliff 4.5: halb so groß wie in 4.3.5. In Ruhe steht je Aufgabe nur eine Zeile (Zeichen, Titel, Zähler); Satz und Lohn
# erscheinen erst beim Aufleuchten oder unter der Maus, die Kopfzeile „Aufgaben“ nur unter der Maus.

const RUHE := 0.55          # Deckkraft im Ruhezustand
const WACH_ZEIT := 5.0      # so lange bleibt die Liste nach einer Änderung deckend
const BREITE := 172.0
const GOLD := Color("e8b04a")
const GOLD_HELL := Color("f6dc9a")
const PARCH := Color("ece3cb")
const DIM := Color("a39c8e")
const FLAMME := Color("ffb060")

var hud: Node
var reihen: VBoxContainer    # Kopfzeile und je Aufgabe eine Zeile (hud.quest_box)
var l_kopf: Label
var zeilen := {}             # id → {box, ic, titel, kurz, satz, lohn, glanz, bahn, voll, sig, done}
var ids: Array = []
var wach_t := 6.0            # beim Betreten der Stunde: erst einmal deutlich, dann zurücktreten
var tipp_t := 0.0
var deck := 1.0

func bauen(h: Node, stunde: String, name: String) -> void:
	hud = h
	position = Vector2(10, 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Schleier: links dunkel, nach rechts auslaufend
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.02, 0.72))
	g.set_color(1, Color(0.03, 0.02, 0.02, 0.0))
	g.add_point(0.6, Color(0.03, 0.02, 0.02, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 8
	var sb := StyleBoxTexture.new()
	sb.texture = gt
	sb.content_margin_left = 10
	sb.content_margin_right = 18
	sb.content_margin_top = 5
	sb.content_margin_bottom = 6
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(BREITE, 0)
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var st: Label = _text(stunde.to_upper(), 9, GOLD, hud.f_zier)
	v.add_child(st)
	var nm: Label = _text(name, 14, PARCH, hud.f_fett)
	v.add_child(nm)
	var linie := ColorRect.new()
	linie.color = Color(GOLD, 0.45)
	linie.custom_minimum_size = Vector2(BREITE * 0.7, 1)
	linie.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(linie)
	reihen = VBoxContainer.new()
	reihen.add_theme_constant_override("separation", 1)
	reihen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(reihen)

func _text(t: String, gr: int, col: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else hud.f_text)
	l.add_theme_font_size_override("font_size", Zier.gr(gr))   # nie unter der Untergrenze (Rechner 15 E, Handy 17 E)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# die Zeichen des Questbuchs (hud.Q_ZEICHEN), hier in hellem Gold auf dunklem Grund
static var _bilder := {}
static func _bild(id: String) -> Texture2D:
	if not _bilder.has(id):
		var inhalt := String(Hud.Q_ZEICHEN.get(id, Hud.Q_ZEICHEN.relikt)).replace("§", 'stroke="#efc775" stroke-width="2.4" fill="none" stroke-linecap="round" stroke-linejoin="round"')
		inhalt = inhalt.replace("#7a6a4a", "#b8a984").replace('fill="#e8b04a"', 'fill="#efc775"')
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 32 32">%s</svg>' % inhalt, 1.0)
		_bilder[id] = ImageTexture.create_from_image(img)
	return _bilder[id]

static func _sig(q: Dictionary) -> String:
	return "%s|%s|%s|%s" % [q.get("kurz", ""), q.done, q.text, q.get("lohn", "")]

# aus hud._quests: nur Geändertes neu schreiben; was sich geändert hat, leuchtet auf
func aktualisieren(quests: Array) -> void:
	var neu_ids: Array = []
	for q in quests:
		neu_ids.append(q.id)
	if neu_ids != ids:
		_neu_bauen(quests)
		return
	var offen := 0
	for q in quests:
		if not q.done:
			offen += 1
		var z: Dictionary = zeilen[q.id]
		var s := _sig(q)
		if s == z.sig:
			continue
		var war_fertig: bool = z.done
		_fuellen(z, q)
		_melden(z, q.done and not war_fertig)
	l_kopf.text = "AUFGABEN" + ("" if offen > 0 else " · ALLE ERLEDIGT")

func _neu_bauen(quests: Array) -> void:
	for c in reihen.get_children():
		reihen.remove_child(c)
		c.queue_free()
	zeilen.clear()
	ids.clear()
	l_kopf = _text("AUFGABEN", 9, DIM, hud.f_zier)
	l_kopf.visible = false   # nur unter der Maus
	reihen.add_child(l_kopf)
	for q in quests:
		var z := _zeile()
		reihen.add_child(z.box)
		zeilen[q.id] = z
		ids.append(q.id)
		_fuellen(z, q)
	aktualisieren(quests)   # Kopfzeile
	wach_t = maxf(wach_t, 3.0)

func _zeile() -> Dictionary:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Glanz hinter der Zeile (leuchtet bei einer Änderung auf)
	var glanz := ColorRect.new()
	glanz.color = Color(1.0, 0.78, 0.35, 0.0)
	glanz.visible = false   # unsichtbar auch für die Grafik: ein durchsichtiges Rechteck kostet sonst einen Zeichenaufruf
	glanz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(glanz)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(h)
	var ic := TextureRect.new()
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.custom_minimum_size = Vector2(13, 13)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var sp := VBoxContainer.new()
	sp.add_theme_constant_override("separation", 0)
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	var kz := HBoxContainer.new()
	kz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.add_child(kz)
	var titel := _text("", 12, GOLD)
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titel.clip_text = true
	titel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kz.add_child(titel)
	var kurz := _text("", 11, PARCH)
	kz.add_child(kurz)
	var bahn := ColorRect.new()
	bahn.color = Color(0.0, 0.0, 0.0, 0.45)
	bahn.custom_minimum_size = Vector2(0, 2)
	bahn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var voll := ColorRect.new()
	voll.color = Color(GOLD, 0.85)
	voll.anchor_bottom = 1.0
	voll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bahn.add_child(voll)
	sp.add_child(bahn)
	var lohn := _text("", 11, FLAMME)
	lohn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lohn.custom_minimum_size = Vector2(BREITE - 22.0, 0)
	sp.add_child(lohn)
	var satz := _text("", 12, PARCH)
	satz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	satz.custom_minimum_size = Vector2(BREITE - 22.0, 0)
	satz.visible = false
	sp.add_child(satz)
	return {"box": box, "ic": ic, "titel": titel, "kurz": kurz, "satz": satz, "lohn": lohn, "glanz": glanz,
		"bahn": bahn, "voll": voll, "sig": "", "done": false, "satz_t": 0.0}

func _fuellen(z: Dictionary, q: Dictionary) -> void:
	z.sig = _sig(q)
	z.done = q.done
	var kurz: String = q.get("kurz", "")
	z.ic.texture = _bild("erledigt" if q.done else q.id)
	z.ic.modulate = Color(1, 1, 1, 0.8) if q.done else Color.WHITE
	z.titel.text = q.titel
	z.titel.add_theme_color_override("font_color", DIM if q.done else GOLD)
	z.kurz.text = "" if q.done else kurz
	var an: float = hud._anteil(kurz) if not q.done else -1.0
	z.bahn.visible = an >= 0.0
	z.voll.anchor_right = maxf(0.0, an)
	z.satz.text = q.text
	var lohn: String = q.get("lohn", "")
	z.lohn.text = lohn
	z.lohn.visible = false   # erscheint mit dem Satz (_process)

# eine Zeile hat sich geändert: Liste wach, Zeile leuchtet, Satz steht kurz da; erledigt: der Haken springt
func _melden(z: Dictionary, erledigt: bool) -> void:
	wach_t = WACH_ZEIT
	z.satz_t = WACH_ZEIT
	var tw: Tween = z.glanz.create_tween()
	z.glanz.color.a = 0.42
	z.glanz.visible = true
	tw.tween_property(z.glanz, "color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(Callable(z.glanz, "hide"))
	if erledigt:
		var ic: TextureRect = z.ic
		ic.pivot_offset = Vector2(6.5, 6.5)
		ic.scale = Vector2(2.0, 2.0)
		ic.modulate = Color(2.0, 1.7, 0.9)
		var t2 := ic.create_tween()
		t2.tween_property(ic, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t2.parallel().tween_property(ic, "modulate", Color(1, 1, 1, 0.8), 1.4)
		Sfx.spiele(self, "legendary", -12.0)

func _process(delta: float) -> void:
	wach_t = maxf(0.0, wach_t - delta)
	tipp_t = maxf(0.0, tipp_t - delta)
	var ueber := false
	if not hud.game.touch:
		ueber = get_global_rect().has_point(get_global_mouse_position())
	var alle := ueber or tipp_t > 0.0
	var ziel := 1.0 if (alle or wach_t > 0.0) else RUHE
	deck = move_toward(deck, ziel, delta * (4.0 if ziel > deck else 0.8))
	modulate.a = deck
	for id in zeilen:
		var z: Dictionary = zeilen[id]
		z.satz_t = maxf(0.0, float(z.satz_t) - delta)
		# Sätze: bei Maus darüber alle (am Handy nur die offenen), sonst nur der eben geänderte
		var zeigen: bool = z.satz.text != "" and ((alle and not z.done) or z.satz_t > 0.0)
		if z.satz.visible != zeigen:
			z.satz.visible = zeigen
		# der Lohn gehört zum Satz: in Ruhe nicht, beim Aufleuchten und unter der Maus schon
		var lohn_zeigen: bool = z.lohn.text != "" and not z.done and (alle or z.satz_t > 0.0)
		if z.lohn.visible != lohn_zeigen:
			z.lohn.visible = lohn_zeigen
	if l_kopf and l_kopf.visible != alle:
		l_kopf.visible = alle

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and ev.pressed and get_global_rect().has_point(ev.position):
		tipp_t = 6.0
