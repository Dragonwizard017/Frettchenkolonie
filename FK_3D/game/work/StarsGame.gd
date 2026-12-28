extends WorkGame
## Erkundungsstation: Sternbilder verbinden. Rechts liegt die Karte, im Fernrohr der Himmel. Die Sterne in der Reihenfolge der Linie antippen.

const R: float = 0.60                           # so groß ist der sichtbare Himmel
const NAH: float = 0.11
const BILDER: Array = [                          # Name, Weg von Stern zu Stern (-1..1)
	["Die Hütte", [Vector2(-0.6, -0.8), Vector2(-0.6, 0.1), Vector2(0.0, 0.8), Vector2(0.6, 0.1), Vector2(0.6, -0.8)]],
	["Der Große Wagen", [Vector2(-1.0, 0.6), Vector2(-0.5, 0.5), Vector2(-0.1, 0.2), Vector2(0.2, -0.4), Vector2(0.9, -0.5), Vector2(0.9, 0.1)]],
	["Die Socke", [Vector2(-0.3, 0.9), Vector2(-0.3, -0.2), Vector2(0.7, -0.5), Vector2(0.5, -0.9), Vector2(-0.6, -0.8)]],
	["Die Krone", [Vector2(-0.8, -0.5), Vector2(-0.8, 0.5), Vector2(-0.3, -0.1), Vector2(0.1, 0.7), Vector2(0.5, -0.1), Vector2(0.9, 0.5)]],
	["Der Fisch", [Vector2(-0.9, 0.5), Vector2(-0.4, 0.0), Vector2(0.3, 0.5), Vector2(0.9, 0.0), Vector2(0.3, -0.5), Vector2(-0.4, -0.05)]],
	["Das Frettchen", [Vector2(-1.0, 0.3), Vector2(-0.5, -0.1), Vector2(0.2, 0.1), Vector2(0.6, 0.6), Vector2(1.0, 0.3), Vector2(0.5, -0.4)]]]
var sterne: Array = []                          # Vector2 am Himmel, die ersten gehören zum Bild
var weg: int = 0                                # so viele Sterne sind schon verbunden
var laenge: int = 0
var verbunden: int = 0
var gesamt: int = 0
var falsch: int = 0
var runde: int = 0
var runden: int = 4
var nah: int = -1                               # Stern unter dem Zeiger
var _folge: Array = []
var _pause: float = 0.3
var _himmel: Node3D = null
var _karte: Node3D = null
var _knoten: Array = []
var _ziel: MeshInstance3D = null
var _anfang: MeshInstance3D = null
var _glitzer: CPUParticles3D = null
var _pos: Vector2 = Vector2.ZERO
var _wort: String = "Beim hellen Stern anfangen"

func _init() -> void: blickpunkt = Vector3(0.0, 0.0, 0.0)

func hilfe() -> String: return "Maus oder Pfeiltasten: Stern ansteuern, [E]: verbinden. Die Karte rechts zeigt den Weg ab dem roten Punkt"
func meldung() -> String: return "%s   Karte %d von %d" % [_wort, mini(runde, runden), runden]
func verlauf() -> float: return maxf(zeit / dauer, float(verbunden) / maxf(1.0, gesamt))
func guete() -> float: return clampf((verbunden - falsch * 0.5) / maxf(1.0, gesamt), 0.0, 1.0)
func bereit() -> bool: return _pause <= 0.0 and weg < laenge
func zeiger_fuer(p: Vector2) -> Vector2: return p / R

func aufbauen() -> void:
	dauer = 38.0; runden = maxi(2, roundi(4.0 * kurz)); _folge = range(BILDER.size())
	for i in range(_folge.size() - 1, 0, -1):
		var j: int = zufall.randi_range(0, i); var h: int = _folge[i]; _folge[i] = _folge[j]; _folge[j] = h
	for i in runden: gesamt += (BILDER[_folge[i]][1] as Array).size() - 1
	teil("Himmelsrohr").position = Vector3(-0.22, 0, 0); teil("Sternkarte").position = Vector3(0.86, 0.02, 0.05)
	_ziel = ring(0.055, 0.010, Color(1.0, 0.85, 0.42, 0.95), Vector3.ZERO); _ziel.rotation.x = PI * 0.5
	_anfang = ring(0.075, 0.012, Color(1.0, 0.45, 0.35, 0.95), Vector3.ZERO); _anfang.rotation.x = PI * 0.5
	_glitzer = funken(Color("fff2a8"), Vector3.ZERO, 30, 0.014); _glitzer.one_shot = true; _glitzer.explosiveness = 0.9; _glitzer.gravity = Vector3.ZERO
	_neues_bild()

