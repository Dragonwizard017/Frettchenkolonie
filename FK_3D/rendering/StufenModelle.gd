class_name StufenModelle
## Außenansicht je Ausbaustufe (v16.46): res://assets/stufen/<KENNUNG>_<Stufe>.glb aus tools/gen_stufen.py, echte Maße.
## Geladen wird ein Modell erst, wenn das Gebäude in der Welt steht. Die Dateien haben keine Bilder: Alle teilen sich die Materialien
## aus materialien.glb. Das spart Speicher und Zeichenaufrufe.

const MUSTER: float = 64.0                      # wie in tools/klein.py: So weit sind die Muster in den Dateien zusammengelegt
const ORDNER: String = "res://assets/stufen/"
static var _materialien: Dictionary = {}            # Name -> Material
static var _hoehen: Dictionary = {}                 # Pfad -> Höhe in Metern

static func pfad(id: String, stufe: int) -> String: return "%s%s_%d.glb" % [ORDNER, id, stufe]
static func gibt_es(id: String, stufe: int) -> bool: return ResourceLoader.exists(pfad(id, stufe))

static func material(n: String) -> Material:
	if _materialien.is_empty(): _materialien_laden()
	return _materialien.get(n) as Material

## Fertiges Modell mit Materialien
static func bauen(id: String, stufe: int) -> Node3D: return laden(pfad(id, stufe))

static func laden(p: String) -> Node3D:
	if _materialien.is_empty(): _materialien_laden()
	var m: Node3D = (load(p) as PackedScene).instantiate() as Node3D
	var hoch: float = 0.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var n: Mesh = (mi as MeshInstance3D).mesh
		if n == null: continue
		for i in n.get_surface_count():
			var alt: Material = n.surface_get_material(i)
			if alt != null and _materialien.has(alt.resource_name) and alt != _materialien[alt.resource_name]: n.surface_set_material(i, _materialien[alt.resource_name])
		if not _hoehen.has(p): hoch = maxf(hoch, (_zu(mi as Node3D, m) * n.get_aabb()).end.y)
	if not _hoehen.has(p): _hoehen[p] = hoch
	return m

static func hoehe(id: String, stufe: int) -> float:
	var p: String = pfad(id, stufe)
	if not _hoehen.has(p): laden(p).free()
	return float(_hoehen[p])

static func _zu(n: Node3D, bis: Node) -> Transform3D:
	var t := Transform3D.IDENTITY; var k: Node = n
	while k != null and k != bis: t = (k as Node3D).transform * t; k = k.get_parent()
	return t

## Vorbau vor der Tür: dieselben Formen, aber Dach, Wand und Balken im Stil der Stufe
const VORBAU: Dictionary = {
	1: {"M_Wand": "M_Rund", "M_WandRot": "M_Rund", "M_WandRosa": "M_Rund", "M_Ziegel": "M_Rund", "DACH": "M_Stroh"},
	3: {"M_Wand": "M_Mauer", "M_WandRot": "M_Mauer", "M_WandRosa": "M_Mauer", "M_Ziegel": "M_Mauer", "M_Stein": "M_FelsDunkel", "DACH": "M_Schiefer"},
	4: {"M_Wand": "M_Back", "M_WandRot": "M_Back", "M_WandRosa": "M_Back", "M_Ziegel": "M_Back", "M_Stein": "M_Quader", "M_Balken": "M_Eisen", "DACH": "M_Blech"},
	5: {"M_Wand": "M_Marmor", "M_WandRot": "M_Marmor", "M_WandRosa": "M_Marmor", "M_Ziegel": "M_Marmor", "M_Stein": "M_Quader", "M_Balken": "M_Gold", "DACH": "M_Kupfer"},
}
static var _gestreckt: Dictionary = {}

static func umkleiden(wurzel: Node3D, stufe: int) -> void:
	if not VORBAU.has(stufe): return
	for mi in wurzel.find_children("*", "MeshInstance3D", true, false):
		var n: Mesh = (mi as MeshInstance3D).mesh
		for i in n.get_surface_count():
			var alt: Material = n.surface_get_material(i)
			if alt == null: continue
			var neu: String = str(VORBAU[stufe].get("DACH" if alt.resource_name.begins_with("M_Dach") else alt.resource_name, ""))
			if neu == "" or material(neu) == null: continue
			var k: float = (alt as BaseMaterial3D).uv1_scale.x if alt is BaseMaterial3D else 1.0        # so grob, wie das Muster in dieser Datei liegt
			if not _gestreckt.has([neu, k]):
				var m: Material = material(neu).duplicate(); (m as BaseMaterial3D).uv1_scale = Vector3.ONE * k; _gestreckt[[neu, k]] = m
			(mi as MeshInstance3D).set_surface_override_material(i, _gestreckt[[neu, k]])

static func _materialien_laden() -> void:
	var m: Node = (load(ORDNER + "materialien.glb") as PackedScene).instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var n: Mesh = (mi as MeshInstance3D).mesh
		for i in n.get_surface_count():
			var x: Material = n.surface_get_material(i)
			if x == null or x.resource_name == "Leer": continue
			if x is BaseMaterial3D: (x as BaseMaterial3D).uv1_scale = Vector3.ONE * MUSTER
			_materialien[x.resource_name] = x
	m.free()
