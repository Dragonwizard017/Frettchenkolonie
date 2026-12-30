## BuildingEntity.gd
class_name BuildingEntity
extends RefCounted

var id: String = ""
var name: String = ""
var btype: String = ""
var epoch: int = 1
var icon: String = ""
var tile_x: int = 0
var tile_y: int = 0
var costs: Dictionary = {}
var is_under_construction: bool = true
var construction_progress: float = 0.0
var construction_work_needed: float = 30.0
var fertigteile: float = 0.0            # Bauhof: vorgebauter Fortschritt für die nächste Baustelle (WorkRewards)
var assigned_builder = null
var placed_day: int = 0
var max_workers: int = 0
var assigned_workers: Array = []
## Feature: manuelle Arbeiter-Begrenzung über die Gebäude-UI. -1 = kein
## manuelles Limit (= max_workers gilt). Wird über set_worker_cap() gesetzt.
var worker_cap: int = -1
var water_rate: float = 0.0             # so viel Wasser fördert das Gebäude gerade je Sekunde (fürs Infofenster)
var work_priority: int = 3
var storage_capacity: float = 0.0
var water_capacity: float = 0.0
var max_residents: int = 0
var residents: Array = []
var production_speed: float = 1.0
var production_progress: float = 0.0
var produces: String = ""
var needs_input: bool = false
var input_resources: Array = []
var recipes: Array = []
var collects_resource: String = ""
var collection_radius: int = 6
var planting_radius: int = 8            # Försterei, siehe waldplaetze()
var _warned_no_fields: bool = false     # "keine Felder" nur einmal melden, siehe _farmhouse()
var happiness_bonus: float = 0.0
var happiness_radius: float = 8.0
var boost_radius: float = 10.0
var boost_factor: float = 0.5
var waterwheel_boost: float = 0.0
var level: int = 1
var andenken: Dictionary = {}                   # Meisterstücke aus den Minispielen der Stufe 5: Ware -> Anzahl, stehen im Raum
## Feature (v16.6, Erkundung): Radius (Kacheln), den diese Erkundungsstation bereits aufgedeckt hat.
var explore_radius_now: float = 0.0
var _explore_last_r: float = -1.0
var _explore_done_notified: bool = false
var is_active: bool = false
var dynamite_placed: bool = false

# ── Feature (v11.0, Timberborn-Lagersystem) ──────────────────────────────────
# Produktionsgebäude (COLLECTOR/PROCESSOR/MULTIPROCESSOR/HUNTER/FARM, ausser
# reinen Wasser-Sammlern) haben jetzt ein eigenes, kleines lokales Lager für
# die SELBST produzierte Ressource. Ist es voll, kann das Gebäude nicht mehr
# produzieren, bis ein Frettchen den Bestand zu einem Lagergebäude trägt
# (siehe FerretEntity._update_haul_work). local_storage_capacity = 0 bedeutet
# "dieses Gebäude hat kein lokales Lager" (z.B. Lagerhäuser selbst, Häuser,
# Wasser-Sammler - deren Fördermenge fliesst weiterhin direkt in den globalen
# Wassertank).
const LOCAL_STORAGE_CAPACITY: float = 50.0
var local_storage: Dictionary = {}
var local_storage_capacity: float = 0.0

# Baustellen-Logistik: Baumaterial muss jetzt erst von Frettchen zur Baustelle
# getragen werden, bevor überhaupt Bau-Fortschritt entsteht. delivered_resources
# zählt pro Ressourcentyp, wie viel von "costs" bereits angeliefert wurde.
var delivered_resources: Dictionary = {}

# Feature (v11.1, Logistik-Feinschliff): Lagerhaus-Spezialisierung. "" = nimmt
# alles an (Standard). Gesetzt = dieses Lagerhaus nimmt NUR noch diese eine
# Ressource von Haulern/Lagerarbeitern an (siehe accepts_resource()). Hat nur
# für STORAGE-Gebäude mit storage_capacity > 0 eine Wirkung.
var storage_filter: String = ""

# ── Ausbau (v16.44) ──
# Ein Ausbau ist eine Baustelle auf einem fertigen Gebäude: is_under_construction UND is_rebuild, siehe ausbau_beginnen().
var is_rebuild: bool = false
var ziel_stufe: int = 0                 # Stufe, auf die gerade ausgebaut wird
var aussehen: String = ""               # Kennung für Modell, Innenraum und Tür dieser Stufe (BuildingData.STUFEN_AUSSEHEN)
var ertrag: float = 1.0                 # so viel Mal mehr als auf der ersten Stufe
var wachstempo: float = 1.0             # Frettchenbaum: geglättetes Tempo seines Bautrupps, nur für die Anzeige
var bautempo: float = 1.0               # Bauhof: so schnell baut jedes Frettchen

