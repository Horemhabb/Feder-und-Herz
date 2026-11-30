// Böden der Stunden (Sand, Pflaster, Gruft, Feld, Glas, Höhlenboden): Textur mit Reliefkarte und Tönung wie StandardMaterial3D,
// aber ohne sichtbare Kachel. Eine Kachel misst vier bis sechs Meter; schräg von oben sah man ihre Wiederholung als Rauten.
// Darum zweierlei, beides ohne zusätzliche Textur:
//  1. Verwürfeln (nach Inigo Quilez, „texture repetition“, Weg 3): ein weiches Rauschen teilt den Boden in Flecken von etwa
//     einer Kachel Größe. Jeder Fleck liest die Textur um ein anderes Stück verschoben; dazwischen wird weich überblendet.
//     Nur verschoben, nie gedreht: so bleibt die Reliefkarte richtig, und das Licht fällt weiter von derselben Seite.
//     Steine im Verband (Pflaster) werden nur um ganze Steine verschoben, dann laufen die Fugen weiter (Raster).
//  2. Flecken: eine sehr große, weiche Helligkeitswelle (im Mittel 1,0, ändert die Gesamthelligkeit also nicht).
// Kosten: zwei statt einem Zugriff je Textur, mit Reliefkarte vier statt zwei; das Rauschen ist reine Rechnung.
//
// Freiland (4.4, gelaende = true, Netz aus gelaende.gd): Beim Sand mit seinen großen Rippeln sah man an den Grenzen der
// verwürfelten Flecken, wie zwei Rippelfelder ineinander überblendet wurden, als Naht mit doppelten Rippeln. Darum wird
// der Sand hier nicht in Flecken verschoben, sondern fließend verzerrt (zwei Lagen Rauschen verbiegen die Koordinaten):
// Die Rippel laufen ohne Bruch über jede Kachelgrenze, krümmen sich und werden mal enger, mal weiter.
// Dazu liest der Shader eine Maske (gelaende.gd, ein Bildpunkt je Meter): Pflaster und Weg werden mit Rauschen in den
// Sand geblendet (Sand füllt zuerst die Fugen, dann weht er über die Steine), nasser Sand am Wasser ist dunkel und
// glänzt, an Mauerfüßen liegt Geröll. Windfahnen (lange helle Streifen in Windrichtung) und die Nacht am Kartenrand
// (Alpha der Eckfarben) kommen ebenfalls hinzu.
shader_type spatial;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool use_normal = true;
uniform float normal_depth = 0.9;
uniform bool use_vertex_color = false;   // Gelände: Farbflecken aus den Ecken (welt.gd › _ground, gelaende.gd)
uniform int verteilung = 1;              // 0 nur Flecken, 1 frei verschoben, 2 auf dem Raster der Steine
uniform vec2 raster_a = vec2(0.0);       // erlaubte Verschiebungen im Raster (in Kacheln)
uniform vec2 raster_b = vec2(0.0);
uniform float fleck = 0.75;              // Größe der verwürfelten Flecken in Kacheln
uniform float flecken = 0.10;            // Stärke der großen Helligkeitswelle

// Freiland (gelaende.gd)
uniform bool gelaende = false;
uniform sampler2D maske : filter_linear, repeat_disable;   // R Pflaster, G Weg, B nass, A Geröll
uniform vec4 maske_feld = vec4(0.0);     // Ursprung xz, 1 / Breite, 1 / Tiefe (Meter)
uniform float periode = 6.0;             // Kachel des Sandes in Metern
uniform sampler2D tex_pflaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_pflaster_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint_pflaster : source_color = vec4(1.0);
uniform vec4 tint_weg : source_color = vec4(1.0);
uniform float periode_pflaster = 4.0;
uniform vec2 pflaster_a = vec2(0.0);
uniform vec2 pflaster_b = vec2(0.0);

