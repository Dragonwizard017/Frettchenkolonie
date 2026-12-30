extends Fassung
## Versammlungsplatz ab Stufe 3: Eierlauf. Das Ei rollt vom Löffel, wenn man ihm nicht hinterherkommt. Ein kleines Stück weiter als das Ei, dann rollt es zurück.

const RAND: float = 0.165
const STUFE: float = 3.6                         # Sekunden je Fähnchen
var ei: Vector2 = Vector2.ZERO
var v: Vector2 = Vector2.ZERO
var loeffel: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _gefallen: int = 0
var _stoss: float = 1.0
var _ei: Node3D = null
var _loeffel: Node3D = null
var _faehnchen: Array = []
var _spritz: CPUParticles3D = null
var _strecke: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.60, 0.10); feld_kamera = Vector3(0.0, 1.5, 2.0); feld_breite = 1.0

func titel() -> String: return "Der Eierlauf"
func hilfe() -> String: return "Maus oder Pfeiltasten: Löffel bewegen. Rollt das Ei weg, schnell mit dem Löffel hinterher und ein Stück darüber hinaus"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 12.0, "v": 9.0, "s": [
	["s", "Das Ei kullert auf dem flachen Löffel hin und her."],
	["m", "Rollt es weg, führ den Löffel hinterher, damit es in der Mitte bleibt."],
	["s", "Bei jedem Fähnchen ohne Sturz gibt es einen Punkt."]]}

func aufbauen() -> void:
	dauer = 34.0; anzahl = menge(8, 3); _wort = "Auf die Plätze ..."; tasten_tempo = 0.6; blick(Vector3(0.0, 1.42, 1.55), Vector3(0.0, 0.52, 0.05)); zeiger = Vector2.ZERO
	for i in 6: var f: Node3D = teil("Faehnchen_%d" % (1 + i % 3)); _faehnchen.append(f)
	_loeffel = teil("Eierloeffel"); _ei = teil("Ei"); _spritz = splitter(Color("ffd76a"), Vector3.ZERO, 22, 0.025); _legen()

func _legen() -> void: ei = loeffel; v = Vector2.from_angle(zufall.randf() * TAU) * 0.03; _pause = 0.5; _ei.visible = true

func schritt(dt: float) -> void:
	_pause -= dt; loeffel = loeffel.lerp(Vector2(zeiger.x * 0.55, -zeiger.y * 0.34), minf(1.0, dt * 14.0)); _strecke += dt
	for i in 6: var z: float = fposmod(_strecke * 0.55 + (i / 2) * 0.80, 2.4) - 1.6; (_faehnchen[i] as Node3D).position = Vector3(-0.85 if i % 2 == 0 else 0.85, 0.0, z)
	_loeffel.position = Vector3(loeffel.x, 0.60 + 0.012 * sin(zeit * 9.0), loeffel.y); _loeffel.rotation = Vector3(0, 0, (ei.x - loeffel.x) * -0.5)
	if abschluss(dt, 0.9): _ei.position = Vector3(loeffel.x, 0.675, loeffel.y); return
	if _pause > 0.0: ei = loeffel; _ei.position = Vector3(ei.x, 0.675, ei.y); return
	_t += dt; _stoss -= dt
	if _stoss <= 0.0: _stoss = zufall.randf_range(0.8, 1.5); v += Vector2.from_angle(zufall.randf() * TAU) * 0.10 / leicht; klang.emit("rustle", 1.3)
	var ab: Vector2 = ei - loeffel; v += ab * 4.2 / leicht * dt; v *= 1.0 - 0.6 * dt; ei += v * dt; _ei.position = Vector3(ei.x, 0.675, ei.y); _ei.rotation = Vector3(ei.y, 0, -ei.x) * 9.0
	_wort = "Hinterher!" if ab.length() > RAND * 0.55 else "Schön ruhig"
	if (ei - loeffel).length() > RAND or absf(ei.x) > 0.75 or absf(ei.y) > 0.55:
		_gefallen += 1; _wort = "Platsch, Rührei!"; klang.emit("chop", 0.8); platzen(_spritz, Vector3(ei.x, 0.1, ei.y + 0.1)); _ei.visible = false; loeffel = loeffel.limit_length(0.5); _legen()
	if _t >= STUFE:
		_t = 0.0; nr += 1; _punkte += maxf(0.0, 1.0 - 0.5 * _gefallen); klang.emit("anvil", 1.4 if _gefallen == 0 else 0.8); _gefallen = 0
		if nr >= anzahl: _schluss = 0.0; _wort = "Im Ziel!"

func zug() -> Array:
	if _pause > 0.0: return [Vector2.ZERO, false]
	var r: Vector2 = ((ei * 2.4 + v * 3.6) / 4.2 * leicht).limit_length(RAND * 0.7); var s: Vector2 = ei + r; return [Vector2(s.x / 0.55, -s.y / 0.34), false]
