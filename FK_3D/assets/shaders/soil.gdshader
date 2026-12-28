shader_type spatial;
// Ackerfurchen (rendering/FieldPlants.gd): Farbe aus den Eckpunkten, im Winter Schnee auf den Kämmen
global uniform float season_snow;

void fragment() {
	vec3 c = COLOR.rgb;
	float kamm = smoothstep(0.32, 0.46, c.r);
	if (!OUTPUT_IS_SRGB) c = c * c * (0.55 + 0.45 * c);      // sRGB-Töne nach linear. Browser und Handy rechnen gleich in sRGB, dort wären die Felder fast schwarz
	ALBEDO = mix(c, vec3(0.88, 0.92, 0.98), season_snow * mix(0.35, 0.9, kamm));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Browser und Handy: Licht mit Schatten wird als eigene Schicht dazugezählt, ebener Boden wäre sonst neongrün.
// boden_sonne stellt GraphicsSettings.sonne_schatten() ein: 1, wenn die Sonne keinen Schatten wirft
global uniform float boden_sonne;
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? boden_sonne : 1.0);
}
#endif
