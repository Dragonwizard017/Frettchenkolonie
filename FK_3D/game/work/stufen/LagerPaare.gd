extends Fassung
## Lager ab Stufe 5: Kistenpaare. Zwölf Kisten, sechs Paare. Immer zwei aufmachen und gut merken, was wo liegt.

const W: int = 4
const H: int = 3
const X: float = 0.40
const Y: float = 0.31
const Z: float = 0.20
const DINGE: Array = [["Apfel", 1.5], ["Karotte", 1.1], ["Blechente", 0.75], ["Rakete", 0.68], ["Kohlesack", 1.15], ["Glocke", 0.55]]
const VERSATZ: Array = [0.0, 0.0, -0.10, -0.10, -0.09, 0.09]
var karten: Array = []                           # {"n", "ding", "art", "auf", "fort"}
var wahl: Vector2i = Vector2i.ZERO
var offen: Array = []
var fehlgriffe: int = 0
var _marke: MeshInstance3D = null
var _glanz: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.70, 0.0); feld_kamera = Vector3(0.0, 1.0, 2.05)

func felder() -> Vector2i: return Vector2i(W, H)
func titel() -> String: return "Kistenpaare"
func meldung() -> String: return "%s   (%d von %d Paaren)" % [_wort, nr, anzahl] if _schluss < 0.0 else _wort
func hilfe() -> String: return "Maus oder Pfeiltasten: Kiste wählen, [E]: aufmachen. Zwei gleiche gehören zusammen"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 14.0, "s": [
	["m", "Such dir eine Kiste aus."],
	["e", "[E] macht sie auf. Dann eine zweite."],
	["s", "Sind beide gleich, gehören sie dir. Sonst gehen sie wieder zu: gut merken!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = 6; _wort = "Was steckt wo?"; blick(Vector3(0.0, 0.84, 1.90), Vector3(0.0, 0.66, 0.0)); var a: Array = []
	for i in 12: a.append(i / 2)
	for i in range(11, 0, -1): var j: int = zufall.randi_range(0, i); var h: int = a[i]; a[i] = a[j]; a[j] = h
	quader(Vector3(W * X + 0.06, H * Y + 0.10, 0.04), Color("6b4a35"), Vector3(0, 0.67, Z - 0.17))
	for y in H + 1: quader(Vector3(W * X + 0.06, 0.03, 0.30), Color("9c6a42"), Vector3(0, 0.67 + (y - H * 0.5) * Y - 0.01, Z - 0.03))
	for q in [-1.0, 1.0]: quader(Vector3(0.05, 1.18, 0.30), Color("6b4a35"), Vector3(q * (W * X * 0.5 + 0.05), 0.59, Z - 0.03))
	quader(Vector3(W * X + 0.06, 0.18, 0.26), Color("7a5236"), Vector3(0, 0.09, Z - 0.04))
	for i in 12:
		var o: Vector3 = _ort(Vector2i(i % W, i / W)); var d: Node3D = teil(DINGE[a[i]][0]); d.scale = Vector3.ONE * float(DINGE[a[i]][1]); d.position = o + Vector3(0, float(VERSATZ[a[i]]), -0.02); d.visible = false
		var n := Node3D.new(); n.position = o + Vector3(0, 0.13, 0.12); add_child(n); var k: Node3D = teil("Kistenklappe", n); k.position = Vector3(0, -0.13, 0); karten.append({"n": n, "ding": d, "art": a[i], "auf": false, "fort": false})
	_marke = ring(0.10, 0.013, Color("ffc15e"), Vector3.ZERO); _marke.rotation.x = PI * 0.5; _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 22, 0.022)

static func _ort(p: Vector2i) -> Vector3: return Vector3((p.x - (W - 1) * 0.5) * X, 0.67 + (1 - p.y) * Y, Z)

func schritt(dt: float) -> void:
	_pause -= dt; wahl = Vector2i(feld(W), clampi(roundi((1.0 - zeiger.y) * 0.5 * (H - 1)), 0, H - 1)); _marke.position = _ort(wahl) + Vector3(0, 0, 0.16)
	for k in karten: (k["n"] as Node3D).rotation.x = lerpf((k["n"] as Node3D).rotation.x, -1.75 if k["auf"] else 0.0, minf(1.0, dt * 14.0)); (k["ding"] as Node3D).visible = (k["n"] as Node3D).rotation.x < -0.08
	if abschluss(dt, 0.9): return
	if offen.size() == 2:
		if _pause <= 0.0:
			for i in offen: karten[i]["auf"] = false
			offen = []; klang.emit("chop", 1.0)
		return
	if gedrueckt and _pause <= 0.0:
		var i: int = wahl.y * W + wahl.x
		if karten[i]["auf"]: _wort = "Die ist schon offen"; return
		karten[i]["auf"] = true; offen.append(i); _pause = 0.12; klang.emit("rustle", 1.5)
		if offen.size() == 2: _vergleichen()

func _vergleichen() -> void:
	if karten[offen[0]]["art"] == karten[offen[1]]["art"]:
		nr += 1; _punkte += clampf(1.0 - 0.09 * maxf(0.0, fehlgriffe - 5.0 * leicht), 0.2, 1.0); _wort = "Ein Paar!"; klang.emit("anvil", 1.2 + 0.1 * nr)
		for i in offen: platzen(_glanz, _ort(Vector2i(i % W, i / W)) + Vector3(0, 0, 0.1)); huepfer(karten[i]["ding"], 1.3, 0.4)
		offen = []
		if nr >= anzahl: _schluss = 0.0; _wort = "Alles gefunden!"
	else: fehlgriffe += 1; _pause = 0.85; _wort = "Verschieden. Gut merken!"; klang.emit("dook", 0.9)

func zug() -> Array:
	if offen.size() == 2: return [zeiger, false]
	var art: int = -1 if offen.is_empty() else int(karten[offen[0]]["art"])
	for i in 12:
		if karten[i]["auf"] or (art >= 0 and int(karten[i]["art"]) != art): continue
		var p := Vector2i(i % W, i / W); return [Vector2(feld_x(p.x, W), -feld_x(p.y, H)), wahl == p and _pause <= 0.0]
	return [zeiger, false]