func _ort(p: Vector2, z: float = 0.04) -> Vector3: return Vector3(p.x - 0.22, p.y, z)

func _strich(a: Vector3, b: Vector3, dick: float, m: Material, eltern: Node3D) -> void:
	var k := BoxMesh.new(); k.size = Vector3(a.distance_to(b), dick, 0.006); form(k, m, (a + b) * 0.5, eltern).rotation.z = atan2(b.y - a.y, b.x - a.x)

func _neues_bild() -> void:
	for n in [_himmel, _karte]:
		if n != null: (n as Node3D).queue_free()
	_himmel = Node3D.new(); add_child(_himmel); _karte = Node3D.new(); add_child(_karte); _karte.position = Vector3(0.86, 0.02, 0.075)
	var bild: Array = BILDER[_folge[runde]][1]; runde += 1; weg = 1; laenge = bild.size(); sterne = []; _knoten = []
	var s: float = zufall.randf_range(0.34, 0.40); var ab := Vector2(zufall.randf_range(-0.10, 0.10), zufall.randf_range(-0.10, 0.10)); var dreh: float = zufall.randf_range(-0.22, 0.22)
	for p in bild: sterne.append((p as Vector2).rotated(dreh) * s + ab)
	for v in 200:                                                        # dazwischen andere Sterne, nie zu nah
		if sterne.size() >= laenge + 7: break
		var p := Vector2(zufall.randf_range(-R, R), zufall.randf_range(-R, R)) * 0.95
		if p.length() < R * 0.95 and sterne.all(func(q): return (q as Vector2).distance_to(p) > 0.15): sterne.append(p)
	for i in sterne.size():
		var k := SphereMesh.new(); k.radius = 0.020 if i % 3 else 0.026; k.height = k.radius * 2.0; k.radial_segments = 10; k.rings = 6
		_knoten.append(form(k, stoff(Color("fff6d8"), 1.2), _ort(sterne[i]), _himmel))
	var strich: Material = stoff(Color("4c79b8")); var punkt: Material = stoff(Color("4a3a33"))
	for i in bild.size():                                                # die Karte, ohne Drehung
		var a := Vector3(bild[i].x * 0.16, bild[i].y * 0.20, 0.0); var k := SphereMesh.new(); k.radius = 0.016 if i > 0 else 0.024; k.height = k.radius * 2.0
		form(k, punkt if i > 0 else stoff(Color("cf4a3e"), 0.4), a + Vector3(0, 0, 0.005), _karte)
		if i > 0: _strich(Vector3(bild[i - 1].x * 0.16, bild[i - 1].y * 0.20, 0.0), a, 0.011, strich, _karte)

func schritt(dt: float) -> void:
	_pos = _pos.lerp(zeiger * R, minf(1.0, dt * 16.0)); _pause -= dt; nah = -1
	var best: float = NAH * leicht
	for i in sterne.size():
		var d: float = (sterne[i] as Vector2).distance_to(_pos)
		if d < best: best = d; nah = i
		(_knoten[i] as Node3D).scale = Vector3.ONE * (1.0 + 0.18 * sin(zeit * 3.0 + i * 1.7) + (0.5 if i == nah else 0.0))
	_ziel.position = _ort(sterne[nah] if nah >= 0 else _pos, 0.06); _ziel.scale = Vector3.ONE * (1.0 if nah >= 0 else 0.6)
	_anfang.visible = weg < laenge; _anfang.position = _ort(sterne[mini(weg, laenge) - 1], 0.055); _anfang.scale = Vector3.ONE * (1.0 + 0.12 * sin(zeit * 5.0))
	if weg >= laenge:
		if _pause <= 0.0:
			if runde >= runden: fertig = true
			else: _neues_bild(); _pause = 0.2; _wort = "Neue Karte, beim roten Kreis anfangen"
		return
	if gedrueckt and nah >= 0 and _pause <= 0.0 and nah != weg - 1: _verbinden()

func _verbinden() -> void:
	if nah != weg: falsch += 1; _pause = 0.35; _wort = "Der gehört nicht dazu"; klang.emit("pick", 0.55); return
	_strich(_ort(sterne[weg - 1], 0.035), _ort(sterne[weg], 0.035), 0.012, stoff(Color("ffd76a"), 1.0), _himmel)
	weg += 1; verbunden += 1; _pause = 0.08; klang.emit("bubble", 1.2 + 0.18 * weg); _wort = "Weiter zum nächsten"
	if weg >= laenge: _pause = 0.9; _wort = "%s!" % str(BILDER[_folge[runde - 1]][0]); _glitzer.position = _ort(sterne[weg - 1], 0.08); _glitzer.restart(); klang.emit("dook", 1.2)
