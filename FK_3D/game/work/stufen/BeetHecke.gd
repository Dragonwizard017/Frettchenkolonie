extends Fassung
## Garten ab Stufe 5: Formschnitt. Aus dem Busch wird ein Frettchen. Alles Helle wegschneiden, das Dunkle gehört zur Figur.

const BILD: Array = [
	".............",
	"..##...##....",
	"..#######....",
	"..#######....",
	"..#######....",
	"...#####..##.",
	"..#######..##",
	".#########.##",
	".#########.##",
	".############",
	".###########.",
	"............."]
const D: float = 0.078
var zellen: Array = []                          # {n, p, figur, weg}
var _offen: int = 0
var _falsch: int = 0
var _schere: Node3D = null
var _laub: CPUParticles3D = null
var _pos: Vector2 = Vector2.ZERO
var _schnipp: float = 0.0
var _ziel: int = -1
var _gross: Vector2 = Vector2.ZERO

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.52, 0.0); feld_kamera = Vector3(0.0, 0.85, 1.75); feld_breite = 0.8

func titel() -> String: return "Das Heckenfrettchen"
func unterbau() -> void: quader(Vector3(1.10, 1.0, 0.36), Color("8d857c"), Vector3(0, -0.48, 0))
func hilfe() -> String: return "Maus oder Pfeiltasten: Schere führen. Helle Blätter wegschneiden, dunkle stehen lassen"
func meldung() -> String: return "%s   Noch %d Büschel" % [_wort, _offen]
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 12.0, "v": 2.2, "s": [
	["s", "In diesem Busch steckt ein Frettchen. Die hellen Blätter müssen weg."],
	["m", "In alle Richtungen: Fahr mit der Schere über die hellen Blätter. Die dunklen gehören zur Figur."]]}

func aufbauen() -> void:
	dauer = 32.0 * lerpf(1.0, kurz, 0.8); _wort = "Schnipp, schnapp"; blick(Vector3(0.0, 0.80, 1.55), Vector3(0.0, 0.52, 0.0)); var hoch: int = BILD.size(); var breit: int = (BILD[0] as String).length(); _gross = Vector2((breit - 1) * D * 0.5, (hoch - 1) * D * 0.5)
	quader(Vector3(1.06, 0.13, 0.30), Color("c8714a"), Vector3(0, 0.0, -0.02)); tasten_tempo = 0.55
	for y in hoch:
		for x in breit:
			var figur: bool = (BILD[y] as String)[x] == "#"; var p := Vector2((x - (breit - 1) * 0.5) * D, _mitte() + ((hoch - 1) * 0.5 - y) * D)
			if not figur and kurz < 0.5 and (x + y) % 2 == 0: continue      # Vormachen: weniger zu schneiden
			var n: MeshInstance3D = kugel(D * (0.66 if figur else 0.60), Color("3f7a35") if figur else Color("a5cf6a"), Vector3(p.x + zufall.randf_range(-0.012, 0.012), p.y + zufall.randf_range(-0.012, 0.012), (0.02 if figur else 0.0) + 0.010 * ((x * 7 + y * 5) % 3)), null, 0.0 if figur else 0.06); zellen.append({"n": n, "p": p, "figur": figur, "weg": false})
			if not figur: _offen += 1
	anzahl = _offen; _schere = teil("Heckenschere"); _laub = splitter(Color("a5cf6a"), Vector3.ZERO, 10, 0.024); _pos = Vector2(0, _mitte()); _augen()

static func _mitte() -> float: return 0.54
func ort() -> Vector2: return Vector2(zeiger.x * (_gross.x + 0.02), _mitte() + zeiger.y * (_gross.y + 0.02))

func schritt(dt: float) -> void:
	_schnipp = move_toward(_schnipp, 0.0, dt * 6.0)
	if _schluss >= 0.0:
		for z in zellen: (z["n"] as Node3D).scale = (z["n"] as Node3D).scale.lerp(Vector3.ONE * 1.12, dt * 3.0)
		abschluss(dt, 1.5); return
	var alt: Vector2 = _pos; _pos = _pos.lerp(ort(), minf(1.0, dt * 14.0)); _schere.position = Vector3(_pos.x, _pos.y - 0.05, 0.13); _schere.rotation = Vector3(-0.5, 0, 0.25 * sin(zeit * 25.0) * _schnipp); _schere.scale.x = 1.0 + 0.5 * _schnipp
	for z in zellen:
		if z["weg"] or zeit < 0.5: continue
		var d: float = Geometry2D.get_closest_point_to_segment(z["p"], alt, _pos).distance_to(z["p"])
		if d > (D * 0.62 * leicht if not z["figur"] else D * 0.26 / leicht): continue
		z["weg"] = true; var n: Node3D = z["n"]; _schnipp = 1.0
		if z["figur"]: _falsch += 1; strafe(0.0); _wort = "Autsch, das gehört dazu!"; klang.emit("rustle", 0.6)
		else: _offen -= 1; nr += 1; _wort = "Schnipp, schnapp"
		if not z["figur"] and nr % 3 == 0: klang.emit("chop", 1.9)
		platzen(_laub, n.position + Vector3(0, 0, 0.05)); wegwerfen(n, n.position + Vector3(zufall.randf_range(-0.2, 0.2), -0.7, 0.35), 0.10, 0.5)
	_punkte = maxf(0.0, nr - 1.6 * _falsch)
	if _offen <= 0: _schluss = 0.0; _wort = "Da ist es ja!"; _schere.visible = false; klang.emit("anvil", 1.6); zellen = zellen.filter(func(q): return not q["weg"])

func _augen() -> void:
	var y: float = _mitte() + ((BILD.size() - 1) * 0.5 - 3) * D; var x0: float = -((BILD[0] as String).length() - 1) * 0.5 * D
	for i in [3.7, 6.3]: kugel(0.024, Color("2b201c"), Vector3(x0 + i * D, y + 0.03, 0.085)); kugel(0.007, Color.WHITE, Vector3(x0 + i * D + 0.006, y + 0.04, 0.106), null, 0.5)
	kugel(0.022, Color("f2a0b5"), Vector3(x0 + 5.0 * D, y - 0.030, 0.085))

func zug() -> Array:
	if _ziel < 0 or zellen[_ziel]["weg"]:                                 # nächstes helles Büschel, möglichst ohne über die Figur zu fahren
		_ziel = -1; var best: float = 1e9
		for i in zellen.size():
			var z: Dictionary = zellen[i]
			if z["weg"] or z["figur"]: continue
			var w: float = _pos.distance_to(z["p"])
			for k in zellen:
				if k["figur"] and not k["weg"] and Geometry2D.get_closest_point_to_segment(k["p"], _pos, z["p"]).distance_to(k["p"]) < D * 0.45: w += 0.5
			if w < best: best = w; _ziel = i
	if _ziel < 0: return [zeiger, false]
	var p: Vector2 = zellen[_ziel]["p"]; return [Vector2(p.x / (_gross.x + 0.02), (p.y - _mitte()) / (_gross.y + 0.02)), false]
