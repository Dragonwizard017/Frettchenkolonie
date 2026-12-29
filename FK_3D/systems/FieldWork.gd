class_name FieldWork
extends RefCounted
## Arbeit draußen an der Quelle: Bauernhof, Försterei, Jagdhütte und Bewässerung schicken ihre Arbeiter hinaus.
## Das Ergebnis (geerntetes Feld, neuer Baum) entsteht erst, wenn das Frettchen dort fertig ist. Den Ablauf selbst
## (hinlaufen, arbeiten, zurücktragen) macht FerretEntity._update_draussen(), hier steht nur, was es wo zu tun gibt.
## Holz, Stein, Beeren und Eisen haben eigene Quellen im Gelände, siehe FerretEntity.NODE_RESOURCE_TYPES.

## Aufgabe -> Bewegung und Dauer in Sekunden (bei Tempo 1)
const AUFGABEN: Dictionary = {
	"ERNTEN": {"clip": "Mow", "dauer": 3.2}, "SAEEN": {"clip": "Sow", "dauer": 2.6}, "PFLEGEN": {"clip": "Hoe", "dauer": 6.0},
	"PFLANZEN": {"clip": "Plant", "dauer": 6.0}, "JAGEN": {"clip": "Shoot", "dauer": 6.0}, "GIESSEN": {"clip": "Water", "dauer": 6.0}}
const FELDER_JE_KORB: int = 2                   # so viele Felder erntet ein Frettchen, bevor es den Korb zum Hof trägt
const JAGD_RADIUS: int = 6

static func hat(b: BuildingEntity) -> bool:
	return b.btype in ["FARMHOUSE", "FORESTER", "HUNTER"] or b.id == "IRRIGATION"

static func dauer(aufgabe: String, b: BuildingEntity) -> float:
	var tempo: float = b.production_speed * b.get_worker_efficiency() if aufgabe in ["ERNTEN", "SAEEN"] else (1.0 + 0.5 * (b.level - 1) if aufgabe == "PFLANZEN" else 1.0)
	return float((AUFGABEN[aufgabe] as Dictionary)["dauer"]) / maxf(0.1, tempo)

## Kacheln, an denen schon ein anderes Frettchen derselben Gebäudeart arbeitet
static func _belegt(fe: FerretEntity, b: BuildingEntity) -> Dictionary:
	var aus: Dictionary = {}
	for e in BuildingSys.buildings:
		if (e as BuildingEntity).btype != b.btype: continue
		for w in (e as BuildingEntity).assigned_workers:
			var f: FerretEntity = w as FerretEntity
			if f != fe and f.work_state in ["TO_NODE", "HARVESTING"]: aus[f.harvest_tile] = true
	return aus

## Nächste Aufgabe: [Aufgabe, Kachel] oder [] = gerade nichts zu tun
static func suche(fe: FerretEntity, b: BuildingEntity, world: Array) -> Array:
	var belegt: Dictionary = _belegt(fe, b)
	match b.btype:
		"FARMHOUSE":
			for paar in [["ERNTEN", "READY"], ["SAEEN", "EMPTY"], ["PFLEGEN", "GROWING"]]:
				if paar[0] == "ERNTEN" and b.is_local_storage_full(): continue
				if paar[0] != "ERNTEN" and fe.korb > 0: return []          # erst den Korb heimbringen
				var orte: Array = _felder(b, str(paar[1]), belegt)
				if orte.is_empty(): continue
				return [paar[0], _nah(orte, fe.pos, 5 if paar[0] == "PFLEGEN" else 1)]
		"FORESTER":
			var frei: Array = b.waldplaetze(world).filter(func(p): return not belegt.has(p))
			if not frei.is_empty(): return ["PFLANZEN", _nah(frei, fe.pos, 12)]
		"HUNTER":
			var wald: Array = _jagdplaetze(b, world, belegt)
			if not wald.is_empty(): return ["JAGEN", wald[randi() % wald.size()]]
		_:
			var nass: Array = []
			for f in FarmSys.fields.values():
				var p := Vector2i(int(f["tile_x"]), int(f["tile_y"]))
				if str(f["state"]) == "GROWING" and FarmSys.is_watered(p.x, p.y) and not belegt.has(p) \
						and Vector2(p - Vector2i(b.tile_x, b.tile_y)).length() <= float(b.collection_radius): nass.append(p)
			if not nass.is_empty(): return ["GIESSEN", _nah(nass, fe.pos, 5)]
	return []

