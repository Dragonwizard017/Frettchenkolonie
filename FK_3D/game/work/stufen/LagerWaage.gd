extends Fassung
## Lager ab Stufe 3: Der Lastkahn. Schwere und leichte Kisten so verteilen, dass er im Gleichgewicht bleibt. Weit außen wiegt mehr.

const HEBEL: Array = [-3, -2, -1, 1, 2, 3]
const X: float = 0.235
const KIPP: float = 7.0
var stapel: Array = [[], [], [], [], [], []]
var last: int = 1
var wahl: int = 2
var _kahn: Node3D = null
var _kiste: Node3D = null
var _marke: MeshInstance3D = null
var _spritz: CPUParticles3D = null
var _winkel: float = 0.0
var _kippt: float = -1.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.62, 0.2); feld_kamera = Vector3(0.0, 1.0, 2.2)

func felder() -> Vector2i: return Vector2i(6, 0)
func titel() -> String: return "Der Lastkahn"
func hilfe() -> String: return "Maus oder Pfeiltasten: Platz wählen, [E]: Kiste absetzen. Der Kahn soll gerade bleiben, außen zieht es stärker"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 14.0, "s": [
	["s", "Am Haken hängt eine Kiste. Große Kisten sind schwerer als kleine."],
	["m", "Links und rechts: den Platz wählen. Weiter außen kippt der Kahn stärker."],
	["e", "[E] setzt sie ab. Bleibt der Kahn gerade, zählt es voll."]]}

func aufbauen() -> void:
	dauer = 38.0; anzahl = menge(13, 5); _wort = "Immer schön gerade"; blick(Vector3(0.0, 1.04, 2.35), Vector3(0.0, 0.66, 0.1))
	quader(Vector3(2.0, 0.30, 0.90), Color("7a5236"), Vector3(0, 0.13, 0.1)); quader(Vector3(1.90, 0.05, 0.80), Color("4aa8d8"), Vector3(0, 0.27, 0.1), null, 0.1)
	_kahn = teil("Lastkahn"); _kahn.position = Vector3(0, 0.33, 0.1); _marke = ring(0.12, 0.014, Color("ffc15e"), Vector3.ZERO); _spritz = splitter(Color("8fd3f0"), Vector3(0, 0.33, 0.4), 40, 0.03); _neu()

func moment() -> float:
	var m: float = 0.0
	for i in 6:
		for k in stapel[i]: m += HEBEL[i] * float(k["w"])
	return m

func _neu() -> void:
	last = zufall.randi_range(1, 3); _kiste = teil("Packkiste"); _kiste.scale = Vector3.ONE * _groesse(last); _kiste.position = Vector3(0, 1.10, 0.1); aufploppen(_kiste, 0.2)

static func _groesse(w: int) -> float: return 0.72 + 0.20 * w
static func _hoch(w: int) -> float: return 0.12 * _groesse(w)

func _oben(i: int) -> float:
	var y: float = 0.075
	for k in stapel[i]: y += _hoch(k["w"])
	return y

func schritt(dt: float) -> void:
	_pause -= dt; wahl = feld(6); var m: float = moment(); _winkel = lerpf(_winkel, -m * 0.030 + 0.012 * sin(zeit * 2.2), minf(1.0, dt * 5.0)); _kahn.rotation.z = _winkel if _kippt < 0.0 else _winkel - signf(m) * 0.45 * sin(clampf(_kippt / 0.7, 0.0, 1.0) * PI)
	_marke.position = _kahn.transform * Vector3(HEBEL[wahl] * X, _oben(wahl) + 0.02, 0.0); _marke.rotation.z = _winkel
	if _kiste != null: _kiste.position = _kiste.position.lerp(Vector3(HEBEL[wahl] * X, 1.02, 0.1), minf(1.0, dt * 12.0))
	if abschluss(dt, 0.9): return
	if _kippt >= 0.0:
		_kippt += dt
		if _kippt > 0.8: _kippt = -1.0
		return
	if gedrueckt and _pause <= 0.0 and _kiste != null:
		if stapel[wahl].size() >= 3: _wort = "Hier ist es zu hoch"; _pause = 0.2; return
		_pause = 0.32; _kiste.queue_free(); var k: Node3D = teil("Packkiste", _kahn); k.scale = Vector3.ONE * _groesse(last); k.position = Vector3(HEBEL[wahl] * X, _oben(wahl), 0.0); stapel[wahl].append({"n": k, "w": last}); klang.emit("chop", 1.3 - 0.2 * last)
		nr += 1; m = absf(moment()); var q: float = clampf(1.0 - (m - 2.0 * leicht) / 5.0, 0.0, 1.0); _punkte += q; _wort = "Ganz gerade" if q > 0.9 else ("Er neigt sich" if q > 0.3 else "Achtung, gleich kippt er!")
		if m > KIPP * leicht: _umkippen()
		if nr >= anzahl: _schluss = 0.0; _kiste = null; _wort = "Leinen los, gute Fahrt!"; klang.emit("wind", 0.9)
		else: _neu()

func _umkippen() -> void:
	strafe(0.5); _kippt = 0.0; _wort = "Platsch! Umgekippt"; klang.emit("splash", 0.8); var s: float = signf(moment()); platzen(_spritz, Vector3(s * 0.7, 0.34, 0.3))
	for i in 6:
		for k in stapel[i]: var n: Node3D = k["n"]; n.reparent(self); wegwerfen(n, Vector3(n.position.x + s * 0.5, 0.05, 0.75), 0.15, 0.7)
		stapel[i] = []

func zug() -> Array:
	var m: float = moment(); var best: int = 0; var w: float = 99.0
	for i in 6:
		if stapel[i].size() >= 3: continue
		var k: float = absf(m + HEBEL[i] * last) + 0.05 * stapel[i].size()
		if k < w: w = k; best = i
	return [Vector2(feld_x(best, 6), 0), wahl == best and _pause <= 0.0 and _kiste != null and _kippt < 0.0]
