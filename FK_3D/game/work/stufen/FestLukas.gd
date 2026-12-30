extends Fassung
## Versammlungsplatz auf Stufe 5: Hau den Lukas! Die Kraft steigt und fällt. Wer ganz oben zuschlägt, lässt die goldene Glocke klingen.

const HOCH: float = 1.30
const UNTEN: float = 0.24
var phase: float = 0.0
var _flug: float = -1.0
var _w: float = 0.0
var _puck: MeshInstance3D = null
var _lampen: Array = []
var _hammer: Node3D = null
var _held: Node3D = null
var _glocke: Node3D = null
var _schwung: float = 0.0
var _konfetti: CPUParticles3D = null
var _schlag: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.85, 0.0); feld_kamera = Vector3(0.0, 1.35, 2.4); feld_breite = 0.9

func titel() -> String: return "Hau den Lukas"
func hilfe() -> String: return "[E]: zuschlagen, wenn die Lämpchen links bis ganz oben leuchten. Dann fliegt das Gewicht bis zur Glocke"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Die Lämpchen links zeigen deine Kraft. Sie steigt und fällt wieder."],
	["e", "Leuchten sie bis ganz oben: [E], zuschlagen!"],
	["s", "Je voller die Kraft, desto höher fliegt das Gewicht."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(11, 3); _wort = "Tritt näher!"; blick(Vector3(0.0, 1.10, 2.55), Vector3(0.0, 0.92, 0.0))
	quader(Vector3(0.34, 1.62, 0.07), Color("d8574a"), Vector3(0, 0.86, -0.08)); quader(Vector3(0.10, 1.40, 0.08), Color("f4ead6"), Vector3(0, 0.90, -0.06)); quader(Vector3(0.80, 0.10, 0.42), Color("8a5a38"), Vector3(0, 0.05, 0.02)); walze(0.12, 0.05, Color("3a3230"), Vector3(0, 0.125, 0.16))
	for i in 10: quader(Vector3(0.10, 0.012, 0.084), Color("e8a23a"), Vector3(0, UNTEN + 0.02 + i * 0.13, -0.058))
	_puck = quader(Vector3(0.13, 0.055, 0.06), Color("4c8fd0"), Vector3(0, UNTEN, 0.02)); _glocke = teil("Glocke"); _glocke.scale = Vector3.ONE * 0.62; _glocke.position = Vector3(0, 1.83, 0.0)
	quader(Vector3(0.10, 1.36, 0.05), Color("4a3a44"), Vector3(-0.38, 0.86, -0.06))
	for i in 9: _lampen.append(kugel(0.036, Color("5a4a50"), Vector3(-0.38, 0.28 + i * 0.145, -0.02), null, 0.0))
	_held = helfer(Vector3(0.62, 0.0, 0.15), 0.9, "Idle", 4711); _hammer = teil("Lukashammer"); _konfetti = splitter(Color("ffd76a"), Vector3(0, 1.7, 0.1), 46, 0.03)

func tempo_jetzt() -> float: return lerpf(1.7, 3.0, float(nr) / anzahl) / leicht
static func kraft(p: float) -> float: return pow(absf(sin(p)), 1.7)

func schritt(dt: float) -> void:
	_schwung = maxf(0.0, _schwung - dt); _glocke.rotation.z = 0.5 * _schwung * sin(zeit * 14.0); _schlag = maxf(0.0, _schlag - dt * 3.0); _hammer.position = Vector3(0.40, 0.46, 0.22).lerp(Vector3(0.22, 0.26, 0.20), _schlag); _hammer.rotation.z = lerpf(-0.5, 1.35, _schlag)
	var k: float = kraft(phase)
	for i in 9: farbe(_lampen[i], (Color("7ddc7a") if i < 5 else (Color("ffcf4d") if i < 8 else Color("ff5a40"))) if k * 9.0 > i + 0.35 else Color("5a4a50"), 1.0 if k * 9.0 > i + 0.35 else 0.0)
	if _flug >= 0.0:
		_flug += dt / 0.85; var h: float = sin(clampf(_flug, 0.0, 1.0) * PI); _puck.position.y = UNTEN + (HOCH + 0.06) * _w * h
		if _flug >= 0.5 and _w > 0.93 and _schwung <= 0.0: _schwung = 1.0; klang.emit("anvil", 1.7); platzen(_konfetti, _konfetti.position)
		if _flug >= 1.0: _flug = -1.0; phase = 0.0
		if abschluss(dt, 0.8): return
		return
	if abschluss(dt, 0.8): return
	phase = fmod(phase + tempo_jetzt() * dt, PI)
	if gedrueckt:
		_w = k; var q: float = clampf((k - 0.55) / 0.37, 0.0, 1.0); nr += 1; _punkte += q; _flug = 0.0; _schwung = 0.0; _schlag = 1.0; klang.emit("hammer", 0.7 + 0.5 * k); _wort = "DING! Volltreffer!" if k > 0.93 else ("Stark!" if q > 0.5 else ("Na ja" if q > 0.0 else "Das war ein Streicheln"))
		if nr >= anzahl: _schluss = 0.0; _wort = "Der stärkste Lukas der Kolonie!"

func zug() -> Array: return [Vector2.ZERO, _flug < 0.0 and kraft(phase) > 0.975]
