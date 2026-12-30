extends WorkGame
## Holz auf Stufe 5: Der Riesenstamm. Vier Frettchen schlagen im Takt goldene Keile ein, du gibst jedem das Zeichen. Innen wartet etwas.

const ORTE: Array = [-0.78, -0.26, 0.26, 0.78]
const MUSTER: Array = [[0, 1, 2, 3, 2, 1], [0, 2, 1, 3, 0, 3], [3, 1, 2, 0, 1, 2], [0, 1, 3, 2, 0, 3]]
const HOCH: float = 0.42                        # Mitte des Stamms über dem Ursprung
var folge: Array = []                           # [Zeitpunkt, Keil]
var stelle: int = 0
var _punkte: float = 0.0
var _keile: Array = []
var _helfer: Array = []
var _ringe: Array = []
var _haelften: Array = []
var _spalt: float = 0.0
var _ende: float = -1.0
var _figur: Node3D = null
var _spaene: CPUParticles3D = null
var _konfetti: CPUParticles3D = null
var _wort: String = "Hör auf den Takt"

func titel() -> String: return "Den Riesenstamm öffnen"
func felder() -> Vector2i: return Vector2i(4, 0)
func wahl() -> int: return clampi(roundi((zeiger.x + 1.0) * 1.5), 0, 3)
func hilfe() -> String: return "Maus oder Pfeiltasten: Frettchen wählen. [E]: Zeichen geben, wenn der Ring den Keil berührt"
func meldung() -> String: return "%s   (%d von %d)" % [_wort, mini(stelle + 1, folge.size()), folge.size()]
func guete() -> float: return clampf(_punkte / maxf(1.0, folge.size()), 0.0, 1.0)
func verlauf() -> float: return clampf(float(stelle) / maxf(1.0, folge.size()), 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 16.0, "s": [
	["s", "Über einem Keil zieht sich ein Ring zusammen. Dieses Frettchen ist gleich dran."],
	["m", "Nach links und rechts: Wähle dieses Frettchen."],
	["e", "[E] drücken, genau wenn der Ring den Keil berührt: Es schlägt zu, und der Stamm reißt weiter auf."]]}

func aufbauen() -> void:
	dauer = 60.0; blick(Vector3(0.0, 1.38, 1.95), Vector3(0.0, 0.46, 0.0))
	for x in [-0.70, 0.70]:
		var b: Node3D = teil("Bock"); b.position = Vector3(x, -0.05, 0)
	for i in 2:
		var h: Node3D = teil("Riesenhalb_%d" % (i + 1)); h.position = Vector3(0, HOCH, 0); _haelften.append(h)
	for i in 4:
		_helfer.append(helfer(Vector3(ORTE[i], -0.28, -0.86), 0.0, "Hammer", 300 + i * 17)); regung(_helfer[i], "Hammer", 0.25)
		var k: Node3D = teil("Goldkeil"); k.position = Vector3(ORTE[i], HOCH + 0.30, 0); _keile.append(k)
		var r: MeshInstance3D = ring(0.17, 0.022, Color("ffc15e"), Vector3(ORTE[i], HOCH + 0.40, 0.0)); r.visible = false; _ringe.append(r)
	_figur = teil("Holzfigur"); _figur.position = Vector3(0, HOCH - 0.16, 0); _figur.visible = false
	_spaene = funken(Color("ddb27c"), Vector3(0, HOCH + 0.3, 0), 18, 0.028); _spaene.one_shot = true; _spaene.explosiveness = 0.95
	_konfetti = funken(Color("ffc15e"), Vector3(0, HOCH + 0.3, 0), 60, 0.03); _konfetti.one_shot = true; _konfetti.explosiveness = 0.9
	var t: float = 1.9; var takte: int = maxi(1, roundi(4.0 * kurz)); var nr: Array = [0, 1, 2, 3]
	if not vorfuehrung:
		for i in 3:
			var j: int = zufall.randi_range(i, 3); var tausch = nr[i]; nr[i] = nr[j]; nr[j] = tausch
	for m in takte:
		var schlag: float = 1.02 - 0.09 * m                                 # jede Runde etwas flotter
		for i in 6: folge.append([t, MUSTER[nr[m]][i]]); t += schlag
		t += schlag * 0.6

