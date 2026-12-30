extends Fassung
## Ratsstube ab Stufe 4: Rohrpost. Kapseln sausen durch die Glasrohre nach unten. Drei Klappen entscheiden, in welchem Zimmer sie landen.

const FARBEN: Array = [Color("c94f3d"), Color("3f78b5"), Color("d9a520"), Color("4f9a58")]
const BILD: Array = ["🔥", "💧", "⭐", "🌿"]
const OBEN: Vector3 = Vector3(0.0, 1.10, -0.10)
const K0: Vector3 = Vector3(0.0, 0.88, -0.10)     # erste Klappe
const K1: float = 0.36                            # Seitenabstand der unteren Klappen
const KY: float = 0.58
const ZX: float = 0.19                            # Abstand der Zimmer von ihrer Klappe
const ZY: float = 0.27
var stellung: Array = [0, 1, 0]                   # je Klappe: 0 = links, 1 = rechts
var wahl: int = 1
var kapseln: Array = []                           # {"n", "ziel", "s" 0..3, "k" untere Klappe, "z" Zimmer}
var _los: int = 0
var _bis: float = 0.3
var _zeiger_: Array = []
var _marke: MeshInstance3D = null
var _zimmer: Array = []
var _glanz: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.55, 0.0); feld_kamera = Vector3(0.0, 0.85, 1.75)

func felder() -> Vector2i: return Vector2i(3, 1)
func titel() -> String: return "Rohrpost"
func hilfe() -> String: return "Links und rechts: Klappe wählen, [E]: umstellen. Jede Kapsel will in das Zimmer mit ihrer Farbe"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 16.0, "s": [
	["m", "Wähle eine der drei Klappen."],
	["e", "[E] stellt sie um."],
	["s", "Die oberste Klappe zuerst: Sie entscheidet links oder rechts. Dann die darunter."]]}

static func _klappe(i: int) -> Vector3: return K0 if i == 1 else Vector3(-K1 if i == 0 else K1, KY, -0.10)
static func _raum(z: int) -> Vector3: return Vector3((-K1 if z < 2 else K1) + (-ZX if z % 2 == 0 else ZX), ZY, -0.10)

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(12, 6); _wort = "Kapsel kommt!"; blick(Vector3(0.0, 0.80, 1.62), Vector3(0.0, 0.60, 0.0))
	quader(Vector3(1.55, 1.12, 0.04), Color("6d4a33"), Vector3(0, 0.62, -0.26)); quader(Vector3(1.62, 0.05, 0.10), Color("b98a3a"), Vector3(0, 1.19, -0.24)); quader(Vector3(1.62, 0.05, 0.16), Color("b98a3a"), Vector3(0, 0.05, -0.22))
	_rohr([OBEN + Vector3(0, 0.2, 0), K0])
	for i in 2:
		var u: Vector3 = _klappe(i * 2); _rohr([K0, Vector3(u.x * 0.55, K0.y - 0.07, u.z), Vector3(u.x, K0.y - 0.15, u.z), u])
		for q in 2: var r: Vector3 = _raum(i * 2 + q); _rohr([u, Vector3(lerpf(u.x, r.x, 0.6), u.y - 0.07, u.z), Vector3(r.x, u.y - 0.14, u.z), r])
	for z in 4:
		var o: Vector3 = _raum(z); var n := Node3D.new(); n.position = Vector3(o.x, 0.14, -0.05); add_child(n); _zimmer.append(n)
		quader(Vector3(0.30, 0.24, 0.26), FARBEN[z].darkened(0.28), Vector3.ZERO, n); quader(Vector3(0.24, 0.17, 0.02), Color("f1e2bd"), Vector3(0, 0, 0.125), n); schrift(BILD[z], 0.13, FARBEN[z].darkened(0.45), Vector3(0, 0, 0.142), n)
	for i in 3:
		var k := Node3D.new(); k.position = _klappe(i) + Vector3(0, 0, 0.07); add_child(k); _zeiger_.append(k)
		walze(0.062, 0.03, Color("c99a3f"), Vector3.ZERO, k).rotation.x = PI * 0.5
		quader(Vector3(0.030, 0.13, 0.022), Color("c0392f"), Vector3(0, -0.075, 0.022), k); quader(Vector3(0.075, 0.032, 0.024), Color("c0392f"), Vector3(0, -0.13, 0.022), k)
	_marke = ring(0.105, 0.013, Color("ffc15e"), Vector3.ZERO); _marke.rotation.x = PI * 0.5; _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 18, 0.02)

