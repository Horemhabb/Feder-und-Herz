class_name Einfuehrung extends Node
# Einführung für die ersten Minuten (FAHRPLAN B4): kurze Hinweise, die im passenden Moment erscheinen, je Figur einmal,
# und nach dem Erfüllen verschwinden. Immer nur einer, unten mittig wie ein Untertitel (seit 4.7), nie mitten im Kampf.
#
# Alles, was der Hinweis wissen muss, liest dieser Knoten aus dem Spiel (Wege der Figur, Gegner in der Nähe, Orte,
# Beute, Tasche, Pforte); in main.gd hängt nur das Anlegen und ein Aufruf bei der Beute (ereignis).
# Fortschritt: Spiel.wissen „ef_<id>“ (gehört zur Figur; eine neue Figur beginnt von vorn).
# Kein Hinweis kehrt ständig wieder (4.8.1): Wer ihn zweimal lange genug vor sich hatte, um ihn zu lesen, oder viermal
# überhaupt, bekommt ihn nicht mehr. Gezählt wird je Figur in Spiel.wissen („ef_<id>_gelesen1“, „ef_<id>_gezeigt1“ …);
# gesichert sind dort nur die Namen, darum je Mal ein eigener. Alte Stände ohne diese Einträge beginnen bei null.
# Schalter: Spiel.einst["einfuehrung"] (1 an, 0 aus; Menü › Einstellungen › Hilfe).
# Bilder: res://ui/szenen/lehr_<bild>.webp (laterne, trank, seelenkrug, schrein, feuer, pforte, champion, truhe; alle
# vorhanden). Fehlt eine Datei, steht der Hinweis ohne Bild da.

var game: Node
var panel: PanelContainer
var l_titel: Label
var l_text: Label
var bild_platz: Control
var tw: Tween

var aktuell := ""          # Kennung des gezeigten Hinweises, leer: keiner
var gezeigt_text := ""
var pause_t := 2.5         # Wartezeit bis zum nächsten Hinweis (zu Beginn etwas länger)
var start_pos := Vector3.INF
var pots_zuletzt := -1
var zeit := {}             # Kennung -> Sekunden, die der Hinweis schon zu sehen war
var steht_t := 0.0         # so lange steht der jetzige Hinweis schon
var gelesen := false       # der jetzige stand lang genug, um gelesen zu werden
var ausblenden := false    # der Hinweis blendet gerade aus
var champion: Node         # der Champion, auf den der Hinweis zeigt

const MAX_ZEIT := 45.0     # länger als so lange steht ein Hinweis nie; danach gilt er als gesagt
const GELESEN_MAX := 2      # so oft in Ruhe gelesen, dann gilt er als gesagt
const GEZEIGT_MAX := 4      # so oft überhaupt erschienen, auch wenn er gleich wieder weg war
const REIHE := ["laufen", "angreifen", "baum", "faehigkeit", "trank", "beute", "tasche", "feuer", "gruft", "waage", "krug", "schrein",
	"thot", "champion", "hueter", "pforte"]
const PAD_FAEHIGKEIT := ["X", "Y", "LB", "RB", "RT"]

# ---------------------------------------------------------------- Einstellung und Stand
static func an() -> bool:
	return float(Spiel.einst.get("einfuehrung", 1.0)) > 0.5

func umschalten() -> void:
	Spiel.einst["einfuehrung"] = 0.0 if an() else 1.0
	Spiel.einst_speichern()
	if not an():
		_verbergen(true)

func fertig(id: String) -> bool:
	return Spiel.gesehen("ef_" + id)

# wie oft gelesen oder gezeigt; mit plus zählt dieses Mal dazu
func _mal(id: String, was: String, plus := false) -> int:
	var n := 0
	while Spiel.gesehen("ef_%s_%s%d" % [id, was, n + 1]):
		n += 1
	if plus:
		n += 1
		Spiel.wissen["ef_%s_%s%d" % [id, was, n]] = 1   # gesichert wird es mit dem nächsten Speichern
	return n

func _oft_genug(id: String) -> bool:
	return _mal(id, "gelesen") >= GELESEN_MAX or _mal(id, "gezeigt") >= GEZEIGT_MAX

# so lange braucht man in Ruhe für einen Text: ein Moment zum Hinsehen, dann gut drei Wörter je Sekunde
static func lesezeit(text: String) -> float:
	return 1.0 + text.split(" ", false).size() * 0.3

func _erledigt(id: String) -> void:
	Spiel.merke("ef_" + id)
	if aktuell == id:
		_verbergen()
		pause_t = 3.0

