extends "res://game/work/stufen/WeizenDresch.gd"
## Weizen auf Stufe 5: Mühle, Dreschmaschine und dazu ein Dampfkessel. Schläft der Wind ein, übernimmt der Kessel, und das Band rennt.
## Aus dem gedroschenen Stroh bindet die Maschine Stück für Stück ein Strohfrettchen für das Erntefest.

## Teil, Ort, gespiegelt
const BAU: Array = [["Bauch", Vector3(0, 0.62, 0), 1.0], ["Kopf", Vector3(0, 0.90, 0.03), 1.0], ["Schwanz", Vector3(0.26, 0.56, -0.05), 1.0], ["Arm", Vector3(0.13, 0.70, 0.05), 1.0], ["Arm", Vector3(-0.13, 0.70, 0.05), -1.0], ["Bein", Vector3(0.08, 0.42, 0.03), 1.0], ["Bein", Vector3(-0.08, 0.42, 0.03), -1.0]]
var flaute: float = 0.0                          # > 0: Windstille, der Kessel treibt das Band
var _bis_flaute: float = 6.5
var _dampf: CPUParticles3D = null
var _figur: Node3D = null
var _stroh: int = 0
var _teile: int = 0

func titel() -> String: return "Das Strohfrettchen"
func hilfe() -> String: return "Mühle in den Wind drehen und Garben dreschen. Bei Windstille treibt der Dampfkessel das Band, dann geht es schneller"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 16.0, "v": 4.0, "s": [
	["m", "Mühle in den Wind drehen und Garben dreschen, wie du es kennst."],
	["s", "Neu: Schläft der Wind ein, übernimmt der Dampfkessel. Dann rennt das Band!"],
	["e", "[E]: dreschen. Aus dem Stroh entsteht Stück für Stück ein Frettchen."]]}

func aufbauen() -> void:
	super.aufbauen(); anzahl = menge(20, 3); walze(0.15, 0.42, Color("c98a3f"), Vector3(1.05, 0.21, -0.30)); walze(0.16, 0.03, Color("5b6670"), Vector3(1.05, 0.42, -0.30)); walze(0.045, 0.30, Color("5b6670"), Vector3(1.05, 0.58, -0.30))
	_dampf = funken(Color("f4f6f7"), Vector3(1.05, 0.76, -0.30), 26, 0.05); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.emitting = true; _dampf.speed_scale = 0.4
	_figur = Node3D.new(); _figur.position = Vector3(-0.98, 0.0, 0.05); _figur.scale = Vector3.ONE * 0.92; add_child(_figur); walze(0.26, 0.05, Color("b07b4a"), Vector3(0, 0.025, 0), _figur); walze(0.02, 0.70, Color("8a5a38"), Vector3(0, 0.36, -0.07), _figur)

func _band() -> float: return 0.86 if flaute > 0.0 else super._band()

func schritt(dt: float) -> void:
	if flaute > 0.0:
		flaute -= dt; _bis += dt                                          # solange der Wind schläft, dreht er auch nicht
		if flaute <= 0.0: _wort = "Der Wind ist wieder da!"; _dampf.speed_scale = 0.4; _bis_flaute = zufall.randf_range(6.0, 8.0)
	else:
		_bis_flaute -= dt
		if _bis_flaute <= 0.0: flaute = 3.4; _wort = "Windstille! Der Kessel übernimmt"; _dampf.speed_scale = 1.6; klang.emit("water", 2.0)
	super.schritt(dt); _blaetter.emitting = flaute <= 0.0

func _gedroschen() -> void:
	_stroh += 1
	if _teile >= BAU.size() or _stroh < ceili((_teile + 1) * float(anzahl) * 0.85 / BAU.size()): return
	var b: Array = BAU[_teile]; _teile += 1; var n: Node3D = teil("Stroh" + str(b[0]), _figur); n.position = b[1]; n.rotation.y = 0.0 if float(b[2]) > 0.0 else PI; aufploppen(n, 0.3); klang.emit("rustle", 1.4)
	if _teile == BAU.size(): _wort = "Das Strohfrettchen ist fertig!"; klang.emit("anvil", 1.6)
