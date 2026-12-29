class_name RailRenderer
extends Node3D
## Feature (v16.2, Logistik-Update Phase 2): zeichnet das Gleisnetz und die Züge.
## - Je Gleiskachel EIN Mesh (SurfaceTool): Schotterbett, zwei Schienen, Schwellen für jede
##   verbundene Richtung. Nur geänderte Kacheln (RailSys.dirty) werden neu gebaut.
## - Höhen: eine Kachel ist flach; zum höheren Nachbarn steigt das Gleis in der
##   zweiten Hälfte der Kachel an (Rampe), siehe rail_y_at().
## - Züge: Lok + Waggons folgen der Spur des Lok-Kopfes (TrainEntity.trail).

const TS: float = WorldRenderer3D.TILE_SIZE
const HS: float = WorldRenderer3D.HEIGHT_SCALE
# v16.25: Farben wie in tools/gen_modelle.py (PAL), dazu graue Muster aus tools/gen_bahn.py
const BALLAST: Color = Color("a5947d")
const BALLAST_RAND: Color = Color("75634f")
const SLEEPER: Color = Color("a06a40")
const STEEL: Color = Color("a3a8ae")
const STEEL_SEITE: Color = Color("6b5a55")
const HOLZ_TEX: Texture2D = preload("res://assets/tiles/gleis_holz.png")
const SCHOTTER_TEX: Texture2D = preload("res://assets/tiles/gleis_schotter.png")
const NABE: float = 0.44               # halbe Breite des Schotterbetts in Metern
const SPUR: float = 0.28
const WAGON_SPACING: float = 0.70      # in Kacheln
const SUBDIV: int = 4
# Zug-Modelle mit Innenleben (loco.glb / wagon.glb aus tools/gen_bahn.py): Boden y=0 = Schienenoberkante, Laenge entlang +X,
# Anker "Kamera_Sitz", Hebel_Gas/Hebel_Bremse und Achse_1..3 als bewegliche Gruppen, "Ladung" im Wagen.
const LOCO_SCENE: PackedScene = preload("res://assets/loco.glb")
const WAGON_SCENE: PackedScene = preload("res://assets/wagon.glb")
const LOCO_SCALE: float = 1.0           # 1.84 lang, passt 1:1 zum Gleis
const WAGON_SCALE: float = 1.0          # 1.28 lang samt Puffern, 0.70 Kacheln = 1.40 Meter Abstand
const LOCO_HITCH: float = 0.83          # Kopf -> 1. Waggon in Kacheln: (0.92 Lok + 0.64 Wagen + 0.10 Luecke) / 2

## Abstand des Waggons i vom Zugkopf (in Kacheln).
func _wagon_dist(i: int) -> float:
	return LOCO_HITCH + WAGON_SPACING * float(i)

var _mats: Array = []                  # Schotter, Holz, Stahl
var _tile_nodes: Dictionary = {}       # Schlüssel -> MeshInstance3D
var _train_nodes: Dictionary = {}      # Zug-ID -> Node3D

func _ready() -> void:
	for tex in [SCHOTTER_TEX, HOLZ_TEX, null]:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
		m.albedo_texture = tex as Texture2D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.45 if tex == null else 0.9
		_mats.append(m)

func _process(_delta: float) -> void:
	if RailSys.world.is_empty(): return
	if RailSys.all_dirty:
		RailSys.all_dirty = false
		RailSys.dirty = {}
		for n in _tile_nodes.values(): (n as Node).queue_free()
		_tile_nodes = {}
		for k in RailSys.rails: _build_tile(int(k))
	elif not RailSys.dirty.is_empty():
		var keys: Array = RailSys.dirty.keys()
		RailSys.dirty = {}
		for k in keys: _build_tile(int(k))
	_update_trains()

