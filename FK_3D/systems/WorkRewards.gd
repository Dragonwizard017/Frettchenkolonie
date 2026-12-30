class_name WorkRewards
extends RefCounted
## Was ein Minispiel im Gebäude einbringt und kostet (v16.26). Alles wird aus BuildingData berechnet, damit Änderungen dort automatisch passen.
## Eine perfekte Runde bringt so viel wie eine Minute Produktion bei voller Besetzung und verbraucht nur die Hälfte der Rohstoffe.

const SEKUNDEN: float = 60.0
const MINDESTENS: Dictionary = {"MEAT": 8.0, "STEEL": 5.0, "MACHINES": 3.0}
const LAGER_ANTEIL: float = 1.0 / 3.0           # höchstens ein Drittel des Lagers je Runde
const MITMACHEN: float = 0.4                    # so viel gibt es fürs Mitmachen, der Rest nach Können
const MEISTERSTUECK: float = 0.85               # so gut muss die Runde auf Stufe 5 sein, damit das Stück als Andenken im Raum steht
const ROHSTOFF_ANTEIL: float = 0.5
const DRAUSSEN: float = 0.5                     # am Baum, Fels oder Ufer gibt es halb so viel wie im Gebäude
const BAU_ANTEIL: float = 0.5                   # höchstens die halbe Baustelle je Runde
const BAUM_ANTEIL: float = 0.08                 # der Frettchenbaum ist ein Großbau, da hilft eine Runde nur ein Stück
## Welches Gebäude gibt draußen den Maßstab vor?
const VORBILD: Dictionary = {"WOOD": "LUMBERJACK", "STONE": "QUARRY", "BERRIES": "BERRY_GATHERER", "WATER": "WELL", "IRON": "IRON_MINE"}
const FEST: Dictionary = {"WHEAT": 40.0}         # hängt sonst an den Feldern
## Aufgaben ohne eigene Ware: welche Ware, Name und Zeichen dazu gehören
const AUFGABEN: Dictionary = {"PUMP": ["WATER", "Wasser", "💧"], "PACK": ["", "Waren", "📦"], "DANCE": ["LAUNE", "Laune", "🎵"], "BATH": ["LAUNE", "Laune", "🛁"],
	"STAMP": ["LAUNE", "Laune", "📜"], "BEETE": ["BERRIES", "Beeren", "🌱"], "SCOUT": ["", "", "🔭"],
	"HIDE": ["LAUNE", "Laune", "🧦"], "CRADLE": ["LAUNE", "Laune", "🧸"], "SPOT": ["LAUNE", "Laune", "🎭"], "RINGS": ["LAUNE", "Laune", "🎯"], "CANDLE": ["LAUNE", "Laune", "🕯️"], "POLISH": ["LAUNE", "Laune", "🧽"],
	"SLUICE": ["WATER", "Wasser", "💧"], "SHUNT": ["", "Waren", "🚃"], "STARS": ["", "", "✨"], "PLAN": ["", "Baufortschritt", "📐"], "SEED": ["", "Bäume", "🌲"]}
## Eigenes Spiel, aber dieselbe Wirkung wie eine andere Aufgabe
const WIRKT_WIE: Dictionary = {"SLUICE": "PUMP", "SHUNT": "PACK", "STARS": "SCOUT", "PLAN": "BUILD", "BEETE": "BERRIES"}
const BAEUME: float = 8.0                       # so viele Bäume pflanzt eine perfekte Runde in der Försterei
const LAUNE_RUNDE: float = 15.0                 # so viel Laune bekommt jedes Frettchen der Kolonie höchstens
const FEST_DAUER: float = 120.0                 # so lange hält die Feststimmung danach an (Spielsekunden)
const FEST_TEMPO: float = 0.15                  # so viel schneller arbeitet die Kolonie dabei höchstens
const PACK_RUNDE: float = 60.0
const PACK_FUND: float = 12.0                   # nichts abzuholen: Beim Aufräumen findet sich wenigstens das
const KUNDSCHAFT_RADIUS: float = 5.0
const KUNDSCHAFT_WISSEN: float = 20.0
const SAMMLER_TAKT: float = 0.35                # wie BuildingEntity: Menge je Arbeiter und Sekunde
const JAEGER_TAKT: float = 0.04                 # wie BuildingEntity._hunt()

