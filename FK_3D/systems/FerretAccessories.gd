## FerretAccessories.gd
## Feature (v11.9, Legendäre Frettchen - Accessoires). Reine Datenülle nach
## demselben Muster wie FerretTraits.gd: const-Dictionary + statische
## Hilfsfunktionen, kein Autoload nötig (kein Laufzeit-Zustand).
##
## 10 Accessoires (siehe assets/accessories/*.glb, generiert per trimesh -
## Details siehe General.md) verteilt auf 4 Slots (HEAD/NECK/FACE/BACK).
## "Kombinierbar" heisst hier: pro Slot maximal EIN Accessoire (sonst würden
## sich z.B. zwei Kopfbedeckungen visuell überlagern), aber die Slots werden
## unabhängig voneinander gewürfelt - ein legendäres Frettchen kann also
## z.B. gleichzeitig Krone (HEAD) + Schal (NECK) + Monokel (FACE) + Umhang
## (BACK) tragen. Siehe pick_random_set() für die Zusammenstellung.
extends RefCounted
class_name FerretAccessories

const SLOTS: Array = ["HEAD", "NECK", "FACE", "BACK"]

## v16.25: Die Modelle sind direkt am Frettchen gebaut (tools/gen_accessoires.py, gleicher Nullpunkt wie ferret.glb),
## Versätze und Skalierungen gibt es nicht mehr. FerretLook hängt sie an den Kopf- oder Rumpfknochen.
const ACCESSORIES: Dictionary = {
	"CROWN":      {"name": "Krone",        "slot": "HEAD", "glb": "res://assets/accessories/crown.glb"},
	"TOP_HAT":    {"name": "Zylinder",     "slot": "HEAD", "glb": "res://assets/accessories/top_hat.glb"},
	"WIZARD_HAT": {"name": "Zauberhut",    "slot": "HEAD", "glb": "res://assets/accessories/wizard_hat.glb"},
	"BANDANA":    {"name": "Bandana",      "slot": "HEAD", "glb": "res://assets/accessories/bandana.glb"},
	"BOWTIE":     {"name": "Fliege",       "slot": "NECK", "glb": "res://assets/accessories/bowtie.glb"},
	"SCARF":      {"name": "Schal",        "slot": "NECK", "glb": "res://assets/accessories/scarf.glb"},
	"MEDAL":      {"name": "Medaille",     "slot": "NECK", "glb": "res://assets/accessories/medal.glb"},
	"MONOCLE":    {"name": "Monokel",      "slot": "FACE", "glb": "res://assets/accessories/monocle.glb"},
	"EYEPATCH":   {"name": "Augenklappe",  "slot": "FACE", "glb": "res://assets/accessories/eyepatch.glb"},
	"CAPE":       {"name": "Umhang",       "slot": "BACK", "glb": "res://assets/accessories/cape.glb"},
}

## Würfelt pro Slot unabhängig (70% Chance auf ein Accessoire in diesem
## Slot, davon gleichverteilt eines der Slot-Optionen) - liefert ein
## individuelles Set (Array von Accessoire-IDs) für ein neu legendär
## gewordenes Frettchen. Mindestens 1 Accessoire garantiert, damit kein
## legendäres Frettchen komplett "leer" bleibt.
static func pick_random_set() -> Array:
	var by_slot: Dictionary = {}
	for aid in ACCESSORIES:
		var slot: String = str((ACCESSORIES[aid] as Dictionary).get("slot", ""))
		if not by_slot.has(slot): by_slot[slot] = []
		(by_slot[slot] as Array).append(aid)

	var result: Array = []
	for slot in SLOTS:
		if randf() < 0.7:
			var options: Array = by_slot.get(slot, [])
			if not options.is_empty():
				result.append(options[randi() % options.size()])

	if result.is_empty():
		var all_slots: Array = SLOTS.duplicate()
		all_slots.shuffle()
		var fallback: Array = by_slot.get(all_slots[0], [])
		if not fallback.is_empty(): result.append(fallback[randi() % fallback.size()])
	return result

static func get_accessory(aid: String) -> Dictionary:
	return ACCESSORIES.get(aid, {})
