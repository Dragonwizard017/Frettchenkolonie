extends Fassung
## Brunnen ab Stufe 2: Zwei Eimer an einem Seil. Geht der eine hoch, sinkt der andere. Oben im grünen Bereich ausgießen, dann gleich zurück.

const X: float = 0.17
const HOCH: float = 0.88
var p: float = -1.0                             # -1 = linker Eimer oben, 1 = rechter Eimer oben
var v: float = 0.0
var soll: int = 1
var _eimer: Array = []
var _seile: Array = []
var _wasser: Array = []
var _marken: Array = []
var _trommel: Node3D = null
var _kipp: Array = [0.0, 0.0]
var _guss: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.74, 0.0); feld_kamera = Vector3(0.0, 1.30, 1.55)

func titel() -> String: return "Zwei Eimer"
func unterbau() -> void: teil("Brunnenring")
func hilfe() -> String: return "Maus oder Pfeiltasten: nach rechts kommt der rechte Eimer hoch, nach links der linke. [E]: ausgießen, wenn er am grünen Ring ist"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 14.0, "v": 9.0, "s": [
	["s", "Zwei Eimer hängen an einem Seil. Steigt der eine, sinkt der andere und wird voll."],
	["m", "Nach rechts: Der rechte Eimer kommt hoch. Nach links: der linke. Weiter außen geht es schneller."],
	["e", "[E] drücken, wenn der volle Eimer im grünen Ring hängt. Dann gleich zurück!"]]}

func aufbauen() -> void:
	dauer = 34.0; anzahl = menge(12, 3); _wort = "Rechter Eimer hoch!"; blick(Vector3(0.0, 1.28, 1.55), Vector3(0.0, 0.74, 0.0))
	if not am_haus: teil("Gestell")
	_trommel = teil("Trommel"); _trommel.position.y = 1.16
	for i in 2:
		_eimer.append(teil("Eimer")); (_eimer[i] as Node3D).scale = Vector3.ONE * 0.92
		_wasser.append(walze(0.085, 0.012, Color("4faedc"), Vector3(0, -0.04, 0), _eimer[i], 0.15)); _seile.append(walze(0.010, 1.0, Color("d8bc86"), Vector3.ZERO))
		_marken.append(ring(0.145, 0.014, Color("7ddc7a"), Vector3((i * 2 - 1) * X, HOCH - 0.02, 0.0)))
	_guss = splitter(Color("8fd0f0"), Vector3.ZERO, 26, 0.024)

func _y(i: int) -> float: return 0.55 + 0.33 * p * (i * 2 - 1)

func schritt(dt: float) -> void:
	_pause -= dt; v = lerpf(v, zeiger.x * 1.75, minf(1.0, dt * 9.0)); var alt: float = p; p += v * dt
	if absf(p) > 1.22:
		if absf(alt) <= 1.215 and absf(v) > 0.7: _wort = "Klong! Zu weit"; klang.emit("pick", 0.7); strafe(0.12)
		p = clampf(p, -1.22, 1.22); v = 0.0
	_trommel.rotation.x -= v * dt * 4.0; _laut -= dt * absf(v)
	if _laut <= 0.0 and absf(v) > 0.15: _laut = 0.42; klang.emit("dig", 1.7)
	for i in 2:
		_kipp[i] = move_toward(_kipp[i], 0.0, dt * 2.4); var x: float = (i * 2 - 1) * X; var e: Node3D = _eimer[i]
		e.position = Vector3(x, _y(i), 0.0); e.rotation = Vector3(1.5 * sin(float(_kipp[i]) * PI), 0.0, 0.05 * sin(zeit * 6.0 + i) * absf(v))
		var s: Node3D = _seile[i]; s.position = Vector3(x, (1.16 + _y(i)) * 0.5 + 0.04, 0.0); s.scale = Vector3(1.0, maxf(0.02, 1.08 - _y(i)), 1.0)
		(_wasser[i] as Node3D).visible = i == (1 if soll > 0 else 0)
		(_marken[i] as Node3D).visible = i == (1 if soll > 0 else 0); farbe(_marken[i], Color("7ddc7a") if absf(p - soll) < 0.13 * leicht else Color("ffc15e"))
	if gedrueckt and _pause <= 0.0:
		_pause = 0.2; var q: float = clampf(1.0 - (absf(p - soll) - 0.09 * leicht) / 0.24, 0.0, 1.0)
		if q <= 0.0: strafe(0.2); _wort = "Noch nicht oben"; klang.emit("rustle", 0.8); return
		var i: int = 1 if soll > 0 else 0; _kipp[i] = 1.0; platzen(_guss, (_eimer[i] as Node3D).position + Vector3(0, 0, 0.14)); klang.emit("splash", 1.1); _ausgiessen(q); _weiter()

func _ausgiessen(q: float) -> void: _punkte += q; _wort = ("Randvoll! " if q > 0.9 else "Ein Schluck fehlt. ") + ("Jetzt links" if soll > 0 else "Jetzt rechts")

func _weiter() -> void:
	nr += 1; soll = -soll
	if nr >= anzahl: fertig = true

func zug() -> Array: return [Vector2(clampf((soll - p) * 4.0, -1.0, 1.0), 0), absf(p - soll) < 0.06 and _pause <= 0.0]