## Höchster Ertrag einer Runde, noch ohne Blick auf Rohstoffe und Platz.
static func hoechstens(b: BuildingEntity, ware: String) -> float:
	if ist_laune(ware): return LAUNE_RUNDE
	ware = _echt(ware)
	if ware == "SEED": return minf(BAEUME, pflanzstellen(b).size())
	if ware == "BUILD":
		var s: BuildingEntity = baustelle(b)
		return bau_menge(s) if s != null else clampf(FERTIGTEILE_MAX * b.bautempo - b.fertigteile, 0.0, FERTIGTEILE_RUNDE * b.bautempo)
	if ware == "SCOUT": return KUNDSCHAFT_WISSEN if _nebel_ziel(b).x < 0 else roundf(PI * KUNDSCHAFT_RADIUS * KUNDSCHAFT_RADIUS)
	if ware == "PACK":
		var da: float = abzuholen(b.colony_id)
		return minf(PACK_RUNDE * b.ertrag, da) if da >= 1.0 else PACK_FUND
	if ware == "PUMP":                                                   # Reservoir, Wasserrad und Schleuse fördern selbst nichts: so viel wie ein Brunnen
		var d: Dictionary = BuildingData.get_building(VORBILD["WATER"])
		var brunnen: float = float(d["production_speed"]) * float(d["max_workers"]) * SAMMLER_TAKT * SEKUNDEN
		return _begrenzt("WATER", maxf(brunnen * b.ertrag, b.production_speed * b.max_workers * SAMMLER_TAKT * SEKUNDEN if b.collects_resource == "WATER" else 0.0), b.colony_id)
	var m: float = 0.0
	if FEST.has(ware): m = float(FEST[ware]) * b.ertrag
	elif BuildingData.PRODUCTION_CHAINS.has(ware):
		var k: Dictionary = BuildingData.PRODUCTION_CHAINS[ware]
		m = float(k["output"]) / float(k["time"]) * b.production_speed * SEKUNDEN
	else:
		m = b.production_speed * maxf(1.0, float(b.max_workers)) * (JAEGER_TAKT if ware == "MEAT" else SAMMLER_TAKT) * SEKUNDEN
	m = maxf(m, float(MINDESTENS.get(ware, 0.0)))
	return _begrenzt(ware, m, b.colony_id)

static func _begrenzt(ware: String, m: float, kolonie: int) -> float:
	if ware == "SCIENCE": return m                                      # Wissen braucht kein Lager
	return minf(m, float(ResourceSys.pool_info(kolonie).get("water_capacity" if ware == "WATER" else "capacity", 100.0)) * LAGER_ANTEIL)

static func name_von(ware: String) -> String:
	if _echt(ware) == "SCOUT": return "Felder im Nebel" if ExploreSys.enabled and ExploreSys.fraction() < 1.0 else BuildingData.res_name("SCIENCE")
	if AUFGABEN.has(ware): return str(AUFGABEN[ware][1])
	return "Baufortschritt" if ware == "BUILD" else BuildingData.res_name(ware)

## Was die Aufgabe bewirkt: Beete pflegen bringt Beeren, Sternbilder decken Nebel auf ... Alles andere behält seinen Namen.
static func _echt(ware: String) -> String: return str(WIRKT_WIE.get(ware, ware))

static func ist_laune(ware: String) -> bool: return AUFGABEN.has(ware) and AUFGABEN[ware][0] == "LAUNE"

