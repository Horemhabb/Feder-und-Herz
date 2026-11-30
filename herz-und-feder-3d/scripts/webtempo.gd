class_name Webtempo extends RefCounted
# Rechnet der Browser mit Beschleunigung? (4.6.3) Das Spiel ist WebAssembly; Browser übersetzen es beim Laden in
# Maschinencode (JIT). Edge schaltet das in seinem Sicherheitsmodus („Sicherheit im Web verbessern“, Stufe
# „Ausgewogen“ für selten besuchte Seiten) ab, Chrome auf Wunsch auch („JavaScript-Optimierung“): Dann wird jeder
# Befehl einzeln gedeutet, und alles läuft 10- bis 30-mal langsamer. Genau so sah das Protokoll vom 30.11. aus: Die
# Abstandskarte des Geländes (reine Rechnung) brauchte 1,4 s statt 0,05 s, das Titelvideo 150 ms je Bild statt 5.
# Darum misst das Spiel beim Start drei kurze Dinge: eine Schleife mit Funktionsaufrufen in JavaScript, dieselbe Art
# Rechnung in GDScript (läuft als WebAssembly) und zum Vergleich Sortieren und JSON im Browser selbst (fest eingebaut,
# mit und ohne JIT gleich schnell). Gezählt werden die Verhältnisse, nicht die Millisekunden: Ein langsames Handy ist
# überall langsam, ein Browser ohne JIT nur bei den Schleifen. Gemessen in Chromium (Node mit und ohne JIT):
# JavaScript/Vergleich mit JIT 0,05 bis 0,1, ohne 1,0 bis 1,1. Ergebnis im Protokoll („RECHENTEMPO …“), auf dem Titel
# steht dann, was zu tun ist.
# Einhängepunkte: protokoll.gd (_ready misst), titelbuehne.gd (_ready zeigt den Hinweis).

const JS_GRENZE := 0.4      # JavaScript-Schleife durch Vergleich: darüber rechnet JavaScript ohne JIT
const GD_GRENZE := 5.0      # GDScript-Schleife durch Vergleich: darüber rechnet WebAssembly ohne JIT (Liftoff, die schnelle
                            # erste Übersetzung in Chromium, kommt auf 2; gedeutet weit über 10)
static var js_ms := -1.0
static var gd_ms := -1.0
static var fest_ms := -1.0
static var ohne_jit := false
static var gemessen := false

static func messen() -> String:
	gemessen = true
	if not OS.has_feature("web"):
		return ""
	var r = JavaScriptBridge.eval("""(function(){
		function schleife(){var t=performance.now();var o={v:0};function f(q,i){q.v=(q.v+i)|0;return q.v&255;}var s=0;for(var i=0;i<1000000;i++){s+=f(o,i);}return performance.now()-t;}
		function fest(){var x=new Float64Array(300000);for(var i=0;i<x.length;i++)x[i]=Math.sin(i)*1000;var t=performance.now();x.sort();JSON.parse(JSON.stringify(Array.from(x.subarray(0,50000))));return performance.now()-t;}
		schleife();var a=schleife(),b=fest();return a+'|'+b;})()""", true)
	js_ms = float(str(r).get_slice("|", 0)) if r != null else -1.0
	fest_ms = float(str(r).get_slice("|", 1)) if r != null else -1.0
	var u := Time.get_ticks_usec()
	var o := {"v": 0}
	var s := 0
	for i in 100000:
		s += _f(o, i)
	gd_ms = (Time.get_ticks_usec() - u) / 1000.0
	var js_v := js_ms / maxf(0.1, fest_ms)
	var gd_v := gd_ms / maxf(0.1, fest_ms)
	ohne_jit = js_v > JS_GRENZE or gd_v > GD_GRENZE or "--ohne-jit-zeigen" in OS.get_cmdline_user_args() or Spiel.web_frage("ohnejit")
	return "RECHENTEMPO JavaScript-Schleife %.1f ms, GDScript-Schleife %.1f ms, Vergleich (fest eingebaut) %.1f ms · Verhältnis JavaScript %.2f (ohne JIT über %.1f), GDScript %.2f (ohne JIT über %.1f) · %s" % [
		js_ms, gd_ms, fest_ms, js_v, JS_GRENZE, gd_v, GD_GRENZE, "OHNE BESCHLEUNIGUNG: der Browser deutet das Spiel Befehl für Befehl (Edge: Sicherheitsmodus)" if ohne_jit else "Beschleunigung an"]

# Höchstens so viele Physikschritte je Bild im Browser (Vorgabe der Engine: 8). Kommt ein Bild zu spät, holt die Engine
# die Physik nach; kostet jeder Schritt viel, wird das nächste Bild dadurch noch später, und so fort (im Protokoll vom
# 30.11.: 8 Schritte je Bild, „welt-physik“ 126 ms). Mit 5 läuft das Spiel unter 12 Bildern/s etwas langsamer, statt
# sich festzurechnen; darüber ändert sich nichts.
const WEB_SCHRITTE := 5
static func einstellen() -> void:
	if OS.has_feature("web"):
		Engine.max_physics_steps_per_frame = WEB_SCHRITTE

static func _f(o: Dictionary, i: int) -> int:
	o.v = (o.v + i) & 0xffffff
	return o.v & 255

static func edge() -> bool:
	if not OS.has_feature("web"):
		return false
	return str(JavaScriptBridge.eval("navigator.userAgent", true)).contains("Edg/")

static func text() -> String:
	if edge():
		return "Edge rechnet dieses Spiel gerade ohne Beschleunigung (Sicherheitsmodus). So läuft es 10- bis 30-mal zu langsam.\nAbhilfe: Einstellungen › Datenschutz, Suche und Dienste › Sicherheit › „Sicherheit im Web verbessern“ › Ausnahmen › diese Seite hinzufügen (oder den Schalter aus), dann die Seite neu laden."
	return "Der Browser rechnet dieses Spiel gerade ohne Beschleunigung. So läuft es 10- bis 30-mal zu langsam.\nAbhilfe in Chrome: Einstellungen › Datenschutz und Sicherheit › Website-Einstellungen › „JavaScript-Optimierung und -Sicherheit“ für diese Seite erlauben, dann die Seite neu laden."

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