## Feature (v11.11, Distrikt-System): jedes Gebäude gehört zu genau einem
## Bezirk (siehe DistrictSystem.gd). Wird bei der Platzierung automatisch
## zugewiesen (BuildingSystem.build() -> DistrictSys.assign_district()) -
## näher am nächsten Bauhof/Grossen Bauhof gebaute Gebäude übernehmen
## dessen Bezirk, ein NEU gebauter Bauhof gründet (ausser dem allerersten)
## automatisch einen neuen Bezirk.
var district_id: int = 0
## Feature (v16.0, Kolonie-Fundament): zu welcher Kolonie das Gebäude gehört
## (siehe ColonySystem.gd). Alte Saves: Standard 0 = Hauptkolonie.
var colony_id: int = 0

func accepts_resource(res: String) -> bool:
	return storage_filter == "" or storage_filter == res

## building_id darf eine Stufe tragen ("HOUSE@3") oder eine Kennung aus alten Spielständen sein (siehe BuildingData.aufloesen).
static func from_type(building_id: String, tx: int, ty: int) -> BuildingEntity:
	var was: Array = BuildingData.aufloesen(building_id)
	if was[0] == "": return null
	var b := BuildingEntity.new()
	b.id = was[0]; b.level = was[1]; b.tile_x = tx; b.tile_y = ty
	b.werte_anwenden()
	return b

## Setzt alles, was an Gebäude und Stufe hängt, dazu die Forschung. Bauzustand, Arbeiter und Vorräte bleiben.
func werte_anwenden() -> void:
	var data: Dictionary = BuildingData.werte(id, level)
	name = str(data.get("name", id)); btype = str(data.get("type", "")); icon = str(data.get("icon", "?"))
	epoch = int(data.get("epoch", 1)); aussehen = BuildingData.aussehen(id, level)
	produces = str(data.get("produces", "")); needs_input = bool(data.get("needs_input", false))
	input_resources = (data.get("input_resources", []) as Array).duplicate()
	recipes = (data.get("recipes", []) as Array).duplicate()
	collects_resource = str(data.get("collects_resource", ""))
	happiness_radius = float(data.get("happiness_radius", 8.0))
	boost_radius = float(data.get("boost_radius", 10.0)); boost_factor = float(data.get("boost_factor", 0.5))
	ertrag = float(data["ertrag"]); bautempo = float(data["bautempo"])
	if not is_rebuild:                                     # während eines Ausbaus gelten dessen Preis und Aufwand
		costs = (data.get("costs", {}) as Dictionary).duplicate()
		construction_work_needed = float(data.get("construction_work", 30.0))
	TechTreeSys.apply_building_bonuses(self)

## Ist das Gebäude in Betrieb? Lager, Wohnhäuser und Bauhöfe bleiben es auch während ihres Ausbaus,
## sonst stünde die Kolonie ohne Lager, Betten oder Bauleute da.
func laeuft() -> bool:
	return not is_under_construction or (is_rebuild and btype in ["STORAGE", "HOUSING", "BUILDER", "TOWN_HALL"])

func get_effective_worker_cap() -> int:
	return max_workers if worker_cap < 0 else mini(worker_cap, max_workers)

## Vom Spieler über die Gebäude-UI aufgerufen (+/- Buttons), um die Anzahl
## zugewiesener Frettchen direkt zu steuern. Werden mehr Arbeiter zugewiesen
## sein als das neue Limit erlaubt, werden überzählige sofort freigesetzt.
func set_worker_cap(n: int) -> void:
	worker_cap = clampi(n, 0, max_workers)
	while assigned_workers.size() > worker_cap:
		remove_worker(assigned_workers[assigned_workers.size() - 1])

func assign_worker(ferret) -> bool:
	if assigned_workers.size() < get_effective_worker_cap():
		assigned_workers.append(ferret)
		ferret.assigned_building = self
		return true
	return false

func remove_worker(ferret) -> void:
	assigned_workers.erase(ferret)
	if ferret.assigned_building == self:
		ferret.assigned_building = null
	# Bug-Fix (v11.11, Distrikt-System): ein Bezirkstor verbindet laut Design
	# NUR, solange es besetzt ist (siehe DistrictSystem.gd) - bisher wurde die
	# Verknüpfung aber nur beim VERKAUF entfernt (BuildingSystem.sell()), nicht
	# wenn der letzte Arbeiter es aus anderen Gründen verlässt (Um-Zuweisung,
	# Tod). Ohne diesen Fix blieb ein Bezirk fälschlich dauerhaft verlinkt,
	# obwohl das Tor längst leer stand.
	if btype == "DISTRICT_GATE" and assigned_workers.is_empty():
		DistrictSys.remove_gate_link(self)

func remove_all_workers() -> void:
	for w in assigned_workers.duplicate():
		remove_worker(w)

# ── Lokales Lager (v11.0) ────────────────────────────────────────────────────
func get_local_storage_total() -> float:
	var total: float = 0.0
	for k in local_storage:
		total += float(local_storage[k])
	return total

