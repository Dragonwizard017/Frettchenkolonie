extends "res://game/work/stufen/ErzMaulwurf.gd"
## Eisen auf Stufe 5: Der Dampfmaulwurf in der Kristallhöhle. Hier ist es dunkel, seine Lampe leuchtet nur ein kleines Stück weit.
## Kristalle funkeln durch den Fels, Wasseradern nicht. [E] schickt einen Lichtblitz los, dann sieht man kurz die ganze Wand.

const SICHT: float = 0.40
const LADEN: float = 5.0
var blitz: float = 1.6                           # so lange ist noch alles hell
var _ladung: float = LADEN
var _dunkel: Dictionary = {}                     # Feld -> Klappe davor
var _lampe: MeshInstance3D = null
var _anzeige: MeshInstance3D = null

func titel() -> String: return "Die Kristallhöhle"
func hilfe() -> String: return "Maulwurf lenken und Kristalle einsammeln. [E]: Lichtblitz, dann siehst du kurz alle Wasseradern"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 15.0, "s": [
	["m", "Lenk den Dampfmaulwurf wie bisher. Statt Erz funkeln hier Kristalle."],
	["s", "Neu: Es ist dunkel. Blaues Wasser siehst du erst, wenn du schon dicht davor bist."],
	["e", "[E]: Lichtblitz! Kurz siehst du die ganze Höhle. Danach lädt die Lampe wieder auf."]]}

func aufbauen() -> void:
	super.aufbauen(); _wort = "Schnell umsehen!"; quader(Vector3(0.62, 0.035, 0.03), Color("3a2c27"), Vector3(0, 0.68, 0.04)); _anzeige = quader(Vector3(0.60, 0.022, 0.035), Color("ffd76a"), Vector3(0, 0.68, 0.045), null, 0.6)
	_lampe = kugel(0.030, Color("fff2b0"), Vector3.ZERO, null, 1.4)

func _verkleiden(p: Vector2i) -> void:
	var n: Node3D = zellen[p]["n"]
	if int(zellen[p]["art"]) == 1:
		(n.get_child(1) as Node3D).visible = false; var k: Node3D = teil("Kristall_%d" % ((p.x + p.y) % 3), n); k.position = Vector3(0, -0.04, 0.07); k.scale = Vector3.ONE * 0.55
	var d: MeshInstance3D = quader(Vector3(Z, Z, 0.012), Color("1b1720") if (p.x + p.y) % 2 == 0 else Color("201b26"), Vector3(0, 0, 0.17), n); _dunkel[p] = d
	if int(zellen[p]["art"]) == 1:
		for i in 3: kugel(0.009, Color("9fe8ff"), Vector3([-0.035, 0.03, 0.0][i], [0.02, 0.035, -0.035][i], 0.010), d, 1.2)

func schritt(dt: float) -> void:
	super.schritt(dt); blitz = maxf(0.0, blitz - dt); _ladung = minf(LADEN, _ladung + dt * leicht)
	if gedrueckt and _pause <= 0.0:
		_pause = 0.3
		if _ladung >= LADEN: _ladung = 0.0; blitz = 1.8; _wort = "Lichtblitz!"; klang.emit("anvil", 2.0)
		else: _wort = "Die Lampe lädt noch"; klang.emit("rustle", 0.8)
	_pause -= dt; _anzeige.scale.x = maxf(0.02, _ladung / LADEN); farbe(_anzeige, Color("ffd76a") if _ladung >= LADEN else Color("8a6a3a")); _lampe.position = Vector3(ort.x, ort.y, 0.17)
	for p in _dunkel.keys():
		if not zellen.has(p): _dunkel.erase(p); continue
		(_dunkel[p] as Node3D).visible = blitz <= 0.0 and mitte(p).distance_to(ort) > SICHT * lerpf(1.0, leicht, 0.5)

func zug() -> Array: var z: Array = super.zug(); return [z[0], _ladung >= LADEN and _pause <= 0.0 and zeit > 2.0]