# Was die Spielwelt meldet (bisher nur: eine Gabe ist aufgehoben worden)
func ereignis(was: String) -> void:
	if was == "beute" and not fertig("beute"):
		_erledigt("beute")

# ---------------------------------------------------------------- Aufbau
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# seit 4.7 unten mittig wie ein Untertitel, gleich über der kurzen Meldung (Hud.toast): links stehen die Aufgaben
	# und die Fundzeilen, dort lag der Hinweis früher darüber
	panel = PanelContainer.new()
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.z_index = 3   # über Erfahrungsbalken und Wort der Waage
	_lage()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st: StyleBox = Zier.stil("klein", 8.0).duplicate()
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", st)
	panel.set_meta("dunkel", true)
	panel.modulate.a = 0.0
	panel.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(h)
	bild_platz = Control.new()
	bild_platz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild_platz.visible = false
	h.add_child(bild_platz)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	l_titel = game.hud._label("", 15, Zier.GOLD, "zier")
	v.add_child(l_titel)
	l_text = game.hud._label("", 18, Hud.PARCH)
	l_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_text.custom_minimum_size = Vector2(440, 0)
	v.add_child(l_text)
	game.hud.root.add_child(panel)
	_stand_pruefen()

# eine Figur, die schon weit ist, braucht keine Einführung mehr: alles gilt als gesagt (einmal, beim ersten Anlegen)
func _stand_pruefen() -> void:
	if not Spiel.gesehen("ef_start"):
		Spiel.wissen["ef_start"] = 1
		if Spiel.max_fall > 1 or Spiel.lvl > 4:
			for id in REIHE:
				Spiel.wissen["ef_" + id] = 1
		if Spiel.hat_stand:   # vor dem Anlegen einer Figur gibt es noch nichts zu speichern
			Spiel.speichern()

# ---------------------------------------------------------------- Lage im Spiel
func _kampf() -> bool:
	var hp: Vector3 = game.hero.global_position
	for f in game.live_foes():
		if f.state != Foe.St.SLEEP and (f.global_position - hp).length() < 16.0:
			return true
	return game.boss_awake and is_instance_valid(game.boss) and game.boss.state != Foe.St.DEAD

# ein schlafender Gegner (kein Hüter) im Umkreis: Zeit, etwas zu erklären
func _gegner_nah(r: float) -> bool:
	var hp: Vector3 = game.hero.global_position
	for f in game.live_foes():
		if f != game.boss and (f.global_position - hp).length() < r:
			return true
	return false

func _ort_nah(art: String, r: float) -> bool:
	var hp: Vector3 = game.hero.global_position
	for s in game.orte.sites:
		if s.kind == art and not s.done and (s.pos - hp).length() < r:
			return true
	return false

func _faehigkeit_slot() -> int:
	var o: Array = game.hero.ORDER
	for i in mini(5, o.size()):
		if Spiel.gelernt(o[i]) and o[i] != "potion":
			return i
	return -1

func _tasten(taste: String, pad: String, touch: String) -> String:
	if game.touch:
		return touch
	return pad if game.pad else taste

