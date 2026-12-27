class_name WorkRewards
extends RefCounted
## Was ein Minispiel im Gebäude einbringt und kostet (v16.26). Alles wird aus BuildingData berechnet, damit Änderungen dort automatisch passen.
## Eine perfekte Runde bringt so viel wie eine Minute Produktion bei voller Besetzung und verbraucht nur die Hälfte der Rohstoffe.

const SEKUNDEN: float = 60.0
const MINDESTENS: Dictionary = {"MEAT": 8.0, "STEEL": 5.0, "MACHINES": 3.0}
const LAGER_ANTEIL: float = 1.0 / 3.0           # höchstens ein Drittel des Lagers je Runde
const MITMACHEN: float = 0.4                    # so viel gibt es fürs Mitmachen, der Rest nach Können
const ROHSTOFF_ANTEIL: float = 0.5
const DRAUSSEN: float = 0.5                     # am Baum, Fels oder Ufer gibt es halb so viel wie im Gebäude
const BAU_ANTEIL: float = 0.5                   # höchstens die halbe Baustelle je Runde
## Welches Gebäude gibt draußen den Maßstab vor?
const VORBILD: Dictionary = {"WOOD": "LUMBERJACK", "STONE": "QUARRY", "BERRIES": "BERRY_GATHERER", "WATER": "WELL", "IRON": "IRON_MINE"}
const SAMMLER_TAKT: float = 0.35                # wie BuildingEntity: Menge je Arbeiter und Sekunde

## Höchster Ertrag einer Runde, noch ohne Blick auf Rohstoffe und Platz.
static func hoechstens(b: BuildingEntity, ware: String) -> float:
	if ware == "BUILD":
		var s: BuildingEntity = baustelle(b)
		return bau_menge(s) if s != null else minf(FERTIGTEILE_RUNDE, FERTIGTEILE_MAX - b.fertigteile)
	var m: float = 0.0
	if BuildingData.PRODUCTION_CHAINS.has(ware):
		var k: Dictionary = BuildingData.PRODUCTION_CHAINS[ware]
		m = float(k["output"]) / float(k["time"]) * b.production_speed * SEKUNDEN
	else:
		m = b.production_speed * maxf(1.0, float(b.max_workers)) * SAMMLER_TAKT * SEKUNDEN
	m = maxf(m, float(MINDESTENS.get(ware, 0.0)))
	return _begrenzt(ware, m, b.colony_id)

static func _begrenzt(ware: String, m: float, kolonie: int) -> float:
	if ware == "SCIENCE": return m                                      # Wissen braucht kein Lager
	return minf(m, float(ResourceSys.pool_info(kolonie).get("water_capacity" if ware == "WATER" else "capacity", 100.0)) * LAGER_ANTEIL)

static func name_von(ware: String) -> String:
	return "Baufortschritt" if ware == "BUILD" else BuildingData.res_name(ware)

static func zeichen(ware: String) -> String:
	return "🏗️" if ware == "BUILD" else str(BuildingData.RESOURCE_ICONS.get(ware, ""))

## Rohstoffe für diese Menge.
static func kosten(ware: String, menge: float) -> Dictionary:
	var aus: Dictionary = {}
	if not BuildingData.PRODUCTION_CHAINS.has(ware): return aus
	var k: Dictionary = BuildingData.PRODUCTION_CHAINS[ware]
	for r in (k["inputs"] as Dictionary): aus[r] = menge * float(k["inputs"][r]) / float(k["output"]) * ROHSTOFF_ANTEIL
	return aus

## Wie viel geht mit den Rohstoffen im Lager? {"menge": x, "fehlt": [Namen]}
static func moeglich(b: BuildingEntity, ware: String) -> Dictionary:
	var menge: float = hoechstens(b, ware); var fehlt: Array = []
	if ware == "BUILD" and menge <= 0.0: return {"menge": 0.0, "fehlt": ["eine Baustelle, alle Fertigteile sind schon gebaut"]}
	var je: Dictionary = kosten(ware, 1.0)
	for r in je:
		var da: float = _bestand(b.colony_id, str(r))
		if da < float(je[r]): fehlt.append(BuildingData.res_name(str(r)))
		menge = minf(menge, da / float(je[r]))
	return {"menge": menge if fehlt.is_empty() else 0.0, "fehlt": fehlt}

