extends Fassung
## Pläne auf Stufe 5: Das Turmmodell. Stockwerk auf Stockwerk schwingt am Haken heran. Ganz oben dreht sich am Ende ein goldenes Wetterfrettchen.

const TISCH: float = -0.47
const HOCH: float = 0.105
const FALL: float = 0.24
var spitze: float = 0.0                         # x des obersten Stocks
var x: float = 0.0
var _phase: float = 0.0
var _faellt: float = -1.0
var _lage: float = 0.0
var _stock: Node3D = null
var _haken: Node3D = null
var _seil: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _gold: CPUParticles3D = null
var _turm: Node3D = null
var _vogel: Node3D = null
var _neigung: float = 0.0

func titel() -> String: return "Turm mit Wetterfrettchen"
func hilfe() -> String: return "[E]: loslassen, wenn das Stockwerk genau über dem Turm schwingt"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 4, "t": 16.0, "s": [
	["s", "Das nächste Stockwerk schwingt am Haken hin und her. Der helle Rahmen zeigt, wo es hingehört."],
	["e", "[E] drücken, wenn es genau über dem Turm ist: Es fällt gerade nach unten."],
	["s", "Je genauer, desto gerader der Turm. Mit jedem Stock schwingt der Haken schneller."]]}

func aufbauen() -> void:
	dauer = 38.0; anzahl = menge(11, 3); blick(Vector3(0.0, 0.42, 1.62), Vector3(0.0, 0.06, 0.0)); _wort = "Warte, bis es passt"
	_turm = Node3D.new(); _turm.position = Vector3(0, TISCH, 0); add_child(_turm); walze(0.34, 0.04, Color("5c9443"), Vector3(0, 0.02, 0), _turm); quader(Vector3(0.36, 0.05, 0.30), Color("b5a999"), Vector3(0, 0.055, 0), _turm)
	_haken = teil("Haken"); _haken.scale = Vector3.ONE * 0.6; _seil = walze(0.005, 1.0, Color("4a3a33"), Vector3.ZERO); _staub = splitter(Color("e8dcc4"), Vector3.ZERO, 16, 0.014); _gold = splitter(Color("ffc15e"), Vector3.ZERO, 60, 0.018)
	_neuer()

func _neuer() -> void: _stock = teil("Stockwerk"); _faellt = -1.0; _phase += zufall.randf_range(0.6, 2.2)
func oben() -> float: return TISCH + 0.08 + nr * HOCH
func _haenge() -> float: return minf(0.98, oben() + FALL + 0.06)

func schritt(dt: float) -> void:
	_pause -= dt; _phase += dt * (1.75 + 0.085 * nr); x = 0.52 * sin(_phase); _turm.rotation.z = lerpf(_turm.rotation.z, _neigung + 0.004 * nr * sin(zeit * 2.0) * minf(1.0, absf(spitze) * 9.0), minf(1.0, dt * 3.0))
	if _schluss >= 0.0: _haken.visible = false; _seil.visible = false; _vogel.rotation.y += dt * 3.0; abschluss(dt, 2.4); return
	if _stock != null:
		if _faellt < 0.0:
			_stock.position = Vector3(x, _haenge(), 0); _stock.rotation.z = -cos(_phase) * 0.10
			if gedrueckt and _pause <= 0.0: _faellt = 0.0; _lage = x; _stock.rotation.z = 0.0
		else:
			_faellt += dt * 4.6; _stock.position = Vector3(_lage, lerpf(_haenge(), oben(), minf(1.0, _faellt * _faellt)), 0)
			if _faellt >= 1.0: _landen()
	elif _pause <= 0.0: _neuer()
	_haken.position = Vector3(x, _haenge() + HOCH + 0.045, 0); var a := Vector3(x * 0.4, 1.75, 0); var b: Vector3 = _haken.position
	_seil.position = (a + b) * 0.5; _seil.scale = Vector3(1, a.distance_to(b), 1); _seil.rotation.z = atan2(a.x - b.x, b.y - a.y) + PI

func _landen() -> void:
	var d: float = _lage - spitze; _pause = 0.16
	if absf(d) > 0.19 * leicht:
		_wort = "Daneben!"; strafe(0.35); klang.emit("chop", 0.7); wegwerfen(_stock, Vector3(_lage + signf(d) * 0.25, TISCH - 0.3, 0.3), 0.15, 0.5); _stock = null; return
	_punkte += clampf(1.0 - (absf(d) - 0.022 * leicht) / 0.13, 0.15, 1.0); _wort = "Haargenau!" if absf(d) < 0.022 * leicht else "Etwas versetzt"
	if absf(d) < 0.022 * leicht: d = 0.0; klang.emit("anvil", 1.0 + 0.06 * nr)
	else: klang.emit("hammer", 1.0)
	spitze = clampf(spitze + d, -0.22, 0.22); _neigung = -spitze * 0.12; platzen(_staub, Vector3(_lage, oben(), 0.12))
	remove_child(_stock); _turm.add_child(_stock); _stock.position = Vector3(spitze, oben() - TISCH, 0); huepfer(_stock, 1.06); _stock = null; nr += 1
	if nr < anzahl: return
	_schluss = 0.0; _vogel = teil("Wetterfrettchen", _turm); _vogel.position = Vector3(spitze, oben() - TISCH, 0); aufploppen(_vogel, 0.6); platzen(_gold, Vector3(spitze, oben() + 0.15, 0)); klang.emit("anvil", 1.6)
	_wort = "Das Wetterfrettchen dreht sich! Das Modell bleibt im Raum" if guete() >= 0.85 else "Der Turm steht!"

func zug() -> Array: return [Vector2.ZERO, _stock != null and _faellt < 0.0 and _pause <= 0.0 and absf(x - spitze) < 0.022]
