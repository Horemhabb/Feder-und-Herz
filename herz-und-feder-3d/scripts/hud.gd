class_name Hud extends CanvasLayer
# Anzeige: Stunde und Fortschritt oben links, Leben, Eidkraft und Fähigkeiten unten,
# dazu Tafel (Kapitel), Pfortenfenster und das Fenster nach einer Niederlage.
# Seit 4.3 kommt alles Zierwerk aus dem Gestaltungssystem (scripts/zier.gd): dunkle Tafeln mit Goldfassung für
# Spielanzeigen und Menüs, Papyrus für Schriftstücke, Knöpfe aus getriebenem Gold, Kartuschen, Zierleisten und Fähnchen.

const PARCH := Color("ece3cb")
const DIM := Color("a39c8e")
const GOLD := Color("e8b04a")
const TEAL := Color("8fe3e0")
const PANEL := Color(0.085, 0.075, 0.075, 0.95)
# Tinte auf Papyrus: Fenster sind beschriebene Blätter. Überschriften stehen in rotem Ocker (die Rubriken der Schreiber).
const INK := Color("2a1a0c")
const INK_DIM := Color("6b5236")
const RUBRIK := Color("8c2a14")
const INK_TEAL := Color("1f5c5a")

var game: Node
var root: Control
var l_track: Label
var orb_hp: Kugel
var orb_en: Kugel
var waage: Control          # Herzwaage: Feder links, Herz rechts
var quest_box: VBoxContainer
var aufgaben: Aufgaben       # Aufgabenliste oben links (4.3.5)
var erfahrung: Erfahrung     # Erfahrungsbalken über der Leiste (4.3.5)
var herzwaage: Herzwaage     # Herzwaage mit Wort und Erklärung (4.3.5)
var schrift_queue: Array = []   # Schriftzüge, die noch anstehen (Aufstieg, Licht des Re)
var schrift_jetzt: Schriftzug
var l_buff: Label
var f_zier: Font        # Alegreya Sans in Kapitälchen: Stempel, Rubriken, Knöpfe
var f_text: Font        # Alegreya: Fließtext
var f_fett: Font        # Almendra fett: Titel
var papier: Array = []      # Papyrus-Flächen: was darauf steht, wird mit Tinte geschrieben
var ink_dirty := false
var dialog_opts: Array = [] # Antworten im Gesprächsfenster (Tasten 1 bis 9)
var antwort_btns: Array = [] # dieselben Antworten als Knöpfe (Gamepad: Steuerkreuz wählt, A bestätigt)
var herz_alt := 999.0
var ann_queue: Array = []   # Ankündigungen, die noch anstehen
var ann_box: Control
var l_steuerung: Label         # Handy: der Satz zur Steuerung oben rechts
var knopfreihe: HBoxContainer   # Handy: Menü, Tasche, Fähigkeiten
var punkt_btn: Button       # Schild „Fähigkeitenpunkt frei“ über der Leiste (sechs Sekunden nach dem Aufstieg, unter der Maus)
var punkt_siegel: Control   # Klickfläche über dem Goldsiegel am Ende des Erfahrungsbalkens (gezeichnet in erfahrung.gd)
var punkt_ueber := false
var punkt_bis := 0          # bis zu diesem Augenblick (Millisekunden) steht das Schild
var punkte_alt := -1
var platte: PanelContainer  # Platte der Leiste unten, darauf die Plätze der Fähigkeiten
var leiste_schrift: Array = []   # [Beschriftung, Nenngröße]: Schrift der Leiste, bleibt auch verkleinert lesbar (leiste_skalieren)
var leisten_tipp: PanelContainer # kleine Tafel mit dem Namen einer Fähigkeit (langer Druck, frisch gelernt)
var druck_id := ""          # Fähigkeit, auf deren Platz gerade ein Finger liegt
var druck_ab := 0
const KUGEL := 124.0
const PLATZ := 76.0
const PLATZ_TOUCH := 84.0
const SCHILD_UEBER := 30.0
const OCKER := Color("d0553a")   # roter Ocker auf Dunkel: zu teuer, gesperrt
var skill_ui := {}
var boss_box: Control
var bar_boss: ProgressBar
var l_boss: Label
# Hüter-Leiste (4.1): Gestalt-Zeichen, Name, Beiname, Phasenmarken, Phase, Hinweis und Ansage starker Angriffe
var l_boss_bei: Label
var l_boss_phase: Label
var l_boss_status: Label
var l_ansage: Label
var ansage_tw: Tween
var boss_zeichen: Control
var boss_marken: Control
var boss_art := ""
var boss_ph: Array = []
var boss_bild: TextureRect      # Bildmarke des Hüters links in der Leiste (ui/hueter/…, fehlt die Datei: unsichtbar)
var boss_bild_rahmen: Control
var auftritt: Control           # großes Bild beim Erscheinen des Hüters
var auftritt_fuer := 0          # für welchen Hüter es schon kam (einmal je Hüter und Stunde, nicht nach jeder Niederlage)
# Champion-Schild (4.1): Name, Eigenschaften mit Zeichen und Farbe, Leben
var champ_box: PanelContainer
var champ_name: Label
var champ_reihe: HBoxContainer
var champ_bar: ProgressBar
var champ_f: Foe
var champ_t := 0.0
var l_banner: Label
var l_banner_small: Label
var banner_box: Control
var banner_band: PanelContainer   # Fähnchen hinter der kleinen Zeile des Banners
var l_fps: Label
var l_toast: Label
var overlay: Control       # was gerade über dem Spiel liegt (Tafel, Pforte, Niederlage)
var primary: Callable
var secondary: Callable
var primary_btn: Button
var banner_tw: Tween
var toast_tw: Tween
var meldung_unten := -258.0   # Unterkante der Meldung, vom unteren Bildrand; am Handy tiefer, dort steht sonst die Figur
var menu_open := false
var menue: Menue
var bag_open := false
var karte_open := false   # große Karte (3.4)
var tree_open := false
var chapter_note := ""     # Zusatzzeile auf der Tafel (z. B. Hinweis für das iPhone)
var toasts: VBoxContainer   # Fundmeldungen links oben (07-ui.js › toast)
var bar_xp: ProgressBar
var l_lvl: Label
var tasche_btn: Button
var tree_btn: Button
var l_quer: Label          # Hinweis, das Handy quer zu halten
var intro_fall := 1        # im Startbildschirm gewählte Stunde
var tap_frame := -1        # Bild, in dem zuletzt ein Fähigkeitenknopf ausgelöst wurde (Finger meldet sich doppelt)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pad_aktionen()
	Zier.beruehrung = game.touch   # Untergrenze der Schrift: am Handy 17 E, am Rechner 15 E (Zier.gr)
	Zier.am_pad = am_pad()
	_pad_gezeigt = Zier.am_pad
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_zier = Zier.schrift("zier")
	f_text = Zier.schrift("text")
	f_fett = Zier.schrift("fett")
	get_tree().node_added.connect(_on_node_added)
	# Vignette: der Bildrand dunkelt ab, der Blick bleibt bei der Figur
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vsh := Shader.new()
	vsh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 p = UV - 0.5;\n\tCOLOR = vec4(0.02, 0.015, 0.03, smoothstep(0.16, 0.72, dot(p, p) * 2.1) * 0.6);\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = vsh
	vig.material = vm
	root.add_child(vig)
	var th := Theme.new()
	th.default_font = f_text
	th.default_font_size = 18
	Zier.thema(th)   # Bildlaufleisten, Regler, Kästchen, Tooltips und schlichte Knöpfe im Stil des Spiels (4.3)
	root.theme = th
	add_child(root)
	# oben links: Stunde, Name und die Aufgaben (aufgaben.gd: knapp, halb durchsichtig, meldet sich bei Änderungen)
	aufgaben = Aufgaben.new()
	aufgaben.bauen(self, Stunden.case_no(Spiel.fall), game.hdef.name)
	root.add_child(aufgaben)
	quest_box = aufgaben.reihen
	# oben rechts über der kleinen Karte (4.7): statt einer blassen Zeile „Esc Menü · I Tasche …“ vier Kurzknöpfe mit
	# Tastenkappe; sie lassen sich anklicken, die Kappe zeigt am Gamepad dessen Taste
	if not game.touch:
		var kurz := HBoxContainer.new()
		kurz.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		kurz.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		kurz.position = Vector2(-16, 12)
		kurz.alignment = BoxContainer.ALIGNMENT_END
		kurz.add_theme_constant_override("separation", 6)
		kurz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for t in [["Tasche", "I", "↓", func(): game.toggle_bag()], ["Fähigkeiten", "K", "↑", func(): game.toggle_tree()],
				["Karte", "Tab", "Back", func(): game.toggle_karte()], ["Menü", "Esc", "Start", func(): game.toggle_menu()]]:
			var b := Button.new()
			b.text = "  %s  " % t[0]
			b.focus_mode = Control.FOCUS_NONE
			Zier.knopf_stil(b, "zweit", 15)
			b.custom_minimum_size = Vector2(0, 36)
			b.pressed.connect(t[3])
			var k := Zier.Kappe.new(t[1], t[2], Zier.gr(15))
			k.name = "Tastenkappe"
			b.add_child(k)
			for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				var sb: StyleBox = b.get_theme_stylebox(s).duplicate()
				sb.content_margin_left = sb.get_content_margin(SIDE_LEFT) + 34.0   # die Kappe sitzt links im Knopf
				b.add_theme_stylebox_override(s, sb)
			var legen := func():
				if is_instance_valid(k) and is_instance_valid(b):
					k.position = Vector2(10.0, roundf((b.size.y - k.size.y) / 2.0) - 1.0)
			b.resized.connect(legen)
			k.neu.connect(legen)
			kurz.add_child(b)
			if t[0] == "Tasche":
				tasche_btn = b
			if t[0] == "Fähigkeiten":
				tree_btn = b
		root.add_child(kurz)
	else:
		# nur, bis die ersten Kämpfe geschlagen sind (4.8.1, _steuerung_tick); nachzulesen im Menü › Steuerung
		var hint := _label("Finger halten: laufen · Gegner antippen: angreifen · Fähigkeiten unten antippen", 15, PARCH)
		l_steuerung = hint
		hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hint.position = Vector2(-560, 14)
		hint.custom_minimum_size = Vector2(540, 0)
		root.add_child(hint)
	if game.touch:
		# ohne Tastatur: Grafik, Ton und Bildrate als Knöpfe
		var row := HBoxContainer.new()
		knopfreihe = row
		row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		row.position = Vector2(-580, 38)
		row.custom_minimum_size = Vector2(560, 0)
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_theme_constant_override("separation", 6)
		# Grafik, Ton, Bildrate und Vollbild stehen seit 3.0 im Menü
		var knoepfe := [["Menü", func(): game.toggle_menu()], ["Tasche", func(): game.toggle_bag()], ["Fähigk.", func(): game.toggle_tree()]]
		for t in knoepfe:
			var b := Button.new()
			b.text = t[0]
			b.focus_mode = Control.FOCUS_NONE
			Zier.knopf_stil(b, "zweit", 17)
			b.custom_minimum_size = Vector2(96, 64)   # seit 4.7 fingergroß (vorher 92 × 42 E, kaum 27 Punkt hoch)
			b.pressed.connect(t[1])
			row.add_child(b)
			if t[0] == "Tasche":
				tasche_btn = b
			if t[0] == "Fähigk.":
				tree_btn = b
		root.add_child(row)
		l_quer = _label("Bitte das Gerät quer halten.", 30, PARCH)
		l_quer.set_anchors_preset(Control.PRESET_FULL_RECT)
		l_quer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_quer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l_quer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_quer.add_theme_stylebox_override("normal", _flat(Color(0.02, 0.02, 0.04, 0.96), 0))
		l_quer.z_index = 50
		l_quer.visible = false
		root.add_child(l_quer)
	l_fps = _label("", 12, GOLD)
	l_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_fps.position = Vector2(-260, 86 if game.touch else 56)
	l_fps.custom_minimum_size = Vector2(240, 0)
	l_fps.visible = false
	root.add_child(l_fps)
	_hueter_leiste()
	_champion_schild()
	# Banner in der Bildmitte oben
	banner_box = VBoxContainer.new()
	banner_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_box.position = Vector2(-360, 190)
	banner_box.custom_minimum_size = Vector2(720, 0)
	banner_box.modulate.a = 0.0
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_box)
	banner_box.add_theme_constant_override("separation", 4)
	banner_band = PanelContainer.new()
	banner_band.add_theme_stylebox_override("panel", Zier.stil("faehnchen"))
	banner_band.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	banner_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_box.add_child(banner_band)
	l_banner_small = _label("", 16, Zier.GOLD_HELL, "zier")
	l_banner_small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_band.add_child(l_banner_small)
	l_banner = _label("", 28, PARCH, "text")   # ganze Sätze: Textschrift statt Titelschrift
	l_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_banner.add_theme_constant_override("outline_size", 6)
	l_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	banner_box.add_child(l_banner)
	var bl := Zier.leiste(300.0, "raute", 14.0)
	bl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	banner_box.add_child(bl)
	toasts = VBoxContainer.new()
	toasts.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	toasts.position = Vector2(18, -330)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.custom_minimum_size = Vector2(330, 0)
	toasts.add_theme_constant_override("separation", 6)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)
	l_toast = _label("", 18, PARCH)
	l_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# feste Breite, bricht um und wächst nach oben (4.8.1): die Unterkante bleibt über der Leiste, nichts läuft aus dem Bild
	var mb := 300.0 if game.touch else 360.0
	if game.touch:
		meldung_unten = -200.0
	l_toast.offset_left = -mb
	l_toast.offset_right = mb
	l_toast.offset_top = meldung_unten
	l_toast.offset_bottom = meldung_unten
	l_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_toast.modulate.a = 0.0
	l_toast.add_theme_constant_override("outline_size", 6)
	l_toast.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.0, 0.9))
	root.add_child(l_toast)
	# unten: Lebenskugel, Fähigkeitenleiste mit Herzwaage und Erfahrung, Kraftkugel
	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-460, -196)
	bottom.custom_minimum_size = Vector2(920, 180)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 4)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN   # wächst nach oben, der untere Rand bleibt im Bild
	# der untere Rand 16 Punkte über dem Bildrand (4.5): „position“ setzte ihn bei Größe null auf −196, die Leiste
	# schwebte seit dem Erfahrungsbalken ein Fünftel des Bildes über dem Rand
	bottom.offset_bottom = -16.0
	root.add_child(bottom)
	leiste = bottom
	# seit 4.7: Kugeln 124 E, Leben in Karneol mit Glut; die Zahl in gleich breiten Ziffern
	orb_hp = Kugel.new()
	orb_hp.setup(Color("b3261e"), "Leben", Zier.schrift("zahl"), KUGEL, Color("ff6a3c"))
	orb_hp.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(orb_hp)
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_END
	mid.add_theme_constant_override("separation", 0)   # die Erfahrungsbahn liegt ohne Lücke auf der Platte
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(mid)
	# über der Platte: links die Segen, in der Mitte die Herzwaage, rechts das Schild der freien Punkte
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(top)
	l_lvl = _label("", 12, DIM)   # seit 4.3.5 steht die Stufe im Siegel des Erfahrungsbalkens
	l_lvl.visible = false
	top.add_child(l_lvl)
	l_buff = _label("", 15, TEAL)
	l_buff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_buff.size_flags_vertical = Control.SIZE_SHRINK_END
	l_buff.add_theme_constant_override("outline_size", 5)
	l_buff.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l_buff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_buff.custom_minimum_size = Vector2(150, 0)
	top.add_child(l_buff)
	leiste_schrift.append([l_buff, 15])
	herzwaage = Herzwaage.new()
	herzwaage.hud = self
	herzwaage.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(herzwaage)
	waage = herzwaage
	# freie Fähigkeitenpunkte (4.7): Das Goldsiegel mit der Zahl sitzt am rechten Ende des Erfahrungsbalkens und
	# bleibt, bis die Punkte vergeben sind. Das Schild mit dem Satz steht nur sechs Sekunden nach dem Aufstieg und
	# unter der Maus; beide öffnen den Baum.
	var pr := Control.new()
	pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pr.custom_minimum_size = Vector2(150, 0)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(pr)
	punkt_btn = Button.new()
	punkt_btn.text = _taste("  Fähigkeitenpunkt frei  [K]  ")   # die Taste wird zur Kappe (_kappe_an)
	punkt_btn.focus_mode = Control.FOCUS_NONE
	Zier.knopf_stil(punkt_btn, "zweit", 15)
	punkt_btn.custom_minimum_size = Vector2(0, 30)
	punkt_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	punkt_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	punkt_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	punkt_btn.offset_bottom = -4.0
	punkt_btn.offset_left = SCHILD_UEBER    # ragt rechts etwas über die Platte, in die Lücke über der Papyrusdolde:
	punkt_btn.offset_right = SCHILD_UEBER   # so bleibt links Platz für die Herzwaage
	punkt_btn.add_theme_color_override("font_color", Zier.GOLD_HELL)
	punkt_btn.visible = false
	punkt_btn.pressed.connect(func(): game.toggle_tree())
	pr.add_child(punkt_btn)
	leiste_schrift.append([punkt_btn, 15])
	erfahrung = Erfahrung.new()
	erfahrung.schrift = f_text
	erfahrung.schrift_fett = f_fett
	erfahrung.schrift_zahl = Zier.schrift("zahl")
	mid.add_child(erfahrung)
	punkt_siegel = Control.new()
	punkt_siegel.mouse_filter = Control.MOUSE_FILTER_STOP
	punkt_siegel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	punkt_siegel.size = Vector2(Erfahrung.PUNKT_R, Erfahrung.PUNKT_R) * 2.0 + Vector2(12, 12)
	punkt_siegel.visible = false
	punkt_siegel.mouse_entered.connect(func(): punkt_ueber = true)
	punkt_siegel.mouse_exited.connect(func(): punkt_ueber = false)
	punkt_siegel.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			if tap_frame != Engine.get_process_frames():
				tap_frame = Engine.get_process_frames()
				game.toggle_tree())
	erfahrung.add_child(punkt_siegel)
	var siegel_legen := func(): punkt_siegel.position = erfahrung.punkt_mitte() - punkt_siegel.size / 2.0
	erfahrung.resized.connect(siegel_legen)
	siegel_legen.call()
	# Platte aus dunklem Leder mit Goldkante, an den Enden Papyrusdolden, die zu den Kugeln weisen. Ihr Bild ragt
	# oben sechs Einheiten über ihre Fläche: so liegt die Goldkante genau unter der Erfahrungsbahn.
	platte = PanelContainer.new()
	var pst: StyleBoxTexture = Zier.stil("platte").duplicate()
	pst.expand_margin_top = 6.0
	pst.content_margin_top = 12.0
	platte.add_theme_stylebox_override("panel", pst)
	platte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(platte)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	platte.add_child(slots)
	for id in game.hero.ORDER:
		slots.add_child(_skill_box(id))
	var rc: Color = Spiel.CLS[Spiel.cls].rc
	orb_en = Kugel.new()
	orb_en.setup(rc, Spiel.CLS[Spiel.cls].res, Zier.schrift("zahl"), KUGEL)
	orb_en.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(orb_en)
	leiste_skalieren.call_deferred()
	bottom.resized.connect(leiste_skalieren)   # Drehpunkt mitführen, wenn die Leiste wächst (4.5)
	if game.touch:
		# Ausweichschritt für den Daumen, unten rechts
		var ab := Button.new()
		ab.text = "Ausweichen"
		ab.focus_mode = Control.FOCUS_NONE
		Zier.knopf_stil(ab, "zweit", 15)
		ab.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		ab.position = Vector2(-176, -234)   # über der Kraftkugel, nicht darauf (4.8.1)
		ab.custom_minimum_size = Vector2(132, 78)
		ab.pressed.connect(func(): game.hero.dodge())
		root.add_child(ab)

