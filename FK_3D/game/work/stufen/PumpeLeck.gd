extends Fassung
## Pumpe ab Stufe 4: Eine Dampfmaschine bewegt jetzt den Schwengel, von Hand pumpt niemand mehr. Dafür ist so viel Druck auf den Rohren,
## dass sie spritzen: Flicken drauf. Große Lecks brauchen zwei Schläge.

const S: int = 3
const Z: int = 2
var plan: Array = []
var stelle: int = 0
var lecks: Dictionary = {}                      # Feld -> {rest, schlag, p}
var _hammer: Node3D = null
var _hieb: float = 0.0
var _funk: CPUParticles3D = null
var _nadel: Node3D = null
var _hebel: Node3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.75, 0.0); feld_kamera = Vector3(0.0, 1.05, 2.05); feld_breite = 1.0

func titel() -> String: return "Die Dampfpumpe läuft"
func felder() -> Vector2i: return Vector2i(S, Z)
func hilfe() -> String: return "Maus oder Pfeiltasten: zum Leck. [E]: Flicken aufschlagen. Große Lecks brauchen zwei Schläge"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 14.0, "v": 9.0, "s": [
	["s", "Neu: Eine Dampfmaschine pumpt jetzt für dich. Sie drückt so stark, dass die Rohre manchmal spritzen."],
	["m", "In alle Richtungen: Halte den Hammer an die Stelle."],
	["e", "[E] drücken: Der Flicken sitzt. Spritzt es noch, schlag ein zweites Mal zu."]]}

func aufbauen() -> void:
	dauer = 60.0; _wort = "Achtung, Druck!"; blick(Vector3(0.0, 1.0, 2.0), Vector3(0.0, 0.76, 0.0))
	for z in Z:
		for s in S: teil("Rohrstueck").position = ort(z * S + s) + Vector3(0, 0, -0.06)
	for x in [-1.02, 1.02]: walze(0.055, 0.55, Color("b8794a"), Vector3(x * 0.98, 0.76, -0.06)); walze(0.075, 0.52, Color("7f8a93"), Vector3(x * 0.98, 0.25, -0.06))
	walze(0.10, 0.03, Color("f7ebcb"), Vector3(0, 0.78, -0.03)).rotation.x = PI * 0.5; _nadel = Node3D.new(); _nadel.position = Vector3(0, 0.78, 0.0); add_child(_nadel); quader(Vector3(0.012, 0.08, 0.006), Color("cf4a3e"), Vector3(0, 0.03, 0), _nadel)
	var p: Node3D = teil("Pumpe"); p.position = Vector3(0, 0.0, -0.42); _hebel = teil("Schwengel"); _hebel.position = Vector3(0.0, 0.98, -0.42)
	walze(0.13, 0.46, Color("c98a3f"), Vector3(-0.62, 0.23, -0.42)); walze(0.035, 0.30, Color("5b6670"), Vector3(-0.62, 0.60, -0.42)); var d: CPUParticles3D = funken(Color("f4f6f7"), Vector3(-0.62, 0.78, -0.42), 14, 0.04); d.gravity = Vector3(0, 0.5, 0); d.emitting = true
	_hammer = teil("Faeustel"); _funk = splitter(Color("ffd98a"), Vector3.ZERO, 16, 0.02)
	var t: float = 0.7; var alt: int = -1; var m: int = menge(17, 4)
	for i in m:
		var f: int = zufall.randi_range(0, S * Z - 1)
		if f == alt: f = (f + 1 + zufall.randi_range(0, 3)) % (S * Z)
		alt = f; var gross: int = 2 if i % 3 == 2 else 1; plan.append({"t": t, "f": f, "schlag": gross}); t += lerpf(1.55, 1.15, float(i) / m)
	anzahl = m

static func ort(i: int) -> Vector3: return Vector3((i % S - 1) * 0.66, 0.50 + 0.52 * float(i / S), 0.0)
func wahl() -> int: return (1 if zeiger.y > 0.0 else 0) * S + feld(S)
func zeiger_fuer(i: int) -> Vector2: return Vector2(i % S - 1.0, 1.0 if i >= S else -1.0)

func schritt(dt: float) -> void:
	_pause -= dt; _hebel.rotation.z = 0.40 * sin(zeit * 5.0); _hieb = move_toward(_hieb, 0.0, dt * 5.0); var w: int = wahl()
	_hammer.position = _hammer.position.lerp(ort(w) + Vector3(0.10, 0.10 - 0.06 * sin(_hieb * PI), 0.20 - 0.10 * sin(_hieb * PI)), minf(1.0, dt * 18.0)); _hammer.rotation = Vector3(-0.5 - 0.8 * sin(_hieb * PI), 0, 0.5); _nadel.rotation.z = 1.4 - 2.8 * minf(1.0, lecks.size() / 3.0) + 0.06 * sin(zeit * 20.0)
	while stelle < plan.size() and zeit >= float(plan[stelle]["t"]):
		var d: Dictionary = plan[stelle]; stelle += 1
		if lecks.has(d["f"]): nr += 1; continue
		var p: CPUParticles3D = funken(Color("a9dcf4"), ort(d["f"]) + Vector3(0, 0, 0.02), 34 if d["schlag"] > 1 else 18, 0.030 if d["schlag"] > 1 else 0.020); p.direction = Vector3(0, 0.5, 1); p.spread = 24.0; p.emitting = true
		lecks[d["f"]] = {"rest": 2.5 * leicht, "schlag": d["schlag"], "p": p, "voll": d["schlag"]}; klang.emit("water", 1.9)
	for f in lecks.keys():
		var l: Dictionary = lecks[f]; l["rest"] = float(l["rest"]) - dt
		if float(l["rest"]) <= 0.0: _wort = "Da ist viel Wasser weg"; _zu(f); klang.emit("splash", 0.8)
	if gedrueckt and _pause <= 0.0: _schlagen(w)
	if stelle >= plan.size() and lecks.is_empty() and _schluss < 0.0: _schluss = 0.0; _wort = "Alles dicht!"
	abschluss(dt, 0.8)

func _zu(f: int) -> void: ((lecks[f] as Dictionary)["p"] as Node).queue_free(); lecks.erase(f); nr += 1

func _schlagen(w: int) -> void:
	_hieb = 1.0; _pause = 0.18; platzen(_funk, ort(w) + Vector3(0, 0, 0.03)); klang.emit("anvil", 1.3)
	if not lecks.has(w): strafe(0.3); _wort = "Da ist alles dicht"; return
	var l: Dictionary = lecks[w]; l["schlag"] = int(l["schlag"]) - 1; (l["p"] as CPUParticles3D).scale = Vector3.ONE * 0.6
	if int(l["schlag"]) > 0: _wort = "Noch einmal!"; return
	_punkte += 1.0; _wort = "Dicht!"; _zu(w); var n: Node3D = teil("Flicken"); n.position = ort(w) + Vector3(zufall.randf_range(-0.05, 0.05), 0, 0.0); n.rotation.z = zufall.randf_range(-0.4, 0.4); aufploppen(n, 0.2)

func zug() -> Array:
	var f: int = -1
	for k in lecks:
		if f < 0 or float(lecks[k]["rest"]) < float(lecks[f]["rest"]): f = k
	return [zeiger_fuer(f), wahl() == f and _pause <= 0.0 and float(lecks[f]["rest"]) < 2.2] if f >= 0 else [zeiger, false]
