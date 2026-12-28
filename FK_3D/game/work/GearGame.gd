extends WorkGame
## Maschinen: Räderwerk. Zwischen Kurbel und Blechfrettchen fehlen Zahnräder. An jeden Zapfen passt genau eine Größe. Stimmt sie, dreht es sich gleich mit.

const RADIEN: Array = [0.10, 0.15, 0.20, 0.25]  # wie RADIEN in tools/gen_innen_eisen.py, Zähne = Radius * 80
const ABLAGE: float = -0.565
const LUECKEN: Array = [2, 2, 3, 3, 3]
var kette: Array = []                           # {"p": Ort, "r": Größe, "n": Knoten oder null}
var offen: int = 1                              # nächster leerer Zapfen
var wahl: int = 1
var gesetzt: int = 0
var gesamt: int = 13
var _fehler: float = 0.0
var _runden: Array = LUECKEN
var _runde: int = 0
var _winkel: float = 0.0
var _pause: float = 0.6
var _fertig_t: float = -1.0
var _vorrat: Array = []
var _brett: Node3D = null
var _marke: MeshInstance3D = null
var _auswahl: MeshInstance3D = null
var _figur: Node3D = null
var _podest: MeshInstance3D = null
var _kurbel: Node3D = null
var _dampf: CPUParticles3D = null
var _wort: String = "Welches Rad passt an den hellen Zapfen?"

func _init() -> void: blickpunkt = Vector3(0.0, -0.06, 0.0)