func dran() -> Array: return folge[stelle] if stelle < folge.size() else []
const VORLAUF: float = 0.85

func schritt(dt: float) -> void:
	for r in _ringe: (r as Node3D).visible = false
	for i in range(stelle, mini(stelle + 2, folge.size())):
		var bis: float = float(folge[i][0]) - zeit
		if bis > VORLAUF or bis < -0.2: continue
		var r: MeshInstance3D = _ringe[folge[i][1]]; r.visible = true; r.scale = Vector3.ONE * (1.0 + 1.6 * maxf(0.0, bis) / VORLAUF)
		(r.material_override as StandardMaterial3D).albedo_color = Color("7ddc7a") if absf(bis) < 0.10 * leicht else Color("ffc15e")
	for i in 4:
		var an: bool = i == wahl() and _ende < 0.0
		(_keile[i] as Node3D).scale = (_keile[i] as Node3D).scale.lerp(Vector3.ONE * (1.35 if an else 1.0), minf(1.0, dt * 12.0))
		(_helfer[i] as Node3D).position.y = lerpf((_helfer[i] as Node3D).position.y, -0.28 + (0.10 if an else 0.0), minf(1.0, dt * 9.0))
	var soll: float = 0.075 * stelle / maxf(1.0, folge.size()) if _ende < 0.0 else 0.62
	_spalt = lerpf(_spalt, soll, minf(1.0, dt * (6.0 if _ende < 0.0 else 3.0)))
	for i in 2:
		var h: Node3D = _haelften[i]; var s: float = 1.0 if i == 0 else -1.0
		h.position = Vector3(0, HOCH - maxf(0.0, _spalt - 0.1) * 0.55, s * _spalt); h.rotation.x = s * maxf(0.0, _spalt - 0.1) * 1.5
	if _ende >= 0.0:
		_ende += dt; _figur.rotation.y = _ende * 2.2; _figur.position.y = lerpf(_figur.position.y, HOCH + 0.12, minf(1.0, dt * 2.5))
		if _ende > 2.6: fertig = true
		return
	if stelle >= folge.size(): _oeffnen(); return
	if gedrueckt: _zeichen()
	elif zeit > float(folge[stelle][0]) + 0.26 * leicht: _wort = "Verpasst"; stelle += 1

func _zeichen() -> void:
	var k: int = wahl(); var daneben: float = absf(zeit - float(folge[stelle][0]))
	regung(_helfer[k], "Hammer", 2.4); (_helfer[k] as Node3D).position.y += 0.16
	if daneben > 0.42: _wort = "Zu früh"; _punkte = maxf(0.0, _punkte - 0.25); klang.emit("hammer", 0.7); return
	if k != int(folge[stelle][1]): _wort = "Ein anderes Frettchen war dran"; stelle += 1; klang.emit("hammer", 0.7); return
	var q: float = clampf(1.0 - (daneben - 0.10 * leicht) / 0.26, 0.0, 1.0)
	_punkte += q; stelle += 1; klang.emit("anvil", [0.8, 0.95, 1.07, 1.2][k]); klang.emit("chop", 0.8)
	_wort = "Genau im Takt!" if q > 0.85 else "Getroffen"
	_spaene.position.x = ORTE[k]; _spaene.restart()
	(_keile[k] as Node3D).position.y = maxf(HOCH + 0.18, (_keile[k] as Node3D).position.y - 0.018)

func _oeffnen() -> void:
	_ende = 0.0; _figur.visible = true; _konfetti.restart(); klang.emit("chop", 0.6); klang.emit("anvil", 1.6)
	_wort = "Ein Holzfrettchen steckte darin! Es kommt auf den Sockel" if guete() >= 0.85 else "Der Stamm ist offen!"
	for k in _keile: (k as Node3D).visible = false
	for h in _helfer: regung(h, "Dance")

func zug() -> Array:
	var d: Array = dran()
	if d.is_empty(): return [zeiger, false]
	return [Vector2(int(d[1]) / 1.5 - 1.0, 0), wahl() == int(d[1]) and absf(zeit - float(d[0])) < 0.05]
