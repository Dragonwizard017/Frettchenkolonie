extends "res://game/work/DanceGame.gd"
## Taverne ab Stufe 4: Dieselbe Polka auf denselben Platten. Neu sind goldene Noten: Landet eine, wird zusätzlich geklatscht, mit [E].
## TanzDisco (5) baut darauf auf.

var gold: Dictionary = {}                        # Nummer des Schritts -> 0 offen, 1 geklatscht, 2 verpasst
var klatscher: float = 0.0
var _sperre: float = 0.0

func titel() -> String: return "Hüpfen und klatschen"
func hilfe() -> String: return "Im Takt auf die Platte hüpfen. Goldene Noten: im selben Moment mit [E] klatschen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 14.0, "s": [
	["m", "Im Takt auf die Platten hüpfen, wie du es kennst."],
	["s", "Neu: Manche Noten sind golden."],
	["e", "Genau wenn eine goldene Note landet, zusätzlich [E]: klatschen!"]]}
func guete() -> float: return clampf(0.75 * super.guete() + 0.25 * klatscher / maxf(1.0, gold.size()), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen()
	for i in range(2 if vorfuehrung else 4, schritte.size(), 4):
		gold[i] = 0
		for m in (_noten[i] as Node3D).find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(Color("ffd23c"), 0.9)
		var r: MeshInstance3D = ring(0.13, 0.016, Color("ffe08a"), Vector3.ZERO); r.reparent(_noten[i]); r.position = Vector3.ZERO; r.rotation.x = PI * 0.5

## Goldene Note, die gerade dran ist, oder -1
func nahe(w: float) -> int:
	for i in gold:
		if gold[i] == 0 and absf(float(schritte[i][0]) - zeit) <= w: return i
	return -1

func schritt(dt: float) -> void:
	super.schritt(dt); _sperre -= dt; var w: float = 0.20 * minf(leicht, 1.6)
	for i in gold:
		if gold[i] == 0 and zeit > float(schritte[i][0]) + w: gold[i] = 2
	if not gedrueckt or _sperre > 0.0: return
	_sperre = 0.18; var i: int = nahe(w)
	if i < 0: klatscher = maxf(0.0, klatscher - 0.4); _wort = "Zu früh geklatscht"; klang.emit("rustle", 1.0); return
	gold[i] = 1; klatscher += 1.0; _wort = "Klatsch!"; klang.emit("chop", 2.0); _licht.light_color = Color("ffd76a"); _licht.light_energy = 1.1; _hopp = maxf(_hopp, 0.7)

func zug() -> Array:
	var n: Array = dran(); return [Vector2(int(n[1]) / 1.5 - 1.0, 0) if not n.is_empty() and zeit >= float(n[0]) - 0.05 else zeiger, _sperre <= 0.0 and nahe(0.035) >= 0]
