class_name WorkRewards
extends RefCounted
## Was ein Minispiel im Gebäude einbringt und kostet (v16.26). Alles wird aus BuildingData berechnet, damit Änderungen dort automatisch passen.
## Eine perfekte Runde bringt so viel wie eine Minute Produktion bei voller Besetzung und verbraucht nur die Hälfte der Rohstoffe.

const SEKUNDEN: float = 60.0
const MINDESTENS: Dictionary = {"MEAT": 8.0, "STEEL": 5.0, "MACHINES": 3.0}
const LAGER_ANTEIL: float = 1.0 / 3.0           # höchstens ein Drittel des Lagers je Runde
const MITMACHEN: float = 0.4                    # so viel gibt es fürs Mitmachen, der Rest nach Können
const ROHSTOFF_ANTEIL: float = 0.5
const SAMMLER_TAKT: float = 0.35                # wie BuildingEntity: Menge je Arbeiter und Sekunde

## Höchster Ertrag einer Runde, noch ohne Blick auf Rohstoffe und Platz.
static func hoechstens(b: BuildingEntity, ware: String) -> float:
	var m: float = 0.0
	if BuildingData.PRODUCTION_CHAINS.has(ware):
		var k: Dictionary = BuildingData.PRODUCTION_CHAINS[ware]
		m = float(k["output"]) / float(k["time"]) * b.production_speed * SEKUNDEN
	else:
		m = b.production_speed * maxf(1.0, float(b.max_workers)) * SAMMLER_TAKT * SEKUNDEN
	m = maxf(m, float(MINDESTENS.get(ware, 0.0)))
	return minf(m, float(ResourceSys.pool_info(b.colony_id).get("capacity", 100.0)) * LAGER_ANTEIL)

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
	var i: Dictionary = ResourceSys.pool_info(b.colony_id)
	var frei: float = maxf(0.0, float(i["capacity"]) - float(i["stored"]))
	var k: Dictionary = kosten(ware, 1.0)
	for r in k: frei += float(k[r])
	return frei

## Runde abrechnen. guete = Können 0..1, grenze = moeglich()["menge"] beim Start. Gibt {"menge": wirklich eingelagert, "voll": Lager war voll} zurück.
static func abrechnen(b: BuildingEntity, ware: String, guete: float, grenze: float) -> Dictionary:
	var alt: int = ResourceSys.current_colony
	ResourceSys.use_colony(b.colony_id)
	var menge: float = maxf(1.0, roundf(grenze * (MITMACHEN + (1.0 - MITMACHEN) * clampf(guete, 0.0, 1.0))))
	var k: Dictionary = kosten(ware, menge)
	for r in k:                                                         # während der Runde kann das Lager leerer geworden sein
		var da: float = float(ResourceSys.resources.get(r, 0.0))
		if da < float(k[r]): menge = floorf(menge * da / float(k[r])); k = kosten(ware, menge)
	var bonus: float = menge * PlayerAccessories.get_boost_mult("minigame_reward_mult") * (1.0 + TechTreeSys.get_global_bonus("minigame_reward_mult"))
	bonus = roundf(bonus + PlayerAccessories.get_boost_flat("minigame_flat_bonus")) if menge > 0.0 else 0.0
	# Verbrauchte Rohstoffe machen Platz. Passt trotzdem nicht alles hinein, wird entsprechend weniger verarbeitet.
	var platz: float = INF if GameState.dev_unlimited_storage else ResourceSys.get_free_space()
	for r in k: platz += float(k[r])
	var voll: bool = bonus > platz
	if voll and bonus > 0.0:
		var teil: float = platz / bonus; bonus = platz
		for r in k: k[r] = float(k[r]) * teil
	for r in k: ResourceSys.remove(str(r), minf(float(k[r]), float(ResourceSys.resources.get(r, 0.0))))
	var drin: float = ResourceSys.add(ware, bonus)
	ResourceSys.use_colony(alt)
	return {"menge": drin, "voll": voll}
