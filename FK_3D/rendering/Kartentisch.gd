class_name Kartentisch
extends Node3D
## Die ganze Karte als Modell auf dem Tisch im Kartenraum des Frettchenbaums (v16.51): Gelände, Nebel, Gebäude, Gleise, fahrende Züge
## und jedes Frettchen als kleiner Punkt. Das Gelände entsteht zeilenweise über mehrere Bilder, damit beim Betreten nichts ruckelt.

const SEITE: float = 2.62                       # so groß ist die Karte auf dem Tisch
const NEBEL := Color(0.80, 0.77, 0.70)
const FARBE: Dictionary = {"WATER": Color(0.22, 0.48, 0.78), "BEACH": Color(0.86, 0.76, 0.50), "PLAINS": Color(0.44, 0.66, 0.30),
	"FOREST": Color(0.20, 0.45, 0.22), "HILLS": Color(0.56, 0.58, 0.34), "MOUNTAIN": Color(0.50, 0.48, 0.48)}

var an: bool = false
var _gelaende: MeshInstance3D = null
var _haeuser: MultiMeshInstance3D = null
var _daecher: MultiMeshInstance3D = null
var _gleise: MultiMeshInstance3D = null
var _punkte: MultiMeshInstance3D = null         # Frettchen und Züge
var _r: WorldRenderer3D = null
var _gc: Node = null
var _mass: float = 0.05                         # Tischmeter je Kachel
var _schritt: int = 1                           # auf riesigen Karten steht ein Feld für mehrere Kacheln
var _tief: float = 0.0                          # tiefster und höchster Punkt der Karte: Berge sind auf jedem Tisch gleich hoch
var _hub: float = 0.01
var _zeile: int = -1                            # -1 = fertig
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _f := PackedColorArray()
var _stand: String = ""; var _stand_haus: String = ""
var _warten: float = 0.0

func _ready() -> void:
	_gc = get_tree().root.find_child("GameScreen", true, false)
	_r = _gc.get("renderer") as WorldRenderer3D if _gc != null else null
	_gelaende = MeshInstance3D.new(); add_child(_gelaende)
	var haus := BoxMesh.new(); haus.size = Vector3.ONE
	var dach := PrismMesh.new(); dach.size = Vector3.ONE
	_haeuser = _viele(haus); _daecher = _viele(dach)
	_gleise = _viele(haus)
	var kugel := SphereMesh.new(); kugel.radius = 0.5; kugel.height = 1.0; kugel.radial_segments = 8; kugel.rings = 4
	_punkte = _viele(kugel)
	for m in [_gelaende, _haeuser, _daecher, _gleise, _punkte]: DoorPortal.auf_ebene(m, InteriorRoom.EBENE)

static func _stoff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.9
	return m

func _viele(n: PrimitiveMesh) -> MultiMeshInstance3D:
	n.material = _stoff()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = n
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; add_child(i)
	return i

func _process(dt: float) -> void:
	if not an or _r == null or _r.world.is_empty(): return
	_warten -= dt
	if _warten <= 0.0 and _zeile < 0:
		_warten = 1.5
		var s: String = "%d %d %d %d" % [_r.world_w, _r.world_h, ExploreSys.revealed_count, int(ExploreSys.enabled)]
		if s != _stand: _stand = s; _stand_haus = ""; _anfangen()
		elif _stand_haus != _haus_stand(): _stand_haus = _haus_stand(); _haeuser_stellen()
	if _zeile >= 0: _weiter()
	_beweglich()

func _haus_stand() -> String:
	var summe: int = 0
	for b in BuildingSys.buildings: summe += (b as BuildingEntity).level * 7 + int((b as BuildingEntity).is_under_construction)
	return "%d %d %d" % [BuildingSys.buildings.size(), summe, RailSys.rails.size()]

## Kachel (auch Zwischenwerte) -> Punkt auf dem Tisch
func stelle(x: float, y: float, h: float = 0.0) -> Vector3:
	return Vector3((x + 0.5 - _r.world_w * 0.5) * _mass, h, (y + 0.5 - _r.world_h * 0.5) * _mass)

func hoehe(x: int, y: int) -> float:
	if not ExploreSys.is_revealed(x, y): return 0.075 + 0.012 * sin(x * 1.7 + y * 0.9) * cos(y * 1.3)
	return 0.03 + maxf(0.0, _r.tile_to_world3d(x, y).y - _tief) * _hub

func _anfangen() -> void:
	var w: int = maxi(_r.world_w, _r.world_h); _mass = SEITE / w; _schritt = maxi(1, ceili(w / 90.0)); _zeile = 0
	_tief = 1e9; var hoch: float = -1e9
	for x in range(0, _r.world_w, 2):
		for y in range(0, _r.world_h, 2): var h: float = _r.tile_to_world3d(x, y).y; _tief = minf(_tief, h); hoch = maxf(hoch, h)
	_hub = minf(0.20 / maxf(1.0, hoch - _tief), _mass / WorldRenderer3D.TILE_SIZE * 1.2)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _f = PackedColorArray()

