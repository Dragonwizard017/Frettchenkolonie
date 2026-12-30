extends Fassung
## Eisenbarren ab Stufe 5: Die Glocke stimmen. Die goldene Welle ist der Ton der alten Glocke. Bring die blaue Welle genau darüber, dann anschlagen.

const N: int = 44
const LANG: float = 1.06
const MX: float = 0.26
const MY: float = 0.52
var soll: Vector2 = Vector2.ZERO
var _gold: Array = []
var _blau: Array = []
var _glocke: Node3D = null
var _schwung: float = 0.0
var _hammer: Node3D = null
var _schlag: float = 0.0
var _glanz: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.48, 0.0)

func titel() -> String: return "Die Glocke stimmen"
func hilfe() -> String: return "Links und rechts: Ton höher oder tiefer. Hoch und runter: lauter oder leiser. [E]: anschlagen, wenn beide Wellen aufeinanderliegen"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Die goldene Welle ist der Ton, den die neue Glocke haben soll."],
	["m", "Links und rechts macht deine blaue Welle weit oder eng, hoch und runter groß oder klein."],
	["e", "Liegen beide genau aufeinander: [E], und die Glocke klingt."]]}

func aufbauen() -> void:
	dauer = 38.0; anzahl = menge(9, 3); _wort = "Hör mit den Augen"; blick(Vector3(0.0, 0.70, 1.62), Vector3(0.0, 0.50, 0.0))
	quader(Vector3(1.24, 0.66, 0.03), Color("7a5236"), Vector3(MX, MY, -0.05)); quader(Vector3(1.16, 0.58, 0.03), Color("26343c"), Vector3(MX, MY, -0.04))
	for i in 5: quader(Vector3(1.12, 0.003, 0.004), Color("40535c"), Vector3(MX, MY + (i - 2) * 0.12, -0.022))
	for q in [-0.4, 0.4]: quader(Vector3(0.05, 0.22, 0.05), Color("7a5236"), Vector3(MX + q, 0.10, -0.05))
	for i in N: _gold.append(kugel(0.0125, Color("ffc93c"), Vector3.ZERO, null, 0.5)); _blau.append(kugel(0.0105, Color("6fd0ff"), Vector3.ZERO, null, 0.7))
	for q in [-0.20, 0.20]: quader(Vector3(0.05, 0.80, 0.06), Color("8a5a38"), Vector3(-0.68 + q, 0.40, -0.05))
	quader(Vector3(0.52, 0.06, 0.08), Color("8a5a38"), Vector3(-0.68, 0.82, -0.05)); _glocke = teil("Glocke"); _glocke.position = Vector3(-0.68, 0.78, -0.05)
	_hammer = teil("Schmiedehammer_klein"); _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 26, 0.02); _neu()

func _neu() -> void:
	var alt: Vector2 = soll
	for i in 20:
		soll = Vector2(zufall.randf_range(-0.92, 0.92), zufall.randf_range(-0.92, 0.92))
		if (soll - alt).length() > 0.7: break

static func welle(p: Vector2, q: float, t: float) -> float: return lerpf(0.045, 0.235, (p.y + 1.0) * 0.5) * sin(q * TAU * lerpf(1.2, 4.2, (p.x + 1.0) * 0.5) + t)

func schritt(dt: float) -> void:
	_pause -= dt; _schwung = maxf(0.0, _schwung - dt * 0.9); _schlag = maxf(0.0, _schlag - dt * 5.0); _glocke.rotation.z = 0.35 * _schwung * sin(zeit * 9.0)
	_hammer.position = Vector3(-0.36 - 0.09 * _schlag, 0.52, 0.06); _hammer.rotation.z = 0.35 + 0.9 * _schlag
	for i in N:
		var q: float = i / (N - 1.0); var x: float = MX + (q - 0.5) * LANG
		(_gold[i] as Node3D).position = Vector3(x, MY + welle(soll, q, zeit * 1.6), 0.0); (_blau[i] as Node3D).position = Vector3(x, MY + welle(zeiger, q, zeit * 1.6), 0.012)
	if abschluss(dt, 1.0): return
	if gedrueckt and _pause <= 0.0:
		var e: float = maxf(absf(zeiger.x - soll.x), absf(zeiger.y - soll.y) * 0.75); var g: float = clampf(1.0 - (e - 0.09 * leicht) / 0.22, 0.0, 1.0)
		nr += 1; _punkte += g; _pause = 0.55; _schwung = 1.0; _schlag = 1.0; klang.emit("anvil", lerpf(0.7, 1.7, (zeiger.x + 1.0) * 0.5)); _wort = "Klingt wunderbar!" if g > 0.85 else ("Fast getroffen" if g > 0.3 else "Au, schief!")
		if g > 0.6: platzen(_glanz, Vector3(-0.68, 0.45, 0.1))
		if nr >= anzahl: _schluss = 0.0; _wort = "Die Glocke ist gestimmt!"
		else: _neu()

func zug() -> Array: return [soll, _pause <= 0.0 and (zeiger - soll).length() < 0.05]