# ── Höhenfunktion (gemeinsam für Gleis-Mesh und Zug) ─────────────────────────
## Höhe (Welteinheiten) der Gleisoberfläche an der Kachel-Position p
## (ganzzahlig = Kachelmitte). Flach bis kurz vor die Kante, dann Rampe auf die
## Höhe des höheren Nachbarn - so greifen Gleis und Nachbarkachel nahtlos ineinander.
func rail_y_at(p: Vector2) -> float:
	var tx: int = roundi(p.x); var ty: int = roundi(p.y)
	var hT: float = RailSys.height_at(tx, ty)
	var o: Vector2 = p - Vector2(float(tx), float(ty))
	var nx: int = tx; var ny: int = ty
	var s: float = 0.0
	if absf(o.x) >= absf(o.y):
		nx = tx + (1 if o.x > 0.0 else -1); s = absf(o.x) / 0.5
	else:
		ny = ty + (1 if o.y > 0.0 else -1); s = absf(o.y) / 0.5
	var hN: float = hT
	if RailSys.is_node(nx, ny) and RailSys.slope_ok(tx, ty, nx, ny): hN = RailSys.height_at(nx, ny)
	var edge: float = maxf(hT, hN)
	var r: float = clampf((s - 0.45) / 0.55, 0.0, 1.0) if edge > hT else 0.0
	return (hT + (edge - hT) * r) * HS

func _world_pos(p: Vector2) -> Vector3:
	return Vector3(p.x * TS + TS * 0.5, rail_y_at(p), p.y * TS + TS * 0.5)

