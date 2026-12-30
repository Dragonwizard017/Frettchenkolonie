extends "res://game/work/BeamGame.gd"
## Bauen ab Stufe 2: Der Kran bleibt, und ein Helfer hält den Balken fest. Sitzt er, wird er noch angenagelt: zuschlagen, wenn der Ring den Nagel trifft.

const VORLAUF: float = 0.85
var nagel: float = -1.0                          # Sekunden bis zum Schlag, solange _nagelt
var _nagelt: bool = false
var _q: float = 0.0
var _helfer: Node3D = null
var _ring_: MeshInstance3D = null
var _hammer: Node3D = null
var _hieb: float = 0.0
var _kopf: MeshInstance3D = null

func titel() -> String: return "Einpassen und annageln"
func hilfe() -> String: return "Maus oder Pfeiltasten: Kran fahren, [E]: ablassen. Dann [E] zum Nageln, wenn der Ring den Nagel berührt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 18.0, "s": [
	["m", "Wie bisher: Kran über die Lücke fahren und den Balken auspendeln lassen."],
	["e", "[E]: ablassen. Neu: Dein Helfer hält den Balken jetzt fest."],
	["e", "Der Ring wird kleiner. Berührt er den Nagel, noch einmal [E]: Der Balken ist fest."]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 38.0; anzahl = maxi(2, roundi(6.0 * kurz)); _helfer = helfer(Vector3(-1.12, 0.0, -0.22), 1.1, "Idle", 2207)
	_ring_ = ring(0.055, 0.010, Color("ffc15e"), Vector3.ZERO); _ring_.rotation.x = PI * 0.5; _ring_.visible = false; _hammer = _werkzeug(); _hammer.visible = false

func _werkzeug() -> Node3D: return teil("Schmiedehammer_klein")
func _ding() -> String: return "Nagel"

func _landen() -> void:
	var vor: float = _punkte; super._landen(); _q = _punkte - vor
	if _q <= 0.0: return
	_nagelt = true; nagel = VORLAUF; var o := Vector3(luecke, _y() - REIHE, 0.0)
	_kopf = walze(0.016, 0.05, Color("7f8a93"), o + Vector3(0, 0.0, 0.085)); _kopf.rotation.x = PI * 0.5; _ring_.position = o + Vector3(0, 0, 0.10); _wort = "Jetzt der %s!" % _ding()

func schritt(dt: float) -> void:
	_hieb = move_toward(_hieb, 0.0, dt * 5.0); _hammer.position = _ring_.position + Vector3(0.10, 0.06, 0.16 - 0.10 * sin(_hieb * PI)); _hammer.rotation = Vector3(-0.4 - 0.9 * sin(_hieb * PI), 0, 0.4); _hammer.visible = _nagelt or _hieb > 0.0
	if _nagelt:
		nagel -= dt; _pause = 0.22; var druck: bool = gedrueckt; gedrueckt = false; _ring_.visible = true; _ring_.scale = Vector3.ONE * (1.0 + 2.2 * maxf(0.0, nagel) / VORLAUF); toenen(_ring_, Color("7ddc7a") if absf(nagel) < 0.09 * leicht else Color("ffc15e"))
		if druck and nagel < 0.60: _schlagen(clampf(1.0 - (absf(nagel) - 0.09 * leicht) / 0.16, 0.0, 1.0))
		elif nagel < -0.30: _schlagen(0.0)
	super.schritt(dt)

func _schlagen(q: float) -> void:
	_nagelt = false; _hieb = 1.0; _ring_.visible = false; _punkte -= _q * 0.4 * (1.0 - q); _kopf.position.z -= 0.022 * q; _wort = "Bombenfest!" if q > 0.8 else ("Der %s ist krumm" % _ding() if q > 0.0 else "Vorbeigehauen"); klang.emit("anvil" if q > 0.5 else "chop", 1.2)

func zug() -> Array:
	if _nagelt: return [zeiger, absf(nagel) < 0.03]
	return [Vector2(clampf(_ziel_x() / 0.62, -1, 1), 0), _balken != null and _faellt < 0.0 and absf(balken_x() - luecke) < 0.018 and absf(_pv) < 0.24]
func _ziel_x() -> float: return luecke