static func _felder(b: BuildingEntity, stand: String, belegt: Dictionary) -> Array:
	var aus: Array = []
	for f in FarmSys.fields.values():
		if int(f.get("district_id", 0)) != b.district_id or str(f.get("state", "")) != stand: continue
		var p := Vector2i(int(f["tile_x"]), int(f["tile_y"]))
		if not belegt.has(p): aus.append(p)
	return aus

static func _jagdplaetze(b: BuildingEntity, world: Array, belegt: Dictionary) -> Array:
	var wald: Array = []; var sonst: Array = []
	for dx in range(-JAGD_RADIUS, JAGD_RADIUS + 1):
		for dy in range(-JAGD_RADIUS, JAGD_RADIUS + 1):
			var p := Vector2i(b.tile_x + dx, b.tile_y + dy)
			if maxi(absi(dx), absi(dy)) < 2 or belegt.has(p) or p.x < 0 or p.y < 0 or p.x >= world.size() or p.y >= (world[p.x] as Array).size(): continue
			var t: Dictionary = (world[p.x] as Array)[p.y]
			if t.get("building") != null or str(t.get("biome", "")) == "WATER": continue
			(wald if str(t.get("biome", "")) == "FOREST" else sonst).append(p)
	return wald if not wald.is_empty() else sonst

## Eine der `auswahl` nächsten Kacheln
static func _nah(orte: Array, pos: Vector2, auswahl: int) -> Vector2i:
	orte.sort_custom(func(a, c): return Vector2(a).distance_squared_to(pos) < Vector2(c).distance_squared_to(pos))
	return orte[randi() % mini(auswahl, orte.size())]

## Lohnt sich die Aufgabe noch? (Feld entfernt, schon geerntet, Haus auf den Platz gebaut ...)
static func gueltig(aufgabe: String, p: Vector2i, world: Array) -> bool:
	if p.x < 0 or p.y < 0 or p.x >= world.size() or p.y >= (world[p.x] as Array).size(): return false
	match aufgabe:
		"ERNTEN", "SAEEN", "PFLEGEN", "GIESSEN":
			var f = FarmSys.get_field(p.x, p.y)
			if f == null: return false
			var stand: String = str((f as Dictionary)["state"])
			return stand == ("READY" if aufgabe == "ERNTEN" else ("EMPTY" if aufgabe == "SAEEN" else "GROWING"))
		"PFLANZEN": return BuildingEntity.waldboden_frei((world[p.x] as Array)[p.y])
	return ((world[p.x] as Array)[p.y] as Dictionary).get("building") == null

## Das Frettchen ist fertig: Jetzt ändert sich die Welt.
static func fertig(fe: FerretEntity, b: BuildingEntity, world: Array) -> void:
	var p: Vector2i = fe.harvest_tile
	match fe.aufgabe:
		"ERNTEN":
			FarmSys.setze(p.x, p.y, "EMPTY")
			b.local_add(b.collects_resource if b.collects_resource != "" else "WHEAT", BuildingEntity.FARMHOUSE_HARVEST_YIELD * b.ertrag * (1.0 + b.get_worker_trait_bonus()))
			fe.korb += 1
		"SAEEN": FarmSys.setze(p.x, p.y, "GROWING")
		"PFLANZEN": b.baum_setzen((world[p.x] as Array)[p.y])
		"JAGEN": fe.korb += 1

## Muss das Frettchen jetzt zurück zum Gebäude?
static func heim(fe: FerretEntity, b: BuildingEntity) -> bool:
	return fe.korb >= (1 if b.btype == "HUNTER" else FELDER_JE_KORB) or (b.is_local_storage_full() and not b.has_hauler())

## Ware im Korb auf dem Heimweg
static func ware(fe: FerretEntity, b: BuildingEntity) -> String:
	if fe.korb <= 0: return ""
	return "MEAT" if b.btype == "HUNTER" else "WHEAT"