# ---------------------------------------------------------------- die Hinweise
# Rückgabe: {titel, text, bild, wenn (zeigen?), erfuellt (schon getan?)}. Die Texte stehen hier, nicht in worte.gd:
# sie hängen an Tasten, nicht an der Geschichte.
func _def(id: String) -> Dictionary:
	var h: Hero = game.hero
	match id:
		"laufen":
			return {"titel": "LAUFEN", "bild": "laterne",
				"text": _tasten("W A S D laufen. Die linke Maustaste gedrückt halten geht auch.", "Linker Stick: laufen.", "Den Finger auf den Boden legen und halten: die Figur läuft dorthin."),
				"wenn": true,
				"erfuellt": start_pos != Vector3.INF and (h.global_position - start_pos).length() > 4.0}
		"angreifen":
			return {"titel": "ANGREIFEN", "bild": "",
				"text": _tasten("Linke Maustaste auf einen Gegner: angreifen. Gedrückt halten schlägt weiter zu.", "A halten: angreifen. Der rechte Stick zielt.", "Einen Gegner antippen: angreifen."),
				"wenn": _gegner_nah(30.0) and not _kampf(),
				"erfuellt": h.hits > 0}
		"baum":
			return {"titel": "FÄHIGKEITEN LERNEN", "bild": "",
				"text": _tasten("Taste K öffnet den Fähigkeitenbaum. Dort gibst du deine Punkte aus.", "Steuerkreuz nach oben öffnet den Fähigkeitenbaum. Dort gibst du deine Punkte aus.", "„Fähigk.“ oben rechts öffnet den Fähigkeitenbaum. Dort gibst du deine Punkte aus."),
				# seit 4.7 gleich nach den ersten Schritten: wer mit freien Punkten und ohne Fähigkeit beginnt, soll nicht
				# erst einen Kampf lang suchen
				"wenn": _faehigkeit_slot() < 0 and Spiel.tree_points() > 0 and fertig("laufen") and not _kampf(),
				"erfuellt": _faehigkeit_slot() >= 0}
		"faehigkeit":
			var i := _faehigkeit_slot()
			var nm := ""
			if i >= 0:
				nm = str(h.SK[h.ORDER[i]].name)
			return {"titel": "FÄHIGKEIT", "bild": "",
				"text": _tasten("%s: %s." % [nm, "Rechte Maustaste" if i == 4 else "Taste %d" % (i + 1)],
					"%s: %s." % [nm, PAD_FAEHIGKEIT[maxi(i, 0)]], "%s: das Symbol unten antippen." % nm),
				"wenn": i >= 0 and _gegner_nah(30.0) and not _kampf(),
				"erfuellt": h.casts > 0}
		"trank":
			return {"titel": "ROTBIER", "bild": "trank",
				"text": _tasten("Taste Q: Rotbier der Sachmet trinken. Es heilt.", "LT: Rotbier der Sachmet trinken. Es heilt.", "Das Rotbier unten antippen. Es heilt."),
				"wenn": h.hp < h.max_hp * 0.6 and Spiel.pots > 0 and not _naher_kampf(7.0),
				"erfuellt": false}   # erledigt sich, sobald ein Rotbier getrunken ist (tick)
		"beute":
			return {"titel": "BEUTE", "bild": "truhe",
				"text": "Was am Boden liegt, hebst du auf, wenn du darüber gehst. Ist der Platz noch leer, legt es sich gleich an, sonst wandert es in die Tasche.",
				"wenn": _beute_nah(16.0) and not _kampf(),
				"erfuellt": false}   # Aufruf ereignis("beute") aus main.gd
		"tasche":
			return {"titel": "TASCHE", "bild": "truhe",
				"text": _tasten("Taste I öffnet die Tasche: Ausrüstung, Werte, Material.", "Steuerkreuz nach unten öffnet die Tasche: Ausrüstung, Werte, Material.", "„Tasche“ oben rechts öffnet sie: Ausrüstung, Werte, Material."),
				"wenn": fertig("beute") and not _kampf(),
				"erfuellt": game.hud.bag_open}
		"feuer":
			return {"titel": "FEUERSCHALE", "bild": "feuer",
				"text": "Geh nah heran, dann entzündet sie sich. Das heilt etwas, und nach einer Niederlage erwachst du an einer brennenden Schale in der Nähe.",
				"wenn": _ort_nah("feuer", 12.0) and not _kampf(),
				"erfuellt": game.orte.count("feuer", true) > 0}
		"gruft":
			# Nebengruft (gruft.gd, 4.6): beim ersten Grabeingang
			return {"titel": "GRABEINGANG", "bild": "",
				"text": "Eine Treppe führt in eine Nebengruft. Freiwillig: unten ist es dunkel, es gibt Fallen, einen Schatz und einen Wächter. Geh auf die Stufen, um hinabzusteigen.",
				"wenn": game.gruft != null and game.gruft.eingang_nah(14.0) and not _kampf(),
				"erfuellt": Spiel.gesehen("gruft_betreten")}
		"waage":
			# seit 4.3.5: sobald sich die Waage zum ersten Mal bewegt hat; erfüllt, wenn ihre Erklärung einmal offen war
			return {"titel": "HERZWAAGE", "bild": "",
				"text": _tasten("Die Waage über der Leiste wiegt dein Herz: leicht durch Maat, schwer durch Isfet. Fahr mit der Maus darüber, dann steht dort, was sie bewirkt.",
					"Die Waage über der Leiste wiegt dein Herz: leicht durch Maat, schwer durch Isfet. Das wirkt auf deine Werte und auf das Ende der Nacht.",
					"Die Waage über der Leiste wiegt dein Herz: leicht durch Maat, schwer durch Isfet. Tipp sie an, dann steht dort, was sie bewirkt."),
				"wenn": Spiel.herz != 0.0 and not _kampf(),
				"erfuellt": game.hud.herzwaage != null and game.hud.herzwaage.erklaert}
		"krug":
			return {"titel": "SEELENKRUG", "bild": "seelenkrug",
				"text": "Geh nah heran. Du kannst das Herz freilassen oder den Krug aufbrechen und plündern. Beides bleibt nicht ohne Folgen.",
				"wenn": _ort_nah("krug", 12.0) and not _kampf(),
				"erfuellt": game.orte.count("krug", true) > 0}
		"schrein":
			return {"titel": "SCHREIN", "bild": "schrein",
				"text": "Geh nah heran, dann segnet dich der Gott für eine Weile.",
				"wenn": _ort_nah("schrein", 12.0) and not _kampf(),
				"erfuellt": game.orte.count("schrein", true) > 0}
		"thot":
			return {"titel": "SCHREIN DES THOT", "bild": "schrein",
				"text": _tasten("Taste E: Hier verteilst du deine Fähigkeitenpunkte neu.", "A: Hier verteilst du deine Fähigkeitenpunkte neu.", "Antippen: Hier verteilst du deine Fähigkeitenpunkte neu."),
				"wenn": not game.orte.thot.is_empty() and (game.orte.thot.pos - h.global_position).length() < 12.0 and not _kampf(),
				"erfuellt": not game.orte.thot.is_empty() and get_tree().paused and game.orte.near_thot()}
		"champion":
			return {"titel": "CHAMPION", "bild": "champion",
				"text": "Ein Champion trägt einen Beinamen, der verrät, was er kann. Er hält mehr aus und bringt mehr Erfahrung.",
				"wenn": _champion_nah(26.0) and not _kampf(),
				"erfuellt": champion != null and is_instance_valid(champion) and champion.state == Foe.St.DEAD}
		"hueter":
			return {"titel": "DER HÜTER", "bild": "",
				"text": _tasten("Sein Angriff kündigt sich am Boden an: Leertaste weicht aus. Ist er erschöpft, nimmt er mehr Schaden.", "Sein Angriff kündigt sich am Boden an: B weicht aus. Ist er erschöpft, nimmt er mehr Schaden.", "Sein Angriff kündigt sich am Boden an: „Ausweichen“ unten rechts. Ist er erschöpft, nimmt er mehr Schaden."),
				"wenn": is_instance_valid(game.boss) and not game.boss_awake and float(game.kills) / maxf(1.0, game.total) >= 0.6 and not _kampf(),
				"erfuellt": game.boss_awake}
		"pforte":
			return {"titel": "DIE PFORTE", "bild": "pforte",
				"text": _tasten("Sie steht offen. Geh hinein, wenn du so weit bist: Dahinter beginnt die nächste Stunde.", "Sie steht offen. Geh hinein, wenn du so weit bist: Dahinter beginnt die nächste Stunde.", "Sie steht offen. Geh hinein, wenn du so weit bist: Dahinter beginnt die nächste Stunde."),
				"wenn": game.gate != null and not _kampf(),
				"erfuellt": game.gate != null and not game.gate_ask}
	return {}

