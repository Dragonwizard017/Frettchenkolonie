extends Fassung
## Weizen ab Stufe 3: Die Windmühle. Der Wind kommt aus allen Richtungen, die Mühle muss mit und dreht sich ohne Anschlag rundherum.
## Steht sie richtig, füllt sich der Mehlsack. Volle Säcke mit [E] wechseln. WeizenDresch (4) und WeizenStroh (5) bauen darauf auf.

const PUNKTE_KREIS: int = 26
var wind: float = 0.0                           # dorther weht es, in Bogenmaß
var kopf: float = 0.0
var sack: float = 0.0
var saecke: int = 0
var gut_t: float = 0.0
var _hin: float = 0.4
var _bis: float = 2.6
var _voll: float = 0.0
var _kopf: Node3D = null
var _kreuz: Node3D = null
var _fahne: Node3D = null
var _sack: Node3D = null
var _blaetter: CPUParticles3D = null
var _mehl: CPUParticles3D = null
var _v: float = 0.0
var _laut: float = 0.0
var _bogen: Array = []

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.80, 0.0); feld_kamera = Vector3(0.0, 1.45, 2.0)

func rund() -> bool: return true
func titel() -> String: return "Die Windmühle"
func hilfe() -> String: return "Maus oder Pfeiltasten: Mühle in den Wind drehen, dorthin, wo die Fahne herkommt. [E]: vollen Sack wechseln"
func meldung() -> String: return "%s   %d Säcke" % [_wort, saecke]
func verlauf() -> float: return clampf(zeit / dauer, 0.0, 1.0)
func guete() -> float: return clampf((gut_t / maxf(3.0, zeit) - 0.22) / 0.60, 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 15.0, "v": 4.0, "s": [
	["s", "Die goldene Kugel am Boden zeigt, woher der Wind weht. Er dreht sich immer wieder."],
	["m", "Nach links und rechts: Dreh die Flügel dorthin, rundherum so weit du willst. Dann mahlt die Mühle schnell."],
	["e", "[E] drücken, wenn der Mehlsack voll ist und hüpft. Sonst staut sich das Mehl."]]}

func aufbauen() -> void:
	dauer = 30.0 * lerpf(1.0, kurz, 0.8); _wort = "In den Wind drehen"; blick(Vector3(0.0, 1.40, 1.55), Vector3(0.0, 0.62, 0.10))
	teil("Muehlenturm").position = Vector3(0, 0, -0.25); _kopf = teil("Muehlenkopf"); _kopf.position = Vector3(0, 0.87, -0.25); _kreuz = teil("Muehlenkreuz", _kopf); _kreuz.position = Vector3(0, 0.10, 0.37); _kreuz.scale = Vector3.ONE * 0.92
	for i in PUNKTE_KREIS: var a: float = i * TAU / PUNKTE_KREIS; _bogen.append(kugel(0.016, Color("d8bc86"), Vector3(sin(a) * 0.72, 0.02, cos(a) * 0.72 - 0.25), null, 0.1))
	_fahne = Node3D.new(); add_child(_fahne); kugel(0.060, Color("ffcf4d"), Vector3.ZERO, _fahne, 0.6); var pf: MeshInstance3D = walze(0.05, 0.16, Color("cf4a3e"), Vector3(0, 0.0, -0.13), _fahne, 0.3, 0.0); pf.rotation.x = -PI * 0.5
	_sack = Node3D.new(); _sack.position = Vector3(0.66, 0.0, 0.30); add_child(_sack); var k: MeshInstance3D = kugel(0.15, Color("e8d9b4"), Vector3(0, 0.13, 0), _sack); k.scale = Vector3(1, 1.15, 0.9); walze(0.05, 0.05, Color("cf4a3e"), Vector3(0, 0.29, 0), _sack); walze(0.045, 0.07, Color("e8d9b4"), Vector3(0, 0.33, 0), _sack, 0.0, 0.085)
	_blaetter = funken(Color("9fb95a"), Vector3.ZERO, 22, 0.030); _blaetter.lifetime = 1.5; _blaetter.gravity = Vector3.ZERO; _blaetter.spread = 8.0; _blaetter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _blaetter.emission_sphere_radius = 0.30; _blaetter.emitting = true
	_mehl = splitter(Color("fffaf0"), Vector3(0.66, 0.35, 0.30), 22, 0.024)

func schritt(dt: float) -> void:
	_bis -= dt; _pause -= dt
	if _bis <= 0.0:
		_bis = zufall.randf_range(2.8, 4.0); _hin += zufall.randf_range(0.6, 1.9) * (1.0 if zufall.randf() < 0.5 else -1.0)
		_wort = "Der Wind dreht!"; klang.emit("wind", 1.4)
	wind = move_toward(wind, _hin, dt * 0.95) + 0.0; kopf = lerpf(kopf, drehsumme, minf(1.0, dt * 6.0)); var e: float = absf(wrapf(kopf - wind, -PI, PI)); var kraft: float = clampf(1.0 - (e - 0.13 * leicht) / 0.35, 0.0, 1.0)
	_v = lerpf(_v, kraft, minf(1.0, dt * 3.0)); _kopf.rotation.y = kopf; _kreuz.rotation.z -= _v * 5.0 * dt; var r := Vector3(sin(wind), 0, cos(wind)); _fahne.position = r * 0.72 + Vector3(0, 0.08 + 0.015 * sin(zeit * 5.0), -0.25); _fahne.rotation.y = wind
	_blaetter.position = r * 1.05 + Vector3(0, 0.75, -0.25); _blaetter.direction = -r; _blaetter.initial_velocity_min = 0.7; _blaetter.initial_velocity_max = 1.1
	for i in PUNKTE_KREIS: farbe(_bogen[i], Color("7ddc7a") if absf(wrapf(i * TAU / PUNKTE_KREIS - kopf, -PI, PI)) < 0.14 else Color("d8bc86"))
	_laut -= dt * (0.3 + _v)
	if _laut <= 0.0: _laut = 0.7; klang.emit("rustle", 0.7 + 0.3 * _v)
	_arbeiten(dt, kraft)

## Was die Mühle antreibt: hier den Mahlstein, später Band und Dreschwalze
func _arbeiten(dt: float, kraft: float) -> void:
	if sack < 1.0: gut_t += kraft * dt; sack = minf(1.0, sack + _v * dt / 4.2)
	else: _voll += dt; _wort = "Sack voll! Wechseln!"
	_sack.scale = Vector3(lerpf(0.55, 1.0, sack), lerpf(0.35, 1.0, sack), lerpf(0.55, 1.0, sack)); _sack.position.y = 0.06 * absf(sin(zeit * 9.0)) if sack >= 1.0 else 0.0;
	if gedrueckt and _pause <= 0.0:
		_pause = 0.25
		if sack >= 0.97: sack = 0.0; saecke += 1; _wort = "Feinstes Mehl!"; platzen(_mehl, Vector3(0.66, 0.35, 0.30)); klang.emit("bubble", 1.4)
		else: sack = maxf(0.0, sack - 0.2); gut_t = maxf(0.0, gut_t - 0.6); _wort = "Der ist noch nicht voll"; klang.emit("rustle", 0.6)

func zug() -> Array: return [dreh_ziel(wrapf(wind - drehsumme, -PI, PI)), sack >= 1.0 and _pause <= 0.0]