func get_local_free_space() -> float:
	return maxf(0.0, local_storage_capacity - get_local_storage_total())

func is_local_storage_full() -> bool:
	return local_storage_capacity > 0.0 and get_local_free_space() <= 0.5

## Fügt so viel wie möglich (begrenzt durch das freie lokale Lager) hinzu
## und gibt zurück, wie viel tatsächlich aufgenommen wurde.
func local_add(res: String, amount: float) -> float:
	var free: float = get_local_free_space()
	var to_add: float = minf(amount, free)
	if to_add > 0.0:
		local_storage[res] = float(local_storage.get(res, 0.0)) + to_add
	return to_add

## Ist gerade eines der zugewiesenen Frettchen damit beschäftigt, das lokale
## Lager dieses Gebäudes zu einem Lagerhaus zu tragen? Während das läuft,
## zählt dieses Frettchen nicht zur aktiven Produktions-Belegschaft (siehe
## get_active_worker_count()) - "produziert nichts, während es trägt".
func has_hauler() -> bool:
	for w in assigned_workers:
		var fe = w
		if fe.work_state == "HAUL_TO_WAREHOUSE" or fe.work_state == "HAUL_RETURN":
			return true
	return false

## Effektive Arbeiterzahl für die Produktionsformeln: alle zugewiesenen
## Arbeiter minus dem einen, der gerade Ressourcen ins Lagerhaus trägt (siehe
## Anfrage: "bei 2 Arbeitern, wenn einer weg ist, wird produziert als wäre
## nur einer da").
func get_active_worker_count() -> int:
	var n: int = assigned_workers.size()
	if has_hauler(): n -= 1
	return maxi(0, n)

# ── Baustellen-Material-Logistik (v11.0) ─────────────────────────────────────
func get_missing_amount(res: String) -> float:
	return maxf(0.0, float(costs.get(res, 0.0)) - float(delivered_resources.get(res, 0.0)))

func is_fully_supplied() -> bool:
	for res in costs:
		if get_missing_amount(res) > 0.01:
			return false
	return true

## Liefert eine Ressource an diese Baustelle. Überschuss (mehr getragen als
## noch gebraucht) geht zurück in den globalen Lagerpool statt verloren zu
## gehen.
func deliver_resource(res: String, amount: float) -> void:
	var need: float = get_missing_amount(res)
	var use: float = minf(amount, need)
	if use > 0.0:
		delivered_resources[res] = float(delivered_resources.get(res, 0.0)) + use
	var leftover: float = amount - use
	if leftover > 0.0:
		ResourceSys.add(res, leftover)

## Wie weit ist die Baustelle? "Stahl: 104 von 150" oder "Wird gebaut 80 %"
func stand_text() -> String:
	if is_fully_supplied():
		var teil: String = "%d %%" % int(100.0 * construction_progress / maxf(1.0, construction_work_needed))
		if btype != "TOWN_HALL": return "Wird gebaut " + teil
		var tage: float = maxf(0.0, construction_work_needed - construction_progress) / BuildingData.TAG / maxf(0.25, wachstempo)
		return "Wächst %s, noch %s" % [teil, "%s Tage" % str(snappedf(tage, 0.5)).replace(".", ",").trim_suffix(",0") if tage >= 1.25 else ("1 Tag" if tage >= 0.75 else "ein halber Tag")]
	# v16.52: die Ware nennen, auf die alles wartet. Vorher stand da „Material 99 %“, obwohl noch der ganze Stahl fehlte.
	var eng: String = ""; var wenig: float = INF
	for r in costs:
		var teil: float = float(delivered_resources.get(r, 0.0)) / maxf(1.0, float(costs[r]))
		if teil < wenig: wenig = teil; eng = str(r)
	return "%s: %d von %d" % [BuildingData.res_name(eng), int(delivered_resources.get(eng, 0.0)), int(costs[eng])]

func material_anteil() -> float:
	if costs.is_empty(): return 1.0
	var summe: float = 0.0                                 # jede Ware zählt gleich viel, sonst fielen 150 Stahl neben 3000 Brettern nicht auf
	for r in costs: summe += minf(1.0, float(delivered_resources.get(r, 0.0)) / maxf(1.0, float(costs[r])))
	return summe / float(costs.size())

## Nächste Stufe, 0 = schon ganz ausgebaut oder ohne Stufen
func naechste_stufe() -> int:
	return level + 1 if BuildingData.hat_stufen(id) and level < BuildingData.hoechste_stufe(id) else 0

## Beginnt den Ausbau als Baustelle: dieselben Felder wie beim Neubau, deshalb bringen Bau- und Lagerfrettchen das Material
## und bauen wie gewohnt (GameController._process_construction). Der Betrieb steht solange still, siehe laeuft().
func ausbau_beginnen() -> void:
	ziel_stufe = naechste_stufe()
	costs = BuildingData.ausbau_kosten(id, ziel_stufe)
	construction_work_needed = BuildingData.ausbau_arbeit(id, ziel_stufe)
	is_rebuild = true; is_under_construction = true
	delivered_resources = {}; construction_progress = 0.0; assigned_builder = null