static func zeichen(ware: String) -> String:
	if AUFGABEN.has(ware): return str(AUFGABEN[ware][2])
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
	if _echt(ware) == "BUILD" and menge <= 0.0: return {"menge": 0.0, "fehlt": ["eine Baustelle, alle Fertigteile sind schon gebaut"]}
	if ware == "SEED" and menge <= 0.0: return {"menge": 0.0, "fehlt": ["freier Waldboden in der Nähe, hier wächst schon überall etwas"]}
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
	ware = _echt(ware)
	if ware in ["SCIENCE", "BUILD", "SCOUT", "SEED"] or ist_laune(ware): return INF
	if ware == "PUMP": ware = "WATER"
	var i: Dictionary = ResourceSys.pool_info(b.colony_id)
	if ware == "WATER": return maxf(0.0, float(i["water_capacity"]) - float(i["water"]))
	var frei: float = maxf(0.0, float(i["capacity"]) - float(i["stored"]))
	var k: Dictionary = kosten(ware, 1.0)
	for r in k: frei += float(k[r])
	return maxf(0.0, frei - maxf(0.0, float(i["stored"]) - float(i["capacity"])))

## Runde abrechnen. guete = Können 0..1, grenze = moeglich()["menge"] beim Start. Gibt {"menge": wirklich eingelagert, "voll": Lager war voll} zurück.
## Reine Erinnerung ohne Vorteil im Spiel: steht mit Zahl im Raum (rendering/InteriorStil.gd)
static func _meisterstueck(b: BuildingEntity, ware: String) -> void:
	b.andenken[ware] = int(b.andenken.get(ware, 0)) + 1
	GameState.notify("Meisterstück! Im Raum steht jetzt: %s" % str(InteriorStil.ANDENKEN[ware][4]), Color(0.95, 0.78, 0.35))

static func abrechnen(b: BuildingEntity, ware: String, guete: float, grenze: float) -> Dictionary:
	if b.level >= 5 and guete >= MEISTERSTUECK and InteriorStil.ANDENKEN.has(ware): _meisterstueck(b, ware)
	if ist_laune(ware): return _laune(b, _mit_bonus(_nach_koennen(guete, grenze)), guete)
	ware = _echt(ware)
	if ware == "SEED": return _pflanzen(b, _mit_bonus(_nach_koennen(guete, grenze)))
	if ware == "BUILD":
		var s: BuildingEntity = baustelle(b)
		if s != null: return bauen(s, guete, grenze)
		var m: float = minf(_mit_bonus(_nach_koennen(guete, grenze)), FERTIGTEILE_MAX * b.bautempo - b.fertigteile)
		b.fertigteile += m
		return {"menge": m, "voll": false}
	if ware == "SCOUT" and _nebel_ziel(b).x >= 0: return _aufdecken(b, guete)
	if ware == "PACK": return _abholen(b, _mit_bonus(_nach_koennen(guete, grenze)))
	if ware == "SCOUT": ware = "SCIENCE"
	if ware == "PUMP": ware = "WATER"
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
	if platz < INF and ware != "WATER": platz = maxf(_frei(ware), platz - maxf(0.0, ResourceSys.get_total_stored() - ResourceSys.storage_capacity))   # überfülltes Lager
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

const ZUSAMMEN: float = 1.25                    # Mehrspieler: Arbeitet ein Freund am selben Ort, gibt es für beide ein Viertel mehr
static var gemeinsam: float = 1.0               # gilt nur für die Abrechnung, die gerade läuft

static func _mit_bonus(menge: float) -> float:
	if menge <= 0.0: return 0.0
	var m: float = menge * gemeinsam * (1.0 + TechTreeSys.get_global_bonus("minigame_reward_mult"))
	if Auftraege.fuer_gast: return roundf(m)                             # was ein Gast trägt, weiß der Gastgeber nicht: Seine eigene Kleidung zählt hier nicht
	return roundf(m * PlayerAccessories.get_boost_mult("minigame_reward_mult") + PlayerAccessories.get_boost_flat("minigame_flat_bonus"))

static func _frei(ware: String) -> float:
	if ware == "SCIENCE" or (ware != "WATER" and GameState.dev_unlimited_storage): return INF
	return maxf(0.0, ResourceSys.water_capacity - ResourceSys.water) if ware == "WATER" else ResourceSys.platz_fuer(ware)

