extends Fassung
## Kohle ab Stufe 4: Der Förderkorb. KohleKipper (5) baut darauf auf. Die Dampfwinde zieht den Aufzug. Unten Kohlesäcke einladen, oben abliefern, höchstens drei auf einmal.

const S: int = 4                                 # Sohlen, 0 unten, 3 = Tageslicht
const UNTEN: float = 0.22
const HOEHE: float = 0.315
const PLATZ: int = 3
const GEDULD: float = 11.0
const X: float = 0.42
var hoch: float = UNTEN
var v: float = 0.0
var korb: Array = []                             # Knoten der geladenen Säcke
var wartend: Array = []                          # {"n", "s": Sohle, "t": Geduld, "seite"}
var _kommt: int = 0
var _naechster: float = 0.3
var _halt: float = 0.0
var _kabine: Node3D = null
var _seil: MeshInstance3D = null
var _rad: Node3D = null
var _staub: CPUParticles3D = null
var _laut: float = 0.0
var _fort: int = 0

func _init() -> void: blickpunkt = Vector3(0.0, 0.70, 0.3)

func titel() -> String: return "Der Förderkorb"
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: Aufzug fahren. An den Stockwerken ruhig halten, dann wird eingeladen. Oben abliefern"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": false, "t": 16.0, "s": [
	["m", "Neu: Statt der Rutsche gibt es einen Aufzug mit Dampfwinde. Hoch und runter fährt er. Unten warten Säcke voller Kohle."],
	["s", "Genau vor dem Gang anhalten, dann rutschen sie hinein. Drei passen auf einmal."],
	["m", "Dann ganz nach oben ans Tageslicht. Wird ein Lämpchen rot, eilt es!"]]}

static func sohle_y(i: int) -> float: return UNTEN + i * HOEHE
static func zeiger_y(i: int) -> float: return i * 2.0 / (S - 1.0) - 1.0

func aufbauen() -> void:
	dauer = 38.0; anzahl = menge(15, 4); _wort = "Unten wartet Kohle"; blick(Vector3(0.0, 0.84, 1.95), Vector3(0.0, 0.72, 0.30))
	var h: float = HOEHE * S; quader(Vector3(1.72, h + 0.10, 0.05), Color("4a3a33"), Vector3(0, UNTEN + h * 0.5 - 0.14, 0.12))
	for i in S:
		var y: float = sohle_y(i) - 0.115
		for q in [-1.0, 1.0]:
			quader(Vector3(0.62, 0.035, 0.26), Color("9c6a42") if i < S - 1 else Color("7fae5c"), Vector3(q * 0.54, y, 0.26))
			quader(Vector3(0.035, HOEHE, 0.05), Color("7a5236"), Vector3(q * 0.19, y + HOEHE * 0.5, 0.17))
		quader(Vector3(0.58, 0.24, 0.02), Color("2c2321") if i < S - 1 else Color("5fa3c8"), Vector3(-0.54, y + 0.145, 0.155)); quader(Vector3(0.58, 0.24, 0.02), Color("2c2321") if i < S - 1 else Color("5fa3c8"), Vector3(0.54, y + 0.145, 0.155))
	_kabine = teil("Foerderkorb"); _seil = walze(0.008, 1.0, Color("3a3230"), Vector3.ZERO); _rad = teil("Foerderrad"); _rad.position = Vector3(0, sohle_y(S) + 0.02, 0.24)
	_staub = splitter(Color("4b4548"), Vector3.ZERO, 14, 0.024); hoch = sohle_y(S - 1); zeiger = Vector2(0, 1)