# Zeichen der Aufgaben (3.0): kleine goldene Symbole statt eines Punktes; erledigt wird zum Haken
const Q_ZEICHEN := {
	"hueter": '<path d="M16 3l11 5v8c0 7-5 11-11 13C10 27 5 23 5 16V8z" §/><circle cx="16" cy="14" r="3.5" §/>',
	"leute": '<circle cx="16" cy="9" r="4.5" §/><path d="M7 28c0-7 4-11 9-11s9 4 9 11" §/>',
	"relikt": '<path d="M16 3l3.6 8.4 9 .8-6.8 6 2 8.8L16 22.4 8.2 27l2-8.8-6.8-6 9-.8z" §/>',
	"feuer": '<path d="M16 3c1 5 7 8 7 15a7 7 0 0 1-14 0c0-4 2-6 3-9 1 2 2 3 3 3 1-2 0-5 1-9z" §/><path d="M7 28h18" §/>',
	"krug": '<path d="M11 5h10M12 5c0 4-5 6-5 13 0 6 4 9 9 9s9-3 9-9c0-7-5-9-5-13" §/><path d="M13 16c1-2 5-2 6 0 1 3-3 5-3 5s-4-2-3-5z" §/>',
	"namenlos": '<ellipse cx="16" cy="14" rx="7" ry="10" §/><path d="M8 28h16" §/><circle cx="16" cy="14" r="1.6" fill="#e8b04a"/>',
	"erledigt": '<circle cx="16" cy="16" r="12" stroke="#7a6a4a" stroke-width="2" fill="none"/><path d="M9.5 16.5l4.5 4.5 8.5-10" stroke="#7a6a4a" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
}
var q_bilder := {}

func _quest_bild(id: String) -> Texture2D:
	if not q_bilder.has(id):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 32 32">%s</svg>' % String(Q_ZEICHEN.get(id, Fundstuecke.ZEICHEN.get(id, Q_ZEICHEN.relikt))).replace("§", 'stroke="#5a3a12" stroke-width="2.2" fill="none" stroke-linecap="round" stroke-linejoin="round"')
		var img := Image.new()
		img.load_svg_from_string(svg, 1.0)
		q_bilder[id] = ImageTexture.create_from_image(img)
	return q_bilder[id]

# Fortschritt aus dem Kurztext: „2/5“ oder „40 %“ → 0 bis 1, sonst −1
func _anteil(kurz: String) -> float:
	if "/" in kurz:
		var t := kurz.split("/")
		return clampf(float(t[0]) / maxf(1.0, float(t[1])), 0.0, 1.0)
	if kurz.ends_with("%"):
		return clampf(float(kurz.trim_suffix("%")) / 100.0, 0.0, 1.0)
	return -1.0

# Questbuch oben links (3.0): je Aufgabe ein Zeichen, der Titel, rechts der Stand, darunter ein Fortschrittsbalken
# und ein Satz. Erledigtes schrumpft auf eine Zeile mit Haken.
func _quests() -> void:
	aufgaben.aktualisieren(game.orte.quests)
	var segen := []
	for id in game.orte.buffs:
		for g in Orte.GOETTER:
			if g.id == id:
				segen.append("%s %d s" % [g.name, int(game.orte.buffs[id])])
	if Spiel.segen.has("re"):
		segen.append("Glut des Re")   # Lohn der Feuerschalen (feuerlohn.gd), bis zum Ende der Stunde
	l_buff.text = "Segen: " + ", ".join(segen) if not segen.is_empty() else ""

# Symbole aus ui/symbole/ tragen einen eigenen Goldrahmen: nur das Innere zeigen (wie im Fähigkeitenbaum)
func _ohne_rahmen(t: Texture2D) -> Texture2D:
	if t == null or not Baum.BaumBild.rahmen_ab(t):
		return t
	var a := AtlasTexture.new()
	a.atlas = t
	var r := Baum.BaumBild.RAHMEN_RAND * 0.8
	a.region = Rect2(t.get_size() * r, t.get_size() * (1.0 - 2.0 * r))
	return a

# Abklingzeit als gezeichneter Bogen: der noch fehlende Teil liegt als dunkler Fächer über dem Zeichen,
# an seiner Kante läuft ein goldener Bogen im Uhrzeigersinn
# seit 4.7 steht darin die Restzeit in Sekunden, sobald mehr als eine Sekunde bleibt
class Abklang extends Control:
	var wert := 0.0:
		set(v):
			if absf(v - wert) > 0.004 or (v <= 0.0) != (wert <= 0.0):
				wert = v
				queue_redraw()
	var sek := 0:
		set(v):
			if v != sek:
				sek = v
				queue_redraw()
	var gr := 22:
		set(v):
			if v != gr:
				gr = v
				queue_redraw()

	func _draw() -> void:
		if wert <= 0.0:
			return
		_bogen()
		if sek > 0:
			var f := Zier.schrift("zahl")
			var s := str(sek)
			var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
			var p := Vector2((size.x - tw.x) / 2.0, size.y / 2.0 + (f.get_ascent(gr) - f.get_descent(gr)) / 2.0 - gr * 0.04)
			draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 6, Color(0, 0, 0, 0.9))
			draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Color("f6dc9a"))

	func _bogen() -> void:
		var m := size / 2.0
		var r := size.x * 0.72
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.28))
		var a0 := -PI / 2.0 + TAU * (1.0 - wert)
		var pts := PackedVector2Array([m])
		var n := maxi(3, int(40 * wert))
		for i in n + 1:
			var a := a0 + TAU * wert * float(i) / float(n)
			var q := m + Vector2(cos(a), sin(a)) * r
			pts.append(Vector2(clampf(q.x, 0.0, size.x), clampf(q.y, 0.0, size.y)))
		draw_colored_polygon(pts, Color(0.02, 0.015, 0.02, 0.5))
		draw_arc(m, size.x * 0.43, a0, -PI / 2.0 + TAU, maxi(4, int(48 * wert)), Color(1.0, 0.82, 0.42, 0.95), 3.0, true)
		draw_circle(m + Vector2(cos(a0), sin(a0)) * size.x * 0.43, 3.5, Color(1.0, 0.92, 0.65))

# Fassung eines Platzes der Leiste und was über dem Zeichen liegt (4.7).
#   stand ""         gelernt: nur die Fassung mit dem Ring in der Farbe der Klasse
#   stand "lernbar"  Stufe erreicht, Weg im Baum da, ein Punkt frei: der Rand atmet in Laternenlicht, in der Mitte ein
#                    goldenes „+“ (anklicken, antippen oder die Taste des Platzes öffnet den Baum bei diesem Knoten)
#   sonst            gesperrt ("stufe", "weg", "punkt"): ein Tonsiegel an der Schnur. Gemalt aus
#                    ui/zier/gemalt/siegel.webp, sobald die Datei da ist; bis dahin gezeichnet.
# Nur der lernbare Platz zeichnet laufend neu (zwanzigmal je Sekunde), alle anderen stehen still.
class Platz extends Control:
	const LICHT := Color("ffc96b")
	var ring := Color(0, 0, 0, 0)
	var siegel: Texture2D
	var stand := "":
		set(v):
			if v != stand:
				stand = v
				set_process(v == "lernbar")
				queue_redraw()
	var t := 0.0
	var _seit := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func _ready() -> void:
		set_process(stand == "lernbar")   # Godot schaltet _process beim Eintritt sonst wieder ein (Gegenprüfung T5)

	func _process(d: float) -> void:
		t += d
		_seit += d
		if _seit >= 0.05:
			_seit = 0.0
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var m := size / 2.0
		var a := 0.5 + 0.5 * sin(t * 2.6)
		if stand == "lernbar":
			draw_rect(r.grow(-5.0), Color(LICHT, 0.06 + 0.1 * a))
		Zier.platz_zeichnen(self, r, ring if stand == "" else Color(0, 0, 0, 0), true)
		if stand == "":
			return
		if stand == "lernbar":
			draw_rect(r.grow(-2.5), Color(LICHT, 0.5 + 0.5 * a), false, 3.0)
			draw_rect(r.grow(0.5 + 2.0 * a), Color(LICHT, 0.28 * a), false, 2.0)
			# goldenes Plus mit dunklem Rand
			var l := roundf(size.x * 0.17)
			var d := roundf(size.x * 0.045)
			for k in [[2.5, Color(0.03, 0.02, 0.02, 0.9)], [0.0, Color("f6dc9a").lerp(LICHT, a)]]:
				var g: float = k[0]
				draw_rect(Rect2(m - Vector2(l + g, d + g), Vector2(l + g, d + g) * 2.0), k[1])
				draw_rect(Rect2(m - Vector2(d + g, l + g), Vector2(d + g, l + g) * 2.0), k[1])
			return
		# Tonsiegel: etwas über der Mitte, darunter steht, was fehlt
		var sm := m + Vector2(0, -size.y * 0.1)
		var sr := size.x * 0.29
		if siegel:
			draw_texture_rect(siegel, Rect2(sm - Vector2(sr, sr), Vector2(sr, sr) * 2.0), false)
			return
		sr *= 0.86
		draw_line(Vector2(7.0, sm.y), Vector2(size.x - 7.0, sm.y), Color(0.06, 0.04, 0.03, 0.9), 4.0)
		draw_line(Vector2(7.0, sm.y), Vector2(size.x - 7.0, sm.y), Color("8a6a44"), 1.5)
		draw_circle(sm + Vector2(0, 2), sr + 1.5, Color(0, 0, 0, 0.6))
		draw_circle(sm, sr, Color("9a5a3c"))
		draw_arc(sm, sr - 1.5, 0.0, TAU, 28, Color("6a3624"), 2.0, true)
		draw_arc(sm, sr - 1.5, PI * 1.05, PI * 1.6, 10, Color("d09a72"), 2.0, true)
		draw_arc(sm, sr * 0.56, 0.0, TAU, 20, Color("6a3624"), 1.5, true)
		# eingedrücktes Zeichen: ein Riegel
		draw_line(sm + Vector2(-sr * 0.3, 0), sm + Vector2(sr * 0.3, 0), Color("5a2c1c"), 3.0)

static var _grau_mat: ShaderMaterial
static func _grau() -> ShaderMaterial:
	if _grau_mat == null:
		var sh := Shader.new()
		# gesperrt: Farbe auf 35 % (4.7), etwas dunkler
		sh.code = "shader_type canvas_item;\nvoid fragment(){vec4 c=texture(TEXTURE,UV)*COLOR;float g=dot(c.rgb,vec3(0.3,0.59,0.11));COLOR=vec4(mix(vec3(g),c.rgb,0.35)*0.85,c.a);}"
		_grau_mat = ShaderMaterial.new()
		_grau_mat.shader = sh
	return _grau_mat

# Beschriftung in einer der Rollen der Schrift (Zier.schrift). Ohne Angabe wählt die Größe und der Text:
#   Titel ab 22 E in Almendra fett, Stempel in Großbuchstaben („HINWEIS“) in der Etikettschrift, alles andere Text.
#   rolle "zahl": Werte und Zähler (gleich breite Ziffern), "zier", "text", "kursiv", "stark", "fett" ausdrücklich.
# Die Größe gilt so, wie sie dasteht (bis 4.6.5 kamen zwei oder drei Einheiten dazu, weil Almendra schmal lief; die
# neuen Schriften brauchen das nicht), aber nie unter der Untergrenze (Zier.gr).
func _label(t: String, size: int, col: Color, rolle := "") -> Label:
	var l := Label.new()
	l.text = t
	if rolle == "":
		var stempel: bool = t.length() > 2 and t == t.to_upper() and t != t.to_lower()
		rolle = "fett" if size >= 22 else ("zier" if stempel else "text")
	l.add_theme_font_override("font", Zier.schrift(rolle))
	l.add_theme_font_size_override("font_size", Zier.gr(size))
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Papyrusblatt als Fläche: gekreuzte Fasern, ausgefranster dunkler Rand (ui/papyrus.webp, erzeugt mit tools/papyrus.py)
func _papyrus(margin := 26) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = Zier.papyrus_tex()
	sb.set_texture_margin_all(40)
	sb.set_content_margin_all(margin)
	return sb

func _on_node_added(n: Node) -> void:
	if n is Button and (n as Button).text.contains("[") and root != null and root.is_ancestor_of(n):
		_kappe_an(n)   # „[E]“ im Text wird zur Tastenkappe (siehe _taste)
	if n is Control and not papier.is_empty() and not ink_dirty:
		ink_dirty = true
		_ink_all.call_deferred()

# Alles, was auf Papyrus steht, bekommt Tinte: helle Schrift wird dunkelbraun, Gold wird zur roten Rubrik.
# Dunkle Einlagen (Felder für Gegenstände) behalten ihre helle Schrift.
func _ink_all() -> void:
	ink_dirty = false
	papier = papier.filter(func(p): return is_instance_valid(p))
	for p in papier:
		_ink_walk(p, p)

func _ink_color(c: Color) -> Color:
	for pair in [[PARCH, INK], [DIM, INK_DIM], [GOLD, RUBRIK], [TEAL, INK_TEAL]]:
		var k: Color = pair[0]
		if absf(c.r - k.r) + absf(c.g - k.g) + absf(c.b - k.b) < 0.02:
			return Color(pair[1], maxf(c.a, 0.75))
	if c.get_luminance() > 0.5:
		# unbekannte helle Farbe (Seltenheit eines Gegenstands): dunkler und satter, damit sie auf Papyrus lesbar ist
		return Color.from_hsv(c.h, minf(1.0, c.s * 1.3 + 0.25), c.v * 0.4, maxf(c.a, 0.8))
	return c

func _ink_walk(n: Node, blatt: Node) -> void:
	if n != blatt and n.has_meta("dunkel"):
		return   # dunkle Einlage im Stil des Spiels (Zier): bleibt, wie sie ist
	if n != blatt and (n is PanelContainer or n is Panel):
		var sb: StyleBox = n.get_theme_stylebox("panel")
		if sb is StyleBoxFlat and sb.bg_color.a > 0.5 and sb.bg_color.get_luminance() < 0.35:
			return   # dunkle Einlage: bleibt, wie sie ist
	if n is Button:
		var nb: StyleBox = n.get_theme_stylebox("normal")
		if nb is StyleBoxFlat and nb.bg_color.a > 0.5 and nb.bg_color.get_luminance() < 0.35:
			return
		var hb: StyleBox = n.get_theme_stylebox("hover")
		if hb is StyleBoxFlat and hb.bg_color.a < 0.1 and hb.bg_color.get_luminance() > 0.9:
			n.add_theme_stylebox_override("hover", _flat(Color(0.35, 0.2, 0.08, 0.14), 8, INK_DIM, 1))
	if n is Control:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
			if n.has_theme_color_override(key):
				var c: Color = n.get_theme_color(key)
				var m := _ink_color(c)
				if m != c:
					n.add_theme_color_override(key, m)
		if n is Label and n.has_theme_constant_override("outline_size"):
			n.add_theme_constant_override("outline_size", 0)
	for ch in n.get_children():
		_ink_walk(ch, blatt)