func ausbau_fertig() -> void:
	level = ziel_stufe
	_ausbau_ende()
	GameState.building_rebuilt.emit(self)                   # für Erfolge und Aufträge

## Bricht den Ausbau ab und gibt zurück, was schon angeliefert war.
func ausbau_abbrechen() -> Dictionary:
	var zurueck: Dictionary = delivered_resources.duplicate()
	_ausbau_ende()
	return zurueck

func _ausbau_ende() -> void:
	is_rebuild = false; ziel_stufe = 0; is_under_construction = false; assigned_builder = null
	werte_anwenden()
	construction_progress = construction_work_needed
	delivered_resources = costs.duplicate()                 # davon hängt die Erstattung beim Verkauf ab

func update(dt: float, is_day: bool, world: Array) -> void:
	if is_under_construction:
		return
	is_active = false; water_rate = 0.0
	if btype == "DECO" or btype == "GRAVEYARD" or btype == "STORAGE" or btype == "DAM":
		is_active = true
		return
	if not is_day and btype != "HAPPINESS" and btype != "BUILDER" and btype != "STORAGE" and btype != "DECO" and btype != "DISTRICT_GATE":
		return
	if assigned_workers.is_empty() and max_workers > 0:
		return
	is_active = true
	match btype:
		"COLLECTOR":      _collect(dt, world)
		"PROCESSOR":      _process(dt)
		"MULTIPROCESSOR": _multi_process(dt)
		"HUNTER":         _hunt(dt)
		"FARMHOUSE":      _farmhouse()
		"EXPLORER":       _explore(dt)
		# Feature (v11.11, Distrikt-System): ein Bezirkstor verbindet die
		# Distrikte in seiner Reichweite, SOLANGE es mit mind. 1 Frettchen
		# besetzt ist (das erzwingt bereits die Bedingung oben, "braucht
		# eigene Frettchen" laut Nutzeranfrage). Tagsuber UND nachts aktiv
		# (siehe Ausnahme oben) - eine Bezirksverbindung soll nicht jede
		# Nacht abreissen.
		"DISTRICT_GATE":  DistrictSys.update_gate_link(self)

## Bug-Fix (v10.14): FORESTER hatte im match-Block oben gar keinen Fall und
## tat dadurch buchstäblich nichts - Spieler konnten eine Försterei bauen
## und Arbeiter zuweisen, ohne jeden Effekt. Die Försterei sammelt selbst
## kein Holz (das macht der Holzfäller), sondern "pflanzt" regelmässig neue
## WOOD-Resource-Nodes auf FOREST-Tiles in ihrem planting_radius, die
## aktuell keine (oder eine komplett erschöpfte) Quelle haben - sie hält den
## Wald langfristig am Leben/dicht, statt selbst zu ernten. Die zugehörige
## 3D-Baum-Visualisierung entsteht automatisch über
## WorldRenderer3D.refresh_vegetation() (erkennt neue Resource-Nodes ohne
## Modell und spawnt nachträglich einen Baum).
## Seit v16.34 pflanzen die Frettchen selbst vor Ort, siehe FieldWork.gd.
## Waldkacheln im Pflanzradius, auf denen (fast) nichts mehr wächst. bis = Anteil der vollen Menge, unter dem ein Baum als kahl zählt.
func freier_waldboden(world: Array, bis: float = 0.0) -> Array:
	return waldplaetze(world, bis).map(func(p): return (world[p.x] as Array)[p.y])

func waldplaetze(world: Array, bis: float = 0.0) -> Array:
	var aus: Array = []
	for tx in range(maxi(0, tile_x - planting_radius), mini(world.size(), tile_x + planting_radius + 1)):
		var col: Array = world[tx]
		for ty in range(maxi(0, tile_y - planting_radius), mini(col.size(), tile_y + planting_radius + 1)):
			if waldboden_frei(col[ty], bis) and not ColonySys.ist_platz(tx, ty): aus.append(Vector2i(tx, ty))
	return aus

static func waldboden_frei(tile: Dictionary, bis: float = 0.0) -> bool:
	if str(tile.get("biome", "")) != "FOREST" or tile.get("building") != null: return false
	var nd = tile.get("resource_node")
	return not (nd is Dictionary) or float((nd as Dictionary).get("amount", 0.0)) <= maxf(1.0, bis * float((nd as Dictionary).get("max_amount", 0.0)))

func baum_setzen(tile: Dictionary) -> void:
	var start_amount: float = randf_range(60.0, 140.0)
	tile["resource_node"] = {
		"type": "WOOD", "amount": start_amount, "max_amount": start_amount,
		"regen_timer": 0.0, "depleted": false
	}

