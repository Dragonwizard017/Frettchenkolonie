extends Fassung
## Garten ab Stufe 3: Bienen lotsen. Der kleine Schwarm folgt dem Zeiger. Zu jeder offenen Blüte bringen, aber nicht zu der, auf der die Spinne sitzt.

const NIPP: float = 0.26
var blueten: Array = []                         # je Beet {offen, rest, spinne, nipp}
var _los: int = 0
var _naechste: float = 0.4
var _alt: int = -1
var _pflanzen: Array = []
var _kraenze: Array = []
var _spinnen: Array = []
var _bienen: Array = []
var _schwarm: Vector3 = Vector3(0, 0.5, 0)
var _staub: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.20, 0.0); feld_kamera = Vector3(0.0, 1.05, 1.25); feld_breite = 0.95; feld_hoehe = 0.12

func titel() -> String: return "Bienen lotsen"
func felder() -> Vector2i: return Vector2i(4, 2)
func unterbau() -> void: quader(Vector3(1.52, 1.2, 0.80), Color("8d857c"), Vector3(0, -0.59, 0))
func hilfe() -> String: return "Maus oder Pfeiltasten: Bienen zu jeder offenen Blüte führen und kurz warten. Blüten mit Spinne auslassen"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 13.0, "v": 6.0, "s": [
	["s", "Die Blüten öffnen sich nur kurz. Bienen bringen den Blütenstaub von einer zur anderen."],
	["m", "In alle Richtungen: Führ den Schwarm zur offenen Blüte und warte, bis sie leuchtet. Zur Spinne besser nicht!"]]}

func ort(i: int) -> Vector3: return Vector3((i % 4 - 1.5) * 0.36, 0.13, (0.5 - float(i / 4)) * 0.36)
func wahl() -> int: return (4 if zeiger.y > 0.0 else 0) + feld(4)
func zeiger_fuer(i: int) -> Vector2: return Vector2(feld_x(i % 4, 4), 1.0 if i > 3 else -1.0)

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(24, 6); _wort = "Summ, summ"; teil("Beetkasten")
	for i in 8:
		var s: Node3D = teil("Bluetenstiel"); s.position = ort(i); s.rotation.y = i * 1.3; _pflanzen.append(s); var k: Node3D = teil("Bluetenkranz", s); k.position.y = 0.215; _kraenze.append(k); k.scale = Vector3.ONE * 0.25
		var f: Color = [Color("f2a0b5"), Color("fff3e0"), Color("b9a0f2"), Color("ffc46b")][i % 4]
		for m in k.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(f, 0.08)
		var sp := Node3D.new(); sp.position = Vector3(0, 0.25, 0); s.add_child(sp); kugel(0.030, Color("3a2f35"), Vector3.ZERO, sp); kugel(0.018, Color("3a2f35"), Vector3(0, 0.005, 0.032), sp)
		for a in 6: var b: MeshInstance3D = quader(Vector3(0.075, 0.006, 0.006), Color("3a2f35"), Vector3(0.036 * (1 if a % 2 else -1), 0.0, (a / 2 - 1) * 0.018), sp); b.rotation.z = 0.5 * (-1 if a % 2 else 1)
		sp.visible = false; _spinnen.append(sp); blueten.append({"rest": 0.0, "spinne": false, "nipp": 0.0, "satt": false})
	for i in 5: var n: Node3D = teil("Biene"); n.scale = Vector3.ONE * (1.0 if i == 0 else 0.8); _bienen.append(n)
	_staub = splitter(Color("ffe27a"), Vector3.ZERO, 20, 0.014)

func schritt(dt: float) -> void:
	_naechste -= dt; _laut -= dt; var w: int = wahl(); var hin: Vector3 = ort(w) + Vector3(0, 0.34, 0.03); var weg: Vector3 = hin - _schwarm; _schwarm += weg * minf(1.0, dt * 9.0)
	for i in 5:
		var n: Node3D = _bienen[i]; var a: float = zeit * (3.0 + 0.4 * i) + i * 1.25; var q: Vector3 = _schwarm + Vector3(cos(a), 0.5 * sin(a * 1.7), sin(a)) * (0.03 + 0.022 * i); n.position = n.position.lerp(q, minf(1.0, dt * (16.0 - 2.0 * i))); n.rotation.y = -a if weg.length() < 0.1 else atan2(-weg.z, weg.x)
	if _laut <= 0.0: _laut = 1.2; klang.emit("wind", 2.0)
	if _los < anzahl and _naechste <= 0.0:
		var i: int = zufall.randi_range(0, 7)
		if float(blueten[i]["rest"]) <= 0.0 and i != w:
			var f: float = float(_los) / anzahl; _los += 1; _naechste = lerpf(1.10, 0.85, f); blueten[i] = {"rest": lerpf(2.7, 2.1, f) * leicht, "spinne": _los > 3 and zufall.randf() < 0.22, "nipp": 0.0, "satt": false}
	if w != _alt:
		_alt = w
		for b in blueten: b["nipp"] = 0.0
	for i in 8:
		var b: Dictionary = blueten[i]; var offen: bool = float(b["rest"]) > 0.0; (_kraenze[i] as Node3D).scale = (_kraenze[i] as Node3D).scale.lerp(Vector3.ONE * (1.55 if offen else 0.25), minf(1.0, dt * 9.0)); (_spinnen[i] as Node3D).visible = offen and b["spinne"]; (_pflanzen[i] as Node3D).rotation.z = 0.05 * sin(zeit * 2.0 + i)
		if not offen: continue
		b["rest"] = float(b["rest"]) - dt
		if float(b["rest"]) <= 0.0:
			nr += 1
			if b["spinne"]: _punkte += 1.0; _wort = "Die Spinne geht leer aus"
			else: _wort = "Die Blüte ist wieder zu"
			continue
		if i != w or _schwarm.distance_to(hin) > 0.10: continue
		b["nipp"] = float(b["nipp"]) + dt
		if float(b["nipp"]) < NIPP: continue
		b["rest"] = 0.0; nr += 1
		if b["spinne"]: strafe(0.5); _wort = "Huch, eine Spinne!"; klang.emit("rustle", 0.6)
		else: _punkte += 1.0; _wort = "Bestäubt!"; klang.emit("bubble", 1.6 + 0.05 * (nr % 8)); platzen(_staub, ort(i) + Vector3(0, 0.24, 0))
	if nr >= anzahl: fertig = true

func zug() -> Array:
	var best: int = -1
	for i in 8:
		if float(blueten[i]["rest"]) > 0.0 and not blueten[i]["spinne"] and (best < 0 or float(blueten[i]["rest"]) < float(blueten[best]["rest"])): best = i
	if best >= 0: return [zeiger_fuer(best), false]
	var w: int = wahl()
	if float(blueten[w]["rest"]) > 0.0 and blueten[w]["spinne"]: return [zeiger_fuer((w + 1) % 8), false]
	return [zeiger, false]
