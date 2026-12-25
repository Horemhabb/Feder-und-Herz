class_name Meldung
extends Node
# Meldetaste (4.3): F9 (oder im Menü „Fehler melden“) hält einen Fehler fest, ohne dass man beschreiben muss, wo man
# ist. Es entstehen ein Bildschirmfoto und eine kleine Textdatei mit Fassung, Stunde, Klasse, Stufe, Ort, Leben,
# Gegnern in der Nähe, Hüter, Zeit, Bildschirm und Plattform; dazu optional ein Satz „Was ist falsch?“.
#   PC:  user://meldungen/meldung_<Zeit>.png und .txt; das Fenster zeigt den echten Ordner und öffnet ihn.
#   Web: der Browser hat keinen sichtbaren Ordner, darum werden beide Dateien heruntergeladen.
# Das Spiel steht, solange das Fenster offen ist. Das Foto entsteht, bevor das Fenster erscheint.
# Einhängen: Meldung.einhaengen(self) in main.gd; Menü und Taste rufen Meldung.oeffnen(game).
# (Das Protokoll liegt seit dieser Fassung auf F10, F9 gehört der Meldung.)

const ORDNER := "user://meldungen"
const NAEHE := 25.0      # Gegner in diesem Umkreis (Meter) zählen als „in der Nähe“

var game: Node
var ebene: CanvasLayer
var eingabe: LineEdit
var bild: Image
var text := ""
var stempel := ""
var war_pausiert := false
var offen := false
var zuletzt := {}        # Ergebnis der letzten Meldung (Dateiname, Ordner, ob ein Foto dabei war)

static func einhaengen(parent: Node) -> void:
	var m := Meldung.new()
	m.name = "Meldung"
	m.game = parent
	parent.add_child(m)

static func oeffnen(parent: Node) -> void:
	var m: Node = parent.get_node_or_null("Meldung")
	if m:
		m.starten()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if ev.keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		var gr = game.get("gruft") if game else null
		if not offen and not (gr != null and gr.wechsel):   # nicht in der Blende zur Gruft: sie ließe das Spiel weiterlaufen
			starten()
	elif ev.keycode == KEY_ESCAPE and offen:
		get_viewport().set_input_as_handled()
		schliessen()

# Bildschirmfoto; im Lauf ohne Bildschirm (Prüfung beim Bauen) gibt es keins
func foto() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var img: Image = get_viewport().get_texture().get_image()
	return img if img != null and not img.is_empty() else null

static func zeitstempel() -> String:
	return Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")

# Der Text der Meldung. „g“ ist main.gd (untypisiert); fehlt etwas, steht „?“.
static func bericht(g: Node, notiz := "") -> String:
	var z: PackedStringArray = []
	z.append("Meldung vom " + Time.get_datetime_string_from_system(false, true))
	if notiz.strip_edges() != "":
		z.append("Was ist falsch: " + notiz.strip_edges())
	z.append(Spiel.fassung_txt())
	z.append("Stunde: %s (laufende Nummer %d)" % [Stunden.hour_txt(Spiel.fall), Spiel.fall])
	z.append("Klasse: %s, Stufe %d" % [Spiel.CLS[Spiel.cls].name if Spiel.CLS.has(Spiel.cls) else Spiel.cls, Spiel.lvl])
	var h = g.get("hero") if g else null
	if h != null and is_instance_valid(h):
		var p: Vector3 = h.global_position
		z.append("Position: x %.1f, y %.1f, z %.1f" % [p.x, p.y, p.z])
		z.append("Leben: %d von %d%s" % [roundi(h.hp), roundi(h.max_hp), " (tot)" if h.dead else ""])
		var nah := 0
		var alle := 0
		for f in g.get("foes"):
			if is_instance_valid(f) and f.state != Foe.St.DEAD:
				alle += 1
				if f.global_position.distance_to(p) <= NAEHE:
					nah += 1
		z.append("Lebende Gegner: %d im Umkreis von %d m, %d insgesamt" % [nah, int(NAEHE), alle])
	else:
		z.append("Position, Leben, Gegner: ? (noch keine Figur)")
	var b = g.get("boss") if g else null
	var wach: bool = g != null and bool(g.get("boss_awake")) and b != null and is_instance_valid(b) and b.state != Foe.St.DEAD
	z.append("Hüter wach: " + ("ja" if wach else "nein"))
	var gr := Vector2i(DisplayServer.window_get_size())
	z.append("Bildschirm: %d x %d" % [gr.x, gr.y])
	z.append("Plattform: " + ("Web (Browser)" if OS.has_feature("web") else "PC (%s)" % OS.get_name()))
	if Protokoll.zeilen.size() > 0:
		z.append("")
		z.append("Letzte Zeilen des Protokolls:")
		z.append("\n".join(Protokoll.zeilen.slice(maxi(0, Protokoll.zeilen.size() - 30))))
	return "\n".join(z) + "\n"