## Feature (v11.8, Frettchen-Persönlichkeiten): durchschnittlicher
## Produktions-Bonus aus den Traits der hier zugewiesenen Arbeiter (aktuell
## nur "Fleissig"/DILIGENT, +10% je Fleissigem, gemittelt über ALLE
## zugewiesenen Arbeiter - nicht nur die aktiven, analog zu max_workers-
## basierten Boni). Wird in allen Produktions-Funktionen unten als
## zusätzlicher Multiplikator angewendet, siehe FerretTraits.gd.
func get_worker_trait_bonus() -> float:
	if assigned_workers.is_empty(): return 0.0
	var total: float = 0.0
	for w in assigned_workers:
		var fe: FerretEntity = w
		if fe.trait_id == "DILIGENT":
			total += 0.10
	return total / float(assigned_workers.size())

## Warum steht dieses Gebäude still? {} = alles in Ordnung, sonst {"icon", "text"}.
## Wird über dem Gebäude und im Infofenster gezeigt.
func get_problem() -> Dictionary:
	if is_under_construction: return {}
	var needs_staff: bool = max_workers > 0 and not (btype in ["STORAGE", "HAPPINESS", "DECO", "GRAVEYARD", "HOUSING"])
	if needs_staff and assigned_workers.is_empty() and get_effective_worker_cap() > 0:
		return {"icon": "👥", "text": "Keine Arbeiter"}
	if is_local_storage_full() and not has_hauler():
		return {"icon": "📦", "text": "Zwischenlager voll"}
	if collects_resource == "BERRIES" and not assigned_workers.is_empty() and PopMgr.has_plenty_food(colony_id):
		return {"icon": "😋", "text": "Pause: Essen für %d Tage im Lager" % int(PopMgr.PLENTY_FOOD_DAYS)}
	if btype == "PROCESSOR" and needs_input and not assigned_workers.is_empty():
		var chain: Dictionary = BuildingData.PRODUCTION_CHAINS.get(produces, {}) as Dictionary
		var missing: PackedStringArray = []
		for r in (chain.get("inputs", {}) as Dictionary):
			if not ResourceSys.pool_has(colony_id, str(r), float((chain["inputs"] as Dictionary)[r])): missing.append(BuildingData.res_name(str(r)))
		if not missing.is_empty(): return {"icon": "⏳", "text": "Es fehlt: " + ", ".join(missing)}
	if btype == "FARMHOUSE" and not assigned_workers.is_empty() and FarmSys.count_in_district(district_id) == 0:
		return {"icon": "🌾", "text": "Keine Felder im Bezirk"}
	return {}

## Laune -> Arbeitstempo: 0 Glück = 80 %, 50 = 100 %, 100 = 120 % (Durchschnitt der Arbeiter).
const MOOD_MIN: float = 0.8
const MOOD_RANGE: float = 0.4
func get_worker_mood() -> float:
	if assigned_workers.is_empty(): return 1.0
	var total: float = 0.0
	var thirst: float = 0.0
	for w in assigned_workers:
		total += float((w as FerretEntity).needs.get("happiness", 50.0))
		thirst += (w as FerretEntity).thirst_tempo()
	var n: float = float(assigned_workers.size())
	if collects_resource == "WATER": thirst = n   # wer Wasser holt, trinkt zuerst - sonst käme man aus dem Durst nie heraus
	return (MOOD_MIN + MOOD_RANGE * total / n / 100.0) * thirst / n

## Gemeinsamer Leistungsfaktor der Belegschaft (Eigenschaften und Laune) für alle Produktionsformeln.
func get_worker_efficiency() -> float:
	return (1.0 + get_worker_trait_bonus()) * get_worker_mood() * (1.0 + PopMgr.fest_tempo(colony_id))

## Anteil, den ein Brunnen auch weit weg von Seen fördert (Grundwasser)
const WELL_GROUNDWATER: float = 0.35