func _rohr(p: Array) -> void:
	var r: MeshInstance3D = schlauch(PackedVector3Array(p), 0.058, Color(0.45, 0.62, 0.68, 0.24)); (r.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; (r.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_BACK

func _fall() -> float: return lerpf(0.62, 0.95, float(_los) / anzahl) / leicht

func _neue() -> void:
	var z: int = zufall.randi_range(0, 3)
	if not kapseln.is_empty() and z == int(kapseln[-1]["ziel"]): z = (z + zufall.randi_range(1, 3)) % 4
	if _los == 0: stellung[(z / 2) * 2] = 1 - z % 2                      # gleich zu Beginn gibt es unten etwas umzustellen
	var n := Node3D.new(); add_child(n); n.position = OBEN + Vector3(0, 0.2, 0)
	walze(0.050, 0.105, FARBEN[z].darkened(0.12), Vector3.ZERO, n, 0.12)
	for q in [-0.052, 0.052]: walze(0.049, 0.018, Color("c99a3f"), Vector3(0, q, 0), n)
	schrift(BILD[z], 0.062, Color("fff4d8"), Vector3(0, 0, 0.054), n)
	kapseln.append({"n": n, "ziel": z, "s": 0.0, "k": -1, "z": -1}); _los += 1; klang.emit("rustle", 1.7)

func schritt(dt: float) -> void:
	_pause -= dt; wahl = feld(3); _marke.position = _marke.position.lerp(_klappe(wahl) + Vector3(0, 0, 0.10), minf(1.0, dt * 20.0))
	if gedrueckt and _pause <= 0.0 and _schluss < 0.0: stellung[wahl] = 1 - int(stellung[wahl]); _pause = 0.08; klang.emit("pick", 1.4)
	for i in 3: (_zeiger_[i] as Node3D).rotation.z = lerpf((_zeiger_[i] as Node3D).rotation.z, 0.85 if stellung[i] == 1 else -0.85, minf(1.0, dt * 18.0))
	if abschluss(dt, 0.7): return
	_bis -= dt
	if _bis <= 0.0 and _los < anzahl: _neue(); _bis = lerpf(2.9, 1.9, float(_los) / anzahl) * leicht
	for k in kapseln.duplicate(): _fallen(k, dt)
	if nr >= anzahl and kapseln.is_empty(): _schluss = 0.0; _wort = "Post verteilt!"

func _fallen(k: Dictionary, dt: float) -> void:
	k["s"] = float(k["s"]) + dt * _fall(); var s: float = k["s"]; var n: Node3D = k["n"]
	if s >= 1.0 and int(k["k"]) < 0: k["k"] = 0 if stellung[1] == 0 else 2; klang.emit("chop", 1.6)
	if s >= 2.0 and int(k["z"]) < 0: k["z"] = int(k["k"]) + int(stellung[k["k"]]); klang.emit("chop", 1.8)
	if s < 1.0: n.position = (OBEN + Vector3(0, 0.2, 0)).lerp(K0, s)
	elif s < 2.0: n.position = _bogen(K0, _klappe(k["k"]), s - 1.0)
	elif s < 3.0: n.position = _bogen(_klappe(k["k"]), _raum(k["z"]), s - 2.0)
	else:
		kapseln.erase(k); nr += 1; n.queue_free(); var z: int = k["z"]; huepfer(_zimmer[z], 1.12, 0.3)
		if z == int(k["ziel"]): _punkte += 1.0; _wort = "Angekommen!"; platzen(_glanz, _raum(z)); klang.emit("anvil", 1.4)
		else: _wort = "Falsches Zimmer!"; klang.emit("dook", 0.8)

static func _bogen(a: Vector3, b: Vector3, t: float) -> Vector3: return Vector3(lerpf(a.x, b.x, smoothstep(0.0, 0.75, t)), lerpf(a.y, b.y, t), a.z)

## Die vorderste Kapsel, deren Klappe noch nicht stimmt
func zug() -> Array:
	for k in kapseln:
		var z: int = k["ziel"]; var i: int = -1; var soll: int = 0
		if int(k["k"]) < 0: i = 1; soll = z / 2
		elif int(k["z"]) < 0: i = int(k["k"]); soll = z % 2
		if i < 0 or (int(k["k"]) >= 0 and i / 2 != z / 2): continue
		if stellung[i] != soll: return [Vector2(feld_x(i, 3), 0.0), wahl == i and _pause <= 0.0]
		var u: int = (z / 2) * 2                                              # schon einmal die zweite Klappe vorbereiten
		if i == 1 and stellung[u] != z % 2 and not kapseln.any(func(q): return int(q["k"]) == u and int(q["z"]) < 0): return [Vector2(feld_x(u, 3), 0.0), wahl == u and _pause <= 0.0]
	return [zeiger, false]
