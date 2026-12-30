extends "res://game/work/SeedGame.gd"
## Försterei ab Stufe 3: Die Samen trudeln wie bisher, aber unterwegs hängt ein Tautropfen in der Luft. Wer ihn mitnimmt, sät schon gegossen.
## SamenGeblaese (5) baut darauf auf.

var tropfen: Array = []                          # {n, x, y, weg}
var gesammelt_: int = 0
var gehaengt: int = 0
var _spritz: CPUParticles3D = null

func titel() -> String: return "Durch den Tautropfen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Wind machen. Erst durch den blauen Tautropfen, dann in den hellen Topf"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 13.0, "s": [
	["s", "Der Samen trudelt herab, wie du es kennst."],
	["m", "Neu: Lenk ihn unterwegs durch den blauen Tautropfen."],
	["m", "Und dann rechtzeitig weiter in den hellen Topf."]]}

func viele() -> int: return 1
func guete() -> float: return clampf(0.68 * float(gelandet) / anzahl + 0.32 * float(gesammelt_) / maxf(1.0, anzahl * viele()), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); _spritz = splitter(Color("8fd8ff"), Vector3.ZERO, 18, 0.018)

func _neuer() -> void:
	super._neuer(); _leeren(); var ab: float = x
	for k in viele():
		var q: float = (k + 1.0) / (viele() + 1.0); var hin: float = lerpf(ab, topf_x(ziel), q) + zufall.randf_range(-0.16, 0.16); var y: float = lerpf(START - 0.12, LAND + 0.18, q)
		var n := Node3D.new(); add_child(n); n.position = Vector3(hin, y, 0.0); kugel(0.055, Color("4aa8e0"), Vector3.ZERO, n, 0.45).scale.y = 1.25; var r: MeshInstance3D = ring(0.105, 0.010, Color("a9e2ff"), Vector3.ZERO); r.reparent(n); r.position = Vector3.ZERO; r.rotation.x = PI * 0.5; tropfen.append({"n": n, "x": hin, "y": y, "weg": false})

func _leeren() -> void:
	for t in tropfen:
		if not t["weg"]: (t["n"] as Node).queue_free()
	tropfen = []

func schritt(dt: float) -> void:
	super.schritt(dt)
	if not fliegt: _leeren(); return
	for t in tropfen:
		if t["weg"]: continue
		(t["n"] as Node3D).scale = Vector3.ONE * (1.0 + 0.06 * sin(zeit * 5.0))
		if absf(hoch - float(t["y"])) < 0.05 and absf(x - float(t["x"])) < 0.12 * leicht:
			t["weg"] = true; gesammelt_ += 1; _wort = "Mit Tau!"; klang.emit("bubble", 1.7); platzen(_spritz, (t["n"] as Node3D).position); (t["n"] as Node).queue_free()

func _lenken(hin: float, staerke: float = 1.05) -> Array: return [Vector2(clampf(((hin - x) * 5.0 - _vx * 0.6 - wind) / staerke, -1, 1), 0), false]
func zug() -> Array:
	if not fliegt: return [Vector2.ZERO, false]
	for t in tropfen:
		if not t["weg"] and hoch > float(t["y"]) - 0.03: return _lenken(t["x"])
	return _lenken(topf_x(ziel))