func _feld(x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= _r.world_w or y >= _r.world_h: return 0.0
	return hoehe(x, y)

func _flaeche(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, f: Color) -> void:
	_v.append_array([a, b, c, a, c, d]); _n.append_array([n, n, n, n, n, n]); _f.append_array([f, f, f, f, f, f])

func _weiter() -> void:
	for i in 6:
		var x: int = _zeile
		if x >= _r.world_w: _fertig(); return
		_zeile += _schritt
		for y in range(0, _r.world_h, _schritt):
			var k: Dictionary = (_r.world[x] as Array)[y] as Dictionary
			var h: float = _feld(x, y); var f: Color = NEBEL
			if ExploreSys.is_revealed(x, y): f = FARBE.get(str(k.get("biome", "")), FARBE["PLAINS"])
			f = f.darkened(0.06 * float((x / _schritt + y / _schritt) % 2) + 0.05 * absf(sin(x * 12.9 + y * 78.2)))
			var a: Vector3 = stelle(x - 0.5, y - 0.5, h); var g: float = _schritt * _mass; var b: Vector3 = a + Vector3(g, 0, g)
			_flaeche(a, Vector3(b.x, h, a.z), b, Vector3(a.x, h, b.z), Vector3.UP, f)
			var seite: Color = f.darkened(0.30)
			for r in [[-1, 0], [1, 0], [0, -1], [0, 1]]:                     # Wände nur dort, wo es hinuntergeht
				var u: float = _feld(x + int(r[0]) * _schritt, y + int(r[1]) * _schritt)
				if u >= h - 0.001: continue
				var n := Vector3(r[0], 0, r[1]); var p: Vector3 = a if int(r[0]) + int(r[1]) < 0 else b
				var q: Vector3 = Vector3(b.x, h, a.z) if n == Vector3(0, 0, -1) or n == Vector3(1, 0, 0) else Vector3(a.x, h, b.z)
				if n == Vector3(0, 0, -1) or n == Vector3(0, 0, 1): var z: Vector3 = p; p = q; q = z
				_flaeche(p, q, Vector3(q.x, u, q.z), Vector3(p.x, u, p.z), n, seite)

func _fertig() -> void:
	_zeile = -1
	var teile: Array = []; teile.resize(Mesh.ARRAY_MAX)
	teile[Mesh.ARRAY_VERTEX] = _v; teile[Mesh.ARRAY_NORMAL] = _n; teile[Mesh.ARRAY_COLOR] = _f
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, teile)
	var s: StandardMaterial3D = _stoff(); s.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, s); _gelaende.mesh = m
	_v = PackedVector3Array(); _n = PackedVector3Array(); _f = PackedColorArray()
	_stand_haus = _haus_stand(); _haeuser_stellen()

func _sichtbar(b: BuildingEntity) -> bool:
	return ExploreSys.is_revealed(b.tile_x, b.tile_y) and (not ColonySys.is_npc(b.colony_id) or NeighborSys.is_discovered(b.colony_id))

func _haeuser_stellen() -> void:
	var g: float = maxf(_mass, 0.028); var w: Array = []; var d: Array = []
	for e in BuildingSys.buildings:
		var b: BuildingEntity = e
		if not _sichtbar(b): continue
		var o: Vector3 = stelle(b.tile_x, b.tile_y, hoehe(b.tile_x, b.tile_y))
		if b.btype == "TOWN_HALL":                                       # der Frettchenbaum überragt alles
			var hoch: float = g * (1.6 + 0.35 * b.level)
			w.append([Vector3(g * 0.55, hoch, g * 0.55), o + Vector3.UP * hoch * 0.5, Color(0.45, 0.28, 0.16)])
			for i in 3: d.append([Vector3(g * (2.6 - 0.7 * i), g * 1.1, g * (2.6 - 0.7 * i)), o + Vector3.UP * (hoch + g * 0.62 * i), Color(0.33, 0.58, 0.22).lightened(0.10 * i)])
			continue
		var hell: float = 0.45 if b.is_under_construction else 1.0
		var h2: float = g * (0.42 + 0.09 * b.level) * hell
		w.append([Vector3(g * 0.72, h2, g * 0.62), o + Vector3.UP * h2 * 0.5, Color(0.93, 0.85, 0.68)])
		if not b.is_under_construction: d.append([Vector3(g * 0.92, g * 0.42, g * 0.82), o + Vector3.UP * (h2 + g * 0.21), ColonySys.get_color_of(b.colony_id).lerp(Color(0.78, 0.33, 0.22), 0.55)])
	_fuellen(_haeuser, w); _fuellen(_daecher, d)
	var s: Array = []
	for k in RailSys.rails:
		var v: Vector2i = RailSys.key_vec(int(k))
		s.append([Vector3(_mass * 0.8, 0.006, _mass * 0.8), stelle(v.x, v.y, hoehe(v.x, v.y) + 0.004), Color(0.36, 0.25, 0.20)])
	_fuellen(_gleise, s)

func _fuellen(i: MultiMeshInstance3D, was: Array) -> void:
	var m: MultiMesh = i.multimesh
	if m.instance_count < was.size(): m.instance_count = was.size() + 16
	m.visible_instance_count = was.size()
	for k in was.size():
		m.set_instance_transform(k, Transform3D(Basis.from_scale(was[k][0]), was[k][1])); m.set_instance_color(k, was[k][2])

func _beweglich() -> void:
	if _stand_haus == "": return
	var w: Array = []; var g: float = maxf(_mass * 0.32, 0.013)
	for t in RailSys.trains:
		var z: TrainEntity = t; var hier := Vector2i(roundi(z.head.x), roundi(z.head.y))
		w.append([Vector3.ONE * g * 2.6, stelle(z.head.x, z.head.y, _feld(hier.x, hier.y) + g), Color(0.85, 0.16, 0.12)])
	for e in PopMgr.ferrets:
		var f: FerretEntity = e
		if ColonySys.is_npc(f.colony_id): continue
		var p: Vector2 = f.pos; var k := Vector2i(roundi(p.x), roundi(p.y))
		w.append([Vector3(g, g * 1.3, g), stelle(p.x, p.y, _feld(k.x, k.y) + g * 0.6), Color(0.98, 0.93, 0.82)])
	_fuellen(_punkte, w)
