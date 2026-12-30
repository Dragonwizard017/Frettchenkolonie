extends "res://game/work/stufen/TanzKlatsch.gd"
## Taverne auf Stufe 5: Der Discoboden. Hüpfen und klatschen wie bisher, aber die Noten kommen im Bogen aus der Discokugel.
## Wohin sie fliegen, verrät zuerst nur ihre Farbe. Dazu zucken die Lichter im Takt.

var _kugel: Node3D = null
var _strahlen: Array = []

func titel() -> String: return "Der Discoboden"
func hilfe() -> String: return "Die Farbe der Note verrät ihre Platte. Im Takt hinhüpfen, bei goldenem Ring zusätzlich [E]: klatschen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Neu: Alle Noten kommen aus der Discokugel in der Mitte."],
	["m", "Schau auf die Farbe: Rot, Gelb, Grün oder Blau. Hüpf im Takt auf diese Platte."],
	["e", "Hat die Note einen goldenen Ring: im selben Moment [E], klatschen!"]]}

func aufbauen() -> void:
	super.aufbauen(); _kugel = teil("Discokugel"); _kugel.position = Vector3(0, 1.48, 0.0); walze(0.008, 0.6, Color("4a3a33"), Vector3(0, 1.95, 0))
	for i in gold:                                                       # hier zählt die Farbe, golden ist nur der Ring
		for m in (_noten[i] as Node3D).get_children().slice(0, 3): (m as MeshInstance3D).material_override = stoff(FARBEN[int(schritte[i][1])], 0.55)
	for i in 4: var s: MeshInstance3D = walze(0.10, 1.35, FARBEN[i], Vector3.ZERO, null, 0.0, 0.015); s.material_override = stoff(Color(FARBEN[i], 0.14), 0.2, true); _strahlen.append(s)

func schritt(dt: float) -> void:
	super.schritt(dt); _kugel.rotation.y += dt * 1.6
	for i in range(gezaehlt, mini(schritte.size(), gezaehlt + 6)):
		var q: float = clampf((float(schritte[i][0]) - zeit) / (FALL * DanceTakt.SCHLAG), 0.0, 1.0); (_noten[i] as Node3D).position.x = _px(int(schritte[i][1])) * smoothstep(0.0, 0.75, 1.0 - q)
	for i in 4:
		var a: float = 0.7 * sin(floorf(zeit / DanceTakt.SCHLAG) * 1.7 + i * 1.6); var s: Node3D = _strahlen[i]; s.rotation.z = a; s.position = Vector3(0, 1.45, -0.25) + Vector3(sin(a), -cos(a), 0) * 0.67
