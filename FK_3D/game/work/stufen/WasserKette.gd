extends Fassung
## Brunnen ab Stufe 4: Statt zu ziehen, pumpt jetzt der Dampf. In manchen Eimern sitzt noch ein Frosch, die bleiben leer. Die Pumpe füllt Eimer am laufenden Band. Hahn auf, wenn ein Eimer darunter steht, und am Strich wieder zu.

const Y: float = 0.60
const HALB: float = 0.150
const TEMPO: float = 0.27
var eimer: Array = []                           # {n, w, x, f, wert}
var hahn: float = 0.0
var _raus: int = 0
var _strahl: MeshInstance3D = null
var _griff: Node3D = null
var _spritzer: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.80, 0.0); feld_kamera = Vector3(0.0, 1.35, 1.65); feld_breite = 1.1

func titel() -> String: return "Eimer am laufenden Band"
func unterbau() -> void: teil("Brunnenring")
func hilfe() -> String: return "Maus hoch oder Pfeil nach oben: Hahn auf. Runter: Hahn zu. Jeden Eimer bis zum gelben Strich füllen, nichts daneben. Eimer mit Frosch bleiben leer"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": false, "t": 13.0, "v": 9.0, "s": [
	["s", "Neu: Eine Dampfpumpe holt das Wasser. Das Band bringt leere Eimer unter das Rohr der Dampfpumpe."],
	["m", "Nach oben: Der Hahn geht auf. Nach unten: Er geht zu. Füll jeden Eimer bis zum gelben Strich."],
	["s", "Sitzt ein Frosch im Eimer, lass den Hahn zu. Er will trocken weiterreisen."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(14, 3); _wort = "Der erste Eimer kommt"; blick(Vector3(0.0, 1.32, 1.62), Vector3(0.0, 0.80, 0.0))
	teil("Laufband").position = Vector3(0, Y - 0.01, 0)
	for x in [-1.12, 1.12]: quader(Vector3(0.09, Y, 0.34), Color("6f5a48"), Vector3(x, Y * 0.5 - 0.06, 0))
	walze(0.045, 0.30, Color("b8794a"), Vector3(0, 1.22, 0)); walze(0.060, 0.05, Color("d9b25a"), Vector3(0, 1.07, 0)); var q: MeshInstance3D = walze(0.045, 0.66, Color("b8794a"), Vector3(0.33, 1.36, 0)); q.rotation.z = PI * 0.5; kugel(0.055, Color("d9b25a"), Vector3(0, 1.36, 0))
	_griff = Node3D.new(); _griff.position = Vector3(0, 1.22, 0.07); add_child(_griff); quader(Vector3(0.20, 0.032, 0.032), Color("cf4a3e"), Vector3.ZERO, _griff)
	_strahl = walze(0.030, 1.0, Color("7ccbee"), Vector3.ZERO, null, 0.2)
	_spritzer = funken(Color("8fd0f0"), Vector3(0, Y + 0.05, 0), 26, 0.02); _dampf = funken(Color("eef2f4"), Vector3(0.62, 1.44, 0), 14, 0.05); _dampf.gravity = Vector3(0, 0.5, 0); _dampf.emitting = true
	for i in anzahl:
		var n: Node3D = teil("Eimer"); n.scale = Vector3.ONE * 1.05; var w: MeshInstance3D = walze(0.090, 0.012, Color("4faedc"), Vector3.ZERO, n, 0.15)
		var s: MeshInstance3D = ring(0.112, 0.010, Color("ffd76a"), Vector3.ZERO); s.reparent(n); s.position = Vector3(0, -0.065, 0)
		eimer.append({"n": n, "w": w, "x": -0.75 - i * 0.445 - zufall.randf_range(0.0, 0.05), "f": 0.0, "weg": false, "frosch": i % 5 == 3})
		if i % 5 == 3: var fr: Node3D = teil("Frosch", n); fr.position = Vector3(0, 0.03, 0); fr.scale = Vector3.ONE * 0.95

func unter() -> Dictionary:
	for e in eimer:
		if not e["weg"] and absf(float(e["x"])) < HALB: return e
	return {}

func schritt(dt: float) -> void:
	hahn = lerpf(hahn, maxf(0.0, zeiger.y), minf(1.0, dt * 14.0)); var u: Dictionary = unter(); _griff.rotation.z = hahn * 1.4
	var flut: bool = hahn > 0.06; var tief: float = Y + 0.02 if u.is_empty() else Y + 0.05 + 0.10 * minf(1.0, float(u["f"]))
	_strahl.visible = flut; _strahl.position = Vector3(0, (1.05 + tief) * 0.5, 0); _strahl.scale = Vector3(0.4 + 0.6 * hahn, 1.05 - tief, 0.4 + 0.6 * hahn)
	_spritzer.emitting = flut and (u.is_empty() or float(u["f"]) > 1.12); _laut -= dt
	if flut and _laut <= 0.0: _laut = 0.6; klang.emit("water", 1.5 if not u.is_empty() else 1.0)
	if flut:
		if u.is_empty(): strafe(0.40 * hahn * dt); _wort = "Daneben! Hahn zu"
		else: u["f"] = float(u["f"]) + hahn * 1.18 * dt; _wort = "Halt, da sitzt ein Frosch!" if u["frosch"] else "Halt, voll!" if float(u["f"]) > 0.97 else "Läuft ..."
	for e in eimer:
		if e["weg"]: continue
		var alt: float = e["x"]; e["x"] = alt + TEMPO * dt; var n: Node3D = e["n"]; var f: float = e["f"]
		n.visible = float(e["x"]) > -1.25; n.position = Vector3(e["x"], Y + 0.19, 0); (e["w"] as Node3D).position.y = lerpf(-0.165, -0.065, minf(1.3, f)); (e["w"] as Node3D).visible = f > 0.03
		if alt < HALB and float(e["x"]) >= HALB:
			var g: float = (1.0 if f < 0.08 else 0.0) if e["frosch"] else clampf(1.0 - (absf(f - 1.0) - 0.14 * leicht) / 0.50, 0.0, 1.0); _punkte += g; nr += 1
			_wort = ("Quak! Trocken geblieben" if g > 0.5 else "Platsch, der Frosch ist nass!") if e["frosch"] else "Genau am Strich!" if g > 0.95 else ("Zu wenig" if f < 1.0 else "Übergelaufen"); klang.emit("bubble" if g > 0.6 else "rustle", 1.6)
		if float(e["x"]) > 1.05: e["weg"] = true; _raus += 1; wegwerfen(n, Vector3(1.35, 0.3, 0.2), 0.1, 0.35)
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Alle Eimer versorgt!"
	abschluss(dt, 1.0)

func zug() -> Array:
	var u: Dictionary = unter()
	return [Vector2(0, 1.0 if not u.is_empty() and not u["frosch"] and float(u["f"]) < 0.93 and float(u["x"]) > -HALB + 0.01 and float(u["x"]) < HALB - 0.02 else -1.0), false]