@warning_ignore("unused_parameter")
func _collect(dt: float, world: Array) -> void:
	if collects_resource == "": return
	# Feature (v11.0): aktive Arbeiterzahl statt Rohzahl - ein Frettchen, das
	# gerade Ressourcen zum Lagerhaus trägt, produziert in der Zeit nichts.
	var workers: int = get_active_worker_count()
	if workers == 0: return
	var base_rate: float = production_speed * dt * float(workers) * 0.35 * get_worker_efficiency()
	base_rate *= SeasonSys.yield_for(collects_resource, aussehen)
	if collects_resource == "WATER":
		# Bug-Fix/Feature (Wasserphysik): Fördermenge hängt jetzt vom
		# TATSAECHLICHEN, simulierten Wasserstand in der Umgebung ab
		# (WaterSystem.gd) statt nur von der statischen Biom-Zugehörigkeit.
		# Trocknet der nahe Fluss/See während einer Dürre aus, sinkt die
		# Förderleistung entsprechend - genau das macht Dämme strategisch
		# wertvoll, da sie den lokalen Pegel länger hochhalten.
		# Bug-Fix (v14.6): Bonus aus dem Wasservolumen in Reichweite (siehe
		# WaterSys.get_water_volume_near()) - ~3 Pegel-Einheiten = voller Bonus.
		_pegel_in -= dt                                     # der Pegel ändert sich langsam: zweimal je Spielsekunde nachsehen reicht
		if _pegel_in <= 0.0: _pegel_in = 0.5; _pegel = minf(1.0, WaterSys.get_water_volume_near(tile_x, tile_y, collection_radius) / 3.0)
		var avg_level: float = _pegel
		# Bug-Fix (v13.7, gemeldet: "Wasserbeschaffung noch verbuggt"): war
		# vorher clampf(avg_level, 0.0, 1.5) - lag ein Brunnen auch nur knapp
		# ausserhalb des collection_radius zu jeder Wasserkachel, war
		# avg_level exakt 0.0 und der Brunnen produzierte für immer NULL
		# Wasser, ohne dass das irgendwo sichtbar war (kein Warnhinweis, kein
		# Fehler - er stand einfach nur permanent bei 0/Kapazität). Jetzt
		# gibt es einen kleinen garantierten Sockel (WELL_GROUNDWATER statt 0.0 als
		# Minimum) - ein Brunnen fördert immer wenigstens ein bisschen
		# Grundwasser, auch fernab von sichtbarem Oberflächenwasser. Nähe zu
		# einem See/Fluss bleibt weiterhin deutlich effizienter, und eine
		# Dürre senkt die Förderung immer noch stark (siehe DroughtSystem) -
		# nur eben nie mehr auf hart Null für immer.
		var level_factor: float = WELL_GROUNDWATER + avg_level
		var got: float = base_rate * level_factor * (1.0 + waterwheel_boost)
		if dt > 0.0: water_rate = got / dt
		ResourceSys.add_water(got)
	elif collects_resource == "SCIENCE":
		# Feature (Tech Tree): Wissenspunkte fliessen wie Wasser direkt in
		# einen globalen Pool statt in ein lokales Lager - sie werden nicht
		# von Frettchen zu einem Lagerhaus getragen (siehe ResourceSystem.science).
		ResourceSys.add_science(base_rate * (1.0 + waterwheel_boost))
	else:
		# Feature (v11.0): ist das lokale Lager voll, kann das Gebäude die
		# Ernte nirgends mehr ablegen - die Produktion stoppt komplett, bis es
		# wieder Platz hat (siehe Anfrage: "Produktion stoppt immer, wenn das
		# interne Lager voll ist").
		if is_local_storage_full(): return
		if collects_resource == "BERRIES" and PopMgr.has_plenty_food(colony_id): return
		var rate: float = base_rate * (1.0 + waterwheel_boost)
		# Feature (v10.10): die Fördermenge hängt jetzt auch davon ab, ob
		# überhaupt eine erntbare Quelle (WOOD/STONE/BERRIES/IRON) in
		# Reichweite liegt - sind alle Quellen gerade erschöpft (siehe
		# FerretEntity-Ernte-Logik), fällt die Ausbeute deutlich ab statt
		# unbeeindruckt weiterzulaufen.
		if collects_resource in ["WOOD", "STONE", "BERRIES", "IRON"] and not _quelle_nah(dt, world):
			rate *= 0.35
		local_add(collects_resource, rate)

## Prüft, ob im Sammelradius mindestens eine aktuell erntbare Resource-Node
## des passenden Typs liegt (siehe FerretEntity._find_harvestable_node, hier
## bewusst dieselbe Logik in kompakter Form, da BuildingEntity nicht von
## FerretEntity abhängen soll).
## Einmal je Spielsekunde nachsehen reicht (v16.52), das Suchen im ganzen Umkreis war je Betrieb und Bild zu teuer.
var _quelle_da: bool = false
var _pegel: float = 0.0
var _pegel_in: float = 0.0
var _quelle_in: float = 0.0
func _quelle_nah(dt: float, world: Array) -> bool:
	_quelle_in -= dt
	if _quelle_in <= 0.0: _quelle_in = 1.0; _quelle_da = _has_nearby_node(world)
	return _quelle_da

func _has_nearby_node(world: Array) -> bool:
	if collects_resource == "": return false
	var r: int = collection_radius
	var ww: int = world.size()
	for dx in range(-r, r + 1):
		var tx: int = tile_x + dx
		if tx < 0 or tx >= ww: continue
		var col: Array = world[tx]
		var hh: int = col.size()
		for dy in range(-r, r + 1):
			var ty: int = tile_y + dy
			if ty < 0 or ty >= hh: continue
			var node_data = (col[ty] as Dictionary).get("resource_node")
			if node_data == null or not (node_data is Dictionary): continue
			var nd: Dictionary = node_data
			if str(nd.get("type", "")) != collects_resource: continue
			if bool(nd.get("depleted", false)): continue
			if float(nd.get("amount", 0.0)) > 1.0: return true
	return false

