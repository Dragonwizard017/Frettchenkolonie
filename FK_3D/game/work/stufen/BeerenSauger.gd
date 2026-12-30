extends Fassung
## Beeren ab Stufe 4: Der Dampfsauger holt die Beeren direkt vom Strauch. Das Rohr über reife Beeren halten, dann flutschen sie hinein. Unreife verstopfen es.

const S: int = 4
const Z: int = 3
const REIFEN: float = 2.1
const GUT: float = 2.4
const FARBE: Array = [Color("e2382c"), Color("3f5fc4")]
var beeren: Array = []                          # je Platz {alter, n} oder {}
var _los: int = 0
var _naechste: float = 0.2
var _sog: float = 0.0
var _zu: float = 0.0
var _alt: int = -1
var _duese: Node3D = null
var _schlauch: Array = []
var _glas: Node3D = null
var _drin: int = 0
var _staub: CPUParticles3D = null
var _laut: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, 0.52, 0.0)

func titel() -> String: return "Der Beerensauger"
func felder() -> Vector2i: return Vector2i(S, Z)
func hilfe() -> String: return "Maus oder Pfeiltasten: Saugrohr über die reifen roten Beeren halten. Grüne verstopfen das Rohr"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 13.0, "v": 8.0, "s": [
	["s", "Neu: Ein Dampfsauger pflückt für euch. Am Strauch wachsen Beeren. Erst sind sie grün, dann werden sie rot und leuchten."],
	["m", "In alle Richtungen: Halt das Rohr auf eine rote Beere. Schwupp, ist sie drin. Grüne nicht!"]]}

func ort(i: int) -> Vector3: return Vector3((i % S - 1.5) * 0.31, 0.24 + 0.27 * float(i / S), -0.08 + 0.03 * ((i * 5) % 3))
func wahl() -> int: return clampi(roundi((zeiger.y * 0.5 + 0.5) * (Z - 1)), 0, Z - 1) * S + feld(S)
func zeiger_fuer(i: int) -> Vector2: return Vector2(feld_x(i % S, S), feld_x(i / S, Z))

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(22, 5); _wort = "Sauger läuft"
	for i in 6:                                                          # Strauch aus drei Reihen Zweigen
		var z: Node3D = teil("Zweig"); z.position = Vector3(0.06 * (i % 2) - 0.03, 0.17 + 0.27 * float(i / 2) + 0.12 * (i % 2), -0.20 - 0.10 * (i % 2)); z.scale = Vector3(1.05, 1.15, 0.9)
	quader(Vector3(1.36, 0.10, 0.34), Color("8a5a38"), Vector3(0, 0.02, -0.24))
	_duese = Node3D.new(); add_child(_duese); var t: MeshInstance3D = walze(0.075, 0.13, Color("d9b25a"), Vector3(0, 0, 0.02), _duese, 0.0, 0.040); t.rotation.x = PI * 0.5
	for i in 9: _schlauch.append(walze(0.038, 1.0, Color("7f8a93") if i % 2 else Color("8f9aa3"), Vector3.ZERO))
	_glas = Node3D.new(); _glas.position = Vector3(0.80, 0.0, 0.22); add_child(_glas); var g := CylinderMesh.new(); g.top_radius = 0.13; g.bottom_radius = 0.13; g.height = 0.42; form(g, stoff(Color(0.85, 0.96, 0.97, 0.28), 0.0, true), Vector3(0, 0.22, 0), _glas)
	walze(0.14, 0.03, Color("d9b25a"), Vector3(0, 0.015, 0), _glas); walze(0.14, 0.04, Color("d9b25a"), Vector3(0, 0.44, 0), _glas)
	_staub = funken(Color("dff0d0"), Vector3.ZERO, 18, 0.012); _staub.emitting = true
	for i in S * Z: beeren.append({})

