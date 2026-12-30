extends Fassung
## Dynamit ab Stufe 4: Schnursalat. Vier Zündschnüre liegen durcheinander, nur eine führt zur Rakete. Mit den Augen folgen, dann zünden.

const N: int = 4
const L: float = 0.64
const D: float = 0.185
var wege: Array = []                             # je Anfang: PackedVector3Array
var enden: Array = []                            # je Anfang: Platz rechts
var ziel: int = 0                                # Platz der Rakete rechts
var wahl: int = 0
var _funke: float = -1.0
var _brennt: int = 0
var _seile: Array = []
var _dinge: Array = []
var _streich: Node3D = null
var _spritzer: CPUParticles3D = null
var _marke: MeshInstance3D = null
var _knall: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, 0.05, 0.0)

func felder() -> Vector2i: return Vector2i(0, N)
func titel() -> String: return "Schnursalat"
func hilfe() -> String: return "Maus oder Pfeiltasten hoch und runter: Schnur wählen, [E]: anzünden. Nur eine führt zur Rakete"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": true, "n": 2, "t": 14.0, "s": [
	["s", "Vier Zündschnüre, aber nur eine führt zur roten Rakete."],
	["m", "Mit den Augen folgen und links den richtigen Anfang wählen."],
	["e", "[E] zündet sie an. Zisch!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(7, 2); _wort = "Welche Schnur ist es?"; blick(Vector3(0.0, 1.10, 0.82), Vector3(0.0, 0.03, 0.02))
	quader(Vector3(1.72, 0.03, 0.86), Color("7a5236"), Vector3(0, 0.005, 0)); quader(Vector3(1.66, 0.03, 0.80), Color("33454a"), Vector3(0, 0.010, 0))
	for i in N: walze(0.030, 0.02, Color("d9b25a"), Vector3(-L - 0.03, 0.032, _z(i)))
	_marke = ring(0.055, 0.010, Color("ffc15e"), Vector3.ZERO); _streich = teil("Zuendholz"); _spritzer = funken(Color("ffd070"), Vector3.ZERO, 26, 0.013); _knall = splitter(Color("ff8a5c"), Vector3.ZERO, 40, 0.026); _neu()

static func _z(p: float) -> float: return (p - (N - 1) * 0.5) * D

func _neu() -> void:
	for n in _seile + _dinge: (n as Node).queue_free()
	_seile = []; _dinge = []; wege = []; enden = []; _funke = -1.0; var stufen: int = 4 + mini(nr / 2, 3); var plan: Array = [range(N)]
	for s in stufen:                                                     # plan[s][i] = Platz der Schnur i nach s Abschnitten
		var a: Array = (plan[-1] as Array).duplicate(); var k: int = 1 if s % 2 == 1 else 2 * zufall.randi_range(0, 1); _tauschen(a, k)      # abwechselnd außen und innen, sonst mischt sich nichts
		if k != 1 and zufall.randf() < 0.6: _tauschen(a, 2 - k)
		plan.append(a)
	for i in N:
		var p := PackedVector3Array()
		for s in stufen:
			for t in 12:
				var q: float = t / 12.0; var hoch: float = 0.034 + (0.018 * sin(q * PI) * (1.0 if (i + s) % 2 == 0 else 0.0)); p.append(Vector3(lerpf(-L, L, (s + q) / stufen), hoch, _z(lerpf(plan[s][i], plan[s + 1][i], smoothstep(0.0, 1.0, q)))))
		p.append(Vector3(L, 0.034, _z(plan[-1][i]))); wege.append(p); enden.append(int(plan[-1][i])); _seile.append(schlauch(p, 0.011, Color("e9d9b4")))
	ziel = zufall.randi_range(0, N - 1)
	for p in N: var n: Node3D = teil("Rakete" if p == ziel else "Blechdose"); n.position = Vector3(L + 0.075, 0.025, _z(p)); n.scale = Vector3.ONE * (0.75 if p == ziel else 0.9); aufploppen(n, 0.2); _dinge.append(n)

func _tauschen(a: Array, k: int) -> void: var j: int = a.find(k); var h: int = a.find(k + 1); a[j] = k + 1; a[h] = k

func schritt(dt: float) -> void:
	_pause -= dt; _laut -= dt; wahl = clampi(roundi((1.0 - zeiger.y) * 0.5 * (N - 1)), 0, N - 1); _marke.position = Vector3(-L - 0.03, 0.05, _z(wahl)); _streich.position = Vector3(-L - 0.10, 0.10, _z(wahl) + 0.02)
	if abschluss(dt, 0.9): return
	if _funke >= 0.0:
		_funke += dt / 0.85; var p: PackedVector3Array = wege[_brennt]; _spritzer.emitting = _funke < 1.0; _spritzer.position = p[clampi(int(_funke * (p.size() - 1)), 0, p.size() - 1)] + Vector3(0, 0.01, 0)
		if _laut <= 0.0: _laut = 0.16; klang.emit("rustle", 2.2)
		if _funke >= 1.0: _angekommen()
		return
	if _pause <= 0.0 and nr > 0 and wege.is_empty(): _neu(); return
	if gedrueckt and _pause <= 0.0 and not wege.is_empty(): _brennt = wahl; _funke = 0.0; farbe(_seile[wahl], Color("ffb45c"), 0.6); klang.emit("wind", 2.0); _wort = "Zisch ..."

func _angekommen() -> void:
	_funke = -1.0; nr += 1; _pause = 0.55; var p: int = enden[_brennt]; var n: Node3D = _dinge[p]; wege = []
	if p == ziel: _punkte += 1.0; _wort = "Ab in den Himmel!"; klang.emit("wind", 1.3); _dinge.erase(n); wegwerfen(n, n.position + Vector3(-0.1, 1.7, -0.2), 0.0, 0.5); platzen(_knall, n.position)
	else: _wort = "Nur eine Blechdose"; klang.emit("anvil", 0.7); huepfer(n, 1.4, 0.3)
	if nr >= anzahl: _schluss = 0.0; _wort = "Schnursalat aufgeräumt!"

func zug() -> Array:
	if wege.is_empty() or _funke >= 0.0: return [zeiger, false]
	var i: int = enden.find(ziel); return [Vector2(0, -feld_x(i, N)), wahl == i and _pause <= 0.0]
