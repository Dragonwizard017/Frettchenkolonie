extends "res://game/work/stufen/BeerenWeiche.gd"
## Beeren ab Stufe 3: Die Weiche bleibt, aber jetzt kommen Elstern. Wer sie rechtzeitig nass spritzt, behält seine Beeren.

const FLUG: float = 3.0
var vogel: Dictionary = {}                      # {n, fl, t, seite, flucht}
var _gesamt: int = 1
var _bald: float = 3.5
var _strahl: CPUParticles3D = null
var _duese: Node3D = null

func titel() -> String: return "Diebische Elstern"
func hilfe() -> String: return "Maus oder Pfeiltasten: Weiche stellen, Rot links, Blau rechts, Grün Mitte. [E]: Wasser spritzen, wenn eine Elster über dem Korb ist"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 17.0, "v": 9.0, "s": [
	["m", "Die Weiche kennst du: links für Rot, rechts für Blau, Mitte für Grün."],
	["s", "Neu: Elstern lieben Beeren. Sie kreisen heran und wollen aus einem Korb naschen. Der Ring wird grün, wenn sie nah genug sind."],
	["e", "[E] drücken: Ein Schwall Wasser, und sie dreht ab."]]}
func guete() -> float: return clampf(_punkte / maxf(1.0, _gesamt), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); _wort = "Behalt den Himmel im Auge"; _gesamt = anzahl
	_duese = Node3D.new(); _duese.position = Vector3(0, 0.10, 0.42); add_child(_duese); walze(0.040, 0.20, Color("d9b25a"), Vector3(0, 0.05, 0), _duese, 0.0, 0.024); walze(0.07, 0.05, Color("b8794a"), Vector3(0, -0.06, 0), _duese)
	_strahl = splitter(Color("9fdcf5"), Vector3.ZERO, 40, 0.026); _strahl.spread = 9.0; _strahl.initial_velocity_min = 2.2; _strahl.initial_velocity_max = 3.0; _strahl.lifetime = 0.45
	_ring = ring(0.13, 0.012, Color("ffc15e"), Vector3.ZERO); _ring.rotation.x = PI * 0.5; _ring.visible = false

var _ring: MeshInstance3D = null

func _ort() -> Vector3:
	var q: float = vogel["t"]; var s: float = vogel["seite"]
	return Vector3(s * lerpf(1.15, 0.46, q) - s * 0.20 * sin(q * PI * 2.0), lerpf(0.95, 0.30, q * q) + 0.07 * sin(q * 14.0), 0.10)
func nah() -> bool: return not vogel.is_empty() and float(vogel["flucht"]) < 0.0 and float(vogel["t"]) > 0.50

func schritt(dt: float) -> void:
	super.schritt(dt); _pause -= dt; _bald -= dt
	if vogel.is_empty() and _bald <= 0.0 and _los < anzahl - 2: _kommt()
	if not vogel.is_empty(): _fliegen(dt)
	_ring.visible = not vogel.is_empty() and float(vogel["flucht"]) < 0.0
	if _ring.visible: _ring.position = _ort() + Vector3(0, 0, 0.06); farbe(_ring, Color("7ddc7a") if nah() else Color("ffc15e"))
	if gedrueckt and _pause <= 0.0: _spritzen()

func _kommt() -> void:
	var n: Node3D = teil("Elster"); n.scale = Vector3.ONE * 1.25; var fl: Array = []; _gesamt += 1
	for s in [-1, 1]:
		var w: Node3D = teil("Fluegel", n); w.position = Vector3(s * 0.045, 0.03, 0); w.scale = Vector3(s, 1, 1); fl.append(w)
	vogel = {"n": n, "fl": fl, "t": 0.0, "seite": 1.0 if zufall.randf() < 0.5 else -1.0, "flucht": -1.0}

func _fliegen(dt: float) -> void:
	var n: Node3D = vogel["n"]; var s: float = vogel["seite"]
	for i in 2: ((vogel["fl"] as Array)[i] as Node3D).rotation.z = (0.75 if i == 1 else -0.75) * sin(zeit * 22.0)
	if float(vogel["flucht"]) >= 0.0:
		vogel["flucht"] = float(vogel["flucht"]) + dt; n.position += Vector3(s * 1.2, 0.8, -0.2) * dt; n.rotation.y = 1.4 * s
		if float(vogel["flucht"]) > 0.9: n.queue_free(); vogel = {}; _bald = zufall.randf_range(1.2, 2.6)
		return
	vogel["t"] = minf(1.0, float(vogel["t"]) + dt / (FLUG * leicht)); n.position = _ort(); n.rotation.y = -s * 1.1 * (1.0 - float(vogel["t"]))
	if float(vogel["t"]) >= 1.0: vogel["flucht"] = 0.0; strafe(0.6); _wort = "Stibitzt! Eine Beere ist weg"; klang.emit("pick", 1.6); kugel(0.040, Color(FARBEN[0 if s < 0.0 else 2]), Vector3(0, -0.10, 0.04), n)

func _spritzen() -> void:
	_pause = 0.35; klang.emit("splash", 1.6); var hin: Vector3 = _ort() if not vogel.is_empty() else Vector3(0, 0.9, 0.0); var r: Vector3 = (hin - _duese.position).normalized()
	_duese.basis = Basis(Quaternion(Vector3.UP, r)); _strahl.direction = r; platzen(_strahl, _duese.position + r * 0.15)
	if nah(): vogel["flucht"] = 0.0; _punkte += 1.0; _wort = "Pitschnass! Die kommt nicht wieder"; klang.emit("rustle", 1.8)
	else: strafe(0.25); _wort = "Noch zu weit weg" if not vogel.is_empty() else "Da ist keine Elster"

func zug() -> Array: return [super.zug()[0], nah() and _pause <= 0.0 and float(vogel["t"]) > 0.56]
