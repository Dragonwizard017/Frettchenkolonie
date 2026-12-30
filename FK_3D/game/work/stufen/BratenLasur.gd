extends Fassung
## Braten ab Stufe 4: Der Dampfspieß dreht von selbst. Du bepinselst den Braten mit Honig, bevor eine Stelle trocken wird.

const N: int = 6
const B: float = 0.19
var glanz: Array = []
var _heiss: Array = []
var _naechste: float = 2.5
var gut_t: float = 0.0
var _stuecke: Array = []
var _spiess: Node3D = null
var _pinsel: Node3D = null
var _flamme: CPUParticles3D = null
var _honig: CPUParticles3D = null
var _wo: int = 2
var _laut: float = 0.0
var _zuviel: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, -0.12, 0.0)

func titel() -> String: return "Honigbraten bepinseln"
func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Pinsel über den Braten führen. Matte Stellen zuerst. Wo es schon glänzt, tropft der Honig"
func meldung() -> String: return "%s   Glanz %d %%" % [_wort, roundi(100.0 * gut_t / maxf(0.1, zeit))]
func verlauf() -> float: return clampf(zeit / dauer, 0.0, 1.0)
func guete() -> float: return clampf((gut_t / maxf(3.0, zeit) - 0.34 - 0.05 * _zuviel) / 0.52, 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 12.0, "v": 5.0, "s": [
	["s", "Die Dampfmaschine dreht den Spieß. Der Honig glänzt, trocknet aber in der Hitze."],
	["m", "Nach links und rechts: Pinsel dort, wo der Braten matt und dunkel wird. Wo er schon glänzt, tropft der Honig nur ins Feuer."]]}

func aufbauen() -> void:
	dauer = 26.0 * lerpf(1.0, kurz, 0.8); _wort = "Schön glänzend halten"; _spiess = Node3D.new(); add_child(_spiess); walze(0.018, 2.3, Color("8f9499"), Vector3.ZERO, _spiess).rotation.z = PI * 0.5
	for i in N:
		var r: float = [0.15, 0.205, 0.225, 0.225, 0.205, 0.15][i]; var k: MeshInstance3D = kugel(r, Color("b5682c"), Vector3((i - 2.5) * B, 0, 0), _spiess); k.scale = Vector3(1.0, 1.0, 1.0); _stuecke.append(k); glanz.append(zufall.randf_range(0.55, 0.9)); _heiss.append(0.0)
	for x in [-0.63, 0.63]: kugel(0.06, Color("f7ebcb"), Vector3(x, 0.03, 0), _spiess)
	var z: Node3D = teil("Radkurbel"); z.position = Vector3(1.08, 0, 0); z.rotation.y = PI * 0.5; z.reparent(_spiess)
	_pinsel = teil("Bratenpinsel"); _pinsel.scale = Vector3.ONE * 1.2; _flamme = funken(Color("ff9a3c"), Vector3(0, -0.62, 0), 40, 0.05); _flamme.gravity = Vector3(0, 1.6, 0); _flamme.spread = 18.0; _honig = funken(Color("ffc04a"), Vector3.ZERO, 22, 0.016); _honig.emitting = true

func schritt(dt: float) -> void:
	_wo = feld(N); _naechste -= dt; _spiess.rotation.x += dt * 1.5; _laut -= dt
	if _laut <= 0.0: _laut = 1.0; klang.emit("bubble", 0.7)
	if _naechste <= 0.0: _naechste = zufall.randf_range(2.6, 3.8); var h: int = zufall.randi_range(0, N - 1); _heiss[h] = 2.0; _flamme.position.x = (h - 2.5) * B; _wort = "Stichflamme!"; klang.emit("rustle", 0.6)
	var x: float = (_wo - 2.5) * B; _pinsel.position = _pinsel.position.lerp(Vector3(x + 0.03 * sin(zeit * 11.0), 0.17, 0.10), minf(1.0, dt * 15.0)); _pinsel.rotation = Vector3(0.45, 0, 0.18 * sin(zeit * 11.0)); _honig.position = _pinsel.position; var an: bool = absf(_pinsel.position.x - x) < 0.07; var g: int = 0; var heiss: bool = false
	for i in N:
		_heiss[i] = maxf(0.0, float(_heiss[i]) - dt); heiss = heiss or float(_heiss[i]) > 0.0
		glanz[i] = clampf(float(glanz[i]) - dt * 0.150 / leicht * (2.8 if float(_heiss[i]) > 0.0 else 1.0) + (dt * 1.9 if an and i == _wo else 0.0), 0.0, 1.0)
		if float(glanz[i]) > 0.25: g += 1
		var m: StandardMaterial3D = (_stuecke[i] as MeshInstance3D).material_override; m.albedo_color = Color("4a3026").lerp(Color("b4581c"), smoothstep(0.0, 0.7, float(glanz[i]))); m.roughness = lerpf(0.95, 0.18, float(glanz[i]))
	_flamme.emitting = heiss; gut_t += dt * float(g) / N
	if an and float(glanz[_wo]) >= 0.999: _zuviel += dt; _wort = "Der Honig tropft ins Feuer!"
	elif not heiss: _wort = "Alles glänzt!" if g == N else "Da wird es trocken"

func zug() -> Array:
	var i: int = 0; var min_: float = 9.0
	for k in N:
		var w: float = float(glanz[k]) - (0.15 if float(_heiss[k]) > 0.0 else 0.0) - (0.0 if k != _wo or float(glanz[k]) > 0.88 else 0.45)
		if w < min_: min_ = w; i = k
	return [Vector2(feld_x(i, N), 0), false]
