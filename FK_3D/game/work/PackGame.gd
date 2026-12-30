extends WorkGame
## Kisten packen: Waren verschiedener Breite so ins Regal setzen, dass keine Lücken bleiben.

const SPALTEN: int = 6
const REIHEN: int = 4
const B: float = 0.225                          # Breite eines Platzes
const H: float = 0.215
const BODEN: float = 0.12
const OBEN: float = 1.42
var hoehe: Array = []                           # wie hoch jede Spalte schon voll ist
var waren: Array = []                           # Breiten der nächsten Waren
var spalte: int = 0
var gepackt: int = 0                            # belegte Plätze ohne Überlauf
var luecken: int = 0
var _alle: int = 0
var _jetzt: Node3D = null
var _naechste: Node3D = null
var _faellt: float = -1.0
var _y: float = 0.0
var _x: float = 0.0
var _licht: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _wort: String = "Lücken vermeiden"
var _summe: int = 0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.74, 0.0); feld_kamera = Vector3(0.0, 1.0, 2.05)

func hilfe() -> String: return "Maus oder Pfeiltasten: Platz wählen, [E] absetzen. Rechts steht, was als Nächstes kommt"
func meldung() -> String: return "%s   Noch %d Waren" % [_wort, waren.size()]
func verlauf() -> float: return maxf(zeit / dauer, 1.0 - float(waren.size()) / maxf(1.0, _alle))
func guete() -> float: return clampf((float(gepackt) / maxf(1.0, _summe) - 0.52) / 0.44, 0.0, 1.0)
func breite() -> int: return int(waren[0]) if not waren.is_empty() else 1
func felder() -> Vector2i: return Vector2i(SPALTEN - breite() + 1, 1)
func wahl() -> int: return clampi(roundi((zeiger.x * 0.5 + 0.5) * (felder().x - 1)), 0, felder().x - 1)
## So hoch läge die Ware in dieser Spalte, und so viele Plätze blieben darunter leer
func lage(s: int, b: int) -> Vector2i:
	var oben: int = 0; var leer: int = 0
	for i in b: oben = maxi(oben, int(hoehe[s + i]))
	for i in b: leer += oben - int(hoehe[s + i])
	return Vector2i(oben, leer)

func aufbauen() -> void:
	dauer = 36.0; hoehe.resize(SPALTEN); hoehe.fill(0)
	var reihen: int = maxi(2, roundi(REIHEN * kurz))
	_liefern(reihen)
	_alle = waren.size()
	for b in waren: _summe += int(b)
	teil("Regal")
	var m := BoxMesh.new(); m.size = Vector3(1.0, 1.0, 0.02)
	_licht = form(m, stoff(Color(1.0, 0.86, 0.45, 0.30), 0.3, true), Vector3.ZERO)
	_staub = funken(Color("e2c79a"), Vector3.ZERO, 14, 0.022); _staub.one_shot = true; _staub.explosiveness = 0.95
	_neue()

func _liefern(reihen: int) -> void:
	for paar in ceili(reihen / 2.0):                                    # je zwei Reihen gehen genau auf, die Reihenfolge ist gemischt
		var teile: Array = []
		for r in mini(2, reihen - paar * 2):
			var rest: int = SPALTEN
			while rest > 0:
				var b: int = mini(rest, zufall.randi_range(1, 3)); teile.append(b); rest -= b
		for i in range(teile.size() - 1, 0, -1):
			var j: int = zufall.randi_range(0, i); var h: int = teile[i]; teile[i] = teile[j]; teile[j] = h
		waren.append_array(teile)

func _neue() -> void:
	if _naechste != null: _naechste.queue_free(); _naechste = null
	_jetzt = null; _faellt = -1.0
	if waren.is_empty(): return
	_jetzt = teil("Ware_%d" % breite()); _jetzt.rotation.y = 0.0
	if waren.size() > 1: _naechste = teil("Ware_%d" % int(waren[1])); _naechste.position = Vector3(1.06, 0.42, 0.10); _naechste.scale = Vector3.ONE * 0.8

static func _mitte(s: int, b: int) -> float: return (s + b * 0.5 - SPALTEN * 0.5) * B

func schritt(dt: float) -> void:
	if _jetzt == null: fertig = waren.is_empty(); return
	var b: int = breite()
	if _faellt < 0.0:
		spalte = wahl(); _x = lerpf(_x, _mitte(spalte, b), minf(1.0, dt * 16.0)); _y = OBEN + 0.012 * sin(zeit * 4.0)
		var l: Vector2i = lage(spalte, b); var geht: bool = l.x < REIHEN
		_licht.visible = true; _licht.position = Vector3(_mitte(spalte, b), BODEN + (l.x + 0.5) * H, 0.13); _licht.scale = Vector3(b * B - 0.02, H - 0.02, 1.0)
		(_licht.material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.95, 0.5, 0.34) if geht and l.y == 0 else Color(1.0, 0.55, 0.35, 0.34)
		if gedrueckt: _faellt = 0.0; _x = _mitte(spalte, b); _licht.visible = false; klang.emit("rustle", 1.0)
	else:
		_faellt += dt * 4.2; _y = lerpf(OBEN, BODEN + lage(spalte, b).x * H, minf(1.0, _faellt * _faellt))
	_jetzt.position = Vector3(_x, _y, 0.0)
	if _faellt >= 1.0: _absetzen(b)

func _absetzen(b: int) -> void:
	var l: Vector2i = lage(spalte, b); waren.pop_front()
	if l.x >= REIHEN:
		_wort = "Passt nicht mehr hinein!"; klang.emit("chop", 0.6)
		var n: Node3D = _jetzt; werfen(n, Vector3(_x + 0.5, -0.4, 0.8), 0.3, 0.55, n.queue_free)
	else:
		gepackt += b; luecken += l.y
		for i in b: hoehe[spalte + i] = l.x + 1
		_wort = "Sitzt!" if l.y == 0 else "Da bleibt eine Lücke"; klang.emit("hammer", 1.5 if l.y == 0 else 0.8)
		_staub.position = Vector3(_x, _y + 0.02, 0.12); _staub.restart()
	_neue()
