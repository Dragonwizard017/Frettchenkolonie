extends "res://game/work/stufen/SplitKreis.gd"
## Holz ab Stufe 3: Knorriges Holz auf dem Drehteller. Manche Klötze haben einen Aststumpf, der muss zuerst weg.

var _gesamt: float = 0.0

func titel() -> String: return "Knorriges Holz am Drehteller"
func hilfe() -> String: return "Maus oder Pfeiltasten: Teller drehen. Steckt ein Ast im Klotz, erst den Ast nach vorn drehen und [E], dann den Riss"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 18.0, "s": [
	["m", "Nach links und rechts: Der Drehteller bringt dir die Klötze, so oft herum, wie du willst."],
	["s", "Neu: Manche Klötze hält ein dicker Aststumpf zusammen. Dreh ihn genau nach vorn zur goldenen Kerbe."],
	["e", "[E] drücken: Er fliegt ab. Danach den dunklen Riss ausrichten und noch einmal [E]."]]}
func guete() -> float: return clampf(_punkte / maxf(1.0, _gesamt), 0.0, 1.0)

func _vorbereiten() -> void: anzahl = maxi(3, roundi(10.0 * kurz)); dauer = 34.0; _gesamt = anzahl; _wort = "Erst die Äste, dann der Riss"

func _zurichten(i: int) -> void:
	plaetze[i]["ast"] = null
	if (anzahl - _uebrig) % 3 == 0: return                               # jeder dritte ist glatt
	var w: float = float(plaetze[i]["a"]) - signf(float(plaetze[i]["neig"])) * zufall.randf_range(0.20, 0.30)
	var k: Node3D = teil("Ast", plaetze[i]["n"]); k.position = Vector3(sin(w) * 0.17, 0.20, cos(w) * 0.17); k.basis = Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, 1.15); k.scale = Vector3.ONE * 1.25
	plaetze[i]["ast"] = k; plaetze[i]["wa"] = w; _gesamt += 1.0

func hat_ast(i: int) -> bool: return not (plaetze[i] as Dictionary).is_empty() and plaetze[i]["ast"] != null
func rest(i: int) -> float: return _rest(float(plaetze[i]["wa"])) if hat_ast(i) else super.rest(i)

func _schlagen() -> void:
	var i: int = vorn()
	if not hat_ast(i): super._schlagen(); return
	_hieb = 1.0; _pause = 0.30; var q: float = _passt(fehlt(i))
	if q <= 0.1:
		_versuch += 1; _wort = "Der Ast hält ihn noch zusammen" if absf(_rest(float(plaetze[i]["w"]))) < 0.2 else "Daneben, da ist kein Ast"; klang.emit("hammer", 0.7); return
	q *= wucht(i)
	if q <= 0.1: _versuch += 1; klang.emit("hammer", 0.7); return
	_punkte += q * (1.0 if _versuch == 0 else 0.6); _versuch = 0; _spaene.restart(); klang.emit("chop", 1.35); _wort = "Ast ab! Jetzt in den Riss"
	var n: Node3D = plaetze[i]["ast"]; plaetze[i]["ast"] = null; var t: Transform3D = global_transform.affine_inverse() * n.global_transform
	n.get_parent().remove_child(n); add_child(n); n.transform = t
	werfen(n, Vector3(zufall.randf_range(-0.6, 0.6), -0.24, 1.10), 0.22, 0.5, n.queue_free)