func _flat(col: Color, radius := 6, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	if game.touch:
		# auf iPhone und iPad haben geglättete runde Ecken in manchen Fällen den Grafikkontext gekostet (Godot-Fehler 105945)
		s.anti_aliasing = false
		s.corner_detail = 1
	return s

func _bar(col: Color, h: int, gefasst := false) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.custom_minimum_size = Vector2(0, h)
	var bg := _flat(Color(0.03, 0.025, 0.03, 0.9), 3 if gefasst else 4, Color("b08840") if gefasst else Color("5c4a2e"), 1)
	if gefasst:
		bg.set_expand_margin_all(2)
		bg.border_color = Color("c9a04a")
		bg.shadow_color = Color(0, 0, 0, 0.6)
		bg.shadow_size = 3
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", _fuellung(col) if gefasst else _flat(col, 4))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

# Füllung eines Balkens: satte Farbe, oben ein heller Rand wie Licht auf Glas
func _fuellung(col: Color) -> StyleBoxFlat:
	var f := _flat(col, 2)
	f.border_color = col.lightened(0.45)
	f.border_width_top = 2
	f.border_width_bottom = 1
	f.border_color = col.lightened(0.4)
	return f

# Platz einer Fähigkeit in der Leiste (seit 4.7 ohne Namenszeile: 76 E, am Handy 84 E). Oben links die Taste als Kappe
# (am Gamepad dessen Taste, am Handy keine), unten rechts die Kosten, in der Abklingzeit die Restsekunden. Der Name
# steht im Tooltip unter der Maus, nach langem Druck mit dem Finger und fünf Sekunden nach dem Erlernen (leisten_name).
const PAD_PLATZ := ["X", "Y", "LB", "RB", "RT", "LT"]

func _skill_box(id: String) -> Control:
	var S: Dictionary = game.hero.SK[id]
	var slot: int = game.hero.ORDER.find(id)
	var g: float = PLATZ_TOUCH if game.touch else PLATZ
	var p := Panel.new()
	p.custom_minimum_size = Vector2(g, g)
	p.add_theme_stylebox_override("panel", Zier.stil("platz"))
	p.tooltip_text = "%s: %s" % [S.name, S.txt]
	p.gui_input.connect(func(ev):
		# langer Druck mit dem Finger zeigt den Namen (am Handy gibt es keinen Tooltip): _process_innen sieht nach
		if ev is InputEventScreenTouch:
			druck_id = id if ev.pressed else ""
			druck_ab = Time.get_ticks_msec()
		# Maus oder Finger. Ein zweiter Finger kommt nur als Berührung an (der erste hält die Figur in Bewegung),
		# der erste Finger meldet sich als beides: darum je Bild nur einmal auslösen.
		var tap: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
		if tap and not get_tree().paused and tap_frame != Engine.get_process_frames():
			tap_frame = Engine.get_process_frames()
			if not Spiel.gelernt(id):
				if skill_ui[id].stand == "lernbar":
					baum_mit(id)   # lernbar: der Baum geht auf, dieser Knoten ist gewählt
				else:
					game.nicht_gelernt(id)
				return
			# der Zeiger liegt auf dem Knopf, nicht auf einem Ziel: auf den nächsten Gegner zielen, sonst nach vorn
			var near: Foe = game.foe_near(game.hero.global_position, 20.8)
			game.hero.aim = near.global_position if near else game.hero.global_position + game.hero.forward() * 8.8
			game.hero.auto_aim = true
			game.hero.cast(id))
	# das Zeichen füllt den Platz: goldene Hieroglyphe auf der Steintafel der Klasse (scripts/glyphen.gd); trägt es
	# einen eigenen Goldrahmen (ui/symbole/), wird der abgeschnitten, die Fassung des Platzes liegt darüber
	var ic := TextureRect.new()
	ic.texture = _ohne_rahmen(Klassen.icon(id, 160))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.position = Vector2(5, 5)
	ic.size = Vector2(g - 10.0, g - 10.0)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ic)
	var cdr := Abklang.new()
	cdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cdr.position = Vector2(5, 5)
	cdr.size = Vector2(g - 10.0, g - 10.0)
	p.add_child(cdr)
	# Fassung über dem Zeichen, innen ein feiner Ring in der Farbe der Klasse; gesperrt das Siegel, lernbar das Plus
	var fassung := Platz.new()
	fassung.size = Vector2(g, g)
	fassung.ring = Color(Spiel.CLS[Spiel.cls].get("col", GOLD), 0.55)
	fassung.siegel = Zier.tex("siegel")
	p.add_child(fassung)
	# Taste als Kappe oben links
	var keys: Array = Klassen.keys()
	var k := Zier.Kappe.new(str(keys[slot]) if slot < keys.size() else "", str(PAD_PLATZ[slot]) if slot < PAD_PLATZ.size() else "", Zier.gr(17))
	k.position = Vector2(3, 3)
	p.add_child(k)
	# Kosten unten rechts, in der aufgehellten Farbe der Kraft (zu teuer: roter Ocker)
	var kfarbe: Color = (Spiel.CLS[Spiel.cls].rc as Color).lerp(Color.WHITE, 0.72)
	var c := _label(str(int(S.cost)) if S.cost > 0 else "", 17, kfarbe, "zahl")
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_left = -8.0
	c.offset_right = -8.0
	c.offset_top = -3.0
	c.offset_bottom = -3.0
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.add_theme_constant_override("outline_size", 6)
	c.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	p.add_child(c)
	leiste_schrift.append([c, 17])
	# noch nicht gelernt: unter dem Siegel steht, was fehlt („St. 2“)
	var lock := _label("", 15, PARCH)
	lock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lock.offset_left = -6.0
	lock.offset_right = 6.0
	lock.offset_top = -2.0
	lock.offset_bottom = -2.0
	lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock.add_theme_constant_override("outline_size", 6)
	lock.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	p.add_child(lock)
	leiste_schrift.append([lock, 15])
	skill_ui[id] = {"panel": p, "cd": cdr, "sub": c, "key": k, "icon": ic, "lock": lock, "platz": fassung, "stand": "?", "name": str(S.name),
		"kfarbe": kfarbe, "need": Klassen.unlock_lvl(Spiel.cls, id)}
	return p

# den Fähigkeitenbaum öffnen, der Knoten dieser Fähigkeit ist gewählt (lernbarer Platz der Leiste)
func baum_mit(id: String) -> bool:
	if not game.fenster_frei() or not game.started or game.hero.dead:
		return false
	game.sfx.play("ui")
	get_tree().paused = true
	show_tree("s:" + id)
	return true

# Fläche eines Teils der Oberfläche auf dem Bild, auch wenn er verkleinert ist (die Leiste unten)
func _bild_rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)

# kleine Tafel über dem Platz mit dem Namen der Fähigkeit: fünf Sekunden nach dem Erlernen („GELERNT“), nach langem
# Druck mit dem Finger auch mit ihrer Beschreibung
func leisten_name(ids: Array, gelernt := true, secs := 5.0) -> void:
	if ids.is_empty():
		return
	if leisten_tipp != null and is_instance_valid(leisten_tipp):
		leisten_tipp.queue_free()
	var p := PanelContainer.new()
	var st: StyleBox = Zier.stil("klein", 8.0).duplicate()
	st.content_margin_left = 14
	st.content_margin_right = 14
	p.add_theme_stylebox_override("panel", st)
	p.set_meta("dunkel", true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 20
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var namen: Array = []
	for id in ids:
		namen.append(str(game.hero.SK[id].name))
	if gelernt:
		var kopf := _label("GELERNT", 15, GOLD, "zier")
		kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(kopf)
	var nl := _label(" · ".join(namen), 18, Zier.GOLD_HELL, "stark")
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nl)
	if not gelernt and ids.size() == 1:
		var tl := _para(str(game.hero.SK[ids[0]].txt), 16, PARCH, true)
		tl.custom_minimum_size.x = 320.0
		v.add_child(tl)
	root.add_child(p)
	leisten_tipp = p
	# über den Plätzen, mittig über dem ersten und letzten genannten; bleibt im Bild
	var r := _bild_rect(skill_ui[ids[0]].panel).merge(_bild_rect(skill_ui[ids[-1]].panel))
	var ts := p.get_combined_minimum_size()
	p.size = ts
	p.position = Vector2(clampf(r.get_center().x - ts.x / 2.0, 8.0, root.size.x - ts.x - 8.0), maxf(8.0, r.position.y - ts.y - 8.0))
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(secs)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

# Ankündigung in der Bildmitte oben: neue Fähigkeit, Stufenaufstieg, freier Punkt. Mehrere stehen nacheinander an.
# bild: Pfad eines breiten Bildes (Akttafel, ui/akte/…): dann steht der Text hell auf dem abgedunkelten Bild statt auf Papyrus
func announce(icon: Texture2D, stamp: String, title: String, text: String, secs := 6.0, bild := "") -> void:
	ann_queue.append([icon, stamp, title, text, secs, bild])
	if ann_box == null:
		_announce_next()

func _announce_next() -> void:
	if ann_queue.is_empty():
		ann_box = null
		return
	var a: Array = ann_queue.pop_front()
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.z_index = 3   # über Erfahrungsbalken (1) und Wort der Waage (2), die am Handy hineinragen (Gegenprüfung T3)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if a[5] != "":
		# Akttafel mit Bild: Bild, darüber ein Schleier, darüber der Text mit Rand; der Goldrahmen liegt obenauf
		p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		# auf dem Handy ist die Oberfläche größer: dort ohne freien Bildstreifen, sonst reicht die Tafel bis an die Leiste
		p.custom_minimum_size = Vector2(640, 0 if game.touch else 230)
		p.position = Vector2(-320, 262)
		_hintergrund(p, a[5], 0.35, 0.9, true)
		var mc := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			mc.add_theme_constant_override("margin_" + side, 24)
		mc.add_theme_constant_override("margin_top", 24 if game.touch else 64)   # oben bleibt das Bild frei
		mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mc.add_child(h)
		p.add_child(mc)
		var rand := Panel.new()
		rand.add_theme_stylebox_override("panel", Zier.rahmen_stil())
		rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(rand)
	else:
		# dunkle Tafel mit Goldfassung und Flügelsonne: eine Nachricht des Spiels, kein Schriftstück
		Zier.tafel(p, "dunkel", "sonne", 26.0)
		p.custom_minimum_size = Vector2(600, 0)
		p.position = Vector2(-300, 272)   # unter dem Banner der Stunde, mitten im Blick
		p.add_child(h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.0
	if a[0]:
		h.add_child(_zeichen_platz(_ohne_rahmen(a[0]), 92.0))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(_label(a[1], 15, GOLD, "zier"))
	v.add_child(_label(a[2], 26, Zier.GOLD_HELL if a[5] == "" else PARCH))
	if a[5] == "":
		var zl := Zier.leiste(220.0, "raute", 12.0)
		zl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(zl)
	var t := _para(a[3], 18, PARCH)
	v.add_child(t)
	if a[5] != "":
		for l in v.get_children():
			l.add_theme_constant_override("outline_size", 4)
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	root.add_child(p)
	ann_box = p
	p.pivot_offset = Vector2(p.custom_minimum_size.x / 2.0, 60)
	p.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(p, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(a[4])
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func():
		if is_instance_valid(p):   # kann schon fort sein (Spieltest räumt sie weg)
			p.queue_free()
		_announce_next())

# ---------------------------------------------------------------- Schriftzüge (4.3.5)
# Großes Wort ohne Kasten über der Bildmitte (schriftzug.gd); mehrere stehen nacheinander an.
# funke_zu: Stelle der Oberfläche, zu der am Ende ein Funke fliegt (null: keiner)
func schriftzug(stempel: String, text: String, unter: Array, licht := Color(1.0, 0.8, 0.4), dauer := 2.2, funke_zu: Control = null) -> void:
	schrift_queue.append([stempel, text, unter, licht, dauer, funke_zu])
	if schrift_jetzt == null:
		_schriftzug_naechster()

func _schriftzug_naechster() -> void:
	schrift_jetzt = null
	if schrift_queue.is_empty():
		return
	var a: Array = schrift_queue.pop_front()
	var z := Schriftzug.new()
	z.licht = a[3]
	z.dauer = a[4]
	z.bauen(self, a[0], a[1], a[2])
	var ziel: Control = a[5]
	if ziel != null and is_instance_valid(ziel) and ziel.is_visible_in_tree():
		z.ziel_funke = ziel.get_global_rect().get_center()
	root.add_child(z)
	schrift_jetzt = z
	if banner_tw:   # der Schriftzug steht dort, wo das Banner stünde: das Banner tritt zurück
		banner_tw.kill()
	create_tween().tween_property(banner_box, "modulate:a", 0.0, 0.2)
	z.fertig.connect(_schriftzug_naechster)
	z.starten()

# Stufenaufstieg (Befund A2): nur ein Schriftzug, kein Fenster. Was jetzt lernbar ist, steht als eine Zeile darunter;
# der Funke fliegt zum Schild „Fähigkeitenpunkt frei“, das bleibt, bis die Punkte vergeben sind.
func aufstieg(lvl: int, neu: Array) -> void:
	var unter: Array = []
	if not neu.is_empty():
		var namen: Array = []
		for id in neu:
			namen.append(str(game.hero.SK[id].name))
		unter.append("Jetzt lernbar: " + ", ".join(namen))
	schriftzug("AUFSTIEG", "Stufe %d" % lvl, unter, Color(1.0, 0.82, 0.42), 1.8, punkt_siegel if punkt_siegel.visible or Spiel.tree_points() > 0 else erfahrung)
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_callback(func():
		erfahrung.siegel_blitz = 1.0   # der Funke kommt am Siegel an
		Zier.glanz(punkt_btn, 0.7))

# ein Zeichen (Fähigkeit, Gegenstand) in einem vertieften Platz mit Goldfassung; farbe: Ring der Seltenheit
func _zeichen_platz(t: Texture2D, groesse: float, farbe := Color(0, 0, 0, 0)) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(groesse, groesse)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var r := Rect2(Vector2.ZERO, c.size)
		Zier.platz_zeichnen(c, r)
		if t:
			c.draw_texture_rect(t, r.grow(-groesse * 0.1), false)
		Zier.platz_zeichnen(c, r, farbe, true))
	return c

func _process(_d: float) -> void:
	var _u := Time.get_ticks_usec()
	_process_innen(_d)
	Protokoll.zeit("oberfläche", _u)

func _process_innen(_d: float) -> void:
	# Gerät gewechselt (Tastatur und Maus, Gamepad): alle Tastenkappen zeigen sofort die Tasten des neuen Geräts
	var pad_jetzt := am_pad()
	if pad_jetzt != _pad_gezeigt:
		_pad_gezeigt = pad_jetzt
		Zier.am_pad = pad_jetzt
		get_tree().call_group("tastenkappe", "geraet")
	# der Finger liegt seit einer halben Sekunde auf einem Platz der Leiste: Name und Beschreibung zeigen
	if druck_id != "" and Time.get_ticks_msec() - druck_ab > 500:
		if skill_ui.has(druck_id):
			leisten_name([druck_id], false, 3.0)
		druck_id = ""
	if ann_box and is_instance_valid(ann_box):
		ann_box.visible = overlay == null   # Ankündigungen liegen nie über einem Fenster
	if l_quer:
		var vs := get_viewport().get_visible_rect().size
		l_quer.visible = vs.y > vs.x

func mouse_over_ui() -> bool:
	return overlay != null or get_viewport().gui_get_hovered_control() != null

var leiste_stand := []   # Stand der Leiste beim letzten Ordnen (refresh)
var gelernt_wartet: Array = []   # eben gelernte Fähigkeiten, deren Name noch gezeigt werden soll