## In die gerade aktive Kolonie buchen, gibt die wirklich eingelagerte Menge zurück.
static func _einlagern(ware: String, menge: float) -> float:
	match ware:
		"SCIENCE":
			ResourceSys.add_science(menge); return menge
		"WATER":
			var vor: float = ResourceSys.water
			ResourceSys.add_water(menge); return ResourceSys.water - vor
	return ResourceSys.add(ware, menge)

# ── Aufgaben ohne eigene Ware ───────────────────────────────────────────────

## Tanzen, Baden, Anträge: hebt die Laune aller Frettchen der Kolonie. Steht sie schon auf 100 %, wäre das umsonst.
## Darum gibt es immer auch Feststimmung: Die ganze Kolonie arbeitet eine Weile schneller (PopMgr.feste).
static func _laune(b: BuildingEntity, m: float, guete: float) -> Dictionary:
	var summe: float = 0.0; var vorher: float = 0.0; var n: int = 0
	for e in PopMgr.ferrets:
		var f: FerretEntity = e as FerretEntity
		if f.colony_id != b.colony_id: continue
		var alt: float = float(f.needs.get("happiness", 50.0)); var neu: float = minf(100.0, alt + m)
		f.needs["happiness"] = neu; summe += neu - alt; vorher += alt; n += 1
	var von: float = vorher / maxf(1.0, n); var plus: float = summe / maxf(1.0, n)
	var tempo: float = FEST_TEMPO * (MITMACHEN + (1.0 - MITMACHEN) * clampf(guete, 0.0, 1.0))
	PopMgr.fest_feiern(b.colony_id, tempo, FEST_DAUER)
	return {"menge": roundf(plus), "voll": false, "von": von, "auf": von + plus, "tempo": tempo, "still": b.id == "GRAVEYARD"}

static func fest_text(e: Dictionary) -> String:
	var von: int = roundi(float(e["von"])); var auf: int = roundi(float(e["auf"]))
	return "%s  ·  %d Minuten %s: alle arbeiten %d %% schneller" % ["Laune %d %% ➜ %d %%" % [von, auf] if auf > von else "Laune bleibt bei %d %%" % auf,
		roundi(FEST_DAUER / 60.0), "Zuversicht" if bool(e.get("still", false)) else "Feststimmung", roundi(float(e["tempo"]) * 100.0)]

## Fertige Ware, die in den Betrieben der Kolonie auf Abholung wartet
static func abzuholen(kolonie: int) -> float:
	var m: float = 0.0
	for e in BuildingSys.buildings:
		if (e as BuildingEntity).colony_id == kolonie and not (e as BuildingEntity).is_under_construction: m += (e as BuildingEntity).get_local_storage_total()
	return m

## Vollste Betriebe zuerst leeren. Gibt es nichts abzuholen, findet sich beim Aufräumen etwas von dem, was am meisten fehlt.
static func _abholen(b: BuildingEntity, m: float) -> Dictionary:
	var alt: int = ResourceSys.current_colony
	ResourceSys.use_colony(b.colony_id)
	var drin: float = 0.0; var voll: bool = false
	var liste: Array = BuildingSys.buildings.filter(func(e): return e.colony_id == b.colony_id and not e.is_under_construction and e.get_local_storage_total() > 0.01)
	if liste.is_empty():
		var knapp: String = "WOOD"
		for r in ["STONE", "BERRIES"]:
			if float(ResourceSys.resources.get(r, 0.0)) < float(ResourceSys.resources.get(knapp, 0.0)): knapp = r
		var fund: float = minf(m, PACK_FUND * 2.0)
		drin = ResourceSys.add(knapp, fund); voll = drin < fund - 0.01
	liste.sort_custom(func(x, y): return x.get_local_storage_total() > y.get_local_storage_total())
	for e in liste:
		for r in (e.local_storage as Dictionary).keys():
			var nimm: float = minf(m - drin, float(e.local_storage[r]))
			if nimm <= 0.0 or voll: break
			var da: float = ResourceSys.add(str(r), nimm)
			voll = da < nimm - 0.01; drin += da
			e.local_storage[r] = float(e.local_storage[r]) - da
			if float(e.local_storage[r]) <= 0.001: e.local_storage.erase(r)
	ResourceSys.use_colony(alt)
	return {"menge": drin, "voll": voll}

