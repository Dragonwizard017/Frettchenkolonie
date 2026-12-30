extends Fassung
## Schleuse ab Stufe 3: Papierboote schleusen. Das Tor darf erst auf, wenn das Wasser auf beiden Seiten gleich hoch steht.

var links: float = 0.40
var rechts: float = 0.22
var _ziel: float = 0.40
var _tor: Node3D = null
var _rad: Node3D = null
var _wasser: Array = []
var _boot: Node3D = null
var _bx: float = -0.95                          # Stelle des Boots auf seinem Weg, von seinem Start aus
var _fahrt: float = -1.0
var _q: float = 0.0
var _linie: MeshInstance3D = null
var _strudel: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.05, 0.66, 0.0); feld_kamera = Vector3(0.0, 1.05, 2.25); feld_breite = 1.05

func titel() -> String: return "Boote schleusen"
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: rechts Wasser einlassen oder ablassen. [E]: Tor auf, wenn beide Seiten gleich hoch stehen"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": true, "n": 3, "t": 15.0, "v": 7.0, "s": [
	["s", "Neu: Links wartet ein Papierboot. Das Wasser rechts steht noch auf einer anderen Höhe."],
	["m", "Nach oben: rechts läuft Wasser ein. Nach unten: es läuft ab. In der Mitte steht es still."],
	["e", "[E] drücken, wenn der Strich grün ist: Das Tor geht auf, das Boot fährt hinüber."]]}

func aufbauen() -> void:
	dauer = 34.0; anzahl = menge(10, 3); _wort = "Wasser angleichen"; blick(Vector3(0.0, 1.05, 2.25), Vector3(0.05, 0.64, 0.0))
	teil("Schleuse"); _tor = teil("Schleusentor"); _rad = teil("Schleusenrad"); _rad.position = Vector3(0.0, 1.32, 0.29)
	for i in 2:
		var m := BoxMesh.new(); m.size = Vector3(0.93, 1.0, 0.42); var s: StandardMaterial3D = stoff(Color(0.31, 0.68, 0.86, 0.80), 0.0, true); s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL; _wasser.append(form(m, s, Vector3.ZERO))
	_linie = quader(Vector3(0.92, 0.014, 0.02), Color("ffc15e"), Vector3(0.50, 0, 0.225), null, 1.0); _strudel = funken(Color("d5f0fb"), Vector3(0.8, 0.3, 0.1), 20, 0.02); _neu()

func _neu() -> void:
	_boot = teil("Papierboot"); _boot.position = Vector3(-0.95, links, 0.05); _bx = -0.95; _fahrt = -1.0; var alt: float = _ziel
	while absf(_ziel - alt) < 0.13: _ziel = zufall.randf_range(0.16, 0.58)

func schritt(dt: float) -> void:
	_pause -= dt
	if _fahrt < 0.0: links = move_toward(links, _ziel, dt * 0.45); rechts = clampf(rechts + zeiger.y * 0.34 * dt, 0.10, 0.62)
	else: rechts = lerpf(rechts, links, minf(1.0, dt * 8.0))
	for i in 2:
		var h: float = links if i == 0 else rechts; (_wasser[i] as Node3D).position = Vector3(-0.50 + i, h * 0.5, -0.03); (_wasser[i] as Node3D).scale.y = h
	_linie.position.y = links; var gut: bool = absf(links - rechts) < 0.030 * leicht; farbe(_linie, Color("58d26a") if gut else Color("ffc15e"))
	_strudel.emitting = absf(zeiger.y) > 0.15 and _fahrt < 0.0; _strudel.position.y = rechts; _laut -= dt
	if _laut <= 0.0 and _strudel.emitting: _laut = 0.8; klang.emit("water", 1.0 + 0.4 * zeiger.y)
	var auf: float = clampf(_fahrt * 4.0, 0.0, 1.0) if _fahrt < 0.8 else clampf((1.05 - _fahrt) * 4.0, 0.0, 1.0)
	_tor.position.y = 0.62 * maxf(0.0, auf); _rad.rotation.z = -auf * 5.0
	if _fahrt < 0.0:
		_bx = move_toward(_bx, -0.45, dt * 0.9); _boot.position = Vector3(_bx, links + 0.004 * sin(zeit * 4.0), 0.05); _boot.rotation.z = 0.05 * sin(zeit * 3.0)
		if gedrueckt and _pause <= 0.0:
			_pause = 0.25; var e: float = absf(links - rechts); _q = clampf(1.0 - (e - 0.022 * leicht) / 0.07, 0.0, 1.0)
			if _q <= 0.0 or absf(links - _ziel) > 0.01: strafe(0.3); _wort = "Noch nicht gleich hoch, das Tor klemmt"; klang.emit("pick", 0.7); return
			_fahrt = 0.0; _wort = "Freie Fahrt!" if _q > 0.9 else "Es schaukelt etwas"; klang.emit("hammer", 0.9)
	else:
		_fahrt += dt * 1.15; _boot.position = Vector3(lerpf(-0.45, 1.05, smoothstep(0.1, 1.0, _fahrt)), rechts, 0.05); _boot.rotation.z = (1.0 - _q) * 0.4 * sin(zeit * 14.0)
		if _fahrt >= 1.05:
			_punkte += _q; nr += 1; _boot.queue_free(); klang.emit("bubble", 1.6)
			if nr >= anzahl: fertig = true
			else: _neu()

func zug() -> Array: return [Vector2(0, clampf((links - rechts) * 14.0, -1, 1)), _fahrt < 0.0 and absf(links - _ziel) < 0.005 and absf(links - rechts) < 0.014 and _pause <= 0.0]
