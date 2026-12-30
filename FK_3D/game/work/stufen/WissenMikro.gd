extends Fassung
## Wissen ab Stufe 4: Unter dem Mikroskop. Im Wassertropfen wimmelt es. Wie viele rote Tierchen sind es? Die anderen zählen nicht.

const R: float = 0.36
const MY: float = 0.60
var tiere: Array = []                            # {"n", "o", "v", "rot"}
var rot: int = 3
var schilder: Array = [2, 3, 4]
var wahl: int = 1
var _tafeln: Array = []
var _glanz: CPUParticles3D = null
var _antwort: float = -1.0
var _platz: int = 1                              # nie zweimal hintereinander dasselbe Schild

func _init() -> void: blickpunkt = Vector3(0.0, 0.42, 0.0)

func felder() -> Vector2i: return Vector2i(3, 0)
func titel() -> String: return "Unter dem Mikroskop"
func hilfe() -> String: return "Zähl die roten Tierchen. Maus oder Pfeiltasten: Schild mit der richtigen Zahl wählen, [E]: antworten"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Im Wassertropfen schwimmen bunte Tierchen. Zähl nur die roten."],
	["m", "Links und rechts: das Schild mit der richtigen Zahl wählen."],
	["e", "[E] schreibt die Antwort ins Forscherheft."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(8, 2); _wort = "Wie viele rote?"; blick(Vector3(0.0, 0.76, 1.46), Vector3(0.0, 0.46, 0.0)); var s: MeshInstance3D = walze(R + 0.05, 0.04, Color("d9b25a"), Vector3(0, MY, -0.06)); s.rotation.x = PI * 0.5; s = walze(R + 0.01, 0.044, Color("d7f0ea"), Vector3(0, MY, -0.055), null, 0.1); s.rotation.x = PI * 0.5
	quader(Vector3(0.10, 0.26, 0.08), Color("5b6670"), Vector3(0, 0.12, -0.08)); quader(Vector3(0.44, 0.04, 0.22), Color("5b6670"), Vector3(0, 0.02, -0.06))
	for i in 3: var t := Node3D.new(); t.position = Vector3((i - 1) * 0.34, 0.09, 0.28); add_child(t); quader(Vector3(0.25, 0.17, 0.02), Color("f1e6cb"), Vector3.ZERO, t); _tafeln.append([t, schrift("", 0.15, Color("4a3326"), Vector3(0, -0.005, 0.014), t)])
	_glanz = splitter(Color("ffe08a"), Vector3.ZERO, 20, 0.02); _neu()

func _neu() -> void:
	for t in tiere: (t["n"] as Node).queue_free()
	tiere = []; rot = zufall.randi_range(2, 5 + mini(nr / 2, 2)); var andere: int = zufall.randi_range(3, 5 + nr / 2); _antwort = -1.0; _platz = (_platz + zufall.randi_range(1, 2)) % 3; var k: int = _platz; schilder = [rot - k, rot - k + 1, rot - k + 2]; _wort = "Wie viele rote?"
	for i in 3: (_tafeln[i][1] as Label3D).text = str(schilder[i])
	for i in rot + andere:
		var o := Vector2.ZERO
		for v in 40:
			o = Vector2.from_angle(zufall.randf() * TAU) * R * 0.85 * sqrt(zufall.randf()); var frei: bool = true
			for t in tiere: frei = frei and ((t["o"] as Vector2) - o).length() > 0.10
			if frei: break
		var n: Node3D = teil("Tierchen_%s" % ("rot" if i < rot else ["blau", "gelb"][i % 2])); tiere.append({"n": n, "o": o, "v": Vector2.from_angle(zufall.randf() * TAU) * zufall.randf_range(0.03, 0.09), "rot": i < rot}); n.position = Vector3(o.x, MY + o.y, -0.01); aufploppen(n, 0.2)

func schritt(dt: float) -> void:
	_pause -= dt; wahl = feld(3)
	for i in 3: (_tafeln[i][0] as Node3D).scale = Vector3.ONE * (1.18 if i == wahl else 1.0); (_tafeln[i][0] as Node3D).position.y = 0.11 if i == wahl else 0.09
	for t in tiere:
		for u in tiere:
			var d: Vector2 = (t["o"] as Vector2) - (u["o"] as Vector2)
			if u != t and d.length() < 0.10 and d.length() > 0.001: t["v"] = (t["v"] as Vector2).lerp(d.normalized() * 0.08, dt * 5.0)
		t["o"] += (t["v"] as Vector2) * dt
		if (t["o"] as Vector2).length() > R * 0.86: t["v"] = ((t["v"] as Vector2) - (t["o"] as Vector2).normalized() * 0.05).limit_length(0.09); t["o"] = (t["o"] as Vector2).limit_length(R * 0.86)
		var n: Node3D = t["n"]; n.position = Vector3(t["o"].x, MY + t["o"].y, -0.01); n.rotation.z = 0.35 * sin(zeit * 3.0 + float(t["o"].x) * 20.0)
	if abschluss(dt, 0.9): return
	if _antwort >= 0.0:
		if _pause <= 0.0: _neu()
		return
	if gedrueckt and _pause <= 0.0:
		nr += 1; _antwort = 0.0; _pause = 0.65
		if schilder[wahl] == rot: _punkte += 1.0; _wort = "%d, richtig gezählt!" % rot; klang.emit("anvil", 1.4); platzen(_glanz, (_tafeln[wahl][0] as Node3D).position + Vector3(0, 0.1, 0.05))
		else: strafe(0.25); _wort = "Es waren %d" % rot; klang.emit("dook", 0.8)
		for t in tiere:
			if t["rot"]: huepfer(t["n"], 1.4, 0.4)
		if nr >= anzahl: _schluss = 0.0; _wort = "Das Forscherheft ist voll!"

func zug() -> Array: var i: int = schilder.find(rot); return [Vector2(feld_x(i, 3), 0), wahl == i and _antwort < 0.0 and _pause <= 0.0]
