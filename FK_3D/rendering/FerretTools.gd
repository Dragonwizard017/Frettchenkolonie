class_name FerretTools
extends RefCounted
## Werkzeug, Arbeitsplatz und getragene Ware der Frettchen (v16.25).
##
## Die Netze liegen in ferret_werkzeug.glb, die Bewegungen in ferret.glb, beides baut tools/gen_bewegungen.py.
## "hand" hängt am Knochen "Werkzeug", den die Bewegung selbst führt. "platz" steht fest vor dem Frettchen am Boden.

const SZENE: PackedScene = preload("res://assets/ferret_werkzeug.glb")
const MASS: float = 1.0 / 2.2                   # Werkzeuge sind in Metern gebaut, das Frettchen wird 2.2-fach gezeigt
const CLIPS: Dictionary = {
	"Chop": {"hand": "Axt"}, "Mine": {"hand": "Spitzhacke"},
	"Hammer": {"hand": "Hammer"}, "Forge": {"hand": "Schmiedehammer", "platz": "Platz_Amboss"},
	"Saw": {"hand": "Saege", "platz": "Platz_Saegebock"}, "Stir": {"hand": "Loeffel", "platz": "Platz_Topf"},
	"Pick": {"hand": "Beere", "platz": "Platz_Korb"}, "Hoe": {"hand": "Hacke", "platz": "Platz_Beet"},
	"Mow": {"hand": "Sense"}, "Sow": {"hand": "Saatkorb"}, "Shoot": {"hand": "Bogen"},
	"Water": {"hand": "Kanne", "platz": "Platz_Beet"}, "Plant": {"platz": "Platz_Setzling"},
	"Pump": {"hand": "Schwengel", "platz": "Platz_Pumpe"}, "Shovel": {"hand": "Schaufel", "platz": "Platz_Haufen"},
	"Read": {"hand": "Buch"}, "Sweep": {"hand": "Besen"}, "Stack": {"hand": "Kiste", "platz": "Platz_Kaesten"},
	"Scout": {"hand": "Fernrohr"}, "Eat": {"hand": "Beere"}, "Carry": {"hand": "Last_Buendel"}}
## Ware -> gefüllter Korb (oder Eimer), den das Frettchen am Henkel im Maul trägt
const LASTEN: Dictionary = {
	"WOOD": "Last_Holz", "PLANKS": "Last_Bretter", "STONE": "Last_Stein", "DIRT": "Last_Stein", "IRON": "Last_Erz", "COAL": "Last_Kohle",
	"IRON_BARS": "Last_Barren", "STEEL": "Last_Barren", "WATER": "Last_Eimer", "BERRIES": "Last_Essen", "WHEAT": "Last_Essen", "FOOD": "Last_Essen",
	"MEAT": "Last_Essen", "COOKED_MEAT": "Last_Essen", "BREAD": "Last_Essen", "STEW": "Last_Essen"}

static var _netze: Dictionary = {}      # Name -> [Netz, Versatz]

static func _laden() -> void:
	if not _netze.is_empty(): return
	var s: Node = SZENE.instantiate()
	for m in s.find_children("*", "MeshInstance3D", true, false):
		_netze[str((m as Node).get_parent().name)] = [(m as MeshInstance3D).mesh, (m as MeshInstance3D).transform]
	s.free()

static func hat(n: String) -> bool:
	_laden()
	return _netze.has(n)

## Zeigt, was zu `clip` gehört. last = Ware (nur für "Carry"), platz = false lässt den Arbeitsplatz weg,
## z. B. wenn das Frettchen schon vor einem echten Busch steht.
static func setzen(inst: Node3D, clip: String, last: String = "", platz: bool = true) -> void:
	var soll: Dictionary = CLIPS.get(clip, {})
	var hand: String = str(LASTEN.get(last, "Last_Buendel")) if clip == "Carry" else str(soll.get("hand", ""))
	_zeige(inst, "Hand", hand)
	_zeige(inst, "Platz", str(soll.get("platz", "")) if platz else "")

static func _zeige(inst: Node3D, art: String, n: String) -> void:
	var mi: MeshInstance3D = (inst.get_meta("wz_" + art) as MeshInstance3D) if inst.has_meta("wz_" + art) else null
	if mi == null:
		if n == "": return
		mi = MeshInstance3D.new(); mi.name = "Werkzeug" + art
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if art == "Hand":
			var skel: Skeleton3D = inst.find_child("Skeleton3D", true, false) as Skeleton3D
			if skel == null or skel.find_bone("Werkzeug") < 0:
				mi.free(); return
			var halter := BoneAttachment3D.new(); halter.name = "WerkzeugHalter"
			skel.add_child(halter); halter.bone_name = "Werkzeug"; halter.add_child(mi)
			var basis_t: Transform3D = skel.get_bone_global_rest(skel.find_bone("Werkzeug")).affine_inverse() * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * MASS), Vector3.ZERO)
			mi.set_meta("basis", basis_t)
		else:
			inst.add_child(mi); mi.set_meta("basis", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * MASS), Vector3.ZERO))
		inst.set_meta("wz_" + art, mi)
	mi.visible = n != ""
	if n != "" and mi.get_meta("n", "") != n and hat(n):
		mi.mesh = _netze[n][0]; mi.transform = (mi.get_meta("basis") as Transform3D) * (_netze[n][1] as Transform3D)
		mi.set_meta("n", n)