func refresh() -> void:
	var h: Hero = game.hero
	orb_hp.value = h.hp / h.max_hp
	orb_hp.puls = h.hp < h.max_hp * 0.3 and h.hp > 0.0
	orb_hp.set_text(str(int(ceil(h.hp))))
	orb_en.value = h.en / 100.0
	orb_en.set_text(str(int(h.en)))
	if orb_hp.ueber or orb_hp.tipp:   # unter der Maus oder nach dem Antippen: „372 / 448“
		orb_hp.set_voll("%d / %d" % [int(ceil(h.hp)), int(h.max_hp)])
	if orb_en.ueber or orb_en.tipp:
		orb_en.set_voll("%d / 100" % int(h.en))
	if game.orte.dirty or not game.orte.buffs.is_empty():
		game.orte.dirty = false
		_quests()
	herz_alt = Spiel.herz
	erfahrung.pruefen(Spiel.tree_points())
	# Abklingen und Kraft jedes Bild; Sperren, Schilder und Knöpfe nur, wenn sich Stufe, Punkte, Tränke oder Neues
	# in der Tasche ändern (4.6.2: das lief jedes Bild für alle sechs Plätze, mit Suche im Fähigkeitenbaum)
	var pts: int = Spiel.tree_points()
	var stand := [Spiel.lvl, pts, h.pots, Spiel.neu, overlay == null, Spiel.cls, leiste_s, (punkt_btn.get_parent() as Control).size.x]
	var neu_ordnen: bool = stand != leiste_stand
	leiste_stand = stand
	if neu_ordnen:
		l_lvl.text = "Stufe %d" % Spiel.lvl
		if tasche_btn:
			Bildrate.schriftfarbe(tasche_btn, GOLD if Spiel.neu > 0 else PARCH)
		if tree_btn:
			Bildrate.schriftfarbe(tree_btn, GOLD if pts > 0 else PARCH)
		if pts > 0:
			punkt_btn.text = " %d Fähigkeitenpunkt%s frei " % [pts, "" if pts == 1 else "e"]
			# passt der Satz nicht neben die Herzwaage (kleine Leiste, also große Schrift): die kurze Fassung
			var platz_x: float = (punkt_btn.get_parent() as Control).size.x
			if platz_x > 10.0 and punkt_btn.get_combined_minimum_size().x > platz_x + SCHILD_UEBER - 6.0:
				punkt_btn.text = " %d Punkt%s frei " % [pts, "" if pts == 1 else "e"]
	# freie Punkte: das Siegel am Erfahrungsbalken bleibt, das Schild mit dem Satz steht sechs Sekunden nach einem
	# neuen Punkt und unter der Maus
	var jetzt := Time.get_ticks_msec()
	if pts > punkte_alt:
		punkt_bis = jetzt + 6000
	punkte_alt = pts
	var frei: bool = pts > 0 and overlay == null
	punkt_siegel.visible = frei
	if not frei:
		punkt_ueber = false
	punkt_btn.visible = frei and (jetzt < punkt_bis or punkt_ueber or punkt_btn.is_hovered())
	erfahrung.ruhe_zahlen = herzwaage.wort_t > 0.0   # das Wort der Waage und die Zahlen stehen an derselben Stelle
	for id in h.ORDER:
		var S: Dictionary = h.SK[id]
		var u: Dictionary = skill_ui[id]
		var rest: float = h.cd[id]
		u.cd.wert = clampf(rest / h.cd_of(id), 0.0, 1.0)
		u.cd.sek = ceili(rest) if rest > 1.0 else 0
		var locked: bool = not Spiel.gelernt(id)
		# zu wenig Kraft (kein Rotbier mehr): das Zeichen dunkelt ab, die Zahl wird roter Ocker; nichts wird durchsichtig
		var poor: bool = (h.pots <= 0) if id == "potion" else h.en < h.cost_of(id)
		var farbe: Color = Color(0.7, 0.68, 0.66) if locked else (Color(0.4, 0.4, 0.46) if poor else Color.WHITE)
		if u.icon.modulate != farbe:
			u.icon.modulate = farbe
			Bildrate.schriftfarbe(u.sub, OCKER if poor and not locked else u.kfarbe)
		if id != "potion" and S.cost > 0 and not locked:
			u.sub.text = str(int(round(h.cost_of(id))))
		if not neu_ordnen:
			continue
		# seit 4.0.5: gesperrt wie verblasste Farbe auf altem Putz (grau, hell genug, um das Bild zu erkennen)
		var mat: Material = _grau() if locked else null
		if u.icon.material != mat:
			u.icon.material = mat
		# ungelernt: erst ab ihrer Stufe lernbar, dann wartet sie im Fähigkeitenbaum auf einen Punkt
		# seit 3.3: auf der Stufe, aber im Baum noch kein Weg dorthin
		# seit 4.7 als Zustand des Platzes: "stufe" (Siegel, „St. 2“), "weg" (Siegel, „Weg fehlt“), "punkt" (Siegel,
		# „Punkt fehlt“), "lernbar" (kein Siegel: der Rand atmet, ein goldenes Plus), "" gelernt
		var weg: bool = Spiel.nachbar_gelernt("s:" + id) if locked and id != "potion" else true
		var st := ""
		if locked:
			st = "stufe" if u.need > Spiel.lvl else ("weg" if not weg else ("lernbar" if pts > 0 else "punkt"))
		if str(u.stand) != "?" and str(u.stand) != "" and st == "":
			gelernt_wartet.append(id)   # eben gelernt: der Name steht fünf Sekunden über dem Platz
		u.stand = st
		u.platz.stand = st
		u.lock.text = {"stufe": "St. %d" % u.need, "weg": "Weg fehlt", "punkt": "Punkt fehlt"}.get(st, "")
		u.key.visible = st == "" or st == "lernbar"   # unter dem Siegel steht keine Taste
		if locked:
			u.sub.text = ""
			continue
		if id == "potion":
			u.sub.text = "×%d" % h.pots
	if not gelernt_wartet.is_empty() and overlay == null:   # erst, wenn der Baum wieder zu ist
		leisten_name(gelernt_wartet)
		gelernt_wartet = []
	if boss_box.visible:
		_hueter_leiste_tick()
	_steuerung_tick()
	_champion_tick()
	if l_fps.visible:
		l_fps.text = "%d Bilder/s · Grafik %s" % [Engine.get_frames_per_second(), "niedrig" if game.low_gfx else "hoch"]

# Der Satz zur Steuerung am Handy geht nach den ersten Kämpfen für immer (gemerkt je Figur) und macht der Hüterleiste Platz
const STEUERUNG_KAEMPFE := 4
func _steuerung_tick() -> void:
	if l_steuerung == null:
		return
	if game.kills >= STEUERUNG_KAEMPFE or Spiel.max_fall > 1:
		Spiel.merke("steuerung_gesagt")
	if Spiel.gesehen("steuerung_gesagt"):
		l_steuerung.queue_free()
		l_steuerung = null
	else:
		l_steuerung.visible = not boss_box.visible

func toggle_fps() -> void:
	l_fps.visible = not l_fps.visible

# ---------------------------------------------------------------- Hüter-Leiste und Champion-Schild (4.1)
# Nach dem Vorbild von Diablo 4 und Crimson Desert, im Stil des Spiels: dunkles Feld mit Goldrand, Name in der
# Titelschrift, darunter der Beiname. Auf dem Balken stehen goldene Marken an den Schwellen der Phasen; darunter die
# Phase und was gerade zu tun ist. Starke Angriffe werden groß angesagt.
const ANSAGE := Color(1.0, 0.6, 0.38)

# schlanke dunkle Tafel mit feiner Goldlinie (Zier „klein“), für Hüter-Leiste, Champion-Schild und Auftritt
func _dunkel_feld() -> StyleBox:
	var s: StyleBox = Zier.stil("klein", 12.0).duplicate()
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 9
	return s

func _hueter_leiste() -> void:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# Platz für die Flügelsonne darüber; am Handy schmaler, damit sie nicht an die Aufgaben stößt
	var bw := 520.0 if game.touch else 600.0
	p.position = Vector2(-bw / 2.0, 34)
	p.custom_minimum_size = Vector2(bw, 0)
	p.add_theme_stylebox_override("panel", _dunkel_feld())
	p.set_meta("dunkel", true)
	p.draw.connect(func(): _krone(p, "fluegelsonne", 0.9))
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	boss_box = p
	# links die Bildmarke des Hüters über die ganze Höhe der Leiste, rechts Name, Balken und Phase
	var aussen := HBoxContainer.new()
	aussen.add_theme_constant_override("separation", 10)
	aussen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(aussen)
	boss_bild_rahmen = _bild_rahmen(Vector2(56, 72), 2, "")
	boss_bild = boss_bild_rahmen.get_child(0)
	boss_bild_rahmen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_bild_rahmen.visible = false
	aussen.add_child(boss_bild_rahmen)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aussen.add_child(v)
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 10)
	kopf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(kopf)
	boss_zeichen = Control.new()
	boss_zeichen.custom_minimum_size = Vector2(46, 46)
	boss_zeichen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_zeichen.draw.connect(func(): _gestalt_zeichnen(boss_zeichen, boss_art))
	kopf.add_child(boss_zeichen)
	var namen := VBoxContainer.new()
	namen.add_theme_constant_override("separation", -2)
	namen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	namen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kopf.add_child(namen)
	l_boss = _label("", 24, Zier.GOLD_HELL)
	l_boss.add_theme_constant_override("outline_size", 4)
	l_boss.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	namen.add_child(l_boss)
	l_boss_bei = _label("", 16, DIM)
	namen.add_child(l_boss_bei)
	var balken := Control.new()
	balken.custom_minimum_size = Vector2(0, 16)
	balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(balken)
	bar_boss = _bar(Color("c06be0"), 16, true)
	bar_boss.set_anchors_preset(Control.PRESET_FULL_RECT)
	balken.add_child(bar_boss)
	boss_marken = Control.new()
	boss_marken.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_marken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_marken.draw.connect(_marken_zeichnen)
	balken.add_child(boss_marken)
	var fuss := HBoxContainer.new()
	fuss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fuss)
	l_boss_phase = _label("", 15, GOLD, "zier")
	l_boss_phase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fuss.add_child(l_boss_phase)
	l_boss_status = _label("", 16, TEAL)
	l_boss_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fuss.add_child(l_boss_status)
	l_ansage = _label("", 30, ANSAGE)
	l_ansage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_ansage.add_theme_constant_override("outline_size", 8)
	l_ansage.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l_ansage.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l_ansage.position = Vector2(-360, 150)   # unter der Leiste, über dem Banner
	l_ansage.custom_minimum_size = Vector2(720, 0)
	l_ansage.modulate.a = 0.0
	root.add_child(l_ansage)

# Handy: der freie Streifen oben zwischen Aufgaben und Knopfreihe (von, bis); am Rechner die ganze Breite
func handy_luecke() -> Vector2:
	if knopfreihe == null:
		return Vector2(0.0, root.size.x)
	return Vector2(aufgaben.get_global_rect().end.x + 10.0, (knopfreihe.get_child(0) as Control).get_global_rect().position.x - 10.0)

# Handy: die Leiste passt sich zwischen Aufgaben und Knopfreihe ein, damit „Menü“ frei bleibt (4.8.1)
func _hueter_leiste_platz() -> void:
	if knopfreihe == null:
		return
	var l := handy_luecke()
	var bw := clampf(l.y - l.x, 300.0, 520.0)
	boss_box.custom_minimum_size.x = bw
	boss_box.offset_left = (l.x + l.y - bw) / 2.0 - root.size.x / 2.0
	boss_box.offset_right = boss_box.offset_left + bw

func boss_show(b: Foe) -> void:
	l_boss.text = b.K.name
	var M: Dictionary = Hueter.muster_von(b)
	var bei: String = b.hour.get("boss", {}).get("beiname", M.get("beiname", ""))
	l_boss_bei.text = bei
	l_boss_bei.visible = bei != ""
	boss_art = b.kampf.art if b.kampf else "tuer"
	boss_ph = M.get("phasen", [])
	var col: Color = b.K.get("bcol", Color("c06be0"))
	bar_boss.add_theme_stylebox_override("fill", _fuellung(Color.from_hsv(col.h, maxf(col.s, 0.6), 0.72)))
	# Bild des Hüters (BILDWERK Stufe 10): klein in der Leiste statt des gezeichneten Zeichens, beim ersten Erscheinen groß
	var pfad := Stunden.hueter_bild(b.hour.get("boss", {}))
	boss_bild_rahmen.visible = pfad != ""
	boss_zeichen.visible = pfad == ""
	if pfad != "":
		boss_bild.texture = load(pfad)
		if auftritt_fuer != b.get_instance_id():
			auftritt_fuer = b.get_instance_id()
			_hueter_auftritt(boss_bild.texture, b.K.name, bei, Stunden.hour_of(Spiel.fall))
	_hueter_leiste_platz()
	boss_box.visible = true
	champ_box.visible = false
	_hueter_leiste_tick()
	boss_zeichen.queue_redraw()
	boss_marken.queue_redraw()

func boss_hide() -> void:
	boss_box.visible = false
	l_ansage.modulate.a = 0.0
	if is_instance_valid(auftritt):
		auftritt.queue_free()
	auftritt = null

# Bild in Goldrahmen mit Bekrönung (Hüter-Leiste, Auftritt); Kind 0 ist das Bild
func _bild_rahmen(groesse: Vector2, _rand: int, krone := "udjat") -> PanelContainer:
	return Zier.bildrahmen(null, groesse, krone)

# Bekrönung oben in der Mitte einer Fläche (Flügelsonne, Udjat …), halb über der Kante
func _krone(c: Control, name: String, s := 1.0) -> void:
	var t := Zier.tex(name)
	if t:
		var gr := Zier.mass(name) * s   # festes Maß: die gemalte Flügelsonne ist doppelt so fein wie die erzeugte
		c.draw_texture_rect(t, Rect2(Vector2((c.size.x - gr.x) / 2.0, -gr.y * 0.55), gr), false)

# Auftritt des Hüters: das Bild steht gut zwei Sekunden groß am rechten Rand (unter der Karte; links liegen die Aufgaben),
# mit Name und Beiname, und blendet wieder aus. Es hält nichts an und liegt neben der Mitte, wo Held und Hüter stehen;
# die Kamera schaut in dieser Zeit zum Hüter.
func _hueter_auftritt(tex: Texture2D, name: String, bei: String, stunde: int) -> void:
	if is_instance_valid(auftritt):
		auftritt.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _dunkel_feld())
	p.set_meta("dunkel", true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.modulate.a = 0.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	# unter der Karte; auf dem Handy kleiner und links neben „Ausweichen“ (die Oberfläche ist dort anderthalbmal so groß)
	var bw := 96.0 if game.touch else 230.0
	p.custom_minimum_size = Vector2(bw + 20.0, 0)
	p.position = Vector2(-182 if game.touch else -28, 218 if game.touch else 250)   # rechte Kante; die Breite wächst nach links
	var rahmen := _bild_rahmen(Vector2(bw, bw * 720.0 / 560.0), 2, "")
	rahmen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(rahmen.get_child(0) as TextureRect).texture = tex
	v.add_child(rahmen)
	if not game.touch:   # auf dem Handy nur das Bild: Name und Beiname stehen schon in der Leiste und im Schriftzug
		var stamp := _label("HÜTER DER %sN STUNDE" % Stunden.ORD[clampi(stunde - 1, 0, 11)].to_upper(), 15, GOLD)
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stamp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stamp.custom_minimum_size = Vector2(bw, 0)
		v.add_child(stamp)
		var nm := _label(name, 22, Zier.GOLD_HELL, "fett")
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size = Vector2(bw, 0)
		v.add_child(nm)
		if bei != "":
			var bl := _label(bei, 16, DIM, "text")
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bl.custom_minimum_size = Vector2(bw, 0)
			v.add_child(bl)
	root.add_child(p)
	auftritt = p
	var x0 := p.position.x
	p.position.x = x0 + 40.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(p, "position:x", x0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.7)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		p.queue_free()
		if auftritt == p:
			auftritt = null)

func boss_phase() -> void:
	boss_marken.queue_redraw()
	boss_zeichen.queue_redraw()
	if boss_box.visible:
		var tw := boss_box.create_tween()
		boss_box.modulate = Color(1.6, 1.4, 1.0)
		tw.tween_property(boss_box, "modulate", Color.WHITE, 0.8)

# großer Satz unter der Leiste: „ÜBERFAHRT“, „ER HÖRT SEINEN NAMEN“
func boss_ansage(text: String) -> void:
	l_ansage.text = text.to_upper()
	if ansage_tw:
		ansage_tw.kill()
	l_ansage.scale = Vector2(1.25, 1.25)
	l_ansage.pivot_offset = Vector2(360, 20)
	ansage_tw = create_tween()
	ansage_tw.tween_property(l_ansage, "modulate:a", 1.0, 0.12)
	ansage_tw.parallel().tween_property(l_ansage, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ansage_tw.tween_interval(1.3)
	ansage_tw.tween_property(l_ansage, "modulate:a", 0.0, 0.5)

const ROEMISCH := ["I", "II", "III", "IV", "V"]

func _hueter_leiste_tick() -> void:
	var b: Foe = game.boss
	if b == null:
		return
	bar_boss.value = b.hp / b.max_hp
	var ph := 1
	var pname := ""
	var status := ""
	if b.kampf:
		ph = b.kampf.phase
		pname = b.kampf.phasen_name()
		status = b.kampf.status
		if b.kampf.offen_t > 0.0 and status == "":
			status = "Offen: jetzt zuschlagen"
	elif b.ist_aktende():
		ph = b.phase
		pname = Hueter.TUERHUETER.pnamen[clampi(ph - 1, 0, 2)]
		if b.schild_t > 0.0:
			status = "Unverwundbar, solange er ruft"
	if boss_ph.size() > 0:
		l_boss_phase.text = "PHASE %s · %s" % [ROEMISCH[clampi(ph - 1, 0, 4)], pname.to_upper()]
	else:
		l_boss_phase.text = ""
	l_boss_status.text = status
	if boss_marken.get_meta("ph", 0) != ph:
		boss_marken.set_meta("ph", ph)
		boss_marken.queue_redraw()

func _marken_zeichnen() -> void:
	var sz := boss_marken.size
	for x in [0.0, sz.x]:
		var m := Vector2(x, sz.y / 2.0)
		boss_marken.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -9), m + Vector2(7, 0), m + Vector2(0, 9), m + Vector2(-7, 0)]), Color("d9a94e"))
		boss_marken.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -4), m + Vector2(3, 0), m + Vector2(0, 4), m + Vector2(-3, 0)]), Color(0.2, 0.12, 0.05))
	# was Feuerschalen und Entscheidungen ihm genommen haben (4.3.5, Befund A5): ausgegraut, mit Flammenzeichen
	var abzug: float = game.orte.hueter_abzug() if game.orte else 0.0
	if abzug > 0.001:
		var x0: float = sz.x * (1.0 - abzug)
		var r := Rect2(x0, 0, sz.x - x0, sz.y)
		boss_marken.draw_rect(r, Color(0.16, 0.13, 0.11, 0.92))
		var n := int(r.size.x / 7.0)
		for k in n:
			var xs := x0 + 3.0 + k * 7.0
			boss_marken.draw_line(Vector2(xs, sz.y), Vector2(minf(xs + 6.0, sz.x), 0), Color(0.42, 0.34, 0.26, 0.55), 1.5)
		boss_marken.draw_line(Vector2(x0, -3), Vector2(x0, sz.y + 3), Color(0, 0, 0, 0.8), 4.0)
		boss_marken.draw_line(Vector2(x0, -3), Vector2(x0, sz.y + 3), Color(1.0, 0.62, 0.25), 2.0)
		var fl := Vector2(x0 + r.size.x / 2.0 - (14.0 if r.size.x > 70.0 else 0.0), sz.y / 2.0)
		_flamme(boss_marken, fl, 6.5)
		if r.size.x > 70.0:
			var tx := "−%d %%" % int(round(abzug * 100.0))
			var zf := Zier.schrift("zahl")
			boss_marken.draw_string_outline(zf, fl + Vector2(10, 5), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, Zier.gr(15), 4, Color(0, 0, 0, 0.9))
			boss_marken.draw_string(zf, fl + Vector2(10, 5), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, Zier.gr(15), Color(1.0, 0.72, 0.4))
	var ph: int = boss_marken.get_meta("ph", 1)
	for i in boss_ph.size():
		var x: float = sz.x * float(boss_ph[i])
		var erreicht := ph > i + 1
		var col := Color(0.55, 0.48, 0.38, 0.9) if erreicht else Color(1.0, 0.85, 0.45)
		boss_marken.draw_line(Vector2(x, -2), Vector2(x, sz.y + 2), Color(0, 0, 0, 0.8), 4.0)
		boss_marken.draw_line(Vector2(x, -2), Vector2(x, sz.y + 2), col, 2.0)
		var r := 5.0
		boss_marken.draw_colored_polygon(PackedVector2Array([Vector2(x, -r - 3), Vector2(x + r, -3), Vector2(x, r - 3), Vector2(x - r, -3)]), col)

