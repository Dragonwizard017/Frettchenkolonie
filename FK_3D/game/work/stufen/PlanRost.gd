extends "res://game/work/PlanGame.gd"
## Pläne ab Stufe 3: Derselbe Rohrplan, aber manche Rohre sind festgerostet. Man muss den Weg um sie herum finden.
## PlanTurm (5) baut darauf auf.

var rostig: Array = []                           # Felder, die sich nicht drehen lassen
var _nieten: Array = []

func titel() -> String: return "Rostige Rohre"
func hilfe() -> String: return "Maus oder Pfeiltasten: Feld wählen, [E]: drehen. Rohre mit Nieten sitzen fest, führ das Wasser passend daran vorbei"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 4, "t": 16.0, "s": [
	["s", "Wie bisher: Das Wasser soll vom Tank links zum Brunnen rechts."],
	["m", "Neu: Rohre mit roten Nieten sind festgerostet. Manche davon liegen schon richtig, andere sind nur im Weg."],
	["e", "[E] dreht alle anderen Rohre."]]}

func _neuer_plan() -> void:
	super._neuer_plan(); rostig = []
	for n in _nieten: (n as Node).queue_free()
	_nieten = []; var frei: Array = range(B * H).filter(func(i): return not loesung.has(i)); var weg_: Array = loesung.keys()
	for k in mini(3, frei.size()): rostig.append(frei.pop_at(zufall.randi_range(0, frei.size() - 1)))
	for k in 2:                                                          # zwei auf dem Weg liegen schon richtig, das hilft beim Suchen
		var i: int = weg_.pop_at(zufall.randi_range(0, weg_.size() - 1)); dreh[i] = (loesung[i] as Array)[0]; rostig.append(i); (_platten[i] as Node3D).rotation.z = -PI * 0.5 * int(dreh[i])
	for i in rostig:
		for q in 4: _nieten.append(kugel(0.015, Color("b5482c"), _ort(i) + Vector3((0.5 - q % 2) * 0.21, (0.5 - q / 2) * 0.21, 0.045)))
	if _fliessen():                                                      # nie schon fertig
		for i in weg_:
			dreh[i] = (int(dreh[i]) + 1) % 4
			if not _fliessen(): break

func schritt(dt: float) -> void:
	if gedrueckt and _pause <= 0.0 and rostig.has(wahl) and not _strahl.emitting: gedrueckt = false; _pause = 0.12; _wort = "Festgerostet!"; klang.emit("pick", 0.6); huepfer(_platten[wahl], 1.06, 0.15)
	super.schritt(dt)