func _process(dt: float) -> void:
	if produces == "": return
	var chains: Dictionary = BuildingData.PRODUCTION_CHAINS
	if not chains.has(produces): return
	var workers: int = get_active_worker_count()
	if workers == 0: return
	if is_local_storage_full(): return
	if needs_input and not ResourceSys.can_produce(produces): return
	var bonus: float = float(workers) / maxf(1.0, float(max_workers))
	production_progress += dt * production_speed * bonus * (1.0 + waterwheel_boost) * get_worker_efficiency()
	var chain: Dictionary = chains[produces]
	var chain_time: float = float(chain.get("time", 5.0))
	while production_progress >= chain_time and not is_local_storage_full():      # hohe Stufen schaffen mehrere Durchgänge je Schritt
		production_progress -= chain_time
		# Feature (v11.0): Inputs kommen weiterhin aus dem globalen Lagerpool,
		# der Output landet aber im lokalen Lager dieses Gebäudes statt
		# direkt global - muss erst per Frettchen ins Lagerhaus getragen
		# werden, bevor er für Baukosten o.ä. verfügbar ist.
		if needs_input:
			if not ResourceSys.consume_inputs(produces): production_progress = 0.0; return
		local_add(produces, float(chain.get("output", 1.0)))

func _multi_process(dt: float) -> void:
	if recipes.is_empty() or assigned_workers.is_empty(): return
	var workers: int = get_active_worker_count()
	if workers == 0: return
	if is_local_storage_full(): return
	var bonus: float = float(workers) / maxf(1.0, float(max_workers))
	production_progress += dt * production_speed * bonus * get_worker_efficiency()
	var priority: Array = ["STEW", "COOKED_MEAT", "BREAD", "FOOD"]
	var chosen: String = ""
	for r in priority:
		if r in recipes and ResourceSys.can_produce(r):
			chosen = r; break
	if chosen == "":
		production_progress = 0.0; return
	var chains: Dictionary = BuildingData.PRODUCTION_CHAINS
	var chain: Dictionary = chains[chosen]
	while production_progress >= float(chain.get("time", 5.0)) and not is_local_storage_full():
		production_progress -= float(chain.get("time", 5.0))
		if not ResourceSys.consume_inputs(chosen): production_progress = 0.0; return
		local_add(chosen, float(chain.get("output", 1.0)))

func _hunt(dt: float) -> void:
	var workers: int = get_active_worker_count()
	if workers == 0: return
	if is_local_storage_full(): return
	var rate: float = production_speed * dt * maxf(1.0, float(workers)) * 0.04 * get_worker_efficiency() * SeasonSys.yield_for("MEAT")
	local_add("MEAT", rate)

## Weizen je geerntetem Feld
const FARMHOUSE_HARVEST_YIELD: float = 12.0

## v16.34: Säen und Ernten machen die Frettchen selbst auf dem Feld (FieldWork.gd), hier bleibt nur der Hinweis.
func _farmhouse() -> void:
	var leer: bool = FarmSys.count_in_district(district_id) == 0
	if leer and not _warned_no_fields:      # nur einmal melden
		GameState.notify(name + ": keine Feld-Kacheln im Bezirk zugewiesen!", Color(0.55, 0.4, 0.1, 0.92))
	_warned_no_fields = leer

## Feature (v16.6, Erkundung): wächst der aufgedeckte Radius mit der Arbeit der Besatzung bis zum Maximum
## (collection_radius, wächst mit dem Ausbau). Die Fläche wird nur bei sichtbarer Änderung neu aufgedeckt.
func get_max_explore_radius() -> float:
	return float(collection_radius)

func _explore(dt: float) -> void:
	if not ExploreSys.enabled: return
	var max_r: float = get_max_explore_radius()
	if explore_radius_now >= max_r:
		if not _explore_done_notified:
			_explore_done_notified = true
			GameState.notify("🔭 Erkundung abgeschlossen: Radius %d aufgedeckt. Ein Ausbau der Station deckt mehr auf." % int(max_r), Color(0.45, 0.8, 0.5))
		return
	_explore_done_notified = false
	explore_radius_now = minf(max_r, explore_radius_now + dt * 0.3 * float(assigned_workers.size()) * production_speed)
	if floorf(explore_radius_now * 2.0) != floorf(_explore_last_r * 2.0):
		_explore_last_r = explore_radius_now
		ExploreSys.reveal_circle(tile_x, tile_y, explore_radius_now)

func serialize() -> Dictionary:
	return {
		"id": id, "tile_x": tile_x, "tile_y": tile_y,
		"is_under_construction": is_under_construction,
		"construction_progress": construction_progress, "fertigteile": fertigteile,
		"level": level, "andenken": andenken, "production_progress": production_progress,
		"work_priority": work_priority, "placed_day": placed_day,
		"worker_cap": worker_cap,
		"local_storage": local_storage.duplicate(),
		"delivered_resources": delivered_resources.duplicate(),
		"storage_filter": storage_filter,
		"is_rebuild": is_rebuild,
		"ziel_stufe": ziel_stufe,
		"costs": costs.duplicate(),
		"district_id": district_id,
		"colony_id": colony_id,
		"explore_radius_now": explore_radius_now
	}