# Speichern (PC) oder zum Herunterladen anbieten (Web)
func erzeugen(notiz := "") -> Dictionary:
	text = bericht(game, notiz)
	var r := {"name": "meldung_" + stempel, "foto": bild != null, "pfad": "", "web": OS.has_feature("web")}
	if r["web"]:
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), r["name"] + ".txt", "text/plain")
		if bild:
			JavaScriptBridge.download_buffer(bild.save_png_to_buffer(), r["name"] + ".png", "image/png")
	else:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORDNER))
		var f := FileAccess.open("%s/%s.txt" % [ORDNER, r["name"]], FileAccess.WRITE)
		if f:
			f.store_string(text)
			f.close()
		if bild:
			bild.save_png("%s/%s.png" % [ORDNER, r["name"]])
		r["pfad"] = ProjectSettings.globalize_path(ORDNER)
	zuletzt = r
	return r

func starten() -> void:
	if offen:
		return
	bild = foto()
	stempel = zeitstempel()
	text = bericht(game)
	offen = true
	war_pausiert = get_tree().paused
	get_tree().paused = true
	var v := _tafel("FEHLER MELDEN", 520.0)
	v.add_child(_text("Was ist falsch? (darf auch leer bleiben)", 16))
	eingabe = LineEdit.new()
	eingabe.placeholder_text = "z. B. Gegner steckt in der Wand"
	eingabe.custom_minimum_size = Vector2(0, 40)
	eingabe.add_theme_font_size_override("font_size", 16)
	eingabe.text_submitted.connect(func(_t): _speichern())
	v.add_child(eingabe)
	var knoepfe := HBoxContainer.new()
	knoepfe.add_theme_constant_override("separation", 10)
	var k1 := Zier.knopf("Speichern", "haupt", _speichern)
	var k2 := Zier.knopf("Abbrechen", "zweit", schliessen)
	k1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	knoepfe.add_child(k1)
	knoepfe.add_child(k2)
	v.add_child(knoepfe)
	eingabe.grab_focus.call_deferred()

func schliessen() -> void:
	if not offen:
		return
	offen = false
	if ebene:
		ebene.queue_free()
		ebene = null
	get_tree().paused = war_pausiert

# Ebene mit abgedunkeltem Grund und einer Tafel; gibt die Spalte zurück, in die der Inhalt kommt
func _tafel(titel: String, breite: float) -> VBoxContainer:
	if ebene:
		ebene.hide()
		ebene.queue_free()
	ebene = CanvasLayer.new()
	ebene.layer = 120
	add_child(ebene)
	var dunkel := ColorRect.new()
	dunkel.color = Color(0, 0, 0, 0.55)
	dunkel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ebene.add_child(dunkel)
	var mitte := CenterContainer.new()
	mitte.set_anchors_preset(Control.PRESET_FULL_RECT)
	ebene.add_child(mitte)
	var tafel := PanelContainer.new()
	Zier.tafel(tafel, "klein", "", 18.0)
	tafel.custom_minimum_size = Vector2(minf(breite, get_viewport().get_visible_rect().size.x - 32.0), 0)
	mitte.add_child(tafel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	tafel.add_child(v)
	v.add_child(Zier.faehnchen(titel, 14))
	Zier.entfalten(tafel)
	return v

func _text(s: String, groesse := 16) -> Label:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", Zier.PERGAMENT)
	return l

func _speichern() -> void:
	var r := erzeugen(eingabe.text if eingabe else "")
	var v := _tafel("GEMELDET", 560.0)
	if r["web"]:
		v.add_child(_text("Foto und Text wurden heruntergeladen (%s.png und %s.txt). Schick sie mir bitte beide." % [r["name"], r["name"]]))
	else:
		var s := "Gespeichert in diesem Ordner:\n%s\n\nDateien: %s.png und %s.txt" % [r["pfad"], r["name"], r["name"]]
		if not r["foto"]:
			s += "\n(ohne Foto: dieser Lauf hat keinen Bildschirm)"
		v.add_child(_text(s, 15))
		v.add_child(Zier.knopf("Ordner öffnen", "zweit", func(): OS.shell_open(r["pfad"])))
	v.add_child(Zier.knopf("Weiterspielen", "haupt", schliessen))