## Nächste Stelle im Nebel, vom Gebäude aus gesehen. (-1, -1) = alles bekannt
static func _nebel_ziel(b: BuildingEntity) -> Vector2i:
	if not ExploreSys.enabled: return Vector2i(-1, -1)
	var best := Vector2i(-1, -1); var best_d: float = INF
	for x in ExploreSys.w:
		for y in ExploreSys.h:
			var d: float = Vector2(x - b.tile_x, y - b.tile_y).length_squared()
			if d < best_d and not ExploreSys.is_revealed(x, y): best_d = d; best = Vector2i(x, y)
	return best

static func _aufdecken(b: BuildingEntity, guete: float) -> Dictionary:
	var z: Vector2i = _nebel_ziel(b)
	var r: float = KUNDSCHAFT_RADIUS * sqrt(MITMACHEN + (1.0 - MITMACHEN) * clampf(guete, 0.0, 1.0)) * sqrt(gemeinsam)
	var hin: Vector2 = Vector2(z.x - b.tile_x, z.y - b.tile_y).normalized() * r * 0.6      # der Kreis soll möglichst weit in den Nebel reichen
	return {"menge": float(ExploreSys.reveal_circle(roundi(z.x + hin.x), roundi(z.y + hin.y), r)), "voll": false}

## Waldboden im Pflanzradius der Försterei, auf dem nichts oder nur noch ein halber Baum wächst.
static func pflanzstellen(b: BuildingEntity) -> Array: return b.freier_waldboden(RailSys.world, 0.6)

## Gepflanzte Bäume tragen gleich Holz, wie die der Försterei selbst.
static func _pflanzen(b: BuildingEntity, m: float) -> Dictionary:
	var frei: Array = pflanzstellen(b); frei.shuffle(); var n: int = mini(roundi(m), frei.size())
	for i in n: b.baum_setzen(frei[i])
	return {"menge": float(n), "voll": false}

# ── Baustellen ──────────────────────────────────────────────────────────────

const FERTIGTEILE_RUNDE: float = 25.0           # ohne Baustelle baut man im Bauhof Fertigteile vor
const FERTIGTEILE_MAX: float = 100.0             # beides mal Bautempo der Stufe

## Nächste Baustelle derselben Kolonie, an der noch etwas zu tun ist. Solche mit allem Material zuerst, sonst wird schon vorgearbeitet
## (fertig wird das Haus erst, wenn auch das Material da ist).
static func baustelle(b: BuildingEntity) -> BuildingEntity:
	var best: BuildingEntity = null; var best_d: float = INF
	for e in BuildingSys.get_construction_sites():
		var s: BuildingEntity = e as BuildingEntity
		if s == null or s.colony_id != b.colony_id or not zu_tun(s): continue
		var d: float = Vector2(s.tile_x - b.tile_x, s.tile_y - b.tile_y).length() + (0.0 if s.is_fully_supplied() else 1000.0) + (5000.0 if s.btype == "TOWN_HALL" else 0.0)      # der Baum kommt zuletzt
		if d < best_d: best_d = d; best = s
	return best

static func zu_tun(s: BuildingEntity) -> bool:
	return s != null and s.is_under_construction and s.construction_work_needed - s.construction_progress > 0.5

static func bau_menge(s: BuildingEntity) -> float:
	if s == null: return 0.0
	return maxf(1.0, minf(s.construction_work_needed - s.construction_progress, s.construction_work_needed * (BAUM_ANTEIL if s.btype == "TOWN_HALL" else BAU_ANTEIL)))

## Vorgebaute Fertigteile gehen an die nächste Baustelle der Kolonie (GameController._process_construction).
static func fertigteile_liefern() -> void:
	for e in BuildingSys.buildings:
		var b: BuildingEntity = e as BuildingEntity
		if b.fertigteile <= 0.0: continue
		var s: BuildingEntity = baustelle(b)
		if s == null or s.btype == "TOWN_HALL": continue                 # am Baum passen keine Fertigteile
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
