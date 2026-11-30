class_name Webtempo extends RefCounted
# Rechnet der Browser mit Beschleunigung? (4.6.3) Das Spiel ist WebAssembly; Browser übersetzen es beim Laden in
# Maschinencode (JIT). Edge schaltet das in seinem Sicherheitsmodus („Sicherheit im Web verbessern“, Stufe
# „Ausgewogen“ für selten besuchte Seiten) ab, Chrome auf Wunsch auch („JavaScript-Optimierung“): Dann wird jeder
# Befehl einzeln gedeutet, und alles läuft 20- bis 40-mal langsamer. Genau so sah das Protokoll vom 30.11. aus: Die
# Abstandskarte des Geländes (reine Rechnung) brauchte 1,4 s statt 0,05 s, das Titelvideo 150 ms je Bild statt 5.
# Darum misst das Spiel beim Start eine kurze Schleife in JavaScript (mit JIT wenige Millisekunden, ohne weit über
# 50) und eine in GDScript, schreibt beides ins Protokoll („RECHENTEMPO …“) und zeigt auf dem Titel, was zu tun ist.
# Einhängepunkte: protokoll.gd (_ready misst), titelbuehne.gd (_ready zeigt den Hinweis).

const JS_GRENZE := 60.0     # ms für die JavaScript-Schleife: mit JIT auch auf alten Handys unter 25
static var js_ms := -1.0
static var gd_ms := -1.0
static var ohne_jit := false
static var gemessen := false

static func messen() -> String:
	gemessen = true
	if not OS.has_feature("web"):
		return ""
	var r = JavaScriptBridge.eval("(function(){var t=performance.now(),s=0;for(var i=0;i<2000000;i++){s=(s+i*7)%1000003;}return (performance.now()-t)+'|'+s;})()", true)
	js_ms = float(str(r).get_slice("|", 0)) if r != null else -1.0
	var u := Time.get_ticks_usec()
	var s := 0
	for i in 100000:
		s = (s + i * 7) % 1000003
	gd_ms = (Time.get_ticks_usec() - u) / 1000.0
	ohne_jit = js_ms > JS_GRENZE or "--ohne-jit-zeigen" in OS.get_cmdline_user_args() or Spiel.web_frage("ohnejit")
	return "RECHENTEMPO JavaScript-Schleife %.1f ms (mit Beschleunigung unter %d), GDScript-Schleife %.1f ms · %s" % [
		js_ms, int(JS_GRENZE), gd_ms, "OHNE BESCHLEUNIGUNG: der Browser deutet das Spiel Befehl für Befehl (Edge: Sicherheitsmodus)" if ohne_jit else "Beschleunigung an"]

static func edge() -> bool:
	if not OS.has_feature("web"):
		return false
	return str(JavaScriptBridge.eval("navigator.userAgent", true)).contains("Edg/")

static func text() -> String:
	if edge():
		return "Edge rechnet dieses Spiel gerade ohne Beschleunigung (Sicherheitsmodus). So läuft es 20- bis 40-mal zu langsam.\nAbhilfe: Einstellungen › Datenschutz, Suche und Dienste › Sicherheit › „Sicherheit im Web verbessern“ › Ausnahmen › diese Seite hinzufügen (oder den Schalter aus), dann die Seite neu laden."
	return "Der Browser rechnet dieses Spiel gerade ohne Beschleunigung. So läuft es 20- bis 40-mal zu langsam.\nAbhilfe in Chrome: Einstellungen › Datenschutz und Sicherheit › Website-Einstellungen › „JavaScript-Optimierung und ‑Sicherheit“ für diese Seite erlauben, dann die Seite neu laden."

# Hinweis oben auf dem Titel (nur wenn gemessen langsam)
static func hinweis(eltern: Control) -> void:
	if not ohne_jit:
		return
	var p := PanelContainer.new()
	p.name = "Tempohinweis"
	p.add_theme_stylebox_override("panel", Zier.stil("dunkel"))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 18
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(760.0, eltern.get_viewport_rect().size.x - 60.0), 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Zier.schrift("text"))
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Zier.GOLD_HELL)
	p.add_child(l)
	eltern.add_child(p)
