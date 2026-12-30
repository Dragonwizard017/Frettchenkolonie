extends Fassung
## Beeren ab Stufe 2: Rot links, Blau rechts, Grün in die Mitte. Eine kleine Weiche unter dem Zweig schickt jede Beere in ihren Korb.

const TAKT: float = 0.86
const OBEN: float = 0.98
const KLAPPE: float = 0.52
const FARBEN: Array = ["d8382f", "6fae3a", "3f5fc4"]
var fallend: Array = []                         # {n, art, y, v, warten, bahn, t}
var _naechste: float = 0.3
var _los: int = 0
var _klappe: Node3D = null
var _koerbe: Array = []
var _zweig: Node3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.50, 0.0)

func titel() -> String: return "Rot links, Blau rechts"
func felder() -> Vector2i: return Vector2i(3, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Weiche stellen. Rote nach links, blaue nach rechts, grüne in die Mitte"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 13.0, "v": 9.0, "s": [
	["s", "Neu: Statt zu fangen, stellst du eine Weiche. Rote, blaue und unreife grüne Beeren fallen auf die Weiche."],
	["m", "Nach links für Rot, nach rechts für Blau. In der Mitte fällt Grün in die Kompostschale."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(27, 6); _wort = "Was kommt als Nächstes?"
	_zweig = teil("Zweig"); _zweig.position = Vector3(0, OBEN + 0.08, -0.03); _zweig.scale = Vector3(0.7, 1, 1)
	for i in 3:
		var k: Node3D = teil("Schale" if i == 1 else "Korb"); k.position = Vector3((i - 1) * 0.46, 0.0, 0.06); k.scale = Vector3.ONE * (1.0 if i == 1 else 0.95)
		_koerbe.append(k); kugel(0.032, Color(FARBEN[i]), Vector3((i - 1) * 0.46, 0.07, 0.235), null, 0.2)
	_klappe = Node3D.new(); _klappe.position = Vector3(0, KLAPPE, 0.02); add_child(_klappe)
	quader(Vector3(0.40, 0.022, 0.15), Color("ddb27c"), Vector3.ZERO, _klappe); quader(Vector3(0.40, 0.05, 0.014), Color("b07b4a"), Vector3(0, 0.015, -0.075), _klappe); walze(0.024, 0.20, Color("d9b25a"), Vector3.ZERO, _klappe).rotation.x = PI * 0.5

func schritt(dt: float) -> void:
	var w: int = feld(3); _klappe.rotation.z = lerpf(_klappe.rotation.z, [0.62, 0.0, -0.62][w], minf(1.0, dt * 18.0)); _klappe.position.z = lerpf(_klappe.position.z, -0.13 if w == 1 else 0.02, minf(1.0, dt * 18.0)); _zweig.rotation.z = 0.03 * sin(zeit * 5.0); _naechste -= dt
	if _los < anzahl and _naechste <= 0.0:
		_naechste = TAKT; _los += 1; var a: int = [0, 2, 0, 2, 1][zufall.randi_range(0, 4)]
		fallend.append({"n": kugel(0.044, Color(FARBEN[a]), Vector3(0, OBEN, 0.03), null, 0.12), "art": a, "y": OBEN, "v": 0.0, "warten": 0.45, "bahn": -1, "t": 0.0})
	for b in fallend.duplicate():
		var n: Node3D = b["n"]
		if float(b["warten"]) > 0.0: b["warten"] = float(b["warten"]) - dt; n.position.x = 0.01 * sin(zeit * 40.0); continue
		if int(b["bahn"]) < 0:
			b["v"] = float(b["v"]) + dt * 1.7; b["y"] = float(b["y"]) - float(b["v"]) * dt; n.position = Vector3(0, b["y"], 0.03)
			if float(b["y"]) <= KLAPPE + 0.05: _abbiegen(b, w)
			continue
		b["t"] = float(b["t"]) + dt / 0.34; var q: float = minf(1.0, b["t"]); var x: float = (int(b["bahn"]) - 1) * 0.46
		n.position = Vector3(lerpf(0.0, x, q), lerpf(KLAPPE + 0.05, 0.12, q * q), lerpf(0.03, 0.06, q))
		if q >= 1.0: fallend.erase(b); n.reparent(_koerbe[b["bahn"]]); n.position = Vector3(zufall.randf_range(-0.07, 0.07), 0.08 + zufall.randf_range(0.0, 0.05), zufall.randf_range(-0.05, 0.05)); huepfer(_koerbe[b["bahn"]], 1.08, 0.2)
	if _los >= anzahl and fallend.is_empty() and nr >= anzahl: fertig = true

func _abbiegen(b: Dictionary, w: int) -> void:
	b["bahn"] = w; nr += 1
	if w == int(b["art"]): _punkte += 1.0; _wort = ["Rot zu Rot", "Die ist noch unreif", "Blau zu Blau"][w]; klang.emit("bubble", 1.5 + 0.2 * w)
	else: strafe(0.3); _wort = "Oh, falscher Korb"; klang.emit("rustle", 0.7)

func zug() -> Array:
	for b in fallend:
		if int(b["bahn"]) < 0: return [Vector2(int(b["art"]) - 1.0, 0), false]
	return [zeiger, false]