# kleine Flamme (Lohn der Feuerschalen): äußere Glut, heller Kern
func _flamme(c: CanvasItem, m: Vector2, r: float) -> void:
	var aussen := PackedVector2Array([m + Vector2(0, -r * 1.5), m + Vector2(r * 0.55, -r * 0.4), m + Vector2(r * 0.75, r * 0.35), m + Vector2(r * 0.4, r * 0.85), m + Vector2(0, r * 1.0), m + Vector2(-r * 0.4, r * 0.85), m + Vector2(-r * 0.75, r * 0.35), m + Vector2(-r * 0.45, -r * 0.3)])
	c.draw_colored_polygon(aussen, Color(1.0, 0.5, 0.15))
	var innen := PackedVector2Array([m + Vector2(0, -r * 0.55), m + Vector2(r * 0.35, r * 0.25), m + Vector2(0, r * 0.75), m + Vector2(-r * 0.35, r * 0.25)])
	c.draw_colored_polygon(innen, Color(1.0, 0.9, 0.55))

# Gestalt-Zeichen links neben dem Namen, mit wenigen Strichen wie ein Hieroglyphenzeichen
func _gestalt_zeichnen(c: Control, art: String) -> void:
	var s := c.size
	var m := s / 2.0
	var gold := Color(0.95, 0.8, 0.4)
	c.draw_circle(m, s.x * 0.5, Color(0.12, 0.09, 0.07))
	c.draw_arc(m, s.x * 0.5 - 1.0, 0, TAU, 32, Color(0.48, 0.35, 0.15), 2.0)
	var r := s.x * 0.32
	match art:
		"wisp":
			c.draw_circle(m, r * 0.45, Color(0.56, 0.89, 0.88))
			for i in 8:
				var a := TAU * i / 8.0
				c.draw_line(m + Vector2(cos(a), sin(a)) * r * 0.6, m + Vector2(cos(a), sin(a)) * r, Color(0.56, 0.89, 0.88), 2.0)
		"mutter":
			for i in 3:
				c.draw_arc(m + Vector2(0, r * 0.3), r * (0.45 + i * 0.25), PI * 1.1, PI * 1.9, 12, Color(0.85, 0.65, 0.35).darkened(i * 0.15), 2.5)
		"koenig":
			c.draw_set_transform(m, 0, Vector2(0.6, 1.0))
			c.draw_arc(Vector2.ZERO, r, 0, TAU, 24, gold, 3.0)
			c.draw_set_transform(Vector2.ZERO)
			c.draw_line(m + Vector2(-r * 0.3, -r * 0.2), m + Vector2(r * 0.25, r * 0.15), Color(0.2, 0.12, 0.05), 3.0)
			c.draw_line(m + Vector2(-r * 0.6, r * 1.0), m + Vector2(r * 0.6, r * 1.0), gold, 2.0)
		"sammler":
			c.draw_circle(m + Vector2(0, r * 0.25), r * 0.62, Color(0.62, 0.42, 0.3))
			c.draw_rect(Rect2(m + Vector2(-r * 0.25, -r * 0.85), Vector2(r * 0.5, r * 0.5)), Color(0.62, 0.42, 0.3))
			c.draw_circle(m + Vector2(0, r * 0.25), r * 0.22, Color(1.0, 0.3, 0.3))
		_:
			# Tor: zwei Pfeiler und ein Sturz
			c.draw_rect(Rect2(m + Vector2(-r, -r * 0.7), Vector2(r * 0.4, r * 1.7)), Color(0.66, 0.7, 0.72))
			c.draw_rect(Rect2(m + Vector2(r * 0.6, -r * 0.7), Vector2(r * 0.4, r * 1.7)), Color(0.66, 0.7, 0.72))
			c.draw_rect(Rect2(m + Vector2(-r * 1.15, -r), Vector2(r * 2.3, r * 0.35)), Color(0.66, 0.7, 0.72))

func _champion_schild() -> void:
	champ_box = PanelContainer.new()
	champ_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var cw := 440.0 if game.touch else 480.0
	champ_box.position = Vector2(-cw / 2.0, 22)
	champ_box.custom_minimum_size = Vector2(cw, 0)
	champ_box.add_theme_stylebox_override("panel", _dunkel_feld())
	champ_box.set_meta("dunkel", true)
	champ_box.visible = false
	champ_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(champ_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	champ_box.add_child(v)
	champ_name = _label("", 22, GOLD, "fett")
	champ_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(champ_name)
	champ_bar = _bar(Color(0.85, 0.62, 0.22), 10, true)
	v.add_child(champ_bar)
	champ_reihe = HBoxContainer.new()
	champ_reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	champ_reihe.add_theme_constant_override("separation", 12)
	champ_reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(champ_reihe)

# nächster wacher Champion in der Nähe (alle 0,25 s gesucht); die Hüter-Leiste hat Vorrang
func _champion_tick() -> void:
	var jetzt := Time.get_ticks_msec() * 0.001
	if jetzt - champ_t > 0.25:
		champ_t = jetzt
		var best: Foe = null
		var bd := 20.0
		if not boss_box.visible and game.hero:
			for f in game.foes:
				if f.elite != "" and f.state == Foe.St.FIGHT:
					var d: float = f.global_position.distance_to(game.hero.global_position)
					if d < bd:
						bd = d
						best = f
		if best != champ_f:
			champ_f = best
			if best:
				_champion_fuellen(best)
		champ_box.visible = champ_f != null
	if champ_f and is_instance_valid(champ_f):
		champ_bar.value = champ_f.hp / champ_f.max_hp

func _champion_fuellen(f: Foe) -> void:
	champ_name.text = f.disp_name
	champ_name.add_theme_color_override("font_color", Affixe.farbe(f).lerp(GOLD, 0.4))
	for c in champ_reihe.get_children():
		c.queue_free()
	for id in f.affixe:
		var A: Dictionary = Affixe.LISTE[id]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var z := Control.new()
		z.custom_minimum_size = Vector2(24, 24)
		z.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var aid: String = id
		z.draw.connect(func(): _affix_zeichnen(z, aid))
		h.add_child(z)
		h.add_child(_label(A.name, 16, A.farbe, "text"))
		champ_reihe.add_child(h)
	var grund := ""
	for e in Daten.ELITE:
		if e.id == f.elite:
			grund = e.name
	if grund != "":
		champ_reihe.add_child(_label(grund, 16, DIM, "text"))
	var col := Affixe.farbe(f)
	champ_bar.add_theme_stylebox_override("fill", _fuellung(col.lerp(Color(0.85, 0.62, 0.22), 0.5)))

# Zeichen der Eigenschaften: wenige Striche in ihrer Farbe auf dunklem Grund
func _affix_zeichnen(c: Control, id: String) -> void:
	var s := c.size
	var m := s / 2.0
	var col: Color = Affixe.LISTE[id].farbe
	var r := s.x * 0.36
	c.draw_circle(m, s.x * 0.5, Color(0.1, 0.08, 0.07))
	c.draw_arc(m, s.x * 0.5 - 0.5, 0, TAU, 20, col.darkened(0.3), 1.5)
	match id:
		"glut":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r * 0.7, r * 0.5), m + Vector2(0, r * 0.9), m + Vector2(-r * 0.7, r * 0.5)]), col)
			c.draw_circle(m + Vector2(0, r * 0.35), r * 0.3, Color(1.0, 0.9, 0.5))
		"sturm":
			for i in 3:
				c.draw_arc(m, r * (0.35 + i * 0.3), i * 1.2, i * 1.2 + PI * 1.2, 10, col, 1.6)
		"feder":
			c.draw_line(m + Vector2(-r * 0.3, r), m + Vector2(r * 0.3, -r), col, 1.6)
			c.draw_set_transform(m, -1.1, Vector2(0.35, 1.0))
			c.draw_circle(Vector2.ZERO, r * 0.85, Color(col, 0.75))
			c.draw_set_transform(Vector2.ZERO)
		"ruf":
			c.draw_line(m + Vector2(-r * 0.5, r), m + Vector2(-r * 0.5, -r), col, 2.0)
			c.draw_rect(Rect2(m + Vector2(-r * 0.5, -r), Vector2(r * 1.2, r * 0.8)), col)
		"sprung":
			for i in 2:
				var o := Vector2(-r * 0.5 + i * r * 0.6, 0)
				c.draw_polyline(PackedVector2Array([m + o + Vector2(-r * 0.3, -r * 0.6), m + o + Vector2(r * 0.3, 0), m + o + Vector2(-r * 0.3, r * 0.6)]), col, 2.0)
		"klage":
			c.draw_circle(m + Vector2(0, r * 0.3), r * 0.45, col)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r * 0.42, r * 0.15), m + Vector2(-r * 0.42, r * 0.15)]), col)
		"fessel":
			c.draw_arc(m + Vector2(-r * 0.35, 0), r * 0.45, 0, TAU, 14, col, 2.0)
			c.draw_arc(m + Vector2(r * 0.35, 0), r * 0.45, 0, TAU, 14, col, 2.0)
		"spalt":
			c.draw_arc(m, r * 0.8, 0, TAU, 18, col, 1.6)
			c.draw_line(m + Vector2(r * 0.1, -r), m + Vector2(-r * 0.1, r), Color(1, 1, 1, 0.9), 1.6)
		"kette":
			c.draw_circle(m + Vector2(-r * 0.7, r * 0.4), r * 0.28, col)
			c.draw_circle(m + Vector2(r * 0.7, -r * 0.4), r * 0.28, col)
			c.draw_polyline(PackedVector2Array([m + Vector2(-r * 0.7, r * 0.4), m + Vector2(-r * 0.2, -r * 0.2), m + Vector2(r * 0.2, r * 0.2), m + Vector2(r * 0.7, -r * 0.4)]), Color(1.0, 0.7, 0.3), 1.8)

func banner(text: String, small := "", secs := 3.5) -> void:
	l_banner.text = text
	l_banner_small.text = small
	banner_band.visible = small != ""
	if banner_tw:
		banner_tw.kill()
	banner_tw = create_tween()
	banner_tw.tween_property(banner_box, "modulate:a", 1.0, 0.5)
	banner_tw.tween_interval(secs)
	banner_tw.tween_property(banner_box, "modulate:a", 0.0, 0.9)

# etwas zeigen, sobald der Schriftzug der Stunde wieder verschwunden und kein Fenster offen ist (4.8.1): nie zwei große
# Schriften zugleich
func nach_banner(was: Callable) -> void:
	while overlay != null or (banner_tw and banner_tw.is_valid() and banner_tw.is_running()):
		await get_tree().process_frame
	was.call()

# Fundmeldung mit Symbol (höchstens fünf, ältere fallen heraus)
func toast_item(icon: int, title: String, sub: String, col: Color, secs := 4.0) -> void:
	var p := PanelContainer.new()
	var st: StyleBox = Zier.stil("klein", 8.0).duplicate()
	st.content_margin_left = 10
	st.content_margin_right = 12
	p.add_theme_stylebox_override("panel", st)
	p.set_meta("dunkel", true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	p.add_child(h)
	if icon >= 0:
		h.add_child(_zeichen_platz(Daten.icon(icon), 44.0, Color(col, 0.85)))
	else:
		var bar := ColorRect.new()
		bar.color = col
		bar.custom_minimum_size = Vector2(3, 0)
		h.add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := _label(title, 17, col, "stark")
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.clip_text = true
	v.add_child(t)
	if sub != "":
		var sl := _label(sub, 15, Color("7ad08a") if sub.contains("▲") else DIM, "text")
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(sl)
	h.add_child(v)
	toasts.add_child(p)
	while toasts.get_child_count() > 5:
		var o := toasts.get_child(0)
		toasts.remove_child(o)
		o.queue_free()
	# weich einblenden; seltene Funde (lange Anzeige) glänzen kurz golden auf
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	if secs >= 6.0:
		tw.tween_callback(func(): Zier.glanz(p, 0.5))
	tw.tween_interval(secs)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

# so hoch steht die Meldung gerade über dem unteren Rand (Einführung: ihr Hinweis rückt darüber)
func meldung_oben() -> float:
	var zeile := l_toast.get_theme_font("font").get_height(l_toast.get_theme_font_size("font_size"))
	return meldung_unten - (l_toast.size.y if l_toast.modulate.a > 0.0 else zeile)

func toast(text: String, secs := 2.2, col := PARCH) -> void:
	l_toast.text = text
	l_toast.add_theme_color_override("font_color", col)
	if toast_tw:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_property(l_toast, "modulate:a", 1.0, 0.2)
	toast_tw.tween_interval(secs)
	toast_tw.tween_property(l_toast, "modulate:a", 0.0, 0.6)

# dein Ba spricht leise über der Leiste
func whisper(text: String) -> void:
	toast(text, 7.0, TEAL)
	erklaere(text)

# ---------------------------------------------------------------- Fenster
# Gespräch oder Entscheidung: Absätze, darunter die Antworten (Tasten 1 bis 9; Esc nimmt die letzte: gehen, liegen lassen)
# pflicht: Jede Antwort ist eine Wahl, keine heißt „später“ (Lohn des Aktes). Dann tun Esc und B nichts.
# bild: Kürzel eines Porträts (ui/portraits/P01.webp …). Liegt es vor, steht es links neben dem Text, wie bei den
# alten Rollenspielen; fehlt es, bleibt das Fenster wie bisher.
# hinter: Bild hinter dem ganzen Fenster (Ende des ersten Aktes: die Tafel des nächsten Aktes, ui/akte/a2)
# kopf: Bilder der Entscheidungen (Pfade) oben im Fenster, eines groß, mehrere klein in einer Reihe; fehlt alles, bleibt es beim Text
func show_dialog(stamp: String, title: String, sub: String, paras: Array, opts: Array, bild := "", hinter := "", kopf := [], pflicht := false) -> void:
	var path := "res://ui/portraits/%s.webp" % bild
	var has_pic := bild != "" and ResourceLoader.exists(path)
	# wie in den großen Rollenspielen: links das Porträt in einem Goldrahmen mit dem Auge des Horus, rechts Rubrik,
	# Name, eine Zierleiste, der Text und darunter die Antworten als beschriftete Zeilen mit Nummer
	var v := _sheet(0.55, 920 if has_pic and not game.touch else 700, false, hinter, "papyrus", "" if has_pic else "lotos")
	_kopfbilder(v, kopf)
	if has_pic:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 26)
		var frame := Zier.bildrahmen(load(path), Vector2(156, 208) if game.touch else Vector2(222, 296), "udjat")
		frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var fm := MarginContainer.new()
		fm.add_theme_constant_override("margin_top", 26)   # Platz für das Udjat über dem Rahmen
		fm.add_theme_constant_override("margin_left", 4)
		fm.add_child(frame)
		row.add_child(fm)
		var right := VBoxContainer.new()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_theme_constant_override("separation", 12)
		row.add_child(right)
		v.add_child(row)
		v = right
	if stamp != "":
		v.add_child(_para(stamp, 15, GOLD, false, "zier"))
	v.add_child(_para(title, 28, PARCH))
	var zl := Zier.leiste(0.0, "lotos", 16.0)
	v.add_child(zl)
	if sub != "":
		v.add_child(_para(sub, 16, DIM))
	for p in paras:
		if p != "":
			v.add_child(_para(p, 19, PARCH, false, "text"))
	_fussnoten(v, [title, sub] + paras, 2)
	var cbs := []
	antwort_btns = []
	var i := 0
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 2)
	if opts.size() > 1:
		v.add_child(liste)
	for o in opts:
		i += 1
		var cb: Callable = o[1]
		if opts.size() == 1:
			var b := _button("  %s  " % o[0], true, cb)
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			v.add_child(b)
			primary = cb
			primary_btn = b
			b.grab_focus()
		else:
			var ab := _antwort(i, o[0], cb)
			antwort_btns.append(ab)
			liste.add_child(ab)
		cbs.append(cb)
	if opts.size() > 1 and not pflicht:
		secondary = cbs[-1]
	dialog_opts = cbs
	_pass_all(v)
	if pad_aktiv and not antwort_btns.is_empty():
		antwort_btns[0].grab_focus()

# Bilder der Entscheidungen oben im Fenster: eines breit (16:9) im Goldrahmen, mehrere klein in einer Reihe.
# Gleiche Breite auf dem Handy wie am Rechner nicht nötig: dort kleiner, damit Text und Antworten sichtbar bleiben.
func _kopfbilder(v: VBoxContainer, pfade: Array) -> void:
	var tex := []
	for p in pfade:
		if p != "" and ResourceLoader.exists(p):
			var t = load(p)
			if t is Texture2D:
				tex.append(t)
	if tex.is_empty():
		return
	var einzeln := tex.size() == 1
	var w := (330.0 if game.touch else 560.0) if einzeln else (74.0 if game.touch else 150.0)
	var zeile := HBoxContainer.new()
	zeile.alignment = BoxContainer.ALIGNMENT_CENTER
	zeile.add_theme_constant_override("separation", 10 if game.touch else 16)
	for t in tex:
		var rahmen := Zier.bildrahmen(t, Vector2(w, roundf(w * 9.0 / 16.0)), "udjat" if einzeln else "")
		rahmen.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		zeile.add_child(rahmen)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 22 if einzeln else 8)   # Platz für das Udjat über dem Rahmen
	m.add_theme_constant_override("margin_bottom", 4)
	m.add_child(zeile)
	v.add_child(m)

