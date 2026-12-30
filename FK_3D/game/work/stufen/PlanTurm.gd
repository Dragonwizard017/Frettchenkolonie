extends "res://game/work/stufen/PlanRost.gd"
## Pläne auf Stufe 5: Rohrplan und Turmmodell gehören zusammen. Läuft das Wasser, treibt es den kleinen Kran an:
## Er hebt zwei Stockwerke auf das Turmmodell. Ganz oben dreht sich am Ende ein goldenes Wetterfrettchen.

const TX: float = 1.22
const FUSS: float = -0.42
const HOCH: float = 0.105
var stock: int = 0
var genau: float = 0.0
var x: float = 0.0
var _spitze: float = 0.0
var _phase: float = 0.0
var _haengt: Node3D = null
var _faellt: float = -1.0
var _lage: float = 0.0
var _rest: int = 0                               # so viele Stockwerke hebt der Kran noch
var _turm: Node3D = null
var _haken: Node3D = null
var _seil: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _vogel: Node3D = null
var _ende: float = -1.0

func titel() -> String: return "Turm mit Wetterfrettchen"
func hilfe() -> String: return "Rohre drehen, bis das Wasser läuft. Dann hebt der Kran: [E], wenn das Stockwerk genau über dem Turm schwingt"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 5, "t": 24.0, "s": [
	["m", "Erst der Rohrplan wie bisher, mit rostigen Rohren."],
	["s", "Neu: Sobald das Wasser läuft, treibt es rechts den kleinen Kran an."],
	["e", "[E] drücken, wenn das Stockwerk genau über dem Turm hängt. Oben dreht sich am Ende das Wetterfrettchen."]]}

func guete() -> float: return clampf(0.62 * super.guete() + 0.38 * genau / (plaene * 2.0), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); dauer = 39.0; plaene = maxi(1, roundi(2.0 * kurz)); blick(Vector3(0.22, 0.16, 1.95), Vector3(0.22, 0.06, 0.0))
	_turm = Node3D.new(); _turm.position = Vector3(TX, FUSS, 0.10); add_child(_turm); walze(0.26, 0.04, Color("5c9443"), Vector3(0, -0.02, 0), _turm); quader(Vector3(0.34, 0.03, 0.28), Color("b5a999"), Vector3(0, 0.012, 0), _turm)
	quader(Vector3(0.04, 1.80, 0.04), Color("8a5a38"), Vector3(TX + 0.36, -0.25, 0.0)); walze(0.05, 0.70, Color("8a5a38"), Vector3(TX, FUSS - 0.38, 0.10)); quader(Vector3(0.80, 0.04, 0.04), Color("8a5a38"), Vector3(TX, 0.63, 0.0))
	_haken = teil("Haken"); _haken.scale = Vector3.ONE * 0.6; _seil = walze(0.005, 1.0, Color("4a3a33"), Vector3.ZERO); _staub = splitter(Color("e8dcc4"), Vector3.ZERO, 16, 0.014); _haken_setzen(0.30)

func _haken_setzen(y: float) -> void:
	_haken.position = Vector3(TX + x, y + HOCH + 0.045, 0.10); var a := Vector3(TX + x * 0.4, 0.62, 0.05); var b: Vector3 = _haken.position
	_seil.position = (a + b) * 0.5; _seil.scale = Vector3(1, a.distance_to(b), 1); _seil.rotation.z = atan2(a.x - b.x, b.y - a.y) + PI

func _oben() -> float: return FUSS + 0.03 + stock * HOCH

func schritt(dt: float) -> void:
	_phase += dt * 2.3; x = 0.22 * sin(_phase); var y: float = minf(0.40, _oben() + 0.24)
	if _ende >= 0.0:
		_ende += dt; _vogel.rotation.y += dt * 4.0; fertig = _ende > 1.5; return
	var lief: bool = _strahl.emitting
	if _rest > 0:
		_strahl.emitting = true; _pause = 0.1
		if _haengt == null: _haengt = teil("Stockwerk"); _haengt.scale = Vector3.ONE * 0.8; _faellt = -1.0; aufploppen(_haengt, 0.2)
		if _faellt < 0.0:
			_haengt.position = Vector3(TX + x, y, 0.10)
			if gedrueckt and _phase > 1.0: _faellt = 0.0; _lage = x
		else:
			_faellt += dt * 4.6; _haengt.position = Vector3(TX + _lage, lerpf(y, _oben(), minf(1.0, _faellt * _faellt)), 0.10)
			if _faellt >= 1.0: _landen()
		_haken_setzen(y); return
	_haken_setzen(y); super.schritt(dt)
	if _strahl.emitting and not lief: _rest = 2; _phase = 0.4; _wort = "Das Wasser treibt den Kran an!"
	if fertig: fertig = false; _kroenen()

func _landen() -> void:
	var d: float = absf(_lage - _spitze); var q: float = clampf(1.0 - (d - 0.030 * leicht) / 0.12, 0.0, 1.0); genau += q; _wort = "Haargenau!" if q > 0.9 else ("Etwas schief" if q > 0.2 else "Wackelig!"); klang.emit("anvil" if q > 0.9 else "hammer", 1.0 + 0.1 * stock)
	_spitze = clampf(_spitze + (_lage - _spitze) * 0.35 * (1.0 if q < 0.9 else 0.0), -0.06, 0.06); platzen(_staub, _haengt.position); _haengt.reparent(_turm); _haengt.position = Vector3(_spitze, 0.03 + stock * HOCH, 0); _haengt = null; stock += 1; _rest -= 1; _pause = 0.5

func _kroenen() -> void:
	_ende = 0.0; _vogel = teil("Wetterfrettchen", _turm); _vogel.scale = Vector3.ONE * 0.8; _vogel.position = Vector3(_spitze, 0.03 + stock * HOCH, 0); aufploppen(_vogel, 0.5); klang.emit("anvil", 1.6); _wort = "Das Wetterfrettchen dreht sich!"

func zug() -> Array:
	if _ende >= 0.0: return [zeiger, false]
	if _rest > 0: return [zeiger, _haengt != null and _faellt < 0.0 and _phase > 1.0 and absf(x - _spitze) < 0.022]
	return []
