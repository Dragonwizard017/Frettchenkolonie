extends "res://game/work/CastGame.gd"
## Barren ab Stufe 4: Gießen wie bisher, dann hängt der glühende Barren am Dampfkran über dem Wasser. Im richtigen Moment eintauchen, dann wird er hart.
## BarrenGlocke (5) baut darauf auf.

const HAKEN: Vector3 = Vector3(-0.95, 0.50, 0.12)
const DAUER: float = 1.25
var glut: float = -1.0                           # Sekunden bis zum richtigen Moment, solange _haengt
var _haengt: bool = false
var _q: float = 0.0
var _letzte: bool = false
var _stueck: Node3D = null
var _reif: MeshInstance3D = null
var _dampf: CPUParticles3D = null
var _fertige: int = 0

func titel() -> String: return "Gießen und abschrecken"
func hilfe() -> String: return "Nach rechts: gießen bis zum Strich. Danach [E]: ins Wasser tauchen, wenn der Ring das Stück berührt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 16.0, "s": [
	["m", "Gießen wie bisher: nach rechts kippen, am Strich zurück."],
	["s", "Neu: Der Dampfkran hängt das glühende Stück über das Wasserbecken."],
	["e", "Der Ring wird kleiner. Berührt er das Stück, [E]: eintauchen. Zisch!"]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 39.0; anzahl = maxi(2, roundi(6.0 * kurz)); quader(Vector3(0.50, 0.20, 0.34), Color("6b4a34"), Vector3(HAKEN.x, 0.10, HAKEN.z)); quader(Vector3(0.44, 0.02, 0.28), Color("4a9cc8"), Vector3(HAKEN.x, 0.20, HAKEN.z), null, 0.15)
	quader(Vector3(0.05, 1.05, 0.05), Color("5b6670"), Vector3(HAKEN.x - 0.32, 0.52, -0.10)); quader(Vector3(0.38, 0.05, 0.05), Color("5b6670"), Vector3(HAKEN.x - 0.15, 1.04, -0.02)); walze(0.09, 0.26, Color("c98a3f"), Vector3(HAKEN.x - 0.32, 0.13, -0.10))
	_reif = ring(0.15, 0.012, Color("ffc15e"), HAKEN); _reif.rotation.x = PI * 0.5; _reif.visible = false; _dampf = splitter(Color("f4f6f7"), Vector3(HAKEN.x, 0.25, HAKEN.z), 34, 0.045); _dampf.gravity = Vector3(0, 0.6, 0)

func _stueck_bauen() -> Node3D:
	var n := Node3D.new(); add_child(n); quader(Vector3(0.24, 0.07, 0.11), Color("ffb03a"), Vector3.ZERO, n, 0.8); return n
func _ablage(i: int) -> Vector3: return Vector3(1.02 + 0.13 * (i % 2), 0.035 + 0.072 * (i / 2), 0.16)

func _fertig() -> void:
	var vor: float = _punkte; super._fertig(); _q = _punkte - vor
	if fertig: fertig = false; _letzte = true
	if _q > 0.05: _haengt = true; glut = DAUER; _stueck = _stueck_bauen(); _stueck.position = HAKEN; aufploppen(_stueck, 0.2)
	elif _letzte: fertig = true
func _barren() -> void: pass

func schritt(dt: float) -> void:
	if not _haengt: gedrueckt = false; super.schritt(dt); return             # [E] ist jetzt nur noch zum Eintauchen da
	neigung = lerpf(neigung, 0.0, minf(1.0, dt * 8.0)); _tiegel.rotation.z = -neigung * 1.05; _strahl.visible = false; _spritzer.emitting = false; _eintauchen(dt)

func _eintauchen(dt: float) -> void:
	glut -= dt; _reif.visible = true; _reif.position = HAKEN; _reif.scale = Vector3.ONE * (1.0 + 1.6 * maxf(0.0, glut) / DAUER); toenen(_reif, Color("7ddc7a") if absf(glut) < 0.10 * leicht else Color("ffc15e")); _faerben(Color("ffd27a").lerp(Color("c8321e"), clampf(1.0 - glut / DAUER, 0.0, 1.0)), 0.7)
	_stueck.position = HAKEN + Vector3(0.01 * sin(zeit * 3.0), 0, 0)
	if gedrueckt and glut < 0.85: _getaucht(clampf(1.0 - (absf(glut) - 0.10 * leicht) / 0.18, 0.0, 1.0))
	elif glut < -0.38: _getaucht(0.0)

func _faerben(c: Color, leuchten: float) -> void:
	for m in _stueck.find_children("*", "MeshInstance3D", true, false): toenen(m, c, leuchten)

func _getaucht(q: float) -> void:
	_reif.visible = false; _punkte -= _q * 0.4 * (1.0 - q); platzen(_dampf, _dampf.position); klang.emit("splash", 1.2); _wort = "Zisch! Hart wie Stein" if q > 0.8 else ("Ein paar Risse" if q > 0.0 else "Schon zu kalt"); _faerben(Color("8f9aa3") if q > 0.0 else Color("5f5a58"), 0.0); _nach_dem_bad()

func _nach_dem_bad() -> void: werfen(_stueck, _ablage(_fertige), 0.35, 0.6); _weiter()
func _weiter() -> void:
	_fertige += 1; _haengt = false; _stueck = null
	if _letzte: fertig = true

func zug() -> Array: return [Vector2(-1, 0), glut < 0.03] if _haengt else []