# eine Antwort im Gespräch: Zeile in Tinte, links eine goldene Marke mit der Taste (am Handy eine Raute); beim
# Darüberfahren ein warmer Streifen und rote Schrift wie eine Rubrik
func _antwort(nr: int, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 46)
	Zier.knopf_stil(b, "tinte")
	b.add_theme_font_override("font", f_text)
	b.add_theme_font_size_override("font_size", 19)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var sb: StyleBox = b.get_theme_stylebox(st).duplicate()
		sb.content_margin_left = 50
		b.add_theme_stylebox_override(st, sb)
	b.draw.connect(func():
		var m := Vector2(24, b.size.y / 2.0)
		var heiss := b.is_hovered() or b.button_pressed or b.has_focus()
		if game.touch:
			b.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -8), m + Vector2(8, 0), m + Vector2(0, 8), m + Vector2(-8, 0)]), Color("b8862e"))
		else:
			b.draw_circle(m, 13.0, Color("8a6424"))
			b.draw_circle(m, 11.5, Color("e0b257") if heiss else Color("c9993f"))
			b.draw_arc(m, 11.5, PI * 1.05, PI * 1.6, 8, Color(1, 0.95, 0.75, 0.8), 1.5, true)
			var t := str(nr)
			var fs := Zier.gr(16)
			var w := f_fett.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			b.draw_string(f_fett, m + Vector2(-w / 2.0, 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("2a1606")))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	b.pressed.connect(func():
		if not _knopf_gilt(b):
			return
		game.sfx.play("ui")
		var f := cb
		_close()
		f.call())
	return b

# Ein Fenster antwortet nur einmal (4.6.5): Nach dem ersten Druck ist es geschlossen, seine Knöpfe leben aber noch bis
# zum Ende des Bildes. Zwei Klicks im selben Bild (nach einem Ruckler im Browser) oder Taste und Klick zugleich
# lösten die Wahl sonst doppelt aus: Herz, Lohn und Beute zweimal.
func _knopf_gilt(b: Control) -> bool:
	return overlay != null and is_instance_valid(b) and overlay.is_ancestor_of(b)

func press_option(i: int) -> bool:
	if i < 0 or i >= dialog_opts.size():
		return false
	var f: Callable = dialog_opts[i]
	_close()
	f.call()
	return true

func _close() -> void:
	bag_open = false
	karte_open = false
	menu_open = false
	menue = null
	dialog_opts = []
	antwort_btns = []

	tree_open = false
	if overlay:
		overlay.queue_free()
		overlay = null
	primary = Callable()
	secondary = Callable()
	primary_btn = null

# Knopf eines Fensters: „haupt“ getriebenes Gold, sonst dunkles Leder mit Goldkante (Zier)
func _button(text: String, main: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	Zier.knopf_stil(b, "haupt" if main else "zweit", 17)
	b.pressed.connect(func():
		if not _knopf_gilt(b):
			return
		game.sfx.play("ui")
		var f := cb
		_close()
		f.call())
	return b

# Tasten auf Knöpfen (4.7): „[E]“, „[Esc]“, „[I]“, „[K]“, „[Tab]“ im Text eines Knopfes werden zu einer Tastenkappe
# rechts im Knopf (Zier.Kappe). Am Gamepad zeigt sie dessen Taste (A bestätigt, B schließt), am Handy steht nichts.
# Das gilt für jeden Knopf der Oberfläche, sobald er in den Baum kommt (_on_node_added), auch für die Fenster aus
# anderen Dateien: Wer „  Schließen  [Esc]  “ schreibt, bekommt die Kappe von selbst.
const TASTEN_PAD := {"E": "A", "Esc": "B", "I": "B", "K": "B", "Tab": "B"}
var _pad_gezeigt := false   # für welches Gerät Kappen und Leiste gerade beschriftet sind

func _taste(text: String) -> String:
	# auf dem Handy gibt es keine Tasten: den Hinweis in eckigen Klammern weglassen
	if not game.touch:
		return text
	return _taste_ab(text)[0]

# zerlegt „  Alles nehmen  [E]  “ in ["  Alles nehmen  ", "E"]; ohne Taste: [text, ""]
func _taste_ab(text: String) -> Array:
	if not text.contains("["):
		return [text, ""]
	for t in TASTEN_PAD:
		var marke := "[%s]" % t
		var i := text.find(marke)
		if i >= 0:
			var vor := text.substr(0, i).strip_edges(false, true)
			var nach := text.substr(i + marke.length()).strip_edges()
			return [vor + ((" " + nach) if nach != "" else "") + ("  " if text.begins_with("  ") else ""), t]
	return [text, ""]

# zuletzt mit dem Gamepad bedient? (am Handy nie: dort gibt es weder Tasten noch Kappen)
func am_pad() -> bool:
	return not game.touch and bool(game.pad)

func _kappe_an(b: Button) -> void:
	var z := _taste_ab(b.text)
	if z[1] == "":
		return
	b.text = z[0]
	if game.touch:
		return
	var k := Zier.Kappe.new(z[1], TASTEN_PAD[z[1]], Zier.gr(15))
	k.name = "Tastenkappe"
	# Platz rechts im Knopf: die Schrift rückt nach links, die Kappe sitzt in der freien Stelle
	var platz: float = maxf(Zier.kappe_mass(k.taste, k.groesse).x, Zier.kappe_mass(k.pad, k.groesse).x) + 6.0
	var rechts := 12.0
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBox = b.get_theme_stylebox(s).duplicate()
		rechts = minf(sb.get_content_margin(SIDE_RIGHT), 22.0)
		sb.content_margin_right = sb.get_content_margin(SIDE_RIGHT) + platz - 6.0
		b.add_theme_stylebox_override(s, sb)
	b.add_child(k)
	var legen := func():
		if not is_instance_valid(k) or not is_instance_valid(b):
			return
		k.position = Vector2(b.size.x - rechts - (platz - 6.0 + k.size.x) / 2.0 + 3.0, roundf((b.size.y - k.size.y) / 2.0) - 1.0).round()
	legen.call()
	b.resized.connect(legen)
	k.neu.connect(legen)
	b.draw.connect(func():
		if not is_instance_valid(k):
			return
		# Text, der später gesetzt wird („Die Stunde entsteht …“ und zurück), bringt die Klammer wieder mit
		if b.text.contains("["):
			var nz := _taste_ab(b.text)
			if nz[1] != "":
				b.set_deferred("text", nz[0])
		k.visible = not b.disabled)

# Bild hinter einem Verlauf von oben (Anteil oben) nach unten (Anteil unten) dunkel: Titelbild, Akttafeln
func _hintergrund(c: Control, pfad: String, oben: float, unten: float, im_container := false) -> void:
	var bild := TextureRect.new()
	bild.texture = load(pfad)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.02, 0.04, oben))
	g.set_color(1, Color(0.02, 0.02, 0.04, unten))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var schleier := TextureRect.new()
	schleier.texture = gt
	schleier.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	schleier.stretch_mode = TextureRect.STRETCH_SCALE
	schleier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not im_container:
		bild.set_anchors_preset(Control.PRESET_FULL_RECT)
		schleier.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(bild)
	_bewegt(c, pfad, im_container)
	c.add_child(schleier)

# Bewegtes Bild (4.3.3): gibt es zum Hintergrund ein Video (Zier.video), läuft es als Schleife über dem stehenden Bild.
# Das Bild bleibt darunter: Es zeigt sich, bis das erste Videobild da ist. Nicht auf der kleinsten Grafikstufe.
func _bewegt(c: Control, pfad: String, im_container: bool) -> void:
	if im_container or not Zier.videos_an(game):
		return
	var v := Zier.video(pfad, true)
	if v:
		c.add_child(v)

# hinter: Pfad eines Bildes, das die ganze Fläche hinter dem Blatt füllt (Akttafeln); titel: das Titelbild mit Fassung
# art: "papyrus" (Schriftstück) oder "dunkel" (Basalt mit Goldfassung); krone: Bekrönung über dem Blatt
# ("sonne", "udjat", "lotos"); anim: das Fenster entfaltet sich (nicht beim Neuzeichnen desselben Fensters);
# schleier: wie dunkel der Verlauf über dem Bild „hinter“ ist (oben, unten)
#
# Aufbau seit 4.7: Abdeckung › Rand › Mitte › Blatt › [Kopf (steht fest), Rollbereich › Inhalt]. Das Blatt ist nie höher
# als das sichtbare Bild: Wird der Inhalt länger, rollt er IM Fenster, Titel und „Schließen“ bleiben stehen. Früher
# rollte das ganze Fenster, und sein unteres Ende hing unter dem Bildrand.
var blatt_rand: MarginContainer      # Rand um das Blatt (16 E, oben mehr unter einer Bekrönung)
var fuss_platz: VBoxContainer        # fester Fuß unter dem Rollbereich (Pforte: die Knöpfe bleiben am Handy sichtbar)
var kopf_platz: VBoxContainer        # fester Kopf des offenen Fensters (fenster_kopf legt Titel und Knopf hinein)
var blatt_rollen: ScrollContainer    # der Rollbereich im Blatt
var blatt_inhalt: VBoxContainer      # was _sheet zurückgibt

func _sheet(dim: float, width: float, titel := false, hinter := "", art := "papyrus", krone := "", anim := true, schleier := Vector2(0.45, 0.85)) -> VBoxContainer:
	_close()
	overlay = ColorRect.new()
	overlay.color = Color(0.02, 0.02, 0.04, dim)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 4.7: Fenster liegen über allem auf der Spielfläche, auch über dem, was sich mit z_index aus der Leiste hebt
	# (Erfahrungsbalken 1, Fähigkeitennamen 20, Schriftzug 30); nur „Bitte das Gerät quer halten“ (50) bleibt darüber
	overlay.z_index = 40
	# Symbole und Flügelsonne sind feiner gemalt, als sie gezeichnet werden: mit Mipmaps verkleinert bleiben sie ruhig
	# (gilt für alles im Fenster; Bilder ohne Mipmaps zeichnet Godot damit wie bisher)
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(overlay)
	if not titel and hinter == "":
		# zum Rand hin dunkler: der Blick bleibt beim Fenster
		var vg := Gradient.new()
		vg.set_color(0, Color(0, 0, 0, 0))
		vg.set_color(1, Color(0.01, 0.005, 0.02, 0.55))
		var vt := GradientTexture2D.new()
		vt.gradient = vg
		vt.fill = GradientTexture2D.FILL_RADIAL
		vt.fill_from = Vector2(0.5, 0.5)
		vt.fill_to = Vector2(1.05, 1.05)
		vt.width = 128
		vt.height = 128
		var vr := TextureRect.new()
		vr.texture = vt
		vr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vr.stretch_mode = TextureRect.STRETCH_SCALE
		vr.set_anchors_preset(Control.PRESET_FULL_RECT)
		vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(vr)
	if titel:
		# Titelbild der Nebelmark (X01: Sandtor bei Nacht) hinter einem Verlauf von halb zu fast ganz dunkel, wie in der 2D-Fassung
		_hintergrund(overlay, "res://ui/titel.webp", 0.5, 0.86)
	elif hinter != "":
		_hintergrund(overlay, hinter, schleier.x, schleier.y)
	if titel:
		# Fassung unten rechts, klein: welcher Stand läuft hier (Web oder eigener Rechner)?
		var fassung := _label(Spiel.fassung_txt(), 12, DIM)
		fassung.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		fassung.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		fassung.grow_vertical = Control.GROW_DIRECTION_BEGIN
		fassung.position -= Vector2(12, 8)
		fassung.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(fassung)
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, 16)
	if krone != "":
		mc.add_theme_constant_override("margin_top", 40)   # die Bekrönung ragt über das Blatt
	overlay.add_child(mc)
	blatt_rand = mc
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mc.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(width, get_viewport().get_visible_rect().size.x - 32.0), 0)
	var innen := 24
	if art == "papyrus":
		panel.add_theme_stylebox_override("panel", _papyrus(14))
		papier.append(panel)
		if krone != "":
			var kname: String = {"sonne": "fluegelsonne"}.get(krone, krone)
			panel.draw.connect(func(): _krone(panel, kname, 1.2 if krone == "sonne" else 0.9))
	else:
		Zier.tafel(panel, "dunkel", krone, 26.0 if game.touch else 34.0)
		innen = 4 if game.touch else 10
	center.add_child(panel)
	blatt = panel
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, innen)
	panel.add_child(m)
	if anim:
		Zier.entfalten(panel)
	var aussen := VBoxContainer.new()
	aussen.add_theme_constant_override("separation", 14)
	m.add_child(aussen)
	kopf_platz = VBoxContainer.new()
	kopf_platz.add_theme_constant_override("separation", 14)
	kopf_platz.visible = false   # erst fenster_kopf füllt ihn
	aussen.add_child(kopf_platz)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true   # Gamepad: der Fokus zieht den Inhalt mit
	aussen.add_child(sc)
	blatt_rollen = sc
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	blatt_inhalt = v
	fuss_platz = VBoxContainer.new()
	fuss_platz.visible = false   # erst wer Knöpfe hineinlegt, zeigt ihn
	aussen.add_child(fuss_platz)
	v.minimum_size_changed.connect(_blatt_passt)
	kopf_platz.minimum_size_changed.connect(_blatt_passt)
	fuss_platz.minimum_size_changed.connect(_blatt_passt)
	overlay.resized.connect(_blatt_passt)
	_blatt_passt()
	_pass_all.call_deferred(overlay)
	return v

# Höhe des Rollbereichs: so hoch wie der Inhalt, höchstens so hoch, dass das Blatt samt Rand, Fassung und Kopf ins
# sichtbare Bild passt. Läuft bei jeder Änderung des Inhalts, des Kopfes und der Bildgröße.
func _blatt_passt() -> void:
	if not is_instance_valid(blatt_rollen) or not is_instance_valid(blatt_inhalt) or not is_instance_valid(blatt):
		return
	var frei := get_viewport().get_visible_rect().size.y
	frei -= blatt_rand.get_theme_constant("margin_top") + blatt_rand.get_theme_constant("margin_bottom")
	frei -= blatt.get_theme_stylebox("panel").get_minimum_size().y
	var innen := blatt.get_child(0) as MarginContainer
	if innen:
		frei -= innen.get_theme_constant("margin_top") + innen.get_theme_constant("margin_bottom")
	if kopf_platz.visible:
		frei -= kopf_platz.get_combined_minimum_size().y + 14.0
	if is_instance_valid(fuss_platz) and fuss_platz.visible:
		frei -= fuss_platz.get_combined_minimum_size().y + 14.0
	var h := minf(ceilf(blatt_inhalt.get_combined_minimum_size().y), maxf(floorf(frei), 120.0))
	if absf(blatt_rollen.custom_minimum_size.y - h) > 0.5:
		blatt_rollen.custom_minimum_size.y = h

# Kopf eines dunklen Fensters: Titel in Gold, rechts ein Knopf (Schließen), darunter eine Zierleiste
func fenster_kopf(v: Control, titel: String, knopf_text := "", cb := Callable()) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var t := _label(titel, 28, Zier.GOLD_HELL)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("outline_size", 3)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	top.add_child(t)
	if knopf_text != "":
		var b := Zier.knopf(knopf_text, "zweit", func():
			game.sfx.play("ui")
			cb.call())
		b.custom_minimum_size = Vector2(0, 44)
		b.focus_mode = Control.FOCUS_ALL
		b.set_meta("kopf", true)   # beim Öffnen fällt der Fokus zuerst auf Inhalt, nicht auf „Schließen“
		top.add_child(b)
	# Der Kopf steht fest über dem Rollbereich des offenen Fensters; nur außerhalb eines Fensters liegt er im Inhalt.
	# Fenster zeichnen sich neu (Tasche, Händler, Menü): der alte Kopf geht dabei sofort.
	var ziel: Control = v
	if is_instance_valid(kopf_platz) and is_instance_valid(blatt) and blatt.is_ancestor_of(v):
		ziel = kopf_platz
		kopf_leeren()
		kopf_platz.visible = true
	ziel.add_child(top)
	# eine Linie mit Lotos: die Flügelsonne bleibt Bekrönung der großen Tafeln (Menü, Pforte, Stundentafel, Hüter)
	ziel.add_child(Zier.leiste(0.0, "lotos", 16.0))

# Den festen Kopf abräumen: vor jedem neuen Kopf und wenn eine Seite keinen hat (Hauptseite des Menüs)
func kopf_leeren() -> void:
	if not is_instance_valid(kopf_platz):
		return
	for alt in kopf_platz.get_children():
		kopf_platz.remove_child(alt)
		alt.queue_free()
	kopf_platz.visible = false

# Fenster rollen per Finger nur, wenn die Berührung beim Rollbereich ankommt: alle Flächen darin reichen sie weiter
# (Knöpfe lösen trotzdem aus). Die Abdeckung selbst bleibt dicht, damit nichts ins Spiel durchgeht.
func _pass_all(n: Node) -> void:
	if not is_instance_valid(n):
		return
	for c in n.get_children():
		if c is Control and not (c is ScrollContainer) and c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
		_pass_all(c)

func _para(text: String, size: int, col: Color, center := false, rolle := "") -> Label:
	var l := _label(text, size, col, rolle)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 5)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# Schwarze Tafel mit Stunde, Namen und Lage. Erst der Knopf gibt das Spiel frei.