# ── Gleis-Mesh ───────────────────────────────────────────────────────────────
## Schotterbett mit schrägen Rändern, einzelne Schwellen mit runden Kanten, Schienen mit Profil.
func _tri_quad(st: SurfaceTool, p: Array, uv: Array, cols: Array) -> void:
	var n: Vector3 = ((p[2] as Vector3) - (p[0] as Vector3)).cross((p[1] as Vector3) - (p[0] as Vector3)) + ((p[3] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	n = n.normalized()
	var folge: Array = [0, 1, 2, 0, 2, 3]
	if n.y < -0.35:                            # Flächen zeigen nach oben, sonst liegen sie im Schatten
		n = -n; folge = [0, 2, 1, 0, 3, 2]
	for i in folge:
		st.set_normal(n); st.set_uv(uv[i]); st.set_color(cols[i]); st.add_vertex(p[i])

func _uv(p: Vector3, dichte: float) -> Vector2:
	return Vector2(p.x, p.z) * dichte

func _build_tile(k: int) -> void:
	if _tile_nodes.has(k):
		(_tile_nodes[k] as Node).queue_free(); _tile_nodes.erase(k)
	if not RailSys.rails.has(k): return
	var v: Vector2i = RailSys.key_vec(k)
	var bett := SurfaceTool.new(); var holz := SurfaceTool.new(); var stahl := SurfaceTool.new()
	for st in [bett, holz, stahl]: (st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector2(float(v.x), float(v.y))
	var arme: Array = RailSys.connections(v.x, v.y)
	if arme.is_empty(): arme = [Vector2i(1, 0), Vector2i(-1, 0)]     # einzelnes Gleis
	var rng := RandomNumberGenerator.new(); rng.seed = hash(k)
	if arme.size() == 2 and (arme[0] as Vector2i) + (arme[1] as Vector2i) != Vector2i.ZERO:
		var weg: Array = _bogen(center, arme[0], arme[1], 12)
		_band(bett, weg, BETT, 0.0, 1.1)
		for seite in [-SPUR, SPUR]: _band(stahl, weg, SCHIENE, seite)
		for i in 6: _schwelle(holz, _bogen_punkt(center, arme[0], arme[1], (i + 0.5) / 6.0), (weg[2 * i + 2][0] as Vector3) - (weg[2 * i][0] as Vector3), rng)
	else:
		_nabe(bett, center, arme)
		for a in arme: _arm(bett, holz, stahl, center, a as Vector2i, arme, rng)
		if arme.size() == 3:                                         # Weiche: Bögen zum Abzweig
			for i in 3:
				for j in range(i + 1, 3):
					if (arme[i] as Vector2i) + (arme[j] as Vector2i) == Vector2i.ZERO: continue
					for seite in [-SPUR, SPUR]: _band(stahl, _bogen(center, arme[i], arme[j], 10), SCHIENE, seite)
	var mesh := ArrayMesh.new()
	for i in 3:
		([bett, holz, stahl][i] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(i, _mats[i])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_tile_nodes[k] = mi

## Schotterfläche in der Kachelmitte, zu offenen Seiten hin abgeschrägt.
func _nabe(st: SurfaceTool, center: Vector2, arme: Array) -> void:
	var c: Vector3 = _world_pos(center)
	var ecken: Array = []
	for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: ecken.append(c + Vector3(e.x * NABE, 0.05, e.y * NABE))
	_tri_quad(st, ecken, ecken.map(func(p): return _uv(p, 1.1)), [BALLAST, BALLAST, BALLAST, BALLAST])
	for i in 4:
		var d: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
		if arme.has(d): continue
		var a: Vector3 = ecken[i]; var b: Vector3 = ecken[(i + 1) % 4]
		var raus := Vector3(float(d.x), 0.0, float(d.y)) * 0.13 - Vector3(0, 0.07, 0)
		var quer: Vector3 = (b - a).normalized() * 0.08
		var links: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][(i + 3) % 4]
		var rechts: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][(i + 1) % 4]
		var p: Array = [a, b, b + raus + (Vector3.ZERO if arme.has(rechts) else quer), a + raus - (Vector3.ZERO if arme.has(links) else quer)]
		_tri_quad(st, p, p.map(func(q): return _uv(q, 1.1)), [BALLAST, BALLAST, BALLAST_RAND, BALLAST_RAND])

## Querschnitte: [Abstand von der Mitte, Höhe, Farbe]
const BETT: Array = [[-0.57, -0.02, BALLAST_RAND], [-NABE, 0.05, BALLAST], [NABE, 0.05, BALLAST], [0.57, -0.02, BALLAST_RAND]]
const SCHIENE: Array = [[-0.055, 0.070, STEEL_SEITE], [-0.030, 0.086, STEEL_SEITE], [-0.034, 0.110, STEEL_SEITE], [-0.024, 0.120, STEEL], [0.024, 0.120, STEEL], [0.034, 0.110, STEEL_SEITE], [0.030, 0.086, STEEL_SEITE], [0.055, 0.070, STEEL_SEITE]]

## Zieht einen Querschnitt an `weg` ([Punkt, Querrichtung], ...) entlang.
func _band(st: SurfaceTool, weg: Array, profil: Array, off: float, dichte: float = 0.0) -> void:
	for i in weg.size() - 1:
		var a: Vector3 = weg[i][0]; var b: Vector3 = weg[i + 1][0]
		var qa: Vector3 = weg[i][1]; var qb: Vector3 = weg[i + 1][1]
		for j in profil.size() - 1:
			var u: Array = profil[j]; var v: Array = profil[j + 1]
			var hu := Vector3(0, u[1], 0); var hv := Vector3(0, v[1], 0)
			var p: Array = [b + qb * (off + float(u[0])) + hu, b + qb * (off + float(v[0])) + hv, a + qa * (off + float(v[0])) + hv, a + qa * (off + float(u[0])) + hu]
			_tri_quad(st, p, p.map(func(q): return _uv(q, dichte)), [u[2], v[2], v[2], u[2]])

## Runde Kurve von Kante a zu Kante b. Genau diese Linie fahren auch die Züge (siehe _spur_punkt).
func _bogen_punkt(center: Vector2, a: Vector2i, b: Vector2i, q: float) -> Vector3:
	return _world_pos(center + (Vector2(a) * (1.0 - q) * (1.0 - q) + Vector2(b) * q * q) * 0.4998)

func _bogen(center: Vector2, a: Vector2i, b: Vector2i, n: int) -> Array:
	var weg: Array = []
	for i in n + 1:
		var q: float = float(i) / n
		var r: Vector2 = (Vector2(b) * q - Vector2(a) * (1.0 - q)).normalized()
		weg.append([_bogen_punkt(center, a, b, q), Vector3(-r.y, 0.0, r.x)])
	return weg

## Eine Halbstrecke von der Kachelmitte bis zur Kante in Richtung d (1 Meter).
func _arm(bett: SurfaceTool, holz: SurfaceTool, stahl: SurfaceTool, center: Vector2, d: Vector2i, arme: Array, rng: RandomNumberGenerator) -> void:
	var dir := Vector3(float(d.x), 0.0, float(d.y))
	var perp := Vector3(-dir.z, 0.0, dir.x)
	var punkt := func(s: float) -> Vector3: return _world_pos(center + Vector2(d) * (minf(s, 0.999) / TS)) + (dir * (s - minf(s, 0.999)))
	var weg: Array = []
	for i in SUBDIV + 1: weg.append([punkt.call(lerpf(NABE, 1.0, float(i) / SUBDIV)), perp])
	_band(bett, weg, BETT, 0.0, 1.1)
	var abzweig: bool = arme.size() == 3 and not arme.has(-d)
	for s in [0.125, 0.375, 0.625, 0.875]:               # Schwellen
		if s < NABE and (abzweig or (arme.size() == 4 and d.y != 0)): continue
		_schwelle(holz, (punkt.call(s) as Vector3), (punkt.call(minf(s + 0.1, 1.0)) as Vector3) - (punkt.call(s - 0.1) as Vector3), rng)
	if abzweig: return                                   # hier liegen die Bögen der Weiche
	weg.push_front([punkt.call(-0.34 if arme.size() == 1 else 0.0), perp])
	for seite in [-SPUR, SPUR]: _band(stahl, weg, SCHIENE, seite)

## Eine Schwelle quer zur Fahrtrichtung `fahrt`: Holzklotz mit abgeschrägten Oberkanten, leicht unregelmäßig.
func _schwelle(st: SurfaceTool, m: Vector3, fahrt: Vector3, rng: RandomNumberGenerator) -> void:
	var x: Vector3 = fahrt.normalized().rotated(Vector3.UP, rng.randf_range(-0.05, 0.05))
	var z: Vector3 = Vector3(-x.z, 0.0, x.x).normalized()
	var hb: float = 0.062; var hl: float = rng.randf_range(0.395, 0.425)
	var c: Color = SLEEPER * rng.randf_range(0.82, 1.08); c.a = 1.0
	var dunkel: Color = c * 0.55; dunkel.a = 1.0
	var ringe: Array = []
	for r in [[0.0, 0.035], [0.0, 0.078], [0.016, 0.092]]:
		var e: Array = []
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			e.append(m + x * (q.x * (hb - float(r[0]))) + z * (q.y * (hl - float(r[0]))) + Vector3(0, r[1], 0))
		ringe.append(e)
	var u0: float = rng.randf(); var uv := func(p: Vector3) -> Vector2: return Vector2((p - m).dot(z) * 1.2 + u0, (p - m).dot(x) * 1.2 + u0 * 3.0)
	for r in 2:
		for i in 4:
			var p: Array = [ringe[r][i], ringe[r][(i + 1) % 4], ringe[r + 1][(i + 1) % 4], ringe[r + 1][i]]
			_tri_quad(st, p, p.map(uv), [dunkel, dunkel, c, c] if r == 0 else [c, c, c, c])
	_tri_quad(st, ringe[2], (ringe[2] as Array).map(uv), [c, c, c, c])

# ── Züge ─────────────────────────────────────────────────────────────────────
## v16.9: sammelt die lokalen Mesh-AABBs eines GLB-Baums (gleiche Technik wie
## WorldRenderer3D._collect_local_aabbs) - fuer die XZ-Zentrierung der Modelle.
func _collect_mesh_aabbs(n: Node, xf: Transform3D, out: Array, is_root: bool) -> void:
	var t: Transform3D = xf
	if n is Node3D and not is_root: t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(t * (n as MeshInstance3D).mesh.get_aabb())
	for c in n.get_children(): _collect_mesh_aabbs(c, t, out, false)

## v16.10: faerbt Mesh-Flaechen der Zug-GLBs um:
## - M_Linie (Fuehrerhaus-Panele / Waggon-Waende) -> Linienfarbe (opak), analog _tint_building_wall()
## - M_Glas (alter Export) oder "Glass" (neuer Export) -> transparent erzwingen (Blender liefert opak)
func _tint_lini_col(n: Node, col: Color) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(i)
				if m == null: continue
				if m.resource_name == "M_Linie":
					var tinted := m.duplicate() as BaseMaterial3D      # Maserung und Schatten bleiben
					tinted.albedo_color = col
					mi.set_surface_override_material(i, tinted)
				elif m.resource_name == "M_Glas" or m.resource_name == "Glass":
					var glass := StandardMaterial3D.new()
					glass.albedo_color = Color(0.77, 0.91, 0.98, 0.30)
					glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					glass.roughness = 0.12; glass.metallic = 0.2
					glass.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(i, glass)
	for c in n.get_children(): _tint_lini_col(c, col)

## v16.9: instanziert ein Zug-GLB. Die Exporte stehen seitlich geparkt
## (AABB-Mitte != Ursprung, siehe Probe), darum wird XZ ueber die Mesh-AABBs
## zentriert; der Boden liegt bereits bei y=0 (Raeder auf Schienenoberkante),
## darum bleibt Y unveraendert. Zurueck kommt ein skalierter Container-Knoten.
func _prep_vehicle(scene: PackedScene, s: float, col: Color) -> Node3D:
	var inst := scene.instantiate() as Node3D
	var boxes: Array = []
	_collect_mesh_aabbs(inst, Transform3D.IDENTITY, boxes, true)
	if not boxes.is_empty():
		var u: AABB = boxes[0]
		for i in range(1, boxes.size()): u = u.merge(boxes[i] as AABB)
		inst.position = Vector3(-u.get_center().x, 0.0, -u.get_center().z)
	_tint_lini_col(inst, col)
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * s
	holder.add_child(inst)
	return holder

func _make_train_node(t: TrainEntity) -> Node3D:
	var root := Node3D.new()
	var line_col: Color = RailSys.line_color(t.line_id) if t.line_id >= 0 else Color(0.55, 0.55, 0.6)
	var loco := _prep_vehicle(LOCO_SCENE, LOCO_SCALE, line_col)
	loco.name = "Loco"
	# v16.10: Hebel-Gruppen cachen - _animate_hebel() kippt sie beim Fahren
	for hn in ["Hebel_Gas", "Hebel_Bremse"]:
		loco.set_meta("hebel_" + ("gas" if hn == "Hebel_Gas" else "bremse"), loco.find_child(hn, true, false))
	loco.set_meta("achsen", loco.find_children("Achse_*", "Node3D", true, false))
	root.add_child(loco)
	for i in t.wagons:
		var w := _prep_vehicle(WAGON_SCENE, WAGON_SCALE, line_col)
		w.name = "Wagon%d" % i
		w.set_meta("achsen", w.find_children("Achse_*", "Node3D", true, false))
		w.set_meta("ladung", w.find_child("Ladung", true, false))
		root.add_child(w)
	root.set_meta("line_id", t.line_id)
	root.set_meta("wagons", t.wagons)
	return root

## v16.4: Lok-Knoten eines Zuges (Anker für den mitfahrenden Spieler).
func get_loco_node(t: TrainEntity) -> Node3D:
	var n: Node3D = _train_nodes.get(t.id) as Node3D
	return n.get_node_or_null("Loco") as Node3D if n != null else null

## Platz für einen sichtbaren Mitfahrer (Mehrspieler): -1 = Führerhaus, ab 0 die Wagen, je einer. Leer = kein Platz mehr.
const WAGEN_BODEN: float = 0.42
const LADUNG_OBEN: float = 0.58                 # auf den Stämmen, hinter dem Sack
const LOK_BODEN: float = 0.30
func sitz(t: TrainEntity, i: int) -> Dictionary:
	var n: Node3D = _train_nodes.get(t.id) as Node3D
	var teil: Node3D = n.get_node_or_null("Loco" if i < 0 else "Wagon%d" % i) as Node3D if n != null else null
	if teil == null: return {}
	var auge: Node3D = teil.find_child("Kamera_Sitz", true, false) as Node3D if i < 0 else null
	var pos: Vector3 = teil.global_position + Vector3(0.0, WAGEN_BODEN, 0.0)
	if auge != null: pos = Vector3(auge.global_position.x, teil.global_position.y + LOK_BODEN, auge.global_position.z) + teil.global_basis.x.normalized() * 0.09
	var ld: Node3D = teil.get_meta("ladung", null) as Node3D if i >= 0 else null
	if ld != null and ld.visible: pos = teil.global_position + Vector3(0.0, LADUNG_OBEN, 0.0) - teil.global_basis.x.normalized() * 0.16
	return {"pos": pos, "yaw": teil.global_rotation.y + PI * 0.5, "lok": i < 0}

## v16.4: Weltpositionen von Lok und Waggons (zum Einsteigen: nah an IRGENDEINEM Teil des Zuges).
func train_part_positions(t: TrainEntity) -> Array:
	var out: Array = [_world_pos(t.head)]
	var spur: Dictionary = _spur(t)
	for i in t.wagons:
		var tp: Array = _spur_punkt(t, spur, _wagon_dist(i))
		out.append(_world_pos(tp[0] as Vector2))
	return out

## Die Fahrlinie des Zuges als Punkte mit Abstand vom Zugkopf (vor ihm negativ):
## ein Stück der geplanten Strecke, der Kopf, dann die Spur (TrainEntity.trail).
## "fest" = Abstände, an denen nicht gerundet wird (Enden und Wendepunkte).
func _spur(t: TrainEntity) -> Dictionary:
	var pts: Array = [t.head]
	for i in range(t.path_i, mini(t.path_i + 2, t.path.size())): pts.push_front(Vector2(RailSys.key_vec(int(t.path[i]))))
	var kopf: int = pts.size() - 1
	pts.append_array(t.trail)
	var p: Array = [pts[0]]; var d: Array = [0.0]; var fest: Array = [0.0]
	var nullpunkt: float = 0.0; var alt := Vector2.ZERO
	for i in range(1, pts.size()):
		var v: Vector2 = (pts[i] as Vector2) - (p[-1] as Vector2)
		if v.length() > 0.0001:
			if alt.dot(v.normalized()) < -0.9: fest.append(d[-1])
			alt = v.normalized()
			p.append(pts[i]); d.append(float(d[-1]) + v.length())
		if i == kopf: nullpunkt = d[-1]
	fest.append(d[-1])
	return {"p": p, "d": d.map(func(x): return x - nullpunkt), "fest": fest.map(func(x): return x - nullpunkt)}

func _roh(spur: Dictionary, dist: float) -> Vector2:
	var p: Array = spur["p"]; var d: Array = spur["d"]
	for i in range(1, p.size()):
		if dist <= float(d[i]): return (p[i - 1] as Vector2).lerp(p[i], clampf((dist - float(d[i - 1])) / (float(d[i]) - float(d[i - 1])), 0.0, 1.0))
	return p[-1]

## Punkt in `dist` Kacheln Entfernung vom Kopf, samt Blickrichtung. Das Mittel über eine
## halbe Kachel vor und hinter dem Punkt macht aus jeder Ecke genau den Bogen aus _bogen().
func _spur_punkt(t: TrainEntity, spur: Dictionary, dist: float) -> Array:
	var ende: float = (spur["d"] as Array)[-1]
	if dist > ende: return [(spur["p"] as Array)[-1], t.heading]
	var w: float = 0.5
	for f in spur["fest"]: w = minf(w, absf(dist - float(f)))
	if w < 0.02:
		var r0: Vector2 = _roh(spur, dist - 0.02) - _roh(spur, dist + 0.02)
		return [_roh(spur, dist), r0.normalized() if dist > 0.02 and r0.length() > 0.02 else t.heading]
	var m := Vector2.ZERO
	for i in 10: m += _roh(spur, dist + w * (float(i) - 4.5) / 5.0)
	var r: Vector2 = _roh(spur, dist - w) - _roh(spur, dist + w)
	return [m / 10.0, r.normalized() if r.length() > 0.02 else t.heading]

func _place_part(node: Node3D, p: Vector2, dir: Vector2) -> void:
	var w: Vector3 = _world_pos(p) + Vector3(0.0, 0.12, 0.0)
	# Räder drehen sich um den gefahrenen Weg (der Drehpunkt liegt auf Radhöhe = Radius)
	var weg: float = node.position.distance_to(w)
	if weg < 1.0 and node.has_meta("platziert"):
		for a in node.get_meta("achsen", []):
			(a as Node3D).rotation.z = fposmod((a as Node3D).rotation.z - weg / maxf(0.05, (a as Node3D).position.y), TAU)
	node.set_meta("platziert", true)
	node.position = w
	node.rotation.y = atan2(-dir.y, dir.x)

## v16.10: kippt Gas-/Bremshebel im Fuehrerstand je nach Fahrmodus. Die Hebel-
## Gruppen liegen mit ihrem Ursprung am Hebel-Fuss, darum reicht rotation.z:
## der Gashebel neigt nach vorn (+X, negative Rotation), der Bremshebel nach
## hinten. Der Modus bleibt erhalten, bis er sich aendert - so bleibt z.B. der
## Bremshebel unten stehen, solange [S] am Halt festgehalten wird.
func _animate_hebel(node: Node3D, t: TrainEntity) -> void:
	var loco := node.get_node_or_null("Loco") as Node3D
	if loco == null: return
	var hg := loco.get_meta("hebel_gas", null) as Node3D
	var hb := loco.get_meta("hebel_bremse", null) as Node3D
	if hg == null and hb == null: return
	var mode: int = int(node.get_meta("hebel_mode", 0))   # 1 = Gas, 2 = Bremse
	var prev: float = float(node.get_meta("prev_speed", t.speed))
	var dv: float = t.speed - prev
	if not t.manual:
		mode = 0
	elif dv > 0.002:
		mode = 1
	elif dv < -0.002:
		mode = 2
	# dv ~ 0: Modus bleibt (Fahren mit [W] gehalten / Bremse am Halt festgehalten)
	node.set_meta("hebel_mode", mode)
	node.set_meta("prev_speed", t.speed)
	var dt: float = minf(1.0, 8.0 * get_process_delta_time())
	var hg_target: float = -0.45 if mode == 1 else 0.0
	var hb_target: float = 0.45 if mode == 2 else 0.0
	if hg != null: hg.rotation.z = lerpf(hg.rotation.z, hg_target, dt)
	if hb != null: hb.rotation.z = lerpf(hb.rotation.z, hb_target, dt)

func _update_trains() -> void:
	var alive: Dictionary = {}
	for tv in RailSys.trains:
		var t: TrainEntity = tv
		alive[t.id] = true
		var node: Node3D = _train_nodes.get(t.id) as Node3D
		if node != null and (int(node.get_meta("line_id", -2)) != t.line_id or int(node.get_meta("wagons", -1)) != t.wagons):
			node.queue_free(); node = null; _train_nodes.erase(t.id)   # Farbe/Länge hat sich geändert
		if node == null:
			node = _make_train_node(t); add_child(node); _train_nodes[t.id] = node
		var spur: Dictionary = _spur(t)
		var kopf: Array = _spur_punkt(t, spur, 0.0)
		_place_part(node.get_node("Loco") as Node3D, kopf[0], kopf[1])
		for i in t.wagons:
			# Wagen liegt zwischen seinen beiden Achsen, so knickt er in Kurven nicht ruckartig um
			var vorn: Array = _spur_punkt(t, spur, _wagon_dist(i) - 0.17); var hinten: Array = _spur_punkt(t, spur, _wagon_dist(i) + 0.17)
			var pv: Vector2 = vorn[0]; var ph: Vector2 = hinten[0]
			var wn := node.get_node("Wagon%d" % i) as Node3D
			_place_part(wn, (pv + ph) * 0.5, (pv - ph).normalized() if pv.distance_to(ph) > 0.05 else vorn[1] as Vector2)
			var ld := wn.get_meta("ladung", null) as Node3D
			if ld != null: ld.visible = t.cargo_total() > float(i) * RailSys.TRAIN_CAPACITY_PER_WAGON
		_animate_hebel(node, t)
		# im Depot geparkte Züge (ohne Linie) stehen sichtbar, laufen aber nicht
	for id in _train_nodes.keys():
		if not alive.has(id):
			(_train_nodes[id] as Node).queue_free(); _train_nodes.erase(id)
