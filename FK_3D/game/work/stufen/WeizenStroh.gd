extends Fassung
## Weizen ab Stufe 5: Das Strohfrettchen fürs Erntefest. Jedes Teil so drehen, dass es auf den hellen Umriss passt, dann festbinden.

const WEIT: float = 2.6
## Teil, Ort, Drehung in Grad, gespiegelt
const BAU: Array = [["Bauch", Vector3(0, 0.62, 0), 0.0, 1.0], ["Kopf", Vector3(0, 0.90, 0.03), 0.0, 1.0], ["Schwanz", Vector3(0.26, 0.56, -0.05), 0.0, 1.0], ["Arm", Vector3(0.13, 0.70, 0.05), 0.0, 1.0], ["Arm", Vector3(-0.13, 0.70, 0.05), 0.0, -1.0], ["Bein", Vector3(0.08, 0.42, 0.03), 0.0, 1.0], ["Bein", Vector3(-0.08, 0.42, 0.03), 0.0, -1.0]]
var drall: float = 0.0                          # so verdreht kommt das Teil an
var _frist: float = 0.0
var _teile: Array = []
var _ding: Node3D = null
var _schatten: Node3D = null
var _halme: CPUParticles3D = null
var _figur: int = 0
var _x: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.70, 0.0); feld_kamera = Vector3(0.0, 1.05, 1.75)

func titel() -> String: return "Das Strohfrettchen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Teil drehen, bis es auf den hellen Umriss passt. [E]: festbinden"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 14.0, "v": 4.0, "s": [
	["s", "Für das Erntefest baust du ein Frettchen aus Stroh. Der helle Umriss zeigt, wie das nächste Teil sitzt."],
	["m", "Nach links und rechts: Dreh das Teil, bis es genauso liegt."],
	["e", "[E] drücken: festbinden. Je genauer, desto schöner."]]}

func aufbauen() -> void:
	dauer = 37.0; anzahl = menge(14, 4); _wort = "Zuerst der Bauch"; blick(Vector3(0.0, 1.02, 1.62), Vector3(0.0, 0.66, 0.0))
	walze(0.42, 0.06, Color("b07b4a"), Vector3(0, 0.03, 0)); walze(0.022, 0.70, Color("8a5a38"), Vector3(0, 0.36, -0.07)); teil("Garbe").position = Vector3(-0.72, 0, -0.2); teil("Garbe").position = Vector3(0.78, 0, -0.25); _halme = splitter(Color("ebc65c"), Vector3.ZERO, 20, 0.022); _neu()

func _bau() -> Array: return BAU[nr % BAU.size()]

func _neu() -> void:
	if nr % BAU.size() == 0 and nr > 0:                                   # das erste Frettchen ist fertig und rückt zur Seite
		_figur += 1; var g := Node3D.new(); add_child(g)
		for t in _teile: (t as Node3D).reparent(g)
		_teile = []; var tw: Tween = bewegung(); tw.set_parallel(); tw.tween_property(g, "position", Vector3(-0.62, 0.0, -0.10), 0.5); tw.tween_property(g, "scale", Vector3.ONE * 0.72, 0.5)
	var b: Array = _bau(); drall = zufall.randf_range(0.7, 2.3) * (1.0 if zufall.randf() < 0.5 else -1.0); _frist = 3.6 * leicht
	_schatten = teil("Stroh" + str(b[0])); _schatten.position = b[1]; _schatten.rotation.y = 0.0 if float(b[3]) > 0.0 else PI
	for m in _schatten.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(Color(1.0, 0.97, 0.80, 0.34), 0.0, true)
	_ding = teil("Stroh" + str(b[0])); _ding.rotation.y = _schatten.rotation.y; _x = 0.0

func fehler() -> float: return absf(wrapf(drall + zeiger.x * WEIT, -PI, PI))

func schritt(dt: float) -> void:
	_pause -= dt
	if abschluss(dt, 1.5): return
	if _ding == null:
		if _pause <= 0.0: _neu()
		return
	_x = minf(1.0, _x + dt * 4.0); _frist -= dt; var b: Array = _bau(); _ding.position = (b[1] as Vector3) + Vector3(0, 0.0, lerpf(0.55, 0.16, _x)); _ding.rotation.z = -(drall + zeiger.x * WEIT) + (0.03 * sin(zeit * 30.0) if _frist < 0.8 else 0.0)
	if (gedrueckt and _x > 0.6) or _frist <= 0.0:
		var e: float = fehler(); var q: float = clampf(1.0 - (e - 0.10 * leicht) / 0.45, 0.0, 1.0) if _frist > 0.0 else 0.0; var rot: float = clampf(-(drall + zeiger.x * WEIT), -9.0, 9.0) if q > 0.0 else 0.5
		_punkte += q; nr += 1; _schatten.queue_free(); var n: Node3D = _ding; _ding = null; _teile.append(n); werfen(n, b[1], 0.0, 0.14); n.rotation.z = rot; platzen(_halme, (b[1] as Vector3) + Vector3(0, 0, 0.1)); klang.emit("rustle" if q < 0.8 else "bubble", 1.4); _pause = 0.24
		_wort = "Sitzt perfekt!" if q > 0.9 else ("Ein bisschen schief" if q > 0.0 else "Das ist ganz verdreht")
		if nr >= anzahl: _schluss = 0.0; _wort = "Fertig für das Erntefest!"; klang.emit("anvil", 1.6)

func zug() -> Array: return [Vector2(clampf(-drall / WEIT, -1, 1), 0), _ding != null and _x > 0.95 and fehler() < 0.05]
