extends "res://game/work/StarsGame.gd"
## Observatorium auf Stufe 5: Sternbilder verbinden wie bisher, und zwischendurch zieht ein Komet vorbei.
## Zeiger auf den Kopf des Kometen und [E]: Foto! Die Bilder hängen neben der Karte.

var kometen: int = 0
var fotos: int = 0
var t: float = -1.0                              # 0..1 unterwegs, < 0 = keiner da
var _bis: float = 3.5
var _von: Vector2 = Vector2.ZERO
var _nach: Vector2 = Vector2.ZERO
var _kopf: MeshInstance3D = null
var _schweif: Array = []

func titel() -> String: return "Sternbilder und Kometen"
func hilfe() -> String: return "Sterne verbinden wie bisher. Zieht ein Komet vorbei: Zeiger auf seinen Kopf und [E], Foto!"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 5, "t": 16.0, "s": [
	["m", "Sterne ansteuern und verbinden wie bisher."],
	["s", "Neu: Ab und zu zieht ein Komet mit blauem Schweif durch das Fernrohr."],
	["e", "Zeiger auf seinen Kopf und [E]: Foto! Danach geht es mit dem Sternbild weiter."]]}
func guete() -> float: return clampf(0.78 * super.guete() + (0.22 * float(fotos) / maxf(1.0, kometen) if verbunden > 0 else 0.0), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); dauer = 39.0; _bis = 1.6 if vorfuehrung else 3.5; _kopf = kugel(0.032, Color("fff2b0"), Vector3.ZERO, null, 1.6)
	for i in 12: _schweif.append(kugel(0.026 - 0.0018 * i, Color("8fd8ff").lerp(Color("4c6fd0"), i / 12.0), Vector3.ZERO, null, 1.0))

func komet(q: float) -> Vector2: return _von.lerp(_nach, q) + (_nach - _von).orthogonal() * 0.12 * sin(q * PI)

func schritt(dt: float) -> void:
	if t < 0.0:
		_bis -= dt
		if _bis <= 0.0: var a: float = zufall.randf() * TAU; _von = Vector2.from_angle(a) * R * 0.95; _nach = Vector2.from_angle(a + PI + zufall.randf_range(-0.6, 0.6)) * R * 0.95; t = 0.0; kometen += 1; _wort = "Ein Komet!"; klang.emit("wind", 2.0)
	else:
		t += dt / (3.4 * lerpf(1.0, leicht, 0.5))
		if t >= 1.0: t = -1.0; _bis = zufall.randf_range(4.5, 6.5); _wort = "Der Komet ist weg"
	_kopf.visible = t >= 0.0
	if t >= 0.0: _kopf.position = _ort(komet(t), 0.07)
	for i in _schweif.size(): (_schweif[i] as Node3D).visible = t > (i + 1) * 0.018; (_schweif[i] as Node3D).position = _ort(komet(maxf(0.0, t - (i + 1) * 0.018)), 0.062)
	if gedrueckt and t >= 0.0 and komet(t).distance_to(_pos) < 0.10 * leicht: gedrueckt = false; _foto()
	super.schritt(dt)

func _foto() -> void:
	fotos += 1; t = -1.0; _bis = zufall.randf_range(4.5, 6.5); _wort = "Foto! Gestochen scharf"; klang.emit("pick", 2.0); klang.emit("anvil", 1.6); _glitzer.position = _kopf.position; _glitzer.restart()
	var n := Node3D.new(); add_child(n); n.position = _kopf.position; quader(Vector3(0.15, 0.115, 0.006), Color("fffaf0"), Vector3.ZERO, n); quader(Vector3(0.13, 0.095, 0.007), Color("1c2340"), Vector3(0, 0, 0.001), n); kugel(0.011, Color("fff2b0"), Vector3(-0.02, 0, 0.006), n, 1.0); quader(Vector3(0.045, 0.007, 0.003), Color("8fd8ff"), Vector3(0.012, 0.010, 0.005), n, 0.6).rotation.z = 0.4
	werfen(n, Vector3(0.70 + 0.16 * ((fotos - 1) % 3), -0.46 - 0.12 * ((fotos - 1) / 3), 0.05), 0.1, 0.5)

func zug() -> Array:
	if t > 0.10 and t < 0.92: return [(komet(minf(1.0, t + 0.02)) / R).limit_length(1.4), komet(t).distance_to(_pos) < 0.05]
	return []
