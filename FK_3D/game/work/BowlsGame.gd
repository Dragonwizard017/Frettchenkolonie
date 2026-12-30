extends WorkGame
## Essen: Bunte Schalen. Über jeder Schale schweben die gewünschten Früchte. Die Frucht vom Brett in eine Schale schneiden, die sie noch braucht.

const FRUECHTE: Array = ["Apfel", "Birne", "Blaubeere", "Salat"]
const ORT: Vector3 = Vector3(0.0, 0.03, 0.20)
var anzahl: int = 12
var schalen: Array = [[], [], []]               # noch fehlende Früchte (Nummern)
var frucht: int = -1
var wahl: int = 1
var richtig: int = 0
var gezeigt: int = 0
var _rest: float = 0.0
var _pause: float = 0.4
var _ding: Node3D = null
var _wuensche: Array = [[], [], []]
var _voll: Array = [[], [], []]
var _marke: MeshInstance3D = null
var _schalen: Array = []
var _messer: Node3D = null
var _hieb: float = 0.0
var _saft: CPUParticles3D = null
var _wort: String = "Was gehört in welche Schale?"

func _init() -> void: blickpunkt = Vector3(0.0, 0.12, 0.0)

func felder() -> Vector2i: return Vector2i(3, 0)
func hilfe() -> String: return "Pfeiltasten: Schale wählen, [E]: Frucht hineinschneiden"
func meldung() -> String: return _wort
func verlauf() -> float: return float(gezeigt) / anzahl
func guete() -> float: return clampf(float(richtig) / anzahl, 0.0, 1.0)

func _x(i: int) -> float: return (i - 1) * 0.56
func schale_an(platz_: int) -> int: return platz_       # welche Schale gerade an diesem Platz steht

func aufbauen() -> void:
	dauer = 60.0; anzahl = maxi(4, roundi(12.0 * kurz))
	teil("Schneidbrett").position = Vector3(0, 0, 0.20)
	_messer = teil("Messer"); _messer.position = Vector3(0.30, 0.03, 0.22)
	for i in 3:
		var s: Node3D = teil("Schale"); s.position = Vector3(_x(i), 0, -0.16); s.scale = Vector3.ONE * 1.15; _schalen.append(s)
		_bestellen(i)
	_marke = ring(0.24, 0.014, Color("ffc15e"), Vector3.ZERO)
	_saft = funken(Color("ffd98a"), ORT + Vector3(0, 0.05, 0), 18, 0.018); _saft.one_shot = true; _saft.explosiveness = 0.95

func _bestellen(i: int) -> void:
	schalen[i] = []
	while schalen[i].size() < 2: schalen[i].append(zufall.randi_range(0, 3))
	_wunsch_zeigen(i)

func _wunsch_zeigen(i: int) -> void:
	for n in _wuensche[i]: (n as Node).queue_free()
	_wuensche[i] = []
	for k in schalen[i].size():
		var n: Node3D = teil(str(FRUECHTE[schalen[i][k]])); n.scale = Vector3.ONE * 0.75
		n.position = Vector3(_x(i) + (k - (schalen[i].size() - 1) * 0.5) * 0.17, 0.30, -0.18); _wuensche[i].append(n)

func braucht(i: int, f: int) -> bool: return (schalen[i] as Array).has(f)

func _naechste() -> void:
	if gezeigt >= anzahl: fertig = true; return
	var moeglich: Array = []
	for s in schalen: for f in s: moeglich.append(f)
	frucht = moeglich[zufall.randi_range(0, moeglich.size() - 1)]
	_ding = teil(str(FRUECHTE[frucht])); _ding.position = ORT + Vector3(0, 0.5, 0); werfen(_ding, ORT, 0.0, 0.18)
	gezeigt += 1; _rest = lerpf(3.0, 1.7, float(gezeigt) / anzahl) * leicht

func schritt(dt: float) -> void:
	wahl = schale_an(clampi(roundi(zeiger.x * 1.5) + 1, 0, 2))
	_marke.position = Vector3(_x(wahl), 0.015, -0.16)
	for i in 3:
		for k in _wuensche[i].size(): (_wuensche[i][k] as Node3D).rotation.y = zeit * 1.2; (_wuensche[i][k] as Node3D).position.y = 0.30 + 0.012 * sin(zeit * 2.5 + k + i)
	_hieb = move_toward(_hieb, 0.0, dt * 5.0)
	_messer.position = Vector3(0.30, 0.03, 0.22).lerp(Vector3(-0.12, 0.05, 0.20), sin(_hieb * PI)); _messer.rotation.z = sin(_hieb * PI) * 0.5
	if frucht < 0:
		_pause -= dt
		if _pause <= 0.0: _naechste()
		return
	_rest -= dt
	if _rest <= 0.0:
		_wort = "Zu langsam!"; _weg(ORT + Vector3(0, -0.6, 0.45)); return
	_ding.scale = Vector3.ONE * (1.0 + (0.08 * sin(zeit * 22.0) if _rest < 0.7 else 0.0))
	if gedrueckt: _schneiden()

func _schneiden() -> void:
	_hieb = 1.0; _saft.restart(); klang.emit("chop", 1.5)
	if not braucht(wahl, frucht):
		_wort = "Die gehört da nicht hinein"; _weg(ORT + Vector3(0, -0.6, 0.45)); return
	richtig += 1; (schalen[wahl] as Array).erase(frucht); _wunsch_zeigen(wahl)
	var i: int = wahl; var n: Node3D = _ding; _ding = null; frucht = -1; _pause = 0.22
	(_voll[i] as Array).append(n); n.scale = Vector3.ONE * 0.8
	werfen(n, Vector3(_x(i) + 0.05 * (1 - 2 * (_voll[i].size() % 2)), 0.05, -0.16), 0.22, 0.28)
	_wort = "Passt!"
	if (schalen[i] as Array).is_empty():
		_wort = "Schale fertig!"; klang.emit("hammer", 1.6)
		var fort: Array = _voll[i]; _voll[i] = []
		var tw: Tween = bewegung(); tw.tween_interval(0.45)
		for w in fort: tw.tween_callback((w as Node).queue_free)
		_bestellen(i)

func _weg(ziel: Vector3) -> void:
	var n: Node3D = _ding; _ding = null; frucht = -1; _pause = 0.35
	werfen(n, ziel, 0.25, 0.45, n.queue_free); klang.emit("rustle", 0.8)
