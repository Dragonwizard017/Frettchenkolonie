class_name WarmLight
extends RefCounted
## Grundlicht des Spiels (v16.25): honigfarbene Sonne, weiche warme Schatten, morgens rosig, abends golden,
## nachts dunkelblau statt schwarz. EINE Stelle für alle Werte: GameController (jedes Bild) und Main (Startwerte).
## Jahreszeit (SeasonVisuals) und Realismus-Modus (RealismFX) legen ihre Töne danach darüber.

const SONNE: Color = Color(1.0, 0.94, 0.80)
const SONNE_MORGEN: Color = Color(1.0, 0.90, 0.80)
const SONNE_ABEND: Color = Color(1.0, 0.81, 0.58)
const MOND: Color = Color(0.52, 0.64, 1.0)
const GEGENLICHT: Color = Color(1.0, 0.94, 0.86)
const SCHATTEN: Color = Color(0.42, 0.41, 0.42)            # Umgebungslicht bei Tag: neutral statt blau
const SCHATTEN_NACHT: Color = Color(0.20, 0.24, 0.42)
const HIMMEL: Color = Color(0.66, 0.74, 0.76)
const HIMMEL_ABEND: Color = Color(0.86, 0.64, 0.50)
const HIMMEL_NACHT: Color = Color(0.04, 0.05, 0.11)

## pct = Tageszeit 0..1, night_t = Nachtanteil 0..1
static func anwenden(sonne: DirectionalLight3D, gegen: DirectionalLight3D, env: Environment, pct: float, night_t: float) -> void:
	var morgen: float = 1.0 - smoothstep(0.0, 0.14, pct)
	var abend: float = smoothstep(0.44, 0.66, pct) * (1.0 - night_t)
	var tag: Color = SONNE.lerp(SONNE_MORGEN, morgen).lerp(SONNE_ABEND, abend)
	sonne.light_energy = lerpf(1.42, 0.34, night_t)
	sonne.light_color = tag.lerp(MOND, night_t)
	if gegen != null:
		gegen.light_energy = lerpf(0.34, 0.05, night_t)
	env.ambient_light_color = SCHATTEN.lerp(SCHATTEN_NACHT, night_t)
	env.ambient_light_energy = lerpf(0.60, 0.50, night_t)
	env.background_color = HIMMEL.lerp(HIMMEL_ABEND, abend).lerp(HIMMEL_NACHT, night_t)
