class_name FerretAnimUtil
extends RefCounted
## Setzt die Loop-Modi der Frettchen-Animationen (v15.4).
##
## Das animierte ferret.glb (v15.2) wird von Godot mit Loop = AUS importiert
## (der Importer loopt nur Clips mit "loop"-Namensteil). Ohne diese Funktion
## spielt "Run" einmal (0.88 s) und das Frettchen erstarrt in Laufpose.
## Dauer-Clips loopen, Gesten (Tod, Streicheln, Freudensprung ...) bleiben einmalig.
## Die Animation-Ressourcen sind zwischen allen Instanzen geteilt -> einmal reicht,
## mehrfaches Aufrufen schadet nicht.

const LOOPING: PackedStringArray = [
	"Run", "Idle", "Carry", "Sleep", "Balance_Wobble", "Dance", "Look", "Groom", "Eat",
	"Chop", "Mine", "Hammer", "Forge", "Saw", "Stir", "Pick", "Hoe", "Mow", "Sow", "Shoot", "Water", "Plant", "Pump", "Shovel", "Read", "Sweep", "Stack", "Scout"]

static func ensure_loops(ap: AnimationPlayer) -> void:
	if ap == null: return
	# v16.25: Der Importer wirft Spuren weg, die nur die Ruhelage enthalten. "deterministic" setzt solche Knochen
	# beim Clip-Wechsel zurück, sonst bliebe z. B. der Rücken nach dem Hacken krumm.
	ap.deterministic = true
	for n in LOOPING:
		if ap.has_animation(n):
			var a: Animation = ap.get_animation(n)
			if a != null and a.loop_mode != Animation.LOOP_LINEAR:
				a.loop_mode = Animation.LOOP_LINEAR