func _naher_kampf(r: float) -> bool:
	var hp: Vector3 = game.hero.global_position
	for f in game.live_foes():
		if f.state != Foe.St.SLEEP and (f.global_position - hp).length() < r:
			return true
	return false

func _beute_nah(r: float) -> bool:
	var hp: Vector3 = game.hero.global_position
	for b in game.loot:
		if is_instance_valid(b) and b.kind == "item" and (b.global_position - hp).length() < r:
			return true
	return false

func _champion_nah(r: float) -> bool:
	var hp: Vector3 = game.hero.global_position
	for f in game.live_foes():
		if f.elite != "" and f != game.boss and (f.global_position - hp).length() < r:
			champion = f
			return true
	return false

# ---------------------------------------------------------------- Takt
func _process(delta: float) -> void:
	if game == null or not game.started or game.hero == null:
		return
	tick(delta)

func tick(delta: float) -> void:
	var h: Hero = game.hero
	if start_pos == Vector3.INF:
		start_pos = h.global_position
		pots_zuletzt = Spiel.pots
	# Rotbier getrunken?
	if Spiel.pots < pots_zuletzt and not fertig("trank"):
		_erledigt("trank")
	pots_zuletzt = Spiel.pots
	if not an():
		_verbergen(true)
		return
	# was schon getan ist, wird nie mehr gezeigt
	for id in REIHE:
		if not fertig(id) and bool(_def(id).get("erfuellt", false)):
			_erledigt(id)
	# 4.7: auch nicht, solange eine Ankündigung in der Mitte steht (Hüter gefallen, Hinweis zur Grafikkarte): ein Hinweis zur Zeit
	var frei: bool = not get_tree().paused and game.hud.overlay == null and not is_instance_valid(game.hud.ann_box) and not h.dead and game.cine_t <= 0.0 and not Szene.laeuft()
	if aktuell != "":
		var d := _def(aktuell)
		if not frei or not bool(d.get("wenn", false)):
			if _oft_genug(aktuell):
				_erledigt(aktuell)
				return
			_verbergen()   # später noch einmal; die Zeit läuft nur, solange er steht
			pause_t = 0.8
			return
		zeit[aktuell] = float(zeit.get(aktuell, 0.0)) + delta
		if float(zeit[aktuell]) > MAX_ZEIT:
			_erledigt(aktuell)
			return
		steht_t += delta
		if not gelesen and steht_t >= lesezeit(str(d.text)):
			gelesen = true
			_mal(aktuell, "gelesen", true)
		_ueber_meldung()
		_fuellen(d)
		return
	if not frei:
		return
	pause_t -= delta
	if pause_t > 0.0:
		return
	for id in REIHE:
		if fertig(id):
			continue
		var d := _def(id)
		if bool(d.get("wenn", false)):
			if _oft_genug(id):
				_erledigt(id)   # zuletzt endete die Stunde, während er stand
				continue
			_zeigen(id, d)
			return

