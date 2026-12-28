class_name FerretLook
extends RefCounted
## Aussehen eines Frettchens (v16.25): Fellfarbe, Alltagskleidung und Accessoires.
##
## ferret.glb ist das nackte Frettchen mit Skelett und Bewegungen. In ferret_teile.glb liegen dieselben Netze in
## anderen Fellfarben (Fell_1..5) und die Kleidungsstücke, alle am selben Skelett. Beides baut tools/gen_modelle.py.
## Welches Frettchen was trägt, folgt allein aus FerretEntity.look_seed: nach dem Laden sieht es also gleich aus.

const TEILE: PackedScene = preload("res://assets/ferret_teile.glb")
const FELLE: Array = ["Honig", "Zimt", "Schoko", "Vanille", "Asche", "Silberblau"]
const FELL_ICH: int = 5                                     # Silberblau trägt nur das Frettchen-Ich
## Mehrspieler: Farbe und Fell, die der Gastgeber verteilt (0 = er selbst). Alle sehen einen Spieler gleich, auch er sich selbst.
const SPIELER: Array = [
	{"farbe": Color("4c8fe0"), "fell": 5}, {"farbe": Color("ffc928"), "fell": 3, "ton": Color("ffe88c")},
	{"farbe": Color("6cc04a"), "fell": 3, "ton": Color("b4f09a")}, {"farbe": Color("ee5f8f"), "fell": 3, "ton": Color("ffb8d2")}]
const FELL_GEWICHT: Array = [32, 22, 18, 14, 14]
## [Gewicht, Kleidungsstücke]
const OUTFITS: Array = [
	[30, []], [12, ["Halsband"]], [16, ["Halstuch"]], [10, ["Blume"]], [7, ["Strohhut"]], [8, ["Rucksack"]],
	[6, ["Gurt", "Taschen", "Halsband"]], [4, ["Gurt", "Decke"]], [3, ["Strohhut", "Halstuch"]], [2, ["Strohhut", "Rucksack"]],
	[2, ["Gurt", "Decke", "Taschen", "Halsband"]]]
const STOFF: Array = [Color("e2553a"), Color("2fa5ae"), Color("ffc04a"), Color("8db83f"), Color("8c5a86"), Color("4c79b8"), Color("f4ead2")]
const BLUETEN: Array = [Color("ff8fa3"), Color("fff4e0"), Color("ffb03a"), Color("b78be0")]
## Was ein Accessoire verdeckt: Slot -> Kleidungsstücke, die dann wegbleiben.
const VERDECKT: Dictionary = {"HEAD": ["Strohhut", "Blume"], "NECK": ["Halsband", "Halstuch"], "BACK": ["Rucksack", "Decke", "Gurt", "Taschen", "Halsband", "Halstuch"], "FACE": []}

static var spieler_nr: int = -1          # in einem Raum die eigene Farbe, sonst -1 (setzt nur Mehrspieler)
static var _toene: Dictionary = {}       # [Material, Ton] -> gefärbtes Material
static var _netze: Dictionary = {}       # Name -> Mesh
static var _skin: Skin = null
static var _farben: Dictionary = {}      # Farbe -> Material, von allen Frettchen geteilt

static func _laden() -> void:
	if not _netze.is_empty(): return
	var s: Node = TEILE.instantiate()
	for m in s.find_children("*", "MeshInstance3D", true, false):
		_netze[str(m.name)] = (m as MeshInstance3D).mesh
		_skin = (m as MeshInstance3D).skin
	s.free()

static func _wuerfeln(rng: RandomNumberGenerator, gewichte: Array) -> int:
	var summe: int = 0
	for g in gewichte: summe += int(g)
	var w: int = rng.randi_range(0, summe - 1)
	for i in gewichte.size():
		w -= int(gewichte[i])
		if w < 0: return i
	return 0

## Fell, Kleidung und Stofffarbe zu einer Zufallszahl. Gleiche Zahl = gleiches Aussehen.
static func aus_zahl(zahl: int) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(zahl)
	var fell: int = _wuerfeln(rng, FELL_GEWICHT)
	var teile: Array = OUTFITS[_wuerfeln(rng, OUTFITS.map(func(o): return o[0]))][1]
	var farbe: Color = (BLUETEN if teile.has("Blume") else STOFF)[rng.randi_range(0, (BLUETEN if teile.has("Blume") else STOFF).size() - 1)]
	return {"fell": fell, "teile": teile, "farbe": farbe}