# Fußnoten (3.0): Begriffe, die in diesen Texten zum ersten Mal vorkommen, werden darunter in einem Satz erklärt
func _fussnoten(v: VBoxContainer, texte: Array, hoechstens := 2, mitte := false) -> void:
	var neu := Lexikon.neu_in(texte, hoechstens)
	if neu.is_empty():
		return
	var kasten := PanelContainer.new()
	var st := _flat(Color(0.2, 0.14, 0.06, 0.1), 6, Color(0.36, 0.25, 0.1, 0.55), 1)
	st.set_content_margin_all(10)
	kasten.add_theme_stylebox_override("panel", st)
	var kv := VBoxContainer.new()
	kv.add_theme_constant_override("separation", 4)
	kasten.add_child(kv)
	for e in neu:
		kv.add_child(_para("%s: %s" % [e.name, e.txt], 16, TEAL, mitte))
	v.add_child(kasten)

# Kurzer Hinweis nach einem geflüsterten oder eingeblendeten Satz: ein neuer Begriff, in einem Satz erklärt
func erklaere(text: String) -> void:
	var neu := Lexikon.neu_in([text], 1)
	if neu.is_empty():
		return
	var e: Dictionary = neu[0]
	get_tree().create_timer(2.2, true, false, true).timeout.connect(func():
		toast("%s: %s" % [e.name, e.txt], 9.0, TEAL))

func show_chapter(no: String, name: String, lead: String, brief: String, btn: String, cb: Callable, hinter := "") -> void:
	# Kapiteltafel: ein Blatt Papyrus unter der Flügelsonne, die Stunde als Rubrik, der Name groß, darunter eine Zierleiste
	var v := _sheet(1.0, 740, false, hinter, "papyrus", "sonne")
	v.add_child(_para(no, 16, GOLD, true, "zier"))
	v.add_child(_para(name, 46, PARCH, true))
	var zl := Zier.leiste(380.0, "lotos", 18.0)
	zl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(zl)
	# Rückblick: was in der Stunde davor geschah (ab der zweiten Stunde der ersten Nacht)
	var bisher := Worte.bisher(Stunden.hour_of(Spiel.fall)) if Stunden.night_of(Spiel.fall) == 1 else ""
	if bisher != "":
		v.add_child(_para("BISHER", 15, DIM, true))
		v.add_child(_para(bisher, 16, DIM, true))
	v.add_child(_para(lead, 21, PARCH, true, "text"))
	v.add_child(_para(brief, 18, DIM, true))
	# auf dem Handy steht der Knopf vor den Erklärungen, damit er ohne Rollen zu sehen ist
	var knopf := func():
		var row := CenterContainer.new()
		primary_btn = _button(_taste("  %s  [E]  " % btn), true, cb)
		primary_btn.disabled = true
		row.add_child(primary_btn)
		v.add_child(row)
	if game.touch:
		knopf.call()
	if not Spiel.gesehen("so_geht_es"):
		Spiel.merke("so_geht_es")
		v.add_child(_para(Worte.SO_GEHT_ES, 16, TEAL, true))
	# neue Begriffe stehen hier nur noch mit Namen (4.8.1): erklärt werden sie im Lexikon, wo sie damit aufgeschlagen sind
	var neu := Lexikon.neu_in([bisher, lead, brief], 3)
	if not neu.is_empty():
		v.add_child(_para("Neu im Lexikon (Menü): %s." % ", ".join(neu.map(func(e): return str(e.name))), 15, DIM, true))
	if chapter_note != "":
		v.add_child(_para(chapter_note, 16, TEAL, true))
	if not game.touch:
		knopf.call()
	primary = cb
	var b := primary_btn
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func():
		if is_instance_valid(b):
			b.disabled = false
			b.grab_focus())

# Gemalte Hintergründe (4.7): die offene Pforte mit der Barke für „Stunde vollendet“, die umgefallene Laterne mit der
# Feder für die Niederlage. Fehlt eine Datei, liegt das Fenster wie früher über der abgedunkelten Welt.
const BILD_PFORTE := "res://ui/szenen/pforte.webp"
const BILD_NIEDERLAGE := "res://ui/szenen/niederlage.webp"

# Das Fenster aus der Bildmitte rücken, damit das Bild dahinter zu sehen bleibt: nach rechts (Pforte: Tor und Barke
# bleiben frei) oder nach oben (Niederlage: Laterne und Feder liegen im unteren Drittel). Auf schmalen Bildschirmen
# bleibt es mittig.
func _blatt_ruecken(rechts: float, oben: float) -> void:
	var rand := blatt.get_parent().get_parent() as MarginContainer   # _sheet: Rand › Mitte › Blatt
	if rand == null:
		return
	var vs := get_viewport().get_visible_rect().size
	if rechts > 0.0:
		rand.add_theme_constant_override("margin_left", int(maxf(16.0, vs.x - blatt.custom_minimum_size.x - 16.0 - 2.0 * rechts)))
	if oben > 0.0:
		rand.add_theme_constant_override("margin_bottom", int(vs.y * oben))
	_blatt_passt()

func show_gate(stamp: String, title: String, epi: String, stats: Array, next_no: String, next_name: String, next_lead: String, go: Callable, stay: Callable, hinter := "") -> void:
	# Pforte: dunkle Tafel unter der Flügelsonne; die Stunde ist vollbracht, darunter, was vor dir liegt.
	# Dahinter das gemalte Tor: oben fast frei, nach unten dunkler; die Tafel steht rechts, das Tor bleibt offen.
	if hinter == "" and ResourceLoader.exists(BILD_PFORTE):
		hinter = BILD_PFORTE
	var v := _sheet(0.8, 620, false, hinter, "dunkel", "sonne", true, Vector2(0.12, 0.6))
	if hinter == BILD_PFORTE:
		_blatt_ruecken(36.0, 0.0)
	v.add_child(_para(stamp, 13, GOLD, true))
	v.add_child(_para(title, 30, Zier.GOLD_HELL, true))
	v.add_child(Zier.leiste(0.0, "lotos", 16.0))
	v.add_child(_para(epi, 16, PARCH, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for s in stats:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Zier.tafel(p, "einlage", "", 10.0)   # Zahlen der Stunde: versenkte Felder, kein Gold im Gold
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 0)
		var zahl := _label(s[0], 22, Zier.GOLD_HELL)
		zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(zahl)
		var was := _label(s[1].to_upper(), 11, DIM)
		was.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(was)
		p.add_child(pv)
		row.add_child(p)
	v.add_child(row)
	v.add_child(Zier.leiste(0.0, "raute", 12.0))
	v.add_child(_para(next_no, 12, TEAL))
	v.add_child(_para(next_name, 22, PARCH))
	v.add_child(_para(next_lead, 14, DIM))
	_fussnoten(v, [epi], 2)
	v.add_child(_para("Die Pforte bleibt offen, solange du willst.", 13, DIM))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	primary_btn = _button(_taste("  Durch die Pforte gehen  [E]  "), true, go)
	btns.add_child(primary_btn)
	btns.add_child(_button(_taste("  Noch bleiben  [Esc]  "), false, stay))
	# fest unter dem Rollbereich: am Handy reicht die Höhe nicht für alles, die Knöpfe sollen trotzdem zu sehen sein
	fuss_platz.add_child(btns)
	fuss_platz.visible = true
	primary = go
	secondary = stay
	primary_btn.grab_focus()

# Große Karte der Stunde (3.4): dieselbe Karte wie oben rechts, groß, mit Legende
func show_karte() -> void:
	var vs := get_viewport().get_visible_rect().size
	var v := _sheet(0.86, minf(1100.0, vs.x - 32.0), false, "", "dunkel")
	karte_open = true
	v.add_theme_constant_override("separation", 10)
	fenster_kopf(v, "Karte · " + Stunden.hour_txt(Spiel.fall), _taste("  Schließen  [Tab]  "), func(): close_bag())
	var k := KarteAnzeige.new()
	k.gross = true
	k.setup(game, game.karte)
	k.seen = game.karte_ui.seen   # was die Figur schon gesehen hat, ist auch groß aufgedeckt
	var breite := minf(1100.0, vs.x - 32.0) - 48.0
	var hoehe := minf(breite * float(Karte.GH) / float(Karte.GW), vs.y - (215.0 if game.touch else 280.0))
	k.custom_minimum_size = Vector2(hoehe * float(Karte.GW) / float(Karte.GH), hoehe)
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(k)
	var leg := HFlowContainer.new()
	leg.add_theme_constant_override("h_separation", 18)
	for e in [["●", Color(1.0, 0.62, 0.25), "Feuerschale (entzündet: Rückkehrpunkt)"], ["▮", Color(0.55, 0.75, 1.0), "Schrein des Thot (umlernen)"],
			["■", Color(0.95, 0.75, 0.4), "Werkstatt des Ptah"], ["●", Color(1.0, 0.82, 0.35), "Händler"], ["●", Color(0.95, 0.82, 0.29), "Rudel"], ["◆", Color(1.0, 0.85, 0.4), "Fundstück der Stunde"],
			["○", Color(0.56, 0.89, 0.88), "Pforte"], ["▲", Color(1.0, 0.97, 0.88), "du"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(_label(e[0], 15, e[1]))
		h.add_child(_label(e[2], 13, PARCH))
		leg.add_child(h)
	v.add_child(leg)
	secondary = func(): get_tree().paused = false

func show_bag() -> void:
	var v := _sheet(0.86, 940, false, "", "dunkel")
	bag_open = true
	var t := Tasche.new()
	t.hud = self
	t.game = game
	v.add_child(t)
	var cb := func(): get_tree().paused = false
	secondary = cb

# Spielmenü: hält das Spiel an (Esc)
func show_menu() -> void:
	var v := _sheet(0.82, 660, false, "", "dunkel", "sonne")
	menu_open = true
	menue = Menue.new()
	menue.hud = self
	menue.game = game
	v.add_child(menue)

# Werkstatt des Ptah: dasselbe Fenster wie die Tasche, aber mit Aufwerten, Neu-Fassen und der Fundkiste
func show_werkstatt() -> void:
	var v := _sheet(0.86, 940, false, "", "dunkel")
	bag_open = true
	var t := Tasche.new()
	t.hud = self
	t.game = game
	t.werkstatt = true
	v.add_child(t)
	secondary = func(): get_tree().paused = false

# wahl: Knoten, der beim Öffnen gewählt ist (lernbarer Platz der Leiste); leer: der Baum schlägt selbst einen vor
func show_tree(wahl := "") -> void:
	var v := _sheet(0.86, 1200, false, "", "dunkel")
	tree_open = true
	var t := Baum.new()
	t.hud = self
	t.game = game
	t.wahl = wahl
	baum_ui = t
	v.add_child(t)
	secondary = func(): get_tree().paused = false

func close_bag() -> void:
	_close()
	get_tree().paused = false

func show_dead(text: String, cb: Callable, btn := "Zurück in die Stunde") -> void:
	# Niederlage: die erloschene Laterne im Sand. Das Bild ist von sich aus dunkel, der Schleier bleibt leicht;
	# die Tafel rückt nach oben, Laterne und Feder liegen darunter frei.
	var bild := BILD_NIEDERLAGE if ResourceLoader.exists(BILD_NIEDERLAGE) else ""
	var v := _sheet(0.8, 580, false, bild, "dunkel", "udjat", true, Vector2(0.2, 0.35))
	if bild != "":
		_blatt_ruecken(0.0, 0.3)
	v.add_child(_para("IN DER DUAT", 13, GOLD, true))
	v.add_child(_para("Du wurdest überwältigt.", 30, Color("e8a08a"), true))
	v.add_child(Zier.leiste(0.0, "raute", 14.0))
	v.add_child(_para(text + ("" if Spiel.hc else " Deine Kraft kehrt zurück."), 16, PARCH, true))
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	primary_btn = _button(_taste("  %s  [E]  " % btn), true, cb)
	btns.add_child(primary_btn)
	v.add_child(btns)
	primary = cb
	primary_btn.grab_focus()

func press_primary() -> bool:
	if overlay == null or not primary.is_valid() or (primary_btn and primary_btn.disabled):
		return false
	var f := primary
	_close()
	f.call()
	return true

# Größe der Leiste unten (4.0.4): am Rechner von Haus aus 90 % (bis 4.6.5: 75 %), einstellbar im Menü; am Handy bleibt
# sie fingergroß. Sie schrumpft zur unteren Bildmitte hin, damit sie am Rand sitzen bleibt.
# Seit 4.7 schrumpft die Schrift nicht mit unter die Untergrenze: Je kleiner die Leiste, desto größer wird die Schrift
# in ihr gesetzt (Zier.gr mit der Verkleinerung), auch bei einer gespeicherten Größe von 60 oder 75 %.
var leiste: Control
var leiste_s := -1.0
func leiste_skalieren() -> void:
	if leiste == null:
		return
	var s: float = 1.0 if game.touch else clampf(float(Spiel.einst.get("leiste", 0.9)), 0.5, 1.0)
	leiste.pivot_offset = Vector2(leiste.size.x / 2.0, leiste.size.y + 8.0)
	leiste.scale = Vector2(s, s)
	if not is_equal_approx(s, leiste_s):
		leiste_s = s
		for e in leiste_schrift:
			(e[0] as Control).add_theme_font_size_override("font_size", Zier.gr(e[1], s))
		for id in skill_ui:
			skill_ui[id].key.groesse = Zier.gr(17, s)
			skill_ui[id].cd.gr = Zier.gr(22, s)
		var pk: Node = punkt_btn.get_node_or_null("Tastenkappe")
		if pk:
			pk.groesse = Zier.gr(15, s)
		for teil in [erfahrung, herzwaage, orb_hp, orb_en]:
			teil.skal = s

# alle Schriftgrößen der Leiste unten, so wie sie gesetzt sind: [Name, Größe] (Spieltest: mal Verkleinerung nie unter
# der Untergrenze)
func leiste_schriften() -> Array:
	var out: Array = []
	for e in leiste_schrift:
		out.append([str((e[0] as Control).name), (e[0] as Control).get_theme_font_size("font_size")])
	for id in skill_ui:
		out.append(["Kappe " + id, skill_ui[id].key.groesse])
		out.append(["Restzeit " + id, skill_ui[id].cd.gr])
	out.append(["Erfahrung Zahlen", erfahrung.zahlen_gr()])
	out.append(["Erfahrung Siegel", erfahrung.siegel_gr()])
	out.append(["Wort der Waage", herzwaage.wort_gr()])
	out.append(["Satz der Waage", herzwaage.l_satz.get_theme_font_size("font_size")])
	out.append(["Kugel Zahl", orb_hp.zahl_gr()])
	out.append(["Kugel voll", orb_hp.voll_gr()])
	return out

var baum_ui: Baum
var blatt: PanelContainer   # das Blatt des offenen Fensters (Papyrus oder dunkle Tafel)

# Gamepad in Fenstern (4.0, B8): Steuerkreuz und linker Stick bewegen den sichtbaren Fokus (Godots ui_*-Aktionen),
# A bestätigt den Fokus, B schließt oder geht zurück. Ohne Fokus wählt A weiter wie bisher die erste Antwort bzw. den
# Hauptknopf, X und Y die zweite und dritte Antwort. Im Baum wählt das Steuerkreuz links/rechts einen Knoten, A lernt ihn.
var pad_aktiv := false   # zuletzt mit dem Gamepad bedient: nur dann nehmen Fenster beim Öffnen den Fokus (Maus und Touch bleiben, wie sie waren)

# Bedienbare Elemente unter einem Knoten in Baumreihenfolge. Kopfknöpfe („Schließen“) nur, wenn sonst nichts da ist.
func fokus_liste(wurzel: Node, mit_kopf := false) -> Array:
	var out: Array = []
	if wurzel != null and is_instance_valid(wurzel):
		_fokus_sammeln(wurzel, out, mit_kopf)
	return out

func _fokus_sammeln(n: Node, out: Array, mit_kopf: bool) -> void:
	for c in n.get_children():
		if c is Control:
			if not c.visible:
				continue
			if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and c.disabled) and (mit_kopf or not c.has_meta("kopf")):
				out.append(c)
		_fokus_sammeln(c, out, mit_kopf)

# Platz des Fokus unter wurzel in fokus_liste (-1: keiner dort)
func fokus_index(wurzel: Node) -> int:
	var fo := get_viewport().gui_get_focus_owner()
	if fo == null or wurzel == null or not is_instance_valid(wurzel):
		return -1
	return fokus_liste(wurzel).find(fo)

# Fokus auf Platz i (zu groß: der letzte; -1: der erste). Gibt zurück, ob etwas den Fokus bekam.
func fokus_setze(wurzel: Node, i := -1) -> bool:
	var l := fokus_liste(wurzel)
	if l.is_empty():
		l = fokus_liste(wurzel, true)
	if l.is_empty():
		return false
	(l[clampi(i, 0, l.size() - 1)] as Control).grab_focus()
	return true

func fokus_fehlt() -> bool:
	var fo := get_viewport().gui_get_focus_owner()
	return fo == null or overlay == null or not overlay.is_ancestor_of(fo)

func _fokus_loesen() -> void:
	if is_inside_tree():
		get_viewport().gui_release_focus()

# Godots ui_*-Aktionen kennen Steuerkreuz und Stick, aber nicht die A-Taste: A soll „bestätigen“ heißen (Knopf drücken, Regler fassen)
static func pad_aktionen() -> void:
	var e := InputEventJoypadButton.new()
	e.device = -1
	e.button_index = JOY_BUTTON_A
	if InputMap.has_action("ui_accept") and not InputMap.action_has_event("ui_accept", e):
		InputMap.action_add_event("ui_accept", e)

func _pad(ev: InputEventJoypadButton) -> bool:
	var b := ev.button_index
	var kreuz := b == JOY_BUTTON_DPAD_UP or b == JOY_BUTTON_DPAD_DOWN or b == JOY_BUTTON_DPAD_LEFT or b == JOY_BUTTON_DPAD_RIGHT
	if menu_open:
		if b == JOY_BUTTON_START or b == JOY_BUTTON_B:
			if b == JOY_BUTTON_START or not menue.zurueck():
				game.toggle_menu()
			return true
		if kreuz and fokus_fehlt():
			fokus_setze(overlay)
			return true
		return b == JOY_BUTTON_A and fokus_fehlt()   # mit Fokus bestätigt Godot selbst (ui_accept)
	if tree_open and baum_ui:
		match b:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
				baum_ui.pad_schritt(-1 if b == JOY_BUTTON_DPAD_LEFT else 1)
			JOY_BUTTON_A:
				baum_ui.pad_lernen()
			JOY_BUTTON_B, JOY_BUTTON_DPAD_UP:
				close_bag()
		return true
	if karte_open or bag_open:
		# in Tasche und Werkstatt gehört das Steuerkreuz der Auswahl: geschlossen wird mit B oder Zurück
		if b == JOY_BUTTON_B or b == JOY_BUTTON_BACK or (b == JOY_BUTTON_DPAD_DOWN and karte_open):
			close_bag()
			return true
		if bag_open and kreuz:
			if fokus_fehlt():
				fokus_setze(overlay)
				return true
			return false
		return not (b == JOY_BUTTON_A and bag_open and not fokus_fehlt())
	if overlay == null:
		return false
	var fo := get_viewport().gui_get_focus_owner()
	if kreuz:
		if fokus_fehlt():
			fokus_setze(overlay)
			return true
		return false
	if not dialog_opts.is_empty():
		var i := {JOY_BUTTON_A: 0, JOY_BUTTON_X: 1, JOY_BUTTON_Y: 2}.get(b, -1) as int
		if b == JOY_BUTTON_A and fo != null and antwort_btns.has(fo):
			i = antwort_btns.find(fo)   # A nimmt die Antwort, auf der der Fokus liegt
		if b == JOY_BUTTON_B and secondary.is_valid():
			i = dialog_opts.size() - 1   # B wie Esc: die letzte Antwort, gehen oder liegen lassen (4.7.2)
		if i >= 0 and i < dialog_opts.size():
			game.sfx.play("ui")
			press_option(i)
		return true
	if b == JOY_BUTTON_A and fo is BaseButton and fo != primary_btn and overlay.is_ancestor_of(fo) and not (fo as BaseButton).disabled:
		return false   # ein anderer Knopf hat den Fokus (z. B. „Liegen lassen“, eine Klassenkarte): Godot drückt ihn
	if b == JOY_BUTTON_A and primary.is_valid() and not (primary_btn and primary_btn.disabled):
		game.sfx.play("ui")
		press_primary()
	elif b == JOY_BUTTON_B and secondary.is_valid():
		var f := secondary
		_close()
		f.call()
	return true

func _input(ev: InputEvent) -> void:
	# game.pad („zuletzt mit dem Gamepad gespielt“) setzt main.gd nur aus Eingaben, die kein Fenster verbraucht hat:
	# in Fenstern und auf dem Titel führt die Oberfläche es mit, sonst stünden dort die Tasten des falschen Geräts
	if (ev is InputEventJoypadButton and ev.pressed) or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.6):
		pad_aktiv = true
		game.pad = true
	elif ev is InputEventMouseButton or ev is InputEventScreenTouch:
		pad_aktiv = false
		game.pad = false
		if not ev.pressed:
			_fokus_loesen.call_deferred()   # Maus und Finger zeigen keinen Fokusrand (erst nach dem Loslassen: sonst zählt der Klick nicht)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		game.pad = false
	if ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.6 and overlay != null and not tree_open and not karte_open \
			and (ev.axis == JOY_AXIS_LEFT_X or ev.axis == JOY_AXIS_LEFT_Y) and fokus_fehlt():
		fokus_setze(overlay)   # der Stick ruft den Fokus, wenn das Fenster noch keinen hat
		get_viewport().set_input_as_handled()
		return
	# Taste eines lernbaren Platzes (1 bis 4, am Gamepad X, Y, LB, RB): statt einer Meldung geht der Baum auf
	if overlay == null and not get_tree().paused:
		var platz := -1
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode >= KEY_1 and ev.keycode <= KEY_4:
			platz = ev.keycode - KEY_1
		elif ev is InputEventJoypadButton and ev.pressed:
			platz = {JOY_BUTTON_X: 0, JOY_BUTTON_Y: 1, JOY_BUTTON_LEFT_SHOULDER: 2, JOY_BUTTON_RIGHT_SHOULDER: 3}.get(ev.button_index, -1) as int
		if platz >= 0 and platz < game.hero.ORDER.size():
			var pid: String = game.hero.ORDER[platz]
			if skill_ui.has(pid) and str(skill_ui[pid].stand) == "lernbar" and baum_mit(pid):
				get_viewport().set_input_as_handled()
				return
	if ev is InputEventJoypadButton and ev.pressed:
		if _pad(ev):
			get_viewport().set_input_as_handled()
		return
	if menu_open and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		game.sfx.play("ui")
		if not menue.zurueck():
			game.toggle_menu()
		return
	if tree_open and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_K:
		get_viewport().set_input_as_handled()
		game.sfx.play("ui")
		close_bag()
		return
	if karte_open and ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_TAB or ev.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		game.sfx.play("ui")
		close_bag()
		return
	if bag_open and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_I:
		get_viewport().set_input_as_handled()
		game.sfx.play("ui")
		close_bag()
		return
	if overlay == null or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	if not dialog_opts.is_empty() and ev.keycode >= KEY_1 and ev.keycode <= KEY_9 and ev.keycode - KEY_1 < dialog_opts.size():
		get_viewport().set_input_as_handled()
		game.sfx.play("ui")
		press_option(ev.keycode - KEY_1)
		return
	if ev.keycode == KEY_E or ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		if primary.is_valid() and not (primary_btn and primary_btn.disabled):
			game.sfx.play("ui")   # vor dem Auslösen: danach kann die Szene schon neu geladen sein
			press_primary()
	elif ev.keycode == KEY_ESCAPE and secondary.is_valid():
		get_viewport().set_input_as_handled()
		var f := secondary
		_close()
		f.call()

# Fund aus einer Truhe (07-ui.js › showChest): „Alles nehmen“ (E) oder „Liegen lassen“ (Esc)
func show_chest(stamp: String, title: String, lines: Array, note: String, take: Callable, leave: Callable) -> void:
	# Fund: dunkle Tafel, je Teil eine schlanke Zeile mit gefasstem Zeichen im Ring seiner Seltenheit
	var v := _sheet(0.8, 540, false, "", "dunkel", "skarabaeus")
	v.add_child(_para(stamp, 15, GOLD, true, "zier"))
	v.add_child(_para(title, 28, Zier.GOLD_HELL, true))
	v.add_child(Zier.leiste(0.0, "lotos", 16.0))
	for ln in lines:
		var p := PanelContainer.new()
		var st: StyleBox = Zier.stil("klein", 7.0).duplicate()
		st.content_margin_left = 9
		p.add_theme_stylebox_override("panel", st)
		p.set_meta("dunkel", true)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		p.add_child(h)
		h.add_child(_zeichen_platz(Daten.icon(ln[0]), 52.0, Color(ln[3], 0.9)))
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_child(_label(ln[1], 18, ln[3], "stark"))
		if ln[2] != "":
			tv.add_child(_label(ln[2], 15, Color("7ad08a") if String(ln[2]).contains("▲") else DIM, "text"))
		h.add_child(tv)
		v.add_child(p)
	if note != "":
		v.add_child(_para(note, 16, DIM, true))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	primary_btn = _button(_taste("  Alles nehmen  [E]  "), true, take)
	btns.add_child(primary_btn)
	btns.add_child(_button(_taste("  Liegen lassen  [Esc]  "), false, leave))
	v.add_child(btns)
	primary = take
	secondary = leave
	primary_btn.grab_focus()

# Startbildschirm (07-ui.js › showIntro): neue Figur mit Schwierigkeit und Hardcore, oder weiterspielen
var intro_new := false
var intro_diff := 0
var intro_hc := false
var intro_cls := "ermittler"

# Klassenkarte (4.3): Porträt in einer vertieften, gefassten Tafel, darunter der Name; die gewählte Klasse leuchtet in
# ihrer Farbe und trägt einen Lotos. Am Handy liegen Bild und Name nebeneinander, damit alles ohne Rollen passt.
func _class_card(c: String) -> Control:
	var C: Dictionary = Klassen.CLS[c]
	var on := c == intro_cls
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL   # Gamepad: Steuerkreuz wählt die Klasse, A nimmt sie
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 96 if game.touch else 172)   # zwei mal zwei in der Tafel am Rand
	var sb: StyleBoxTexture = Zier.stil("platz", 8.0).duplicate()
	var hov: StyleBoxTexture = sb.duplicate()
	hov.modulate_color = Color(1.18, 1.1, 0.98)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_stylebox_override("focus", Zier.fokus_rand(8, 2))
	var box: BoxContainer = HBoxContainer.new() if game.touch else VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 9
	box.offset_right = -9
	box.offset_top = 9
	box.offset_bottom = -9
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	var tr: Control
	if game.touch:
		tr = TextureRect.new()
		tr.texture = Klassen.portrait(c)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		tr = Titelbuehne.portraet(Klassen.portrait(c))   # Ausschnitt oben bündig: das Gesicht bleibt ganz (4.6.2)
	tr.custom_minimum_size = Vector2(64, 0) if game.touch else Vector2(0, 108)
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not on:
		tr.modulate = Color(0.62, 0.6, 0.58)
	box.add_child(tr)
	var l := _label(C.name, 12 if game.touch else 17, C.col if on else PARCH)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if game.touch else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", f_fett if on else f_text)
	box.add_child(l)
	b.add_child(box)
	# gewählt: Ring und Schein in der Farbe der Klasse, oben ein Lotos (über den Kindern gezeichnet)
	if on:
		var ueber := Control.new()
		ueber.set_anchors_preset(Control.PRESET_FULL_RECT)
		ueber.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ueber.draw.connect(func():
			var r := Rect2(Vector2.ZERO, ueber.size)
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.border_color = C.col
			ring.set_border_width_all(2)
			ring.set_corner_radius_all(7)
			ring.shadow_color = Color(C.col, 0.45)
			ring.shadow_size = 10
			ueber.draw_style_box(ring, r.grow(-4))
			var lt := Zier.tex("lotos")
			if lt:
				var g := Vector2(34, 34)
				ueber.draw_texture_rect(lt, Rect2(Vector2((r.size.x - g.x) / 2.0, -g.y * 0.6), g), false))
		b.add_child(ueber)
	b.pressed.connect(func():
		game.sfx.play("ui")
		intro_cls = c
		_render_intro())
	return b