static func deserialize(data: Dictionary) -> BuildingEntity:
	var b: BuildingEntity = BuildingEntity.from_type(
		str(data.get("id", "")), int(data.get("tile_x", 0)), int(data.get("tile_y", 0)))
	if b == null: return null
	b.is_under_construction = bool(data.get("is_under_construction", false))
	b.construction_progress = float(data.get("construction_progress", b.construction_work_needed))
	b.fertigteile = float(data.get("fertigteile", 0.0))
	_stufe_laden(b, data)
	b.production_progress = float(data.get("production_progress", 0.0))
	b.work_priority = int(data.get("work_priority", 3))
	b.placed_day = int(data.get("placed_day", 0))
	b.worker_cap = int(data.get("worker_cap", -1))
	b.storage_filter = str(data.get("storage_filter", ""))
	# Feature (v11.11, Distrikt-System): fehlt bei alten Saves komplett -
	# Fallback 0 ("Hauptbezirk") ist bereits der Feld-Default.
	b.district_id = int(data.get("district_id", 0))
	b.colony_id = int(data.get("colony_id", 0))
	b.explore_radius_now = float(data.get("explore_radius_now", 0.0))
	# Feature (Tech Tree): während eines laufenden Umbaus (is_under_construction
	# UND is_rebuild) weichen die aktuellen Baustellen-Kosten von den normalen
	# Basiskosten des Gebäudetyps ab (siehe ausbau_beginnen()) - die müssen aus
	# dem Save wiederhergestellt werden, sonst würde nach dem Laden plötzlich
	# wieder nach den vollen Neubau-Kosten verlangt.
	if b.is_under_construction and b.is_rebuild:
		var saved_costs = data.get("costs", {})
		if saved_costs is Dictionary and not (saved_costs as Dictionary).is_empty():
			var costs_clean: Dictionary = {}
			for k in (saved_costs as Dictionary):
				costs_clean[k] = float((saved_costs as Dictionary)[k])
			b.costs = costs_clean
	var ls = data.get("local_storage", {})
	if ls is Dictionary:
		var ls_clean: Dictionary = {}
		for k in (ls as Dictionary):
			ls_clean[k] = float((ls as Dictionary)[k])
		b.local_storage = ls_clean
	var dr = data.get("delivered_resources", {})
	if dr is Dictionary:
		var dr_clean: Dictionary = {}
		for k in (dr as Dictionary):
			dr_clean[k] = float((dr as Dictionary)[k])
		b.delivered_resources = dr_clean
	# Ältere Saves (vor v11.0) kennen kein delivered_resources/Materiallogistik
	# - bereits fertige Gebäude gelten automatisch als voll belieferter,
	# damit sie nicht plötzlich wieder "auf Material warten" müssen.
	if not b.is_under_construction: b.delivered_resources = b.costs.duplicate(); b.construction_progress = b.construction_work_needed
	return b

## Vor v16.44 gab es drei Upgrade-Stufen je Gebäude und eigene Kennungen für Umbauten. Beides wird zur neuen Stufe:
## Ein Upgrade zählt so viel wie ein Ausbau, ein Umbau wird zur Stufe seines Nachfolgers (BuildingData.FRUEHER, macht from_type).
static func _stufe_laden(b: BuildingEntity, data: Dictionary) -> void:
	b.is_rebuild = bool(data.get("is_rebuild", false)) and b.is_under_construction
	for w in (data.get("andenken", {}) as Dictionary): b.andenken[str(w)] = int(data["andenken"][w])
	if data.has("ziel_stufe"):
		b.level = clampi(int(data.get("level", 1)), 1, BuildingData.hoechste_stufe(b.id)); b.ziel_stufe = int(data["ziel_stufe"])
	else:
		if BuildingData.hat_stufen(b.id) and b.id != "TOWN_HALL": b.level = clampi(b.level + int(data.get("level", 1)) - 1, 1, BuildingData.STUFE_MAX)
		if b.is_rebuild: b.ziel_stufe = maxi(int((BuildingData.FRUEHER.get(str(data.get("rebuild_target_id", "")), ["", 0]) as Array)[1]), b.level + 1)
	if b.is_rebuild and (b.ziel_stufe <= b.level or b.ziel_stufe > BuildingData.hoechste_stufe(b.id) or not BuildingData.hat_stufen(b.id)): b.is_rebuild = false; b.ziel_stufe = 0; b.is_under_construction = false
	b.werte_anwenden()
	if b.is_rebuild: b.construction_work_needed = BuildingData.ausbau_arbeit(b.id, b.ziel_stufe)
