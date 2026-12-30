extends "res://game/work/SplitGame.gd"
## Holz ab Stufe 2: Zu zweit am Drehteller. Drei Klötze stehen im Kreis, ein Helfer legt nach. Wer klug dreht, schafft alle.

const KREIS: float = PI * 1.08                  # so weit dreht der Zeiger den Teller
const RADIUS: float = 0.50
var plaetze: Array = [{}, {}, {}]               # {n: Klotz, w: Winkel, bei dem der Riss zur Axt zeigt}
var _teller: Node3D = null
var _nach: Array = [0.0, 0.0, 0.0]
var _uebrig: int = 0
var _helfer: Node3D = null

func titel() -> String: return "Spalten am Drehteller"
func hilfe() -> String: return "Maus oder Pfeiltasten: Teller drehen, bis ein Riss zwischen den Kerben liegt. [E]: zuschlagen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "s": [
	["m", "Nach links und rechts bewegen: Der ganze Teller dreht sich."],
	["s", "Vorn schlägt die Axt. Der dunkle Riss eines Klotzes muss genau zu den goldenen Kerben zeigen."],
	["e", "[E] drücken: Der Klotz springt auf. Dein Helfer legt hinten gleich den nächsten hin."]]}

func aufbauen() -> void:
	super.aufbauen()
	dauer = 30.0; anzahl = maxi(3, roundi(12.0 * kurz)); _uebrig = anzahl; _wort = "Such dir einen Klotz aus"
	if _klotz != null: _klotz.queue_free(); _klotz = null
	blick(Vector3(0.22, 1.42, 1.72), Vector3(0.0, 0.10, 0.10))
	_teller = Node3D.new(); add_child(_teller); teil("Drehscheibe", _teller)
	for m in _marken: (m as Node3D).position.z += RADIUS; (m as Node3D).position.y += 0.07
	_spaene.position = Vector3(0, OBEN + 0.07, RADIUS)
	_helfer = helfer(Vector3(0.0, -0.28, -1.28), 0.0, "Idle", 4711)
	for i in 3: _legen(i)

func _legen(i: int) -> void:
	if _uebrig <= 0: return
	_uebrig -= 1
	var halter := Node3D.new(); _teller.add_child(halter); teil("Klotz", halter)
	var a: float = TAU * i / 3.0; var neig: float = zufall.randf_range(0.10, 0.30) * (1.0 if zufall.randf() < 0.5 else -1.0)
	var ziel := Vector3(sin(a) * RADIUS, 0.07, cos(a) * RADIUS)
	var b := BoxMesh.new(); b.size = Vector3(0.020, 0.008, 0.35)
	form(b, stoff(Color("3a2415")), Vector3(0.0, OBEN + 0.002, 0.0), halter).rotation.y = a + neig
	for k in 2:
		var f := BoxMesh.new(); f.size = Vector3(0.007, 0.008, zufall.randf_range(0.14, 0.20))
		form(f, stoff(Color("8a5a38")), Vector3(0.0, OBEN + 0.002, 0.0), halter).rotation.y = a + neig + (0.8 if k == 0 else -0.7)
	halter.position = _teller.transform.affine_inverse() * Vector3(0.0, 0.55, -1.15)
	plaetze[i] = {"n": halter, "w": a + neig, "a": a}
	werfen(halter, ziel, 0.18, 0.34)
	if _helfer != null: regung(_helfer, "Stack", 1.6)

func _neuer_klotz() -> void: pass

## Winkel, der bis zum Treffer fehlt
func fehlt(i: int) -> float: return absf(wrapf(float(plaetze[i]["w"]) + _dreh, -PI, PI)) if not (plaetze[i] as Dictionary).is_empty() else 9.0

func vorn() -> int:
	var b: int = 0
	for i in 3:
		if fehlt(i) < fehlt(b): b = i
	return b

func schritt(dt: float) -> void:
	_dreh = lerp_angle(_dreh, zeiger.x * KREIS, minf(1.0, dt * 7.5)); _teller.rotation.y = _dreh
	_pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 3.6)
	var schlag: float = sin(_hieb * PI)
	_axt.position = Vector3(0.0, OBEN + 0.41 - 0.30 * schlag, RADIUS + 0.10); _axt.rotation.x = 0.75 - 0.75 * schlag
	var d: float = fehlt(vorn())
	for m in _marken: ((m as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.2 if d < 0.09 * leicht else 0.6
	for i in 3:
		if (plaetze[i] as Dictionary).is_empty() and _uebrig > 0:
			_nach[i] -= dt
			if _nach[i] <= 0.0: _legen(i)
	if _nr >= anzahl and _pause <= 0.0: fertig = true
	elif gedrueckt and _pause <= 0.0: _schlagen()

func _schlagen() -> void:
	var i: int = vorn(); var d: float = fehlt(i)
	_hieb = 1.0; _pause = 0.30
	var q: float = clampf(1.0 - (d - 0.07 * leicht) / (0.24 * leicht), 0.0, 1.0)
	if q <= 0.1:
		_wort = "Da steht kein Klotz richtig"; _versuch += 1; klang.emit("hammer", 0.7); return
	_spaene.restart(); _punkte += q * (1.0 if _versuch == 0 else 0.6); _versuch = 0; _nr += 1; _nach[i] = 0.75
	klang.emit("chop", 0.9 + 0.3 * q); _wort = "Glatt gespalten!" if q > 0.85 else "Gespalten"
	(plaetze[i]["n"] as Node3D).queue_free(); plaetze[i] = {}
	for s in [-1.0, 1.0]:
		var h: Node3D = teil("Scheit"); h.position = Vector3(0.03 * s, 0.07, RADIUS); h.rotation.y = 0.0 if s > 0.0 else PI
		werfen(h, Vector3(1.02 * s, -0.22, RADIUS - 0.35 + 0.07 * (_nr % 8)), 0.25, 0.5)
		bewegung().tween_property(h, "rotation:z", -1.5 * s, 0.5)
		var weg: Tween = bewegung(); weg.tween_interval(2.4); weg.tween_callback(h.queue_free)

func zug() -> Array:
	var b: int = -1; var best: float = 9.0
	for i in 3:
		if (plaetze[i] as Dictionary).is_empty(): continue
		var z: float = wrapf(-float(plaetze[i]["w"]), -PI, PI); var w: float = absf(z / KREIS - zeiger.x)
		if w < best: best = w; b = i
	if b < 0: return [zeiger, false]
	return [Vector2(wrapf(-float(plaetze[b]["w"]), -PI, PI) / KREIS, 0), _pause <= 0.0 and fehlt(b) < 0.05]
