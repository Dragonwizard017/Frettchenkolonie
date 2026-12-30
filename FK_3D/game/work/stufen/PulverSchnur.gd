extends "res://game/work/PowderGame.gd"
## Dynamit ab Stufe 4: Abfüllen wie bisher, dann braucht jede Hülse ihre Zündschnur. Eine Dampfhaspel spult sie ab,
## und man schneidet sie an der Marke durch. PulverRakete (5) baut darauf auf.

const BRETT: Vector3 = Vector3(0.0, 0.98, 0.02)
const TEMPO: float = 0.62
var lang: float = -1.0                           # Länge der Schnur, >= 0 solange gespult wird
var soll: float = 0.6
var _q: float = 0.0
var _letzte: bool = false
var _seil: MeshInstance3D = null
var _spitze: MeshInstance3D = null
var _strich: MeshInstance3D = null
var _haspel: Node3D = null
var _klinge: Node3D = null
var _schnitt: float = 0.0

func titel() -> String: return "Füllen und Zündschnur"
func hilfe() -> String: return "Pulver ruhig zur Hülse tragen. Dann [E]: Zündschnur abschneiden, genau wenn sie die Marke erreicht"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 17.0, "s": [
	["m", "Pulver schöpfen und ruhig hinübertragen, wie du es kennst."],
	["s", "Neu: Über dem Tisch spult eine Dampfhaspel die Zündschnur ab."],
	["e", "[E]: abschneiden, genau wenn sie die grüne Marke erreicht."]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 39.0; ziel_zahl = maxi(2, roundi(6.0 * kurz)); quader(Vector3(1.30, 0.13, 0.03), Color("7a5236"), BRETT + Vector3(0, 0, -0.06)); quader(Vector3(1.22, 0.07, 0.012), Color("2f3f44"), BRETT + Vector3(0, 0, -0.042))
	_haspel = Node3D.new(); _haspel.position = BRETT + Vector3(-0.66, 0, 0); add_child(_haspel); walze(0.085, 0.07, Color("e9d9b4"), Vector3.ZERO, _haspel).rotation.x = PI * 0.5; walze(0.10, 0.015, Color("c98a3f"), Vector3(0, 0, 0.042), _haspel).rotation.x = PI * 0.5; quader(Vector3(0.15, 0.018, 0.02), Color("5b6670"), Vector3(0, 0, 0.052), _haspel)
	_seil = quader(Vector3(1.0, 0.018, 0.018), Color("e9d9b4"), BRETT); _spitze = kugel(0.018, Color("ff8a4a"), BRETT, null, 0.7); _strich = quader(Vector3(0.05, 0.12, 0.012), Color("7ddc7a"), BRETT, null, 0.5); _klinge = teil("Messer"); _klinge.scale = Vector3.ONE * 0.6; _zeigen(false)

func _zeigen(an: bool) -> void:
	for n in [_seil, _spitze, _strich, _klinge]: (n as Node3D).visible = an

func _gefuellt() -> void:
	var vor: float = _punkte; super._gefuellt(); _q = _punkte - vor; lang = 0.0; soll = zufall.randf_range(0.55, 1.05); _zeigen(true)
	if fertig: fertig = false; _letzte = true

func schritt(dt: float) -> void:
	_schnitt = move_toward(_schnitt, 0.0, dt * 5.0)
	if lang < 0.0: super.schritt(dt); return
	lang += dt * TEMPO; _haspel.rotation.z -= dt * 7.0; var x0: float = BRETT.x - 0.58; _seil.scale.x = maxf(0.01, lang); _seil.position = Vector3(x0 + lang * 0.5, BRETT.y, 0.0); _spitze.position = Vector3(x0 + lang, BRETT.y, 0.0); _strich.position = Vector3(x0 + soll, BRETT.y, -0.03); _klinge.position = Vector3(x0 + soll, BRETT.y + 0.10, 0.04); _strahl.emitting = false; _loeffel.position = _loeffel.position.lerp(Vector3(ort.x, 0.74, 0.0), minf(1.0, dt * 6.0)); _loeffel.rotation.z = 0.0
	if gedrueckt and lang > 0.2: _geschnitten(clampf(1.0 - (absf(lang - soll) - 0.045 * leicht) / 0.13, 0.0, 1.0))
	elif lang > soll + 0.17: _geschnitten(0.0)

func _geschnitten(q: float) -> void:
	lang = -1.0; _zeigen(false); _punkte -= _q * 0.4 * (1.0 - q); _wort = "Genau richtig!" if q > 0.8 else ("Fast die richtige Länge" if q > 0.0 else "Viel zu lang"); klang.emit("chop", 1.7); ort = Vector2(ort.x, 0.74); _danach(q)
func _danach(_g: float) -> void:
	if _letzte: fertig = true

func zug() -> Array: return [zeiger_fuer(Vector2(ort.x, 0.74)), absf(lang - soll) < 0.015] if lang >= 0.0 else []
