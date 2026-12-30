extends "res://game/work/SplitGame.gd"
## Holz ab Stufe 3: Knorriges Holz. Aststümpfe halten den Klotz zusammen. Erst die Äste vorn abschlagen, dann in den Riss.

var aeste: Array = []                           # {n: Knoten, w: Winkel im Klotz}
var _gesamt: int = 0
var _reihe: Array = [1, 2, 1, 2, 2]

func titel() -> String: return "Knorriges Holz spalten"
func hilfe() -> String: return "Maus oder Pfeiltasten: Klotz drehen. Erst jeden Aststumpf nach vorn zur Axt und [E], zuletzt den Riss"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 18.0, "s": [
	["s", "Dicke Aststümpfe halten diesen Klotz zusammen. Die müssen zuerst weg."],
	["m", "Nach links und rechts drehen: Bring einen Aststumpf nach vorn zur goldenen Kerbe."],
	["e", "[E] drücken: Er fliegt ab. Sind alle weg, den dunklen Riss ausrichten und spalten."]]}
func guete() -> float: return clampf(_punkte / maxf(1.0, _gesamt), 0.0, 1.0)

func aufbauen() -> void:
	anzahl = maxi(2, roundi(5.0 * kurz)); _gesamt = anzahl
	for i in anzahl: _gesamt += int(_reihe[i % 5])
	var n: int = anzahl
	super.aufbauen(); anzahl = n; dauer = 34.0; _wort = "Zuerst die Äste"

func _neuer_klotz() -> void:
	super._neuer_klotz(); aeste = []
	for i in int(_reihe[_nr % 5]):
		var w: float = 0.0
		for v in 20:
			w = zufall.randf_range(-1.35, 1.35); var frei: bool = absf(wrapf(w + _dreh, -PI, PI)) > 0.3
			for a in aeste: frei = frei and absf(w - float(a["w"])) > 0.65
			if frei: break
		var k: Node3D = teil("Ast", _klotz)
		k.position = Vector3(sin(w) * 0.17, 0.20, cos(w) * 0.17); k.basis = Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, 1.15)
		k.scale = Vector3.ONE * 1.25
		aeste.append({"n": k, "w": w})

func _vorn(a: Dictionary) -> float: return absf(wrapf(float(a["w"]) + _dreh, -PI, PI))
func naechster() -> Dictionary:
	var b: Dictionary = {}
	for a in aeste:
		if b.is_empty() or _vorn(a) < _vorn(b): b = a
	return b

func schritt(dt: float) -> void:
	super.schritt(dt)
	if _klotz == null or aeste.is_empty(): return
	var nah: bool = _vorn(naechster()) < 0.10 * leicht
	for i in 2: ((_marken[i] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.2 if nah and i == 1 else 0.3

func _schlagen() -> void:
	if aeste.is_empty(): super._schlagen(); return
	_hieb = 1.0; _pause = 0.35
	var a: Dictionary = naechster(); var q: float = clampf(1.0 - (_vorn(a) - 0.09 * leicht) / (0.26 * leicht), 0.0, 1.0)
	if q <= 0.1:
		_wort = "Die Äste halten noch fest" if abweichung() < 0.15 else "Daneben, da ist kein Ast"; klang.emit("hammer", 0.7); _punkte = maxf(0.0, _punkte - 0.15); return
	_punkte += q; aeste.erase(a); _spaene.restart(); klang.emit("chop", 1.35)
	_wort = "Ast ab!" if not aeste.is_empty() else "Alle Äste ab. Jetzt in den Riss!"
	var n: Node3D = a["n"]; var t: Transform3D = _klotz.transform * n.transform
	n.get_parent().remove_child(n); add_child(n); n.transform = t
	werfen(n, Vector3(zufall.randf_range(-0.5, 0.5), -0.24, 0.62), 0.22, 0.5, n.queue_free)

func zug() -> Array:
	if _klotz == null: return [zeiger, false]
	if not aeste.is_empty():
		var a: Dictionary = naechster()
		return [Vector2(clampf(-float(a["w"]) / WEITE, -1, 1), 0), _pause <= 0.0 and _vorn(a) < 0.06]
	return [Vector2(clampf(wrapf(-_riss, -PI * 0.5, PI * 0.5) / WEITE, -1, 1), 0), _pause <= 0.0 and abweichung() < 0.05]