static func _stoff(vorlage: Material, farbe: Color) -> Material:
	if not _farben.has(farbe):
		var m: BaseMaterial3D = vorlage.duplicate() as BaseMaterial3D
		m.albedo_color = farbe
		_farben[farbe] = m
	return _farben[farbe]

static func _toenen(vorlage: Material, ton: Color) -> Material:
	if not vorlage is BaseMaterial3D: return null
	var k: Array = [vorlage, ton]
	if not _toene.has(k):
		var m: BaseMaterial3D = vorlage.duplicate() as BaseMaterial3D
		m.albedo_color = m.albedo_color * ton
		_toene[k] = m
	return _toene[k]

static func spieler(nr: int) -> Dictionary:
	var d: Dictionary = (SPIELER[posmod(nr, SPIELER.size())] as Dictionary).duplicate()
	d["teile"] = ["Halstuch"]; return d

## Zieht ein Frettchen (Instanz von ferret.glb) komplett neu an. acc = Accessoires aus FerretAccessories.
static func anziehen(inst: Node3D, look: Dictionary, acc: Array = []) -> void:
	_laden()
	var skel: Skeleton3D = inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null: return
	for c in skel.get_children():
		if str(c.name).begins_with("Kleid_") or str(c.name).begins_with("AccessoryItem_"):
			skel.remove_child(c); c.queue_free()
	var koerper: MeshInstance3D = skel.get_node_or_null("Frettchen") as MeshInstance3D
	if koerper != null:
		if not koerper.has_meta("honig"): koerper.set_meta("honig", koerper.mesh)
		koerper.mesh = _netze.get("Fell_%d" % int(look.get("fell", 0)), koerper.get_meta("honig")) as Mesh
		for i in koerper.mesh.get_surface_count():
			koerper.set_surface_override_material(i, _toenen(koerper.mesh.surface_get_material(i), look["ton"]) if look.has("ton") else null)
	var weg: Array = []
	for aid in acc: weg.append_array(VERDECKT.get(str(FerretAccessories.get_accessory(str(aid)).get("slot", "")), []))
	for t in look.get("teile", []):
		if weg.has(t) or not _netze.has(t): continue
		var mi := MeshInstance3D.new(); mi.name = "Kleid_" + str(t)
		mi.mesh = _netze[t]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skel.add_child(mi)
		mi.skin = _skin; mi.skeleton = NodePath("..")
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			if m != null and m.resource_name == "Farbe":
				mi.set_surface_override_material(i, _stoff(m, look.get("farbe", Color.WHITE)))
	for aid in acc: _anlegen(skel, str(aid))

## Accessoires hängen am Kopf- oder Rumpfknochen und machen so jede Bewegung mit.
static func _anlegen(skel: Skeleton3D, aid: String) -> void:
	var ad: Dictionary = FerretAccessories.get_accessory(aid)
	if ad.is_empty():
		push_warning("FerretLook: unbekanntes Accessoire '%s'" % aid); return
	var szene: PackedScene = load(str(ad["glb"])) as PackedScene
	if szene == null: return
	var halter := BoneAttachment3D.new(); halter.name = "AccessoryItem_" + aid
	skel.add_child(halter)
	halter.bone_name = "Head" if str(ad["slot"]) in ["HEAD", "FACE"] else "Brust"
	var n: Node3D = szene.instantiate() as Node3D
	halter.add_child(n)
	n.transform = skel.get_bone_global_rest(skel.find_bone(halter.bone_name)).affine_inverse()
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Das Frettchen-Ich: eigenes Fell, dazu die ausgerüsteten Accessoires. Ohne Accessoires trägt es ein rotes Halstuch.
## Im Mehrspieler trägt es seine Spielerfarbe.
static func ich(inst: Node3D) -> void:
	var acc: Array = []
	for slot in PlayerAccessories.equipped:
		if str(PlayerAccessories.equipped[slot]) != "": acc.append(str(PlayerAccessories.equipped[slot]))
	anziehen(inst, spieler(spieler_nr) if spieler_nr >= 0 else {"fell": FELL_ICH, "teile": ["Halstuch"], "farbe": STOFF[0]}, acc)