static func _bestand(kolonie: int, r: String) -> float:
	var alt: int = ResourceSys.current_colony
	ResourceSys.use_colony(kolonie)
	var m: float = float(ResourceSys.resources.get(r, 0.0))
	ResourceSys.use_colony(alt)
	return m

## Freier Platz im Lager der Kolonie; Rohstoffe, die dabei verbraucht werden, zählen als frei.
static func platz(b: BuildingEntity, ware: String) -> float:
	if ware in ["SCIENCE", "BUILD"]: return INF
	var i: Dictionary = ResourceSys.pool_info(b.colony_id)
	if ware == "WATER": return maxf(0.0, float(i["water_capacity"]) - float(i["water"]))
	var frei: float = maxf(0.0, float(i["capacity"]) - float(i["stored"]))
	var k: Dictionary = kosten(ware, 1.0)
	for r in k: frei += float(k[r])
	return maxf(0.0, frei - maxf(0.0, float(i["stored"]) - float(i["capacity"])))

## Runde abrechnen. guete = Können 0..1, grenze = moeglich()["menge"] beim Start. Gibt {"menge": wirklich eingelagert, "voll": Lager war voll} zurück.
static func abrechnen(b: BuildingEntity, ware: String, guete: float, grenze: float) -> Dictionary:
	if ware == "BUILD":
		var s: BuildingEntity = baustelle(b)
		if s != null: return bauen(s, guete, grenze)
		var m: float = minf(_mit_bonus(_nach_koennen(guete, grenze)), FERTIGTEILE_MAX - b.fertigteile)
		b.fertigteile += m
		return {"menge": m, "voll": false}
	var alt: int = ResourceSys.current_colony
	ResourceSys.use_colony(b.colony_id)
	var menge: float = _nach_koennen(guete, grenze)
	var k: Dictionary = kosten(ware, menge)
	for r in k:                                                         # während der Runde kann das Lager leerer geworden sein
		var da: float = float(ResourceSys.resources.get(r, 0.0))
		if da < float(k[r]): menge = floorf(menge * da / float(k[r])); k = kosten(ware, menge)
	var bonus: float = _mit_bonus(menge)
	# Verbrauchte Rohstoffe machen Platz. Passt trotzdem nicht alles hinein, wird entsprechend weniger verarbeitet.
	var platz: float = _frei(ware)
	for r in k: platz += float(k[r])
	if platz < INF and ware != "WATER": platz = maxf(0.0, platz - maxf(0.0, ResourceSys.get_total_stored() - ResourceSys.storage_capacity))   # überfülltes Lager
	var voll: bool = bonus > platz
	if voll and bonus > 0.0:
		var teil: float = platz / bonus; bonus = platz
		for r in k: k[r] = float(k[r]) * teil
	for r in k: ResourceSys.remove(str(r), minf(float(k[r]), float(ResourceSys.resources.get(r, 0.0))))
	var drin: float = _einlagern(ware, bonus)
	ResourceSys.use_colony(alt)
	return {"menge": drin, "voll": voll}

static func _nach_koennen(guete: float, grenze: float) -> float:
	return maxf(1.0, roundf(grenze * (MITMACHEN + (1.0 - MITMACHEN) * clampf(guete, 0.0, 1.0))))

static func _mit_bonus(menge: float) -> float:
	if menge <= 0.0: return 0.0
	var m: float = menge * PlayerAccessories.get_boost_mult("minigame_reward_mult") * (1.0 + TechTreeSys.get_global_bonus("minigame_reward_mult"))
	return roundf(m + PlayerAccessories.get_boost_flat("minigame_flat_bonus"))

static func _frei(ware: String) -> float:
	if ware == "SCIENCE" or (ware != "WATER" and GameState.dev_unlimited_storage): return INF
	return maxf(0.0, ResourceSys.water_capacity - ResourceSys.water) if ware == "WATER" else ResourceSys.get_free_space()

## In die gerade aktive Kolonie buchen, gibt die wirklich eingelagerte Menge zurück.
static func _einlagern(ware: String, menge: float) -> float:
	match ware:
		"SCIENCE":
			ResourceSys.add_science(menge); return menge
		"WATER":
			var vor: float = ResourceSys.water
			ResourceSys.add_water(menge); return ResourceSys.water - vor
	return ResourceSys.add(ware, menge)

