extends "res://game/work/BathGame.gd"
## Badehaus ab Stufe 4: Temperatur mischen wie bisher, und dazu wollen die Gäste Schaum. Mit [E] pumpt der Dampfspender Seife nach.
## Zu wenig ist langweilig, zu viel läuft über. BadRutsche (5) baut darauf auf.

const VON: float = 0.35
const BIS: float = 0.80
var schaum: float = 0.55
var schaum_gut: float = 0.0
var _sperre: float = 0.0
var _blasen: Array = []
var _anzeige: MeshInstance3D = null
var _luft: CPUParticles3D = null

func titel() -> String: return "Baden mit Schaum"
func hilfe() -> String: return "Hebel: Temperatur im grünen Feld halten. [E]: Seife nachpumpen, sodass der Schaumbalken links im grünen Feld bleibt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 15.0, "s": [
	["m", "Die Temperatur stellst du ein wie bisher."],
	["s", "Neu: Links zeigt ein Balken, wie viel Schaum da ist. Er fällt langsam zusammen."],
	["e", "[E]: Seife nachpumpen. Nur nicht zu viel, sonst läuft alles über!"]]}
func guete() -> float: return clampf(0.68 * super.guete() + 0.32 * clampf((schaum_gut / maxf(1.0, _zeit_gezaehlt) - 0.35) / 0.50, 0.0, 1.0), 0.0, 1.0) * clampf(super.guete() * 3.0, 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); quader(Vector3(0.12, 0.92, 0.03), Color("8a5a38"), Vector3(-0.86, 0.60, 0.0)); quader(Vector3(0.08, 0.86, 0.034), Color("f1e6cb"), Vector3(-0.86, 0.60, 0.0)); quader(Vector3(0.10, SKALA * (BIS - VON), 0.036), Color("8fd08a"), Vector3(-0.86, 0.17 + SKALA * (VON + BIS) * 0.5, 0.0)); _anzeige = quader(Vector3(0.045, 1.0, 0.04), Color("ffffff"), Vector3.ZERO, null, 0.15)
	for i in 26: var a: float = i * 2.4; var r: float = 0.09 + 0.40 * sqrt((i + 0.5) / 26.0); _blasen.append(kugel(0.055 + 0.022 * (i % 3), Color("f4f8fb"), Vector3(cos(a) * r, 0.39, sin(a) * r)))
	walze(0.055, 0.22, Color("c98a3f"), Vector3(-0.52, 0.80, -0.42)); walze(0.018, 0.14, Color("8f9aa3"), Vector3(-0.46, 0.68, -0.36)).rotation.z = 0.7; _luft = splitter(Color("ffffff"), Vector3(-0.38, 0.62, -0.28), 16, 0.030)

func schritt(dt: float) -> void:
	super.schritt(dt); _sperre -= dt; schaum = maxf(0.0, schaum - dt * 0.095 / lerpf(1.0, leicht, 0.5)); var gut: bool = schaum >= VON and schaum <= BIS
	if zeit > 1.5 and gut: schaum_gut += dt
	if gedrueckt and _sperre <= 0.0: _sperre = 0.18; schaum = minf(1.0, schaum + 0.17); klang.emit("bubble", 1.5); platzen(_luft, _luft.position)
	if not gut: _wort = "Mehr Schaum bitte! [E]" if schaum < VON else "Der Schaum läuft über!"
	_anzeige.scale.y = maxf(0.02, schaum * SKALA); _anzeige.position = Vector3(-0.86, 0.17 + schaum * SKALA * 0.5, 0.004); toenen(_anzeige, Color("4c8fd0") if gut else Color("e07a4a"))
	for i in _blasen.size(): var b: Node3D = _blasen[i]; b.scale = b.scale.lerp(Vector3.ONE * clampf(schaum * 1.7 - 0.7 * i / 26.0, 0.01, 1.15), minf(1.0, dt * 6.0)); b.position.y = 0.385 + 0.03 * schaum + 0.006 * sin(zeit * 2.5 + i)

func zug() -> Array: return [Vector2(clampf((wunsch + (wunsch - warm) * 1.5) * 2.0 - 1.0, -1, 1), 0), schaum < 0.47 and _sperre <= 0.0]