func felder() -> Vector2i: return Vector2i(RADIEN.size(), 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Zahnrad wählen. [E]: aufstecken. Es muss das Rad links daneben gerade berühren"
func meldung() -> String: return "%s   Maschine %d von %d" % [_wort, mini(_runde, _runden.size()), _runden.size()]
func verlauf() -> float: return maxf(zeit / dauer, float(gesetzt) / gesamt)
func guete() -> float: return clampf((gesetzt - _fehler * 0.4) / gesamt, 0.0, 1.0)
func bereit() -> bool: return _pause <= 0.0 and _fertig_t < 0.0
func passend() -> int: return int(kette[offen]["r"]) if offen < kette.size() - 1 else -1

func aufbauen() -> void:
	dauer = 36.0; _runden = LUECKEN.slice(0, maxi(2, roundi(LUECKEN.size() * kurz))); gesamt = 0
	for n in _runden: gesamt += int(n)
	for i in RADIEN.size():
		var n: Node3D = teil("Rad_%d" % i); n.position = _platz(i); _vorrat.append(n)
	_marke = ring(0.060, 0.016, Color("ffd76a"), Vector3.ZERO); _marke.rotation.x = PI * 0.5
	var b := BoxMesh.new(); b.size = Vector3(0.40, 0.014, 0.05); _auswahl = form(b, stoff(Color("ffd76a"), 0.9), Vector3.ZERO)
	_figur = teil("Blechfrettchen"); _figur.position = Vector3(0.98, 0.0, 0.11); _figur.scale = Vector3.ONE * 0.95
	var k := BoxMesh.new(); k.size = Vector3(0.26, 0.03, 0.20); _podest = form(k, stoff(Color("b07b4a")), Vector3(0.98, -0.015, 0.10))
	_dampf = funken(Color("f4efe6"), Vector3(0.98, 0.34, 0.11), 22, 0.035); _dampf.one_shot = true; _dampf.gravity = Vector3(0, 0.5, 0); _dampf.explosiveness = 0.6
	_neue_maschine()

func _platz(i: int) -> Vector3: return Vector3([-0.86, -0.50, -0.02, 0.56][i], ABLAGE + float(RADIEN[i]) + 0.03, 0.21)

func _neue_maschine() -> void:
	if _brett != null: _brett.queue_free()
	_brett = Node3D.new(); add_child(_brett); kette = []; offen = 1; _fertig_t = -1.0
	var n: int = int(_runden[_runde]); _runde += 1
	var g: Array = []; var lang: float = 9.0
	while lang > 1.42 or lang < 0.95:                                     # soll zwischen Kurbel und Figur passen
		g = [zufall.randi_range(0, 2)]
		for i in n:
			var r: int = zufall.randi_range(0, 3)
			while r == int(g[-1]): r = zufall.randi_range(0, 3)
			g.append(r)
		g.append(zufall.randi_range(0, 1)); lang = 0.0
		for i in g.size(): lang += float(RADIEN[g[i]]) * (1.0 if i in [0, g.size() - 1] else 2.0)
	var p := Vector2(-0.84 + maxf(0.0, (1.42 - lang) * 0.4), 0.24); var hoch: float = 1.0
	for i in g.size():
		if i > 0:
			var d: float = float(RADIEN[g[i - 1]]) + float(RADIEN[g[i]]); var y: float = 0.24 + hoch * 0.045; hoch = -hoch
			p += Vector2(sqrt(d * d - (y - p.y) * (y - p.y)), y - p.y)
		var z: Node3D = teil("Radzapfen", _brett); z.position = Vector3(p.x, p.y, 0.05)
		kette.append({"p": p, "r": g[i], "n": null})
	var fx: float = minf(0.99, p.x + float(RADIEN[g[-1]]) + 0.16)          # die Figur steht gleich neben dem letzten Rad
	_figur.position.x = fx; _podest.position.x = fx; _dampf.position.x = fx
	for i in [0, g.size() - 1]: kette[i]["n"] = _rad(i, int(g[i]))
	_kurbel = teil("Radkurbel", _brett); _kurbel.position = Vector3(kette[0]["p"].x, kette[0]["p"].y, 0.11)

func _rad(i: int, r: int) -> Node3D:
	var n: Node3D = teil("Rad_%d" % r, _brett); n.position = Vector3(kette[i]["p"].x, kette[i]["p"].y, 0.055); return n

## Drehwinkel aller verbundenen Räder: Der Zahn des einen steht in der Lücke des nächsten.
func _drehen() -> void:
	var a: float = _winkel
	for i in kette.size():
		if i > 0:
			if i >= offen and offen < kette.size() - 1: break
			var phi: float = (kette[i]["p"] - kette[i - 1]["p"]).angle(); var na: float = float(RADIEN[kette[i - 1]["r"]]) * 80.0; var nb: float = float(RADIEN[kette[i]["r"]]) * 80.0
			var pa: float = (phi - a) * na / TAU
			a = phi + PI - (0.5 - pa) * TAU / nb
		if kette[i]["n"] != null: (kette[i]["n"] as Node3D).rotation.z = a
	_kurbel.rotation.z = _winkel

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 0.5 * (RADIEN.size() - 1)), 0, RADIEN.size() - 1)
	_pause -= dt; var laeuft: bool = offen >= kette.size() - 1
	_winkel -= dt * (4.0 if laeuft else 1.1); _drehen()
	for i in _vorrat.size():
		var hin: Vector3 = _platz(i) + (Vector3(0, 0.045, 0.05) if i == wahl else Vector3.ZERO); var v: Node3D = _vorrat[i]
		v.position = v.position.lerp(hin, minf(1.0, dt * 14.0)); v.rotation.z = lerpf(v.rotation.z, 0.12 * sin(zeit * 5.0) if i == wahl else 0.0, minf(1.0, dt * 8.0))
	_auswahl.position = Vector3(_platz(wahl).x, ABLAGE + 0.012, 0.44)
	_marke.visible = bereit()
	if offen < kette.size() - 1: _marke.position = Vector3(kette[offen]["p"].x, kette[offen]["p"].y, 0.115); _marke.scale = Vector3.ONE * (1.0 + 0.12 * sin(zeit * 6.0))
	if laeuft:
		_figur.rotation.y = 0.9 * sin(zeit * 9.0); _figur.position.y = 0.03 * absf(sin(zeit * 9.0))
		if _fertig_t < 0.0: _fertig_t = 1.05; _dampf.restart(); klang.emit("dook", 1.1); _wort = "Es läuft!"
		_fertig_t -= dt
		if _fertig_t <= 0.0:
			if _runde >= _runden.size(): fertig = true
			else: _figur.rotation.y = 0.0; _figur.position.y = 0.0; _pause = 0.25; _wort = "Nächste Maschine"; _neue_maschine()
		return
	if gedrueckt and bereit(): _stecken()

func _stecken() -> void:
	var r: int = wahl; var ist: float = float(RADIEN[r]); var soll: float = float(RADIEN[kette[offen]["r"]]); var n: Node3D = _rad(offen, r); var ziel: Vector3 = n.position; n.position = _platz(r)
	if r == int(kette[offen]["r"]):
		kette[offen]["n"] = n; gesetzt += 1; _pause = 0.16; werfen(n, ziel, 0.06, 0.14); klang.emit("anvil", 1.0 + 0.12 * offen); offen += 1; _wort = "Passt! Weiter"
		return
	_fehler += 1.0; _pause = 0.55; klang.emit("pick", 0.55); _wort = "Zu groß, es klemmt" if ist > soll else "Zu klein, es greift nicht"
	werfen(n, ziel + Vector3(0, 0, 0.10), 0.06, 0.16, _abfallen.bind(n, ziel.x))

func _abfallen(n: Node3D, x: float) -> void: werfen(n, Vector3(x, -1.1, 0.5), 0.12, 0.5, n.queue_free)
