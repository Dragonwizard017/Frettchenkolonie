shader_type spatial;
render_mode cull_disabled;
// Terrain-Shader (v15.4): Textur-Look wie vorher, plus
//  - Jahreszeiten: Vegetations-Tönung (Frühling/Sommer/Herbst/Winter) und SCHNEE
//    auf nach oben zeigenden Flächen (blockig, passend zum Pixel-Look)
//  - Realismus-Modus (optional): Makro-Variation gegen Textur-Wiederholung und
//    wandernde Wolkenschatten
// Alle Werte kommen als GLOBALE Shader-Parameter (siehe GraphicsSettings.gd).

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform float veg = 1.0;            // 1 = Gras/Wald, 0 = Fels/Strand (wie stark die Saison-Tönung wirkt)
uniform float is_side = 0.0;        // 1 = Klippen-Seitenfläche
uniform float base_roughness = 0.9;
// v16.25 Holzspielzeug-Look: weiche Grundfarbe aus der Biom-Karte, die Kachel-Textur bleibt nur als Hauch
uniform sampler2D biome_map : source_color, filter_linear, repeat_disable;   // 1 Texel je Kachel, Alpha = Saison-Wirkung
uniform vec2 map_size = vec2(1.0);
uniform vec3 side_color : source_color = vec3(0.6, 0.45, 0.3);
uniform float tex_detail = 0.10;
// Gemalte Struktur (tools/gen_modelle.py boden): R Gras, G Sand, B Fels, A Erde; 0.5 = unverändert
uniform sampler2D paint_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint_mask = vec4(1.0, 0.0, 0.0, 0.0);
uniform float paint_strength = 1.0;

global uniform float season_snow;        // 0..1 Schneedecke
global uniform vec3 season_grass_tint;   // Multiplikator für Vegetation
global uniform float realism_enabled;    // 0/1
global uniform float realism_cloud_shadow; // 0..1
// v16.6 Erkundung: unaufgedeckte Kacheln werden verworfen (siehe ExploreSystem.gd)
global uniform float explore_enabled;    // 0/1
global uniform sampler2D explore_mask : filter_nearest;   // R8, 1 Texel je Kachel
global uniform vec2 explore_world;       // Weltausdehnung in Welteinheiten (w*TILE, h*TILE)

varying vec3 wpos;
varying vec3 wnorm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * vnoise(p); p = p * 2.02 + vec2(11.7, 5.3); a *= 0.5; }
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;   // beidseitig gezeichnet: Licht immer nach der gesetzten Normalen
	if (explore_enabled > 0.5) {
		// Punkt leicht INS Innere der Fläche schieben, damit Seitenflächen zur Kachel gehören, zu der sie zählen
		vec3 pm = wpos - wnorm * 0.05;
		vec2 uvm = pm.xz / explore_world;
		float m = (uvm.x < 0.0 || uvm.y < 0.0 || uvm.x > 1.0 || uvm.y > 1.0) ? 0.0 : texture(explore_mask, uvm).r;
		if (m < 0.5) discard;
	}
	vec4 ground = texture(biome_map, wpos.xz / map_size);
	vec3 base = mix(ground.rgb, side_color, is_side);
	// Graskante hängt in unregelmäßigen Zacken über die Klippe
	float along = wpos.x + wpos.z;
	float hang = 0.10 + 0.13 * abs(sin(along * 4.3 + vnoise(vec2(along * 1.7, 3.0)) * 3.0)) * (0.5 + vnoise(vec2(along * 2.9, 9.0)));
	float fringe = is_side * step(0.3, veg) * smoothstep(0.012, -0.012, UV.y - hang);
	float side = is_side * (1.0 - fringe);
	base = mix(base, ground.rgb * 0.93, fringe);
	float season_amount = mix(ground.a, veg * 0.12, side);
	// Pinselstruktur, zwei Größen gegen sichtbare Wiederholung
	vec2 pv = is_side > 0.5 ? vec2(along * 0.25, UV.y * 0.30) : wpos.xz * 0.21;
	float paint = dot(texture(paint_tex, pv), paint_mask);
	float paint2 = dot(texture(paint_tex, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * pv * 0.43 + 0.37), paint_mask);
	float p = clamp(0.5 + ((paint - 0.5) + (paint2 - 0.5) * 0.45) * paint_strength * (1.0 - fringe * 0.6), 0.0, 1.0);
	base *= mix(vec3(0.62, 0.72, 0.72), vec3(1.36, 1.27, 1.06), p);
	float grain = dot(texture(albedo_tex, UV).rgb, vec3(0.3333)) - 0.2;
	base *= 1.0 + clamp(grain, -0.5, 0.5) * tex_detail * 2.0;
	base *= mix(0.94, 1.06, fbm(wpos.xz * 0.22));                       // große, weiche Flecken
	base *= mix(1.0, mix(0.80, 1.0, smoothstep(hang, hang + 0.35, UV.y)), side); // Schatten unter der Graskante
	vec3 col = base * COLOR.rgb;

	// Saison-Tönung (nur Vegetation)
	col = mix(col, col * season_grass_tint, season_amount);

	// Realismus: sanfte Makro-Variation, damit sich die Kachel-Textur weniger wiederholt
	if (realism_enabled > 0.5) {
		float m = fbm(wpos.xz * 0.35);
		col *= mix(0.90, 1.10, m);
	}

	// Schnee: nur auf nach oben zeigenden Flächen, weiche, ungleichmäßige Ränder
	float up = smoothstep(0.55, 0.9, wnorm.y);
	float n = fbm(wpos.xz * 0.55);
	float cover = smoothstep(0.30, 0.62, season_snow * 1.25 + (n - 0.5) * 0.9);
	float snow = cover * max(up * (1.0 - is_side), fringe);
	vec3 snow_col = mix(vec3(0.90, 0.93, 0.98), vec3(1.0), n * 0.6);
	col = mix(col, snow_col, snow);

	// Wolkenschatten (Realismus)
	if (realism_enabled > 0.5 && realism_cloud_shadow > 0.01) {
		float cs = fbm(wpos.xz * 0.04 + vec2(TIME * 0.35, TIME * 0.12));
		float shade = mix(1.0, 0.52 + 0.48 * smoothstep(0.38, 0.62, cs), realism_cloud_shadow);
		col *= shade;
	}

	ALBEDO = col;
	ROUGHNESS = mix(base_roughness, 0.55, snow);
	SPECULAR = mix(0.25, 0.6, snow);
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Browser und Handy: Licht mit Schatten wird als eigene Schicht dazugezählt, ebener Boden wäre sonst neongrün.
// boden_sonne stellt GraphicsSettings.sonne_schatten() ein: 1, wenn die Sonne keinen Schatten wirft
global uniform float boden_sonne;
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? boden_sonne : 1.0);
}
#endif
