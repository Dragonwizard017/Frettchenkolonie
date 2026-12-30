extends "res://game/work/stufen/WissenFarben.gd"
## Wissen ab Stufe 3: Mischen wie bisher, dann kommt Feuer unter den Kessel. Steigt das Thermometer ins grüne Feld, wächst ein Kristall.

const SAEULE: float = 0.46
const BODEN_T: float = 0.12
var heiss: float = -1.0                          # < 0 = es wird gerade gemischt
var mitte: float = 0.6                           # Mitte des grünen Felds
var breit: float = 0.10                          # halbe Breite
var glut: float = 0.62                           # so schnell wird es heiß
var _gut: bool = false
var _rot: MeshInstance3D = null
var _gruen: MeshInstance3D = null
var _feuer: CPUParticles3D = null
var _kristalle: int = 0

func titel() -> String: return "Kristalle kochen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Kolben wählen, [E]: gießen. Danach kocht es: [E], wenn das Thermometer im grünen Feld ist"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 17.0, "s": [
	["m", "Mischen wie bisher: Welche zwei Farben ergeben die Farbe auf der Karte?"],
	["s", "Neu: Jetzt kommt Feuer unter den Kessel, und die rote Säule steigt."],
	["e", "[E] drücken, wenn sie im grünen Feld steht. Dann wird daraus ein Kristall."]]}

func aufbauen() -> void:
	super.aufbauen(); anzahl = menge(8, 2); _wort = "Erst mischen, dann kochen"
	quader(Vector3(0.13, SAEULE + 0.10, 0.02), Color("d8c49a"), Vector3(0.52, BODEN_T + SAEULE * 0.5, -0.20)); quader(Vector3(0.05, SAEULE, 0.012), Color("f7f0e0"), Vector3(0.52, BODEN_T + SAEULE * 0.5, -0.185))
	_gruen = quader(Vector3(0.10, 1.0, 0.012), Color("4fae4a"), Vector3.ZERO, null, 0.3); _rot = quader(Vector3(0.028, 1.0, 0.014), Color("d8382f"), Vector3.ZERO, null, 0.4)
	_feuer = funken(Color("ff9a3c"), Vector3(0, 0.02, -0.02), 26, 0.030); _feuer.gravity = Vector3(0, 0.6, 0); _feuer.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _feuer.emission_sphere_radius = 0.14; _feuer.initial_velocity_max = 0.3
	_thermometer(0.0)

func _thermometer(h: float) -> void:
	_rot.scale.y = maxf(0.02, h) * SAEULE; _rot.position = Vector3(0.52, BODEN_T + _rot.scale.y * 0.5, -0.176); _gruen.scale.y = breit * 2.0 * leicht * SAEULE; _gruen.position = Vector3(0.52, BODEN_T + mitte * SAEULE, -0.180)

func _gemischt(gut: bool) -> void:
	_gut = gut; heiss = 0.0; mitte = zufall.randf_range(0.48, 0.80); _wort = "Jetzt kochen!" if gut else "Falsche Farbe, aber kochen lässt sie sich"

## Hitze nach t Sekunden Feuer
func _hitze(dt: float) -> float: return heiss + dt * glut

func _danach(dt: float) -> void:
	if heiss < 0.0:
		if _pause <= 0.0: _neu()
		return
	heiss = _hitze(dt); _thermometer(heiss); _feuer.emitting = true; _suppe.position.y = 0.215 + 0.006 * sin(zeit * 22.0) * heiss
	if gedrueckt and _pause <= 0.30: _vom_feuer(clampf(1.0 - (absf(heiss - mitte) - breit * leicht) / 0.12, 0.0, 1.0))
	elif heiss >= 1.0: _vom_feuer(0.0)

func _vom_feuer(q: float) -> void:
	heiss = -1.0; _feuer.emitting = false; _pause = 0.45; _suppe.position.y = 0.215
	_wort = ("Ein klarer Kristall!" if _gut else "Schön gekocht, nur die Farbe stimmt nicht") if q > 0.6 else ("Übergekocht!" if q <= 0.0 else "Etwas trüb"); klang.emit("anvil" if q > 0.6 else "bubble", 1.5 if q > 0.6 else 0.6)
	if q > 0.0: _kristall(Color(PAARE[ziel][2]) if _gut else Color("6b5140"))
	_fertig_gekocht(q)

func _kristall(c: Color) -> void:
	var n := Node3D.new(); add_child(n); n.position = Vector3(0, 0.26, -0.10)
	for i in 3: walze(0.020 - 0.004 * i, 0.10 - 0.02 * i, c, Vector3([0.0, -0.022, 0.022][i], 0.05 - 0.01 * i, 0.0), n, 0.35, 0.004).rotation.z = [0.0, 0.4, -0.4][i]
	werfen(n, _kristallplatz(), 0.22, 0.4); _kristalle += 1

func _kristallplatz() -> Vector3: return Vector3(-0.46 + 0.13 * (_kristalle % 8), 0.01, 0.50)

func _fertig_gekocht(q: float) -> void:
	nr += 1; _punkte += (0.5 + 0.5 * q) if _gut else 0.15 * q
	if nr >= anzahl: _schluss = 0.0; _wort = "Ein Regal voller Kristalle!"

func zug() -> Array:
	if drin.size() < 2: return super.zug()
	return [zeiger, heiss >= 0.0 and _pause <= 0.28 and absf(heiss - mitte) < 0.03]