# ── Baustellen ──────────────────────────────────────────────────────────────

const FERTIGTEILE_RUNDE: float = 25.0           # ohne Baustelle baut man im Bauhof Fertigteile vor
const FERTIGTEILE_MAX: float = 100.0

## Nächste Baustelle derselben Kolonie, an der noch etwas zu tun ist. Solche mit allem Material zuerst, sonst wird schon vorgearbeitet
## (fertig wird das Haus erst, wenn auch das Material da ist).
static func baustelle(b: BuildingEntity) -> BuildingEntity:
	var best: BuildingEntity = null; var best_d: float = INF
	for e in BuildingSys.get_construction_sites():
		var s: BuildingEntity = e as BuildingEntity
		if s == null or s.colony_id != b.colony_id or not zu_tun(s): continue
		var d: float = Vector2(s.tile_x - b.tile_x, s.tile_y - b.tile_y).length() + (0.0 if s.is_fully_supplied() else 1000.0)
		if d < best_d: best_d = d; best = s
	return best

static func zu_tun(s: BuildingEntity) -> bool:
	return s != null and s.is_under_construction and s.construction_work_needed - s.construction_progress > 0.5

static func bau_menge(s: BuildingEntity) -> float:
	if s == null: return 0.0
	return maxf(1.0, minf(s.construction_work_needed - s.construction_progress, s.construction_work_needed * BAU_ANTEIL))

## Vorgebaute Fertigteile gehen an die nächste Baustelle der Kolonie (GameController._process_construction).
static func fertigteile_liefern() -> void:
	for e in BuildingSys.buildings:
		var b: BuildingEntity = e as BuildingEntity
		if b.fertigteile <= 0.0: continue
		var s: BuildingEntity = baustelle(b)
		if s == null: continue
		var m: float = minf(b.fertigteile, s.construction_work_needed - s.construction_progress)
		s.construction_progress += m; b.fertigteile -= m
		GameState.notify("%d Fertigteile an die Baustelle %s geliefert" % [roundi(m), s.name], Color(0.45, 0.8, 0.5))

## Fortschritt gutschreiben. Fertig wird das Haus im normalen Baubetrieb (GameController._process_construction).
static func bauen(s: BuildingEntity, guete: float, grenze: float) -> Dictionary:
	if s == null or not s.is_under_construction: return {"menge": 0.0, "voll": false}
	var m: float = minf(_mit_bonus(_nach_koennen(guete, grenze)), maxf(0.0, s.construction_work_needed - s.construction_progress))
	s.construction_progress += m
	return {"menge": m, "voll": false}

# ── Draußen an Baum, Fels, Busch und Ufer ───────────────────────────────────

## Höchster Ertrag draußen. knoten = Vorkommen der Kachel, leer = unerschöpflich (Wasser).
static func draussen(ware: String, knoten: Dictionary) -> float:
	var d: Dictionary = BuildingData.get_building(str(VORBILD[ware]))
	var m: float = float(d["production_speed"]) * float(d["max_workers"]) * SAMMLER_TAKT * SEKUNDEN * DRAUSSEN
	m = _begrenzt(ware, m, ResourceSys.current_colony)
	return m if knoten.is_empty() else minf(m, float(knoten.get("amount", 0.0)))

## Wie abrechnen(), nimmt die Menge aus dem Vorkommen. "leer" = es ist dabei erschöpft worden.
static func abrechnen_draussen(ware: String, guete: float, grenze: float, knoten: Dictionary) -> Dictionary:
	var m: float = _nach_koennen(guete, grenze)
	if not knoten.is_empty(): m = minf(m, float(knoten.get("amount", 0.0)))
	var bonus: float = _mit_bonus(m)
	var drin: float = _einlagern(ware, bonus)
	var leer: bool = false
	if not knoten.is_empty() and bonus > 0.0:
		knoten["amount"] = float(knoten["amount"]) - m * drin / bonus
		if float(knoten["amount"]) <= 0.5:
			leer = not bool(knoten.get("depleted", false))
			knoten["depleted"] = true; knoten["regen_timer"] = 0.0
	return {"menge": drin, "voll": drin < bonus - 0.01, "leer": leer}
