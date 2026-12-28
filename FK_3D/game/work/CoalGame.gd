extends WorkGame
## Kohle: Lore beladen. Loren rollen unter der Rutsche durch. Jedes der drei Fächer braucht genau zwei Ladungen, und die Kohle fällt einen Moment.

const FACH: float = 0.29                        # Abstand der Fächer, wie lore_leer() in tools/gen_innen_eisen.py
const RUTSCHE_Y: float = 0.98
const BODEN: float = 0.36
const FALL: float = 0.42                        # Sekunden, bis die Kohle unten ist
const WEIT: float = 1.15
const RAND: float = 1.92                        # dort verschwinden die Loren im Tunnel
const VOLL: int = 2
var anzahl: int = 6
var loren: Array = []                           # {"n": Knoten, "x": Ort, "v": Tempo, "f": [Füllung], "voll": [Knoten]}
var fallend: Array = []                         # {"n": Knoten, "x": Ort, "t": Restzeit}
var faecher: int = 0                            # so viele Fächer sind schon durchgerollt
var _nr: int = 0
var _punkte: float = 0.0
var _x: float = 0.0
var _pause: float = 0.0
var _rutsche: Node3D = null
var _marke: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _wort: String = "Zwei Ladungen in jedes Fach"

func _init() -> void: blickpunkt = Vector3(0.0, 0.66, 0.0)

func hilfe() -> String: return "Maus oder Pfeiltasten: Rutsche fahren. [E]: Kohle fallen lassen, ein kleines Stück vor dem Fach"
func meldung() -> String: return "%s   Lore %d von %d" % [_wort, mini(maxi(1, _nr), anzahl), anzahl]
func verlauf() -> float: return clampf(float(faecher) / (anzahl * 3), 0.0, 1.0)
func guete() -> float: return clampf(_punkte / (anzahl * 3), 0.0, 1.0)
func rutsche_x() -> float: return _x
func bereit() -> bool: return _pause <= 0.0
## Hier muss man jetzt loslassen, damit es ins Fach fällt
func vorhalt(l: Dictionary, fach: int) -> float: return float(l["x"]) + (fach - 1) * FACH + float(l["v"]) * FALL

func aufbauen() -> void:
	dauer = 39.0; anzahl = maxi(2, roundi(6.0 * kurz))
	_rutsche = teil("Rutsche")
	_marke = form(BoxMesh.new(), stoff(Color(1.0, 0.76, 0.37, 0.75), 0.0, true), Vector3.ZERO); (_marke.mesh as BoxMesh).size = Vector3(0.15, 0.012, 0.012)
	_staub = funken(Color("4b4548"), Vector3.ZERO, 18, 0.028); _staub.one_shot = true; _staub.explosiveness = 0.9; _staub.initial_velocity_max = 1.1
	_neue_lore()

func _neue_lore() -> void:
	var v: float = lerpf(0.36, 0.52, float(_nr) / maxf(1.0, anzahl - 1.0)); _nr += 1
	var l: Dictionary = {"n": teil("Lore3"), "x": -RAND, "v": v / leicht, "f": [0, 0, 0], "voll": [null, null, null]}
	(l["n"] as Node3D).position = Vector3(-RAND, 0.0, 0.0); loren.append(l)
	if _nr > 1:                                                          # in manchen liegt schon etwas: nicht blind überall zwei
		for i in 3:
			if zufall.randf() < 0.30: l["f"][i] = 1; _zeigen(l, i)

func _zeigen(l: Dictionary, i: int) -> void:
	if l["voll"][i] != null: (l["voll"][i] as Node).queue_free()
	var n: Node3D = teil("Kohlefuellung", l["n"]); var m: int = l["f"][i]
	n.position = Vector3((i - 1) * FACH, 0.39 + 0.11 * (mini(m, 3) - 1), 0.0); n.scale = Vector3(0.80, 1.05 if m < 3 else 1.5, 1.10); n.rotation.y = i * 2.0 + m; l["voll"][i] = n

func schritt(dt: float) -> void:
	_pause -= dt; _x = lerpf(_x, zeiger.x * WEIT, minf(1.0, dt * 16.0))
	_rutsche.position = Vector3(_x, RUTSCHE_Y, 0.0); _rutsche.rotation.z = maxf(0.0, _pause) * 0.25 * sin(zeit * 50.0)
	_marke.position = Vector3(_x, 0.525, 0.275)                          # Lichtstrich vorn am Wagen: hier liegt die Rutsche genau darüber
	for l in loren.duplicate():
		l["x"] += float(l["v"]) * dt; var n: Node3D = l["n"]
		n.position = Vector3(l["x"], 0.004 * absf(sin(float(l["x"]) * 14.0)), 0.0)
		if float(l["x"]) >= RAND: _abrechnen(l)
	if _nr < anzahl and (loren.is_empty() or float(loren[-1]["x"]) > -0.42): _neue_lore()
	for k in fallend.duplicate():
		k["t"] -= dt; var q: float = 1.0 - clampf(float(k["t"]) / FALL, 0.0, 1.0)
		(k["n"] as Node3D).position = Vector3(k["x"], lerpf(RUTSCHE_Y, BODEN + 0.08, q * q), 0.0); (k["n"] as Node3D).rotation.x = q * 3.0
		if float(k["t"]) <= 0.0: _landen(k)
	if gedrueckt and _pause <= 0.0:
		_pause = 0.30; klang.emit("rustle", 0.7)
		var b: Node3D = teil("Kohlebrocken"); b.position = _rutsche.position; b.scale = Vector3.ONE * 1.15; fallend.append({"n": b, "x": _x, "t": FALL})
	if _nr >= anzahl and loren.is_empty(): fertig = true

func _landen(k: Dictionary) -> void:
	fallend.erase(k); (k["n"] as Node).queue_free(); _staub.position = Vector3(k["x"], BODEN + 0.15, 0.0); _staub.restart()
	for l in loren:
		var fach: int = roundi((float(k["x"]) - float(l["x"])) / FACH) + 1
		if fach < 0 or fach > 2: continue
		l["f"][fach] += 1; _zeigen(l, fach); klang.emit("dig", 1.0 + 0.2 * int(l["f"][fach]))
		_wort = "Eine Ladung fehlt noch" if l["f"][fach] < VOLL else ("Fach ist voll!" if l["f"][fach] == VOLL else "Zu viel, es kullert heraus")
		return
	_punkte = maxf(0.0, _punkte - 0.25); _wort = "Daneben!"; klang.emit("pick", 0.6)

func _abrechnen(l: Dictionary) -> void:
	for m in l["f"]:
		faecher += 1; _punkte += 1.0 if m == VOLL else (0.35 if m == 1 else (0.3 if m == VOLL + 1 else 0.0))
	(l["n"] as Node).queue_free(); loren.erase(l)
