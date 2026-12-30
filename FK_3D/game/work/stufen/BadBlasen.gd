extends Fassung
## Badehaus ab Stufe 4: Riesenseifenblasen. Erst kräftig pusten, dann immer sanfter. Wird die Blase rot, platzt sie gleich.

var groesse: float = 0.0
var spannung: float = 0.0
var _blase: MeshInstance3D = null
var _platz: CPUParticles3D = null
var _luft: CPUParticles3D = null
var _fliegt: Array = []
var _gast: Node3D = null
var _zeiger: MeshInstance3D = null
var _laut: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.72, 0.0); feld_kamera = Vector3(0.0, 1.30, 1.95)

func titel() -> String: return "Riesenseifenblasen"
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: stärker oder sanfter pusten. Je größer die Blase, desto sanfter! Rot heißt: gleich platzt sie"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": false, "t": 12.0, "s": [
	["m", "Nach oben: kräftig pusten. Nach unten: ganz sanft."],
	["s", "Je größer die Blase wird, desto empfindlicher ist sie."],
	["m", "Färbt sie sich rot, schnell sanfter pusten!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(7, 2); _wort = "Tief Luft holen"; blick(Vector3(0.0, 1.16, 2.15), Vector3(0.0, 0.80, 0.0))
	var w: Node3D = teil("Wanne"); w.scale = Vector3.ONE * 0.85; walze(0.45, 0.02, Color("d8eff8"), Vector3(0, 0.33, 0))
	for i in 9: kugel(0.06 + 0.02 * (i % 3), Color("f3f8fa"), Vector3(0.32 * cos(i * 0.7), 0.35, 0.32 * sin(i * 0.7)))
	_gast = helfer(Vector3(-0.80, 0.0, 0.05), -1.2, "Idle", 90210); walze(0.012, 0.30, Color("c49a62"), Vector3(-0.42, 0.66, 0.06)).rotation.z = 0.6; var r: MeshInstance3D = ring(0.075, 0.010, Color("d9b25a"), Vector3(-0.33, 0.80, 0.06)); r.rotation.z = PI * 0.5
	var m := SphereMesh.new(); m.radius = 1.0; m.height = 2.0; m.radial_segments = 28; m.rings = 14; _blase = form(m, stoff(Color(0.75, 0.92, 1.0, 0.45), 0.0, true), Vector3.ZERO)
	_platz = splitter(Color("dff4ff"), Vector3.ZERO, 40, 0.02); _luft = funken(Color("ffffff"), Vector3(-0.45, 0.80, 0.06), 14, 0.012); _luft.direction = Vector3.RIGHT; _luft.spread = 10.0; _luft.gravity = Vector3.ZERO; _luft.emitting = true
	quader(Vector3(0.10, 0.70, 0.02), Color("6b4a35"), Vector3(0.86, 0.62, 0.0)); quader(Vector3(0.06, 0.66, 0.024), Color("dff0f5"), Vector3(0.86, 0.62, 0.0)); _zeiger = quader(Vector3(0.12, 0.022, 0.03), Color("e2483a"), Vector3.ZERO, null, 0.4)

static func grenze(s: float) -> float: return lerpf(1.1, 0.2, s)

func schritt(dt: float) -> void:
	_pause -= dt; _laut -= dt; var p: float = (zeiger.y + 1.0) * 0.5; _zeiger.position = Vector3(0.86, 0.31 + 0.62 * p, 0.012); _luft.initial_velocity_min = 0.2 + p; _luft.initial_velocity_max = 0.3 + 1.6 * p; _luft.emitting = p > 0.12
	for b in _fliegt.duplicate():
		b[1] += dt; (b[0] as Node3D).position += Vector3(0.10 * sin(b[1] * 2.0 + b[2]), 0.32, -0.10) * dt
		if b[1] > 2.6: _fliegt.erase(b); (b[0] as Node).queue_free()
	_blase.visible = _pause <= 0.0 and _schluss < 0.0
	if abschluss(dt, 1.1): return
	if _pause > 0.0: return
	groesse += (0.55 * p if p > 0.12 else -0.10) * dt; groesse = maxf(0.0, groesse); var zuviel: float = p - grenze(groesse) * lerpf(1.0, 1.15, leicht - 1.0)
	spannung = clampf(spannung + (zuviel * 6.0 if zuviel > 0.0 else -0.9) * dt, 0.0, 1.0); var r: float = 0.05 + 0.27 * groesse; var z: float = 0.06 * spannung * sin(zeit * 32.0)
	_blase.scale = Vector3(r * (1.0 + z), r * (1.0 - z), r); _blase.position = Vector3(-0.31 + r * 0.95, 0.80, 0.06); (_blase.material_override as StandardMaterial3D).albedo_color = Color(0.72, 0.92, 1.0, 0.45).lerp(Color(1.0, 0.35, 0.28, 0.65), spannung)
	_wort = "Vorsicht, sanfter!" if spannung > 0.45 else ("Nur noch ein Hauch" if groesse > 0.75 else "Pusten!")
	if _laut <= 0.0 and p > 0.3: _laut = 0.35; klang.emit("wind", 1.5 + p * 0.5)
	if spannung >= 1.0: platzen(_platz, _blase.position); klang.emit("bubble", 2.0); _wort = "Plopp! Zu fest"; _naechste(0.0)
	elif groesse >= 1.0:
		klang.emit("bubble", 0.7); _wort = "Riesig! Da fliegt sie"; var f: MeshInstance3D = _blase.duplicate() as MeshInstance3D; add_child(f); f.material_override = stoff(Color([Color("bfe6ff"), Color("ffd0ec"), Color("d6ffd8")][nr % 3], 0.5), 0.0, true); _fliegt.append([f, 0.0, nr * 1.3]); _naechste(1.0)

func _naechste(q: float) -> void:
	nr += 1; _punkte += q; groesse = 0.0; spannung = 0.0; _pause = 0.45
	if nr >= anzahl: _schluss = 0.0; _wort = "Das ganze Bad schaut nach oben!"

func zug() -> Array: return [Vector2(0, clampf(grenze(groesse) * 0.97, 0.0, 1.0) * 2.0 - 1.0), false]