# Stunde wählen (02-ui.js › Stundenwahl): jede schon erreichte Stunde lässt sich noch einmal betreten
func _hour_pick() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_label("STUNDE  ", 15, DIM))
	for step in [-1, 1]:
		var b := _button("  ‹  " if step < 0 else "  ›  ", false, func(): pass)
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c.callable)
		var st: int = step
		b.disabled = intro_fall + st < 1 or intro_fall + st > Spiel.max_fall
		b.pressed.connect(func():
			game.sfx.play("ui")
			intro_fall = clampi(intro_fall + st, 1, Spiel.max_fall)
			_render_intro())
		if step < 0:
			row.add_child(b)
		else:
			var l := _label("%s · %s" % [Stunden.hour_txt(intro_fall), Stunden.def(intro_fall).name], 16, PARCH if intro_fall == Spiel.fall else TEAL)
			l.custom_minimum_size = Vector2(240, 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(l)
			row.add_child(b)
	return row

var _intro_anim := true   # das Titelblatt entfaltet sich nur beim ersten Zeigen, nicht bei jedem Klick darin
var intro_stufe := 0       # Titel (titelbuehne.gd): 0 Vorhang (nur das bewegte Bild), 1 Wahl (Tafel am rechten Rand)

func show_intro(force_new := false) -> void:
	_close()
	_intro_anim = true
	intro_stufe = 1 if force_new else 0   # „Neue Figur“ aus der Tasche: gleich zur Wahl
	intro_fall = Spiel.fall
	intro_new = force_new or not Spiel.hat_stand
	intro_diff = Spiel.diff
	intro_hc = false
	intro_cls = Spiel.cls
	_render_intro()

var _intro_fk := -1   # Fokusplatz vor dem Neuzeichnen (Gamepad): die Wahl einer Klasse soll den Fokus nicht verschieben

# Titel (4.4, H2): erst nur das bewegte Bild mit Schriftzug und Startknopf, die Wahl der Figur danach als Tafel am
# rechten Rand. Bühne, Vorhang und Tafel baut titelbuehne.gd, die Inhalte der Tafel stehen hier.
func _render_intro() -> void:
	_intro_fk = -1 if _intro_anim else fokus_index(overlay)
	if intro_stufe == 0:
		Titelbuehne.vorhang(self)
		_intro_anim = false
		return
	var v := Titelbuehne.wahl(self, _intro_anim)
	_intro_anim = false
	_intro_rest(v)

func _intro_rest(v: VBoxContainer) -> void:
	v.add_child(_para("WÄHLE DEINE KLASSE" if intro_new else "DEINE FIGUR", 13, GOLD, true))
	v.add_child(Zier.leiste(0.0, "lotos", 14.0))
	if not intro_new:
		v.add_child(_para("%s%s, Stufe %d, %d von %d Seiten im Buch des Thot." % [Spiel.CLS[Spiel.cls].name, " (Hardcore)" if Spiel.hc else "", Spiel.lvl, Spiel.evid.size(), Daten.EVID.size()], 15, TEAL))
	else:
		# zwei mal zwei Karten: die Tafel ist schmal, das Bild daneben soll frei bleiben
		var row := GridContainer.new()
		row.columns = 2
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
		for c in Klassen.ORDER:
			row.add_child(_class_card(c))
		v.add_child(row)
		var C: Dictionary = Klassen.CLS[intro_cls]
		if game.touch:
			v.add_child(_para("%s · %s" % [C.like, C.txt], 12, DIM))
		else:
			v.add_child(_para("%s · %s" % [C.like, C.txt], 14, PARCH))
			# 4.7: die fünf Fähigkeiten als ihre Zeichen statt einer Namenszeile; Name und Wirkung unter der Maus
			var zeichen := HBoxContainer.new()
			zeichen.add_theme_constant_override("separation", 8)
			for id in Klassen.order(intro_cls):
				if id == "potion":
					continue
				var z := _zeichen_platz(_ohne_rahmen(Klassen.icon(id, 96)), 52.0)
				z.mouse_filter = Control.MOUSE_FILTER_STOP
				z.tooltip_text = "%s: %s" % [Klassen.SK[id].name, Klassen.SK[id].txt]   # wie auf der Leiste
				z.set_meta("faehigkeit", id)
				zeichen.add_child(z)
			v.add_child(zeichen)
	if not intro_new and Spiel.max_fall > 1:
		v.add_child(_hour_pick())
	if not game.touch:
		v.add_child(_para("SCHWIERIGKEIT", 12, GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for i in Daten.DIFF.size():
		var b := _button("  %s  " % Daten.DIFF[i].name, i == intro_diff, func(): pass)
		var idx := i
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c.callable)
		b.pressed.connect(func():
			game.sfx.play("ui")
			intro_diff = idx
			_render_intro())
		row.add_child(b)
	v.add_child(row)
	v.add_child(_para(Daten.DIFF[intro_diff].txt[0].to_upper() + Daten.DIFF[intro_diff].txt.substr(1) + "." + ("" if intro_new or intro_diff == Spiel.diff else " Die Stunde beginnt dann von vorn."), 13, DIM))
	if intro_new:
		var hc := CheckBox.new()
		hc.text = "Hardcore: Stirbt die Figur, ist sie verloren."
		hc.button_pressed = intro_hc
		hc.add_theme_font_size_override("font_size", 15)
		hc.add_theme_color_override("font_color", PARCH)
		hc.add_theme_color_override("font_hover_color", Zier.GOLD_HELL)
		hc.add_theme_color_override("font_pressed_color", PARCH)
		hc.add_theme_color_override("font_hover_pressed_color", Zier.GOLD_HELL)
		hc.add_theme_stylebox_override("focus", Zier.fokus_rand(6, 2))
		hc.toggled.connect(func(on): intro_hc = on)
		v.add_child(hc)
	if chapter_note != "":
		v.add_child(_para(chapter_note, 14, TEAL))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	var go := func(): game.start_game(intro_new, intro_diff, intro_hc, intro_cls, intro_fall)
	primary_btn = _button(_taste("  %s  [E]  " % ("Die Nacht betreten" if intro_new else "Weiterspielen")), true, go)
	btns.add_child(primary_btn)
	# zurück zum Vorhang (wie Esc und B)
	var zurueck: Callable = secondary
	btns.add_child(_button("  Zurück  ", false, zurueck))
	(overlay.get_meta("fuss", v) as Control).add_child(btns)   # unten an der Tafel, ohne Rollen (titelbuehne.gd)
	if not intro_new:
		var nb := _button("  Neue Figur anlegen  ", false, func(): pass)
		for c in nb.pressed.get_connections():
			nb.pressed.disconnect(c.callable)
		nb.pressed.connect(func():
			game.sfx.play("ui")
			intro_new = true
			_render_intro())
		v.add_child(nb)
		v.add_child(_para("„Neue Figur anlegen“ löscht den Spielstand, sobald die neue Figur die Nacht betritt.", 12, Color(DIM, 0.7)))
	primary = go
	secondary = zurueck
	if _intro_fk >= 0 and pad_aktiv:
		fokus_setze(overlay, _intro_fk)
	else:
		primary_btn.grab_focus()