func schritt(dt: float) -> void:
	_laut -= dt; _naechster -= dt; _halt = maxf(0.0, _halt - dt)
	var hin: float = lerpf(sohle_y(0), sohle_y(S - 1), (zeiger.y + 1.0) * 0.5); v = move_toward(v, clampf((hin - hoch) * 7.0, -1.0, 1.0), dt * 5.0); hoch += v * dt
	_kabine.position = Vector3(0, hoch - 0.10, 0.26); var oben: float = sohle_y(S) + 0.02; var lang: float = oben - hoch - 0.10; _seil.scale.y = lang; _seil.position = Vector3(0, oben - lang * 0.5, 0.26); _rad.rotation.z -= v * dt * 9.0
	if absf(v) > 0.2 and _laut <= 0.0: _laut = 0.30; klang.emit("rustle", 1.0 + absf(v) * 0.5)
	if _kommt < anzahl and _naechster <= 0.0 and wartend.size() < 6: _neu()
	for w in wartend.duplicate():
		w["t"] -= dt; var l: MeshInstance3D = w["licht"]; var q: float = float(w["t"]) / GEDULD
		farbe(l, Color("ff5a40") if q < 0.35 else Color("ffd76a"), 1.2 if q > 0.35 or fmod(zeit, 0.4) < 0.2 else 0.1)
		if q <= 0.0: wartend.erase(w); _fort += 1; nr += 1; _wort = "Der Sack ist weitergezogen"; klang.emit("dook", 0.8); (w["n"] as Node).queue_free()
	if not abschluss(dt, 0.8) and _halt <= 0.0 and absf(v) < 0.16: _laden()
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Schichtende, alles oben!" if _fort == 0 else "Schichtende!"; klang.emit("anvil", 1.3)

func _neu() -> void:
	_kommt += 1; _naechster = 1.45; var s: int = zufall.randi_range(0, S - 2); var seite: float = -1.0 if zufall.randf() < 0.5 else 1.0
	for i in 8:
		if wartend.filter(func(w): return w["s"] == s and w["seite"] == seite).size() < 2: break
		s = zufall.randi_range(0, S - 2); seite = -seite
	var da: int = wartend.filter(func(w): return w["s"] == s and w["seite"] == seite).size()
	var n: Node3D = teil("Kohlesack"); n.position = Vector3(seite * (0.34 + 0.21 * da), sohle_y(s) - 0.095, 0.28); n.scale = Vector3.ONE * 1.3; aufploppen(n, 0.25)
	wartend.append({"n": n, "s": s, "t": GEDULD * leicht, "seite": seite, "licht": kugel(0.022, Color("ffd76a"), Vector3(0, 0.0, 0.09), n, 1.0)})

func _laden() -> void:
	if absf(hoch - sohle_y(S - 1)) < 0.055 and not korb.is_empty(): _abliefern(); return
	_einladen()

func _abliefern() -> void:
	var n: Node3D = korb.pop_back(); nr += 1; _punkte += 1.0; _halt = 0.16; _wort = "Oben angekommen"; klang.emit("chop", 1.3); n.reparent(self); wegwerfen(n, Vector3(0.95, sohle_y(S - 1) - 0.1, 0.42), 0.14, 0.4)

func _einladen() -> void:
	if korb.size() >= PLATZ: _wort = "Voll! Ab nach oben"; return
	for w in wartend:
		if absf(hoch - sohle_y(w["s"])) < 0.055:
			wartend.erase(w); _halt = 0.20; var n: Node3D = w["n"]; (w["licht"] as Node).queue_free(); platzen(_staub, n.position + Vector3(0, 0.1, 0)); n.reparent(_kabine); n.position = Vector3((korb.size() - 1) * 0.095, 0.012, 0.02); n.scale = Vector3.ONE * 0.95; korb.append(n); klang.emit("rustle", 0.7); _wort = "Eingeladen"; return

func zug() -> Array:
	var ziel: int = S - 1
	if korb.size() < PLATZ and not wartend.is_empty():
		var best: float = 99.0
		for w in wartend:
			var k: float = absf(sohle_y(w["s"]) - hoch) * 4.0 + float(w["t"]) * 0.25
			if k < best: best = k; ziel = w["s"]
	elif korb.is_empty(): ziel = 1
	return [Vector2(0, zeiger_y(ziel)), false]
