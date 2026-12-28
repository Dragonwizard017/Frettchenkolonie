extends WorkGame
## Wohnhaus: Sockenversteck. Eine geklaute Socke liegt unter einem der drei Becher, dann wird gemischt. Wo steckt sie?

const N: int = 3
const B: float = 0.45
const ZUEGE: Array = [3, 4, 5, 6, 8]            # so oft wird je Runde getauscht
const TAKT: Array = [0.46, 0.40, 0.35, 0.30, 0.26]
const BEDENKZEIT: float = 3.2
var runden: int = 5
var richtig: int = 0
var runde: int = 0
var phase: String = "warten"                    # warten, zeigen, mischen, raten, zeigen2
var wahl: int = 1
var unter: int = 0                              # Nummer des Bechers mit der Socke
var platz: Array = [0, 1, 2]                    # platz[Becher] = Stelle auf dem Tisch
var _t: float = 0.5
var _zug: int = 0
var _tausch: Array = []
var _becher: Array = []
var _socke: Node3D = null
var _marke: MeshInstance3D = null
var _freude: CPUParticles3D = null
var _gewaehlt: int = -1
var _wort: String = "Merk dir, wo die Socke liegt"

func _init() -> void: blickpunkt = Vector3(0.0, 0.10, 0.0)

func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Dem Becher mit der Socke folgen. Dann mit Maus oder Pfeiltasten wählen, [E] aufdecken"
func meldung() -> String: return "%s   %d von %d gefunden" % [_wort, richtig, runden]
func verlauf() -> float: return maxf(zeit / dauer, float(maxi(0, runde - 1)) / runden)
func guete() -> float: return clampf(float(richtig) / runden, 0.0, 1.0)
func stelle() -> int: return int(platz[unter])  # dort liegt sie gerade
static func _x(i: float) -> float: return (i - (N - 1) * 0.5) * B

func aufbauen() -> void:
	dauer = 38.0; runden = maxi(2, roundi(5.0 * kurz))
	for i in N:
		var b: Node3D = teil("Huetchen"); b.position = Vector3(_x(i), 0.0, 0.0); _becher.append(b)
	_socke = teil("Socke"); _socke.scale = Vector3.ONE * 0.95; _socke.visible = false
	_marke = ring(0.18, 0.018, Color(1.0, 0.85, 0.42, 0.95), Vector3.ZERO); _marke.visible = false
	_freude = funken(Color("ffd76a"), Vector3.ZERO, 26, 0.022); _freude.one_shot = true; _freude.explosiveness = 0.9

func _hoch(i: int, h: float, dt: float) -> void:
	var b: Node3D = _becher[i]
	b.position.y = lerpf(b.position.y, h, minf(1.0, dt * 14.0)); b.position.z = lerpf(b.position.z, -h * 0.5, minf(1.0, dt * 14.0)); b.rotation.x = lerpf(b.rotation.x, -h * 1.6, minf(1.0, dt * 14.0))

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 0.5 * (N - 1)), 0, N - 1)
	_t -= dt; _marke.visible = phase == "raten"; _marke.position = Vector3(_x(wahl), 0.012, 0.0); _socke.position = Vector3(_x(stelle()), 0.004, 0.02)
	match phase:
		"warten":
			for i in N: _hoch(i, 0.0, dt)
			if _t <= 0.0:
				if runde >= runden: fertig = true; return
				runde += 1; unter = zufall.randi_range(0, N - 1); phase = "zeigen"; _t = 1.0; _socke.visible = true; _wort = "Hier liegt sie"; klang.emit("rustle", 1.5)
		"zeigen":
			_hoch(unter, 0.30 if _t > 0.28 else 0.0, dt)
			if _t <= 0.0:
				for i in N: _becher[i].position = Vector3(_x(platz[i]), 0.0, 0.0); _becher[i].rotation.x = 0.0
				_socke.visible = false; phase = "mischen"; _zug = 0; _tausch = []; _wort = "Aufgepasst!"
		"mischen": _mischen()
		"raten":
			if gedrueckt or _t <= 0.0: _aufdecken(wahl if gedrueckt else -1)
		"zeigen2":
			_hoch(unter, 0.30, dt)
			if _gewaehlt >= 0 and _gewaehlt != unter: _hoch(_gewaehlt, 0.30, dt)
			if _t <= 0.0: phase = "warten"; _t = 0.35; _socke.visible = false

func _mischen() -> void:
	var takt: float = float(TAKT[mini(runde - 1, TAKT.size() - 1)]) * leicht
	if _tausch.is_empty():
		if _zug >= int(ZUEGE[mini(runde - 1, ZUEGE.size() - 1)]):
			phase = "raten"; _t = BEDENKZEIT; _wort = "Wo ist die Socke?"; return
		_zug += 1; var a: int = zufall.randi_range(0, N - 1); var b: int = (a + zufall.randi_range(1, N - 1)) % N
		_tausch = [a, b, int(platz[a]), int(platz[b])]; _t = takt; klang.emit("rustle", zufall.randf_range(1.6, 2.1))
	var q: float = smoothstep(0.0, 1.0, clampf(1.0 - _t / takt, 0.0, 1.0))
	for k in 2:                                                          # einer vorn herum, einer hinten herum
		var von: float = _x(_tausch[2 + k]); var hin: float = _x(_tausch[3 - k])
		(_becher[_tausch[k]] as Node3D).position = Vector3(lerpf(von, hin, q), 0.0, sin(q * PI) * (0.17 if k == 0 else -0.17))
	if _t <= 0.0:
		platz[_tausch[0]] = _tausch[3]; platz[_tausch[1]] = _tausch[2]; _tausch = []

func _aufdecken(stelle_: int) -> void:
	phase = "zeigen2"; _t = 0.95; _socke.visible = true; _gewaehlt = platz.find(stelle_) if stelle_ >= 0 else -1
	if _gewaehlt == unter:
		richtig += 1; _wort = "Gefunden!"; klang.emit("dook", 1.15); _freude.position = Vector3(_x(stelle_), 0.12, 0.0); _freude.restart()
	else: _wort = "Leider leer" if stelle_ >= 0 else "Zu lange überlegt"; klang.emit("pick", 0.6)