varying vec3 welt;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// weiches Wertrauschen 0..1
float rauschen(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 versatz(float i, int art, vec2 ra, vec2 rb) {
	vec2 o = sin(vec2(3.0, 7.0) * i);
	if (art == 2) {
		// ganze Steine: Vielfache der Rasterschritte, die Fugen bleiben in einer Flucht
		return floor(o.x * 6.0) * ra + floor(o.y * 6.0) * rb;
	}
	return o;
}

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// verwürfelte Textur (Weg 3), Farbe und Reliefkarte
void verwuerfelt(sampler2D ta, sampler2D tn, vec2 uv, int art, vec2 ra, vec2 rb, bool rel, out vec3 col, out vec3 nrm) {
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	nrm = vec3(0.5, 0.5, 1.0);
	if (art == 0) {
		col = texture(ta, uv).rgb;
		if (rel) {
			nrm = texture(tn, uv).rgb;
		}
		return;
	}
	float l = rauschen(uv / fleck) * 8.0;
	float ia = floor(l);
	vec2 oa = versatz(ia, art, ra, rb);
	vec2 ob = versatz(ia + 1.0, art, ra, rb);
	// textureGrad mit den Ableitungen der ungebrochenen UV: keine Mipmap-Säume an den Sprüngen
	vec3 ca = textureGrad(ta, uv + oa, gx, gy).rgb;
	vec3 cb = textureGrad(ta, uv + ob, gx, gy).rgb;
	// die Grenze folgt ein wenig dem Bild (hell/dunkel), dann wirkt sie gewachsen statt gezogen
	vec3 dd = ca - cb;
	float w = smoothstep(0.25, 0.75, fract(l) - 0.1 * (dd.x + dd.y + dd.z));
	col = mix(ca, cb, w);
	if (rel) {
		vec3 na = textureGrad(tn, uv + oa, gx, gy).rgb;
		vec3 nb = textureGrad(tn, uv + ob, gx, gy).rgb;
		nrm = mix(na, nb, w);
	}
}

void fragment() {
	vec3 col;
	vec3 nrm = vec3(0.5, 0.5, 1.0);
	float rauh = 0.93;
	float tiefe = normal_depth;
	if (!gelaende) {
		verwuerfelt(tex_albedo, tex_normal, UV, verteilung, raster_a, raster_b, use_normal, col, nrm);
		// große Welle: zwei Lagen Rauschen, etwa fünf und zwei Kacheln groß
		float m = rauschen(UV * 0.21 + 17.0) * 0.65 + rauschen(UV * 0.53 - 9.0) * 0.35;
		col *= 1.0 + flecken * (m - 0.5) * 2.0;
		col *= tint.rgb;
		if (use_vertex_color) {
			col *= COLOR.rgb;
		}
	} else {
		vec2 p = welt.xz;
		// Sand fließend verzerrt: weite Lage (etwa 80 m) und nahe Lage (etwa 11 m)
		vec2 w1 = vec2(rauschen(p * 0.012), rauschen(p * 0.012 + 31.7)) - 0.5;
		vec2 w2 = vec2(rauschen(p * 0.09 + 5.1), rauschen(p * 0.09 - 12.3)) - 0.5;
		vec2 uv = p / periode + w1 * 2.2 + w2 * 0.32;
		col = texture(tex_albedo, uv).rgb;
		if (use_normal) {
			nrm = texture(tex_normal, uv).rgb;
		}
		float m = rauschen(p * 0.035 + 17.0) * 0.65 + rauschen(p * 0.088 - 9.0) * 0.35;
		col *= 1.0 + flecken * (m - 0.5) * 2.0;
		// Windfahnen: lange, schmale Streifen feineren Sandes in Windrichtung
		vec2 wd = vec2(0.83, 0.56);
		vec2 q = vec2(dot(p, wd), dot(p, vec2(-wd.y, wd.x)));
		float fahne = rauschen(vec2(q.x * 0.07, q.y * 0.55)) * 0.7 + rauschen(vec2(q.x * 0.16, q.y * 1.4) + 4.0) * 0.3;
		col *= 1.0 + (fahne - 0.5) * 0.2;
		col *= tint.rgb * COLOR.rgb;
		vec4 mk = texture(maske, (p - maske_feld.xy) * maske_feld.zw);
		// Rauschen für Ränder, die gewachsen aussehen: zwei Lagen, etwa 1,5 m und 0,4 m
		float rr = rauschen(p * 0.7) * 0.62 + rauschen(p * 2.6 + 5.3) * 0.38;
		float pf = mk.r + mk.g;
		if (pf > 0.02) {
			vec3 pc;
			vec3 pn;
			verwuerfelt(tex_pflaster, tex_pflaster_n, p / periode_pflaster, 2, pflaster_a, pflaster_b, use_normal, pc, pn);
			pc *= mix(tint_pflaster.rgb, tint_weg.rgb, mk.g / max(pf, 0.001));
			// Sandflecken auch mitten auf dem Pflaster, an den Rändern mehr
			float decke = clamp(pf + (rr - 0.5) * 0.6 - smoothstep(0.55, 0.8, rauschen(p * 0.21 + 11.0)) * 0.3, 0.0, 1.0);
			// Höhenblende: helle Steine ragen heraus, die dunklen Fugen füllen sich zuerst mit Sand
			float stein = dot(pc, vec3(0.3, 0.5, 0.2)) / max(dot(tint_pflaster.rgb, vec3(0.3, 0.5, 0.2)), 0.05);
			float b = smoothstep(0.42, 0.62, decke + (stein - 0.5) * 0.35);
			col = mix(col, pc, b);
			nrm = mix(nrm, pn, b);
		}
		// nasser Sand am Wasser: dunkler, etwas grünlich, glänzt
		float nass = smoothstep(0.0, 1.0, mk.b + (rr - 0.5) * 0.35 * mk.b);
		col = mix(col, col * vec3(0.42, 0.44, 0.42), nass);
		rauh = mix(rauh, 0.45, nass);
		tiefe = mix(tiefe, tiefe * 0.4, nass);
		// Geröll an Mauerfüßen: Kies und Splitter, gröber nah an der Mauer
		float ge = mk.a;
		if (ge > 0.02) {
			vec2 kz = floor(p * 7.0);
			float h1 = hash(kz + 0.5);
			float h2 = hash(kz * 1.7 + 3.1);
			// runde Steinchen statt Quadrate (4.5): je Zelle ein Kiesel um einen verschobenen Mittelpunkt
			vec2 kp = fract(p * 7.0) - 0.5 - (vec2(h2, hash(kz + 7.3)) - 0.5) * 0.4;
			float rund = 1.0 - smoothstep(0.18 + 0.12 * h1, 0.3 + 0.12 * h1, length(kp * vec2(1.0, 1.3)));
			float kies = step(h1, ge * 0.55 + (rr - 0.5) * 0.3) * rund;
			vec3 kc = col * mix(vec3(0.62, 0.6, 0.58), vec3(1.15, 1.08, 0.98), h2);
			col = mix(col, kc, kies);
			col *= 1.0 - ge * 0.12;
		}
		// Kartenrand: in die Nacht
		col *= 1.0 - COLOR.a;
	}
	ALBEDO = col;
	if (use_normal) {
		NORMAL_MAP = nrm;
		NORMAL_MAP_DEPTH = tiefe;
	}
	ROUGHNESS = rauh;
}
