extends "res://game/work/stufen/BarrenLoeschen.gd"
## Barren auf Stufe 5: Das Glockenspiel. Gießen und abschrecken wie bisher, aber in Glockenform. Jede Glocke kommt an den Balken und wird angeschlagen,
## wenn sie gerade in der Mitte schwingt. Am Ende spielt das ganze Glockenspiel.

const GLOCKEN: Array = [[[0.24, 0.10], [0.15, 0.20]], [[0.25, 0.08], [0.17, 0.12], [0.09, 0.12]], [[0.22, 0.14], [0.13, 0.18]], [[0.26, 0.07], [0.19, 0.16], [0.10, 0.09]]]
var schwing: float = -1.0                        # >= 0: die Glocke hängt am Balken und schwingt
var _reihe: Array = []
var _lied: float = -1.0
var _ton: int = 0
var _hammer: Node3D = null
var _hieb: float = 0.0
var _glanz: CPUParticles3D = null

func titel() -> String: return "Das Glockenspiel"
func hilfe() -> String: return "Gießen bis zum Strich, [E]: eintauchen. Dann [E]: anschlagen, wenn die Glocke gerade nach unten hängt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 22.0, "s": [
	["m", "Gießen und abschrecken wie bisher. Neu: Die Formen sind jetzt Glocken."],
	["s", "Der Kran hängt jede fertige Glocke an den Balken. Dort schwingt sie."],
	["e", "[E]: anschlagen, wenn sie gerade nach unten hängt. Am Ende spielt das ganze Glockenspiel!"]]}

func formen() -> Array: return GLOCKEN
func aufbauen() -> void:
	super.aufbauen(); anzahl = maxi(2, roundi(5.0 * kurz)); quader(Vector3(1.24, 0.05, 0.05), Color("8a5a38"), Vector3(0.0, 1.20, -0.16))
	for x in [-0.62, 0.62]: quader(Vector3(0.05, 1.22, 0.05), Color("8a5a38"), Vector3(x, 0.61, -0.16))
	_hammer = teil("Schmiedehammer_klein"); _hammer.scale = Vector3.ONE * 0.8; _hammer.visible = false; _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 26, 0.02)

func _stueck_bauen() -> Node3D: return teil_glocke()
func teil_glocke() -> Node3D:
	var n := Node3D.new(); add_child(n); var gr: float = 1.0 - 0.09 * _fertige
	walze(0.085 * gr, 0.10 * gr, Color("ffb03a"), Vector3(0, -0.13 * gr, 0), n, 0.8, 0.055 * gr); walze(0.055 * gr, 0.05 * gr, Color("ffb03a"), Vector3(0, -0.055 * gr, 0), n, 0.8, 0.025 * gr); walze(0.010, 0.05, Color("ffb03a"), Vector3(0, -0.01, 0), n, 0.8); return n
func _platz(i: int) -> Vector3: return Vector3((i - (anzahl - 1) * 0.5) * 0.24, 1.17, -0.16)

func _nach_dem_bad() -> void: _faerben(Color("e0a92e"), 0.12); werfen(_stueck, _platz(_fertige), 0.12, 0.35); schwing = 0.0

func winkel(vor: float = 0.0) -> float: return 0.75 * cos((schwing + vor) * 4.2)

func schritt(dt: float) -> void:
	_hieb = move_toward(_hieb, 0.0, dt * 5.0)
	if _lied >= 0.0: _spielen(dt); return
	if schwing < 0.0: _hammer.visible = _hieb > 0.0; super.schritt(dt); return
	schwing += dt; neigung = lerpf(neigung, 0.0, minf(1.0, dt * 8.0)); _tiegel.rotation.z = -neigung * 1.05; _wort = "Jetzt anschlagen!"; _hammer.visible = true; _hammer.position = _platz(_fertige) + Vector3(0.16, -0.12, 0.10)
	if schwing > 0.40: _stueck.position = _platz(_fertige); _stueck.rotation.z = winkel()
	if gedrueckt and schwing > 0.45: _anschlagen(clampf(1.0 - (absf(winkel()) - 0.20 * leicht) / 0.35, 0.0, 1.0))
	elif schwing > 3.2: _anschlagen(0.0)

func _anschlagen(q: float) -> void:
	_punkte -= _q * 0.25 * (1.0 - q); _hieb = 1.0; _wort = "Ein reiner Klang!" if q > 0.7 else ("Sie scheppert ein bisschen" if q > 0.0 else "Klonk"); klang.emit("anvil", 1.0 + 0.16 * _fertige); platzen(_glanz, _platz(_fertige) + Vector3(0, -0.12, 0.05)); _stueck.rotation.z = 0.0; _reihe.append(_stueck); schwing = -1.0; _weiter()
	if fertig: fertig = false; _lied = 0.0; _ton = 0; _wort = "Hör mal, das Glockenspiel!"

func _spielen(dt: float) -> void:
	_lied += dt; _hammer.visible = false
	for g in _reihe: (g as Node3D).rotation.z = lerpf((g as Node3D).rotation.z, 0.0, minf(1.0, dt * 5.0))
	if _lied > _ton * 0.20 and _ton < 8: var i: int = [0, 2, 4, 2, 1, 3, 4, 0][_ton] % maxi(1, _reihe.size()); klang.emit("anvil", 1.0 + 0.16 * i); (_reihe[i] as Node3D).rotation.z = 0.5; _ton += 1
	if _lied > 2.0: fertig = true

func zug() -> Array:
	if _lied >= 0.0: return [Vector2(-1, 0), false]
	if schwing >= 0.0: return [Vector2(-1, 0), schwing > 0.5 and absf(winkel(0.01)) < 0.12]
	return super.zug()