# ---------------------------------------------------------------- Anzeige
func _fuellen(d: Dictionary) -> void:
	var t: String = d.text
	if t != gezeigt_text:
		gezeigt_text = t
		l_text.text = t

# Lage: am Rechner unten mittig über der kurzen Meldung. Am Handy steht dort die Figur (die Kamera folgt ihr in der
# Bildmitte, und 600 E Höhe lassen über der Leiste keinen Platz), darum oben mittig zwischen Aufgaben und Knöpfen.
func _lage() -> void:
	var handy: bool = game != null and game.touch
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP if handy else Control.PRESET_CENTER_BOTTOM)
	panel.grow_vertical = Control.GROW_DIRECTION_END if handy else Control.GROW_DIRECTION_BEGIN
	panel.offset_top = 66.0 if handy else game.hud.meldung_oben() - 8.0
	panel.offset_bottom = panel.offset_top
	if handy:   # in der Lücke zwischen Aufgaben und „Menü“ (4.8.1)
		var l: Vector2 = game.hud.handy_luecke()
		panel.offset_left = (l.x + l.y - game.hud.root.size.x) / 2.0
		panel.offset_right = panel.offset_left
		if l_text:
			l_text.custom_minimum_size.x = clampf(l.y - l.x - (124.0 if bild_platz.visible else 28.0), 260.0, 440.0)

# eine lange Meldung wächst nach oben (4.8.1): der Hinweis rückt mit
func _ueber_meldung() -> void:
	if not game.touch and absf(panel.offset_bottom - (game.hud.meldung_oben() - 8.0)) > 0.5:
		_lage()

func _zeigen(id: String, d: Dictionary) -> void:
	aktuell = id
	steht_t = 0.0
	gelesen = false
	_mal(id, "gezeigt", true)
	gezeigt_text = ""
	l_titel.text = d.titel
	_fuellen(d)
	# Bild daneben, wenn es eines gibt
	for k in bild_platz.get_children():
		k.queue_free()
	bild_platz.visible = false
	var pfad := "res://ui/szenen/lehr_%s.webp" % str(d.bild)
	if str(d.bild) != "" and ResourceLoader.exists(pfad):
		var r := Zier.bildrahmen(load(pfad), Vector2(76, 76), "")
		bild_platz.add_child(r)
		bild_platz.custom_minimum_size = r.get_combined_minimum_size()
		bild_platz.visible = true
	_lage()   # erst jetzt steht fest, ob ein Bild daneben Platz braucht
	panel.visible = true
	ausblenden = false
	if tw:
		tw.kill()
	tw = create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.35)

func _verbergen(sofort := false) -> void:
	aktuell = ""
	if sofort and panel != null:
		if tw:
			tw.kill()
		ausblenden = false
		panel.visible = false
		panel.modulate.a = 0.0
		return
	if panel == null or not panel.visible or ausblenden:
		return
	ausblenden = true
	if tw:
		tw.kill()
	tw = create_tween()
	tw.tween_property(panel, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func():
		ausblenden = false
		if aktuell == "":
			panel.visible = false)