func schritt(dt: float) -> void:
	_naechste -= dt; _zu -= dt; _laut -= dt; var w: int = wahl(); var z: Vector3 = ort(w) + Vector3(0, 0, 0.13)
	if _laut <= 0.0: _laut = 1.5; klang.emit("wind", 1.5)
	_duese.position = _duese.position.lerp(z, minf(1.0, dt * 16.0)); _duese.rotation = Vector3(0.0, 0.0, (0.25 * sin(zeit * 40.0)) if _zu > 0.0 else 0.0); _staub.position = _duese.position; _staub.emitting = _zu <= 0.0
	var a: Vector3 = _duese.position + Vector3(0, 0, 0.09); var c: Vector3 = _glas.position + Vector3(0, 0.46, 0); var m1: Vector3 = a + Vector3(0.10, 0.02, 0.26); var m2: Vector3 = c + Vector3(0, 0.34, 0.05); var vor: Vector3 = a
	for i in 9:
		var p: Vector3 = a.bezier_interpolate(m1, m2, c, (i + 1) / 9.0); var n: Node3D = _schlauch[i]; n.position = (vor + p) * 0.5; n.basis = Basis(Quaternion(Vector3.UP, (p - vor).normalized())).scaled_local(Vector3(1, vor.distance_to(p) * 1.12, 1)); vor = p
	if _los < anzahl and _naechste <= 0.0:
		var i: int = zufall.randi_range(0, S * Z - 1)
		if (beeren[i] as Dictionary).is_empty() and i != w:
			_naechste = lerpf(1.05, 0.80, float(_los) / anzahl); _los += 1; var n: MeshInstance3D = kugel(0.050, Color("b9d94a"), ort(i) + Vector3(0, 0, 0.05), null, 0.05); beeren[i] = {"alter": 0.0, "n": n, "farbe": _farbe()}
	for i in S * Z:
		var b: Dictionary = beeren[i]
		if b.is_empty(): continue
		b["alter"] = float(b["alter"]) + dt; var t: float = b["alter"]; var n: MeshInstance3D = b["n"]; var reif: bool = t > REIFEN
		n.scale = Vector3.ONE * (lerpf(0.35, 1.0, minf(1.0, t / REIFEN)) * (1.0 + (0.08 * sin(zeit * 9.0) if reif else 0.0))); farbe(n, Color("b9d94a").lerp(FARBE[b["farbe"]], smoothstep(REIFEN - 0.35, REIFEN, t)), 0.5 if reif else 0.05)
		if t > REIFEN + GUT * leicht: _wort = "Die ist heruntergefallen"; wegwerfen(n, n.position + Vector3(0, -0.5, 0.2), 0.05, 0.4); beeren[i] = {}; nr += 1
	if w != _alt: _alt = w; _sog = 0.0
	if _duese.position.distance_to(z) < 0.07 and _zu <= 0.0 and not (beeren[w] as Dictionary).is_empty():
		_sog += dt
		if _sog > 0.20: _schlucken(w)
	if nr >= anzahl: fertig = true

func _farbe() -> int: return 0                   # die Stufe 5 mischt Blau dazu
## Eine reife Beere kommt im Glas an
func _einfuellen(n: Node3D, _b: Dictionary) -> void:
	_punkte += 1.0; _wort = "Schwupp!"; klang.emit("bubble", 1.7); _ins_glas(n, _glas)
func _ins_glas(n: Node3D, g: Node3D) -> void:
	_drin += 1; n.reparent(g); n.scale = Vector3.ONE * 0.75; n.position = Vector3(0, 0.42, 0); werfen(n, Vector3(0.065 * cos(_drin * 2.4), 0.05 + 0.055 * float(_drin / 5), 0.065 * sin(_drin * 2.4)), 0.0, 0.3)

func _schlucken(w: int) -> void:
	_sog = 0.0; var b: Dictionary = beeren[w]; var n: MeshInstance3D = b["n"]; beeren[w] = {}; nr += 1
	if float(b["alter"]) >= REIFEN: _einfuellen(n, b)
	else: strafe(0.35); _zu = 0.7; _wort = "Pfropf! Die war noch grün"; klang.emit("rustle", 0.6); wegwerfen(n, n.position + Vector3(0, -0.4, 0.4), 0.2, 0.5)

func zug() -> Array:
	var best: int = -1
	for i in S * Z:
		if not (beeren[i] as Dictionary).is_empty() and float(beeren[i]["alter"]) > REIFEN + 0.05 and (best < 0 or float(beeren[i]["alter"]) > float(beeren[best]["alter"])): best = i
	if best >= 0: return [zeiger_fuer(best), false]
	for i in S * Z:                                                      # nichts reif: auf einem leeren Platz warten
		if (beeren[i] as Dictionary).is_empty() and i / S == 1: return [zeiger_fuer(i), false]
	return [zeiger, false]
