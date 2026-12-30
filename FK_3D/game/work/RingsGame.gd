extends WorkGame
## Versammlungsplatz: Ringe werfen. Zielen, und loslassen, wenn der helle Kreis am Boden auf dem Pflock liegt.

const PFLOECKE: Array = [Vector2(-0.70, 0.42), Vector2(0.05, 0.30), Vector2(0.72, 0.36), Vector2(-0.36, -0.22), Vector2(0.42, -0.26)]
const WEIT: float = 1.05
const NAH: float = 0.75                         # Wurf ohne und mit voller Kraft landet hier (z)
const FERN: float = -0.55
const FLUG: float = 0.55
var anzahl: int = 11
var geworfen: int = 0
var punkte: float = 0.0
var ziel: int = 0
var kraft: float = 0.0
var _pause: float = 0.5
var _flug: float = -1.0                         # Sekunden bis der geworfene Ring liegt
var _landung: Array = []                        # Abstand zum Pflock, Ort
var _phase: float = 0.0
var _pfosten: Array = []
var _ringe: Array = []                          # getroffene Ringe wandern mit ihrem Pflock mit
var _x: float = 0.0
var _hand: Node3D = null
var _kreis: MeshInstance3D = null
var _marke: MeshInstance3D = null
var _stand: Array = [0, 0, 0, 0, 0]
var _freude: CPUParticles3D = null
var _wort: String = "Auf den hellen Pflock"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.20, 0.20); feld_kamera = Vector3(0.0, 1.30, 2.15); feld_breite = 1.0

func hilfe() -> String: return "Maus oder Pfeiltasten: zielen. [E]: werfen, wenn der wandernde Kreis auf dem hellen Pflock liegt"
func meldung() -> String: return "%s   Ring %d von %d" % [_wort, mini(geworfen + 1, anzahl), anzahl]
func verlauf() -> float: return maxf(zeit / dauer, float(geworfen) / anzahl)
func guete() -> float: return clampf(punkte / anzahl, 0.0, 1.0)
func bereit() -> bool: return _pause <= 0.0 and geworfen < anzahl
## Wo der Pflock in vor Sekunden steht. Ab Stufe 3 bewegen sie sich.
func pflock(i: int, _vor: float = 0.0) -> Vector2: return PFLOECKE[i]
func fall() -> Vector2: return Vector2(_x, lerpf(NAH, FERN, kraft))       # dort landet der Ring

func aufbauen() -> void:
	dauer = 36.0; anzahl = maxi(5, roundi(11.0 * kurz))
	for i in PFLOECKE.size(): var p: Node3D = teil("Wurfpflock_%d" % (i % 3)); p.position = Vector3(PFLOECKE[i].x, 0.0, PFLOECKE[i].y); _pfosten.append(p)
	_hand = teil("Wurfring"); _kreis = ring(0.135, 0.020, Color(1.0, 0.95, 0.75, 0.9), Vector3.ZERO)
	_marke = ring(0.225, 0.028, Color("ffd76a"), Vector3.ZERO)
	_freude = funken(Color("ffd76a"), Vector3.ZERO, 24, 0.022); _freude.one_shot = true; _freude.explosiveness = 0.9
	ziel = zufall.randi_range(0, PFLOECKE.size() - 1)

func schritt(dt: float) -> void:
	if _flug > 0.0:
		_flug -= dt
		if _flug <= 0.0: _gelandet(_landung[0], _landung[1])
	_pause -= dt; _x = lerpf(_x, zeiger.x * WEIT, minf(1.0, dt * 14.0)); var da: bool = bereit()
	if da: _phase += dt * 1.9 / lerpf(1.0, leicht, 0.6)
	kraft = 0.5 - 0.5 * cos(_phase)
	var f: Vector2 = fall(); _kreis.visible = da; _kreis.position = Vector3(f.x, 0.05, f.y); _hand.visible = da
	_hand.position = Vector3(_x * 0.45, 0.62 - 0.10 * kraft, 1.25 + 0.10 * kraft); _hand.rotation = Vector3(0.35 + 0.4 * kraft, zeit, 0)
	_marke.position = Vector3(pflock(ziel).x, 0.05, pflock(ziel).y); _marke.scale = Vector3.ONE * (1.0 + 0.06 * sin(zeit * 6.0)); _marke.visible = geworfen < anzahl
	if gedrueckt and da: _werfen(f)
	if geworfen >= anzahl and _pause <= 0.0: fertig = true

func _werfen(f: Vector2) -> void:
	geworfen += 1; _pause = FLUG + 0.45; var n: Node3D = teil("Wurfring"); n.position = _hand.position; klang.emit("rustle", 1.8)
	var d: float = f.distance_to(pflock(ziel, FLUG)); var hit: bool = d < 0.105 * leicht
	var hin: Vector3 = Vector3(pflock(ziel, FLUG).x, 0.060 + 0.036 * mini(6, int(_stand[ziel])), pflock(ziel, FLUG).y) if hit else Vector3(f.x, 0.025, f.y)
	if hit: _ringe.append({"n": n, "i": ziel, "t": FLUG + 0.05})
	if hit: _stand[ziel] = int(_stand[ziel]) + 1
	bewegung().tween_property(n, "rotation:y", 7.0, FLUG); werfen(n, hin, 0.55, FLUG); _flug = FLUG; _landung = [d, hin]

func _gelandet(d: float, wo: Vector3) -> void:
	if d < 0.105 * leicht: punkte += 1.0; _wort = "Treffer!"; klang.emit("anvil", 1.6); _freude.position = wo + Vector3(0, 0.3, 0); _freude.restart()
	elif d < 0.24: punkte += 0.35; _wort = "Ganz knapp"; klang.emit("pick", 1.2)
	else: _wort = "Daneben"; klang.emit("pick", 0.6)
	var alt: int = ziel
	while ziel == alt: ziel = zufall.randi_range(0, PFLOECKE.size() - 1)
