extends "res://game/work/stufen/PulverSchnur.gd"
## Dynamit auf Stufe 5: Das große Feuerwerk. Füllen, Schnur schneiden, und dann steigt die Rakete wirklich auf.
## Im goldenen Ring platzen lassen, dann blüht sie am schönsten.

const FARBEN: Array = ["e2342a", "e89a10", "2f86d8", "4fae2c", "9a3fd0"]
const VON: float = 0.20
var flug: float = -1.0                           # Höhe der Rakete, >= 0 solange sie fliegt
var ziel_h: float = 0.8
var _v: float = 0.0
var _gut: float = 0.0
var _rakete: Node3D = null
var _reif: MeshInstance3D = null
var _knall: CPUParticles3D = null
var _schweif: CPUParticles3D = null
var _nach: float = -1.0

func titel() -> String: return "Das große Feuerwerk"
func hilfe() -> String: return "Hülse füllen, [E]: Schnur schneiden. Dann [E]: Rakete platzen lassen, genau im goldenen Ring"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 22.0, "s": [
	["m", "Füllen wie bisher, dann an der Marke die Schnur schneiden."],
	["s", "Neu: Aus jeder Hülse wird eine Rakete, und die steigt sofort auf."],
	["e", "[E], wenn sie genau im goldenen Ring ist: Dann blüht sie auf!"]]}

func aufbauen() -> void:
	super.aufbauen(); ziel_zahl = maxi(2, roundi(5.0 * kurz)); quader(Vector3(1.66, 0.80, 0.03), Color("6b4a35"), Vector3(0, 0.50, -0.42)); quader(Vector3(1.58, 0.72, 0.03), Color("1c2340"), Vector3(0, 0.50, -0.41))
	for i in 22: kugel(0.006, Color("fff3c8"), Vector3(zufall.randf_range(-0.75, 0.75), zufall.randf_range(0.25, 0.83), -0.39), null, 1.0)
	_reif = ring(0.10, 0.014, Color("ffd76a"), Vector3.ZERO); _reif.rotation.x = PI * 0.5; _reif.visible = false; _knall = splitter(Color.WHITE, Vector3.ZERO, 80, 0.026); _knall.spread = 180.0; _knall.gravity = Vector3(0, -0.5, 0); _knall.initial_velocity_max = 0.9; _knall.lifetime = 1.0
	_schweif = funken(Color("ffd070"), Vector3.ZERO, 26, 0.016); _schweif.direction = Vector3.DOWN; _schweif.spread = 14.0

func _danach(q: float) -> void:
	_gut = q; flug = VON; _v = 0.50; ziel_h = zufall.randf_range(0.58, 0.78); _rakete = teil("Rakete"); _rakete.scale = Vector3.ONE * 0.62; _reif.visible = true; _reif.position = Vector3(0, ziel_h, -0.30); klang.emit("wind", 2.0)

func schritt(dt: float) -> void:
	if _nach >= 0.0:
		_nach -= dt
		if _nach < 0.0: fertig = _letzte
		return
	if flug < 0.0: super.schritt(dt); return
	flug += _v * dt; _rakete.position = Vector3(0, flug - 0.09, -0.30); _schweif.emitting = true; _schweif.position = Vector3(0, flug - 0.10, -0.29); toenen(_reif, Color("7ddc7a") if absf(flug - ziel_h) < 0.03 * leicht else Color("ffd76a"))
	if gedrueckt and flug > VON + 0.06: _platzt(clampf(1.0 - (absf(flug - ziel_h) - 0.03 * leicht) / 0.10, 0.0, 1.0))
	elif flug > ziel_h + 0.14: _platzt(0.0)

func _platzt(q: float) -> void:
	flug = -1.0; _schweif.emitting = false; _reif.visible = false; _punkte -= _q * 0.3 * (1.0 - q); _wort = "Ooooh!" if q > 0.8 else ("Aaah" if q > 0.3 else "Pffft"); var n: Node3D = _rakete; _rakete = null; _nach = 0.9 if _letzte else 0.10
	if q <= 0.0: klang.emit("dook", 0.7); wegwerfen(n, Vector3(0.3, 0.0, 0.2), 0.1, 0.6); return
	var c := Color(FARBEN[fertige % 5]); var m: StandardMaterial3D = (_knall.mesh as BoxMesh).material; m.albedo_color = c; m.emission = c; m.emission_energy_multiplier = 0.6; platzen(_knall, Vector3(0, flug if flug > 0.0 else ziel_h, -0.28)); n.queue_free(); klang.emit("hammer", 0.6); klang.emit("anvil", 1.6)

func zug() -> Array:
	if _nach >= 0.0: return [zeiger, false]
	return [zeiger_fuer(Vector2(ort.x, 0.74)), absf(flug - ziel_h) < 0.014] if flug >= 0.0 else super.zug()
