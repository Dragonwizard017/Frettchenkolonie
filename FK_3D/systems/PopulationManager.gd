## PopulationManager.gd
extends Node

var ferrets: Array = []
var dead_ferrets: Array = []
var total_happiness: float = 50.0
var growth_timer: float = 0.0
var _death_count: int = 0
var _last_death_count: int = 0
var _last_bed_hint_day: Dictionary = {}           # colony_id -> Tag (v16.0: Hinweise pro Kolonie)
var _last_growth_block_hint_day: Dictionary = {}
## Feature (v16.0, Kolonie-Fundament): Durchschnitts-Glück pro Kolonie. total_happiness
## (von StatsPanel u.a. gelesen) zeigt immer die der AKTIVEN Kolonie.
var colony_happiness: Dictionary = {}
## Feststimmung nach Tanz, Bad oder Bürgerstunde (WorkRewards): colony_id -> {"rest": Sekunden, "tempo": 0.15 = 15 % schneller}
var feste: Dictionary = {}

func fest_feiern(cid: int, tempo: float, dauer: float, tanz: float = 0.0) -> void:
	feste[cid] = {"rest": dauer, "tempo": maxf(tempo, fest_tempo(cid)), "tanz": maxf(tanz, fest_tanz(cid))}

## So viele Sekunden tanzt die Kolonie noch auf dem Platz vor dem Frettchenbaum (0 = gerade nicht)
func fest_tanz(cid: int) -> float:
	return float((feste[cid] as Dictionary).get("tanz", 0.0)) if feste.has(cid) else 0.0

func fest_tempo(cid: int) -> float:
	return float((feste[cid] as Dictionary)["tempo"]) if feste.has(cid) else 0.0

func _feste_altern(dt: float) -> void:
	for cid in feste.keys():
		feste[cid]["rest"] = float(feste[cid]["rest"]) - dt
		feste[cid]["tanz"] = maxf(0.0, fest_tanz(cid) - dt)
		if float(feste[cid]["rest"]) <= 0.0: feste.erase(cid)

func init(start_pop: int = 5, center: Vector2i = Vector2i(30, 30)) -> void:
	ferrets = []
	dead_ferrets = []
	total_happiness = 50.0
	growth_timer = 0.0
	_death_count = 0
	_last_death_count = 0
	colony_happiness = {}; feste = {}; _plenty = {}; _wachstum = {}
	_last_bed_hint_day = {}
	_last_growth_block_hint_day = {}
	for _i in start_pop:
		var f: FerretEntity = FerretEntity.create_random()
		f.pos = Vector2(center) + Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
		f.target_pos = f.pos
		ferrets.append(f)

const HALBTAKT_AB: int = 40
var takt: int = 0
func update(dt: float, is_day: bool, world: Array = []) -> void:
	# Feature (v16.0, Kolonie-Fundament): die Frettchen-Liste `ferrets` bleibt EINE
	# Liste (der Renderer ordnet Knoten nach Listenindex zu), die Logik läuft aber
	# je Kolonie im Kontext von deren Ressourcen-Pool.
	_feste_altern(dt)
	# v16.52 (Tempo): In großen Kolonien ist je Bild nur jedes zweite Frettchen dran, dafür mit doppelter Zeit. Gezeichnet wird im selben Takt.
	takt += 1; var halb: bool = ferrets.size() > HALBTAKT_AB; var nr: int = -1
	var groups: Dictionary = _group_by_colony()
	for cid_v in groups.keys():
		ResourceSys.use_colony(int(cid_v))
		for f in (groups[cid_v] as Array):
			var fe: FerretEntity = f
			# Feature (v11.9, Legendäre Frettchen): Übergang false→true erkennen,
			# um GENAU einmal zu benachrichtigen (kein separates "announced"-Flag
			# nötig - is_legendary ist einmal wahr für immer wahr, siehe
			# FerretEntity.update()/deserialize()).
			nr += 1
			if halb and (nr + takt) % 2 != 0: continue
			var was_legendary: bool = fe.is_legendary
			fe.update(dt * 2.0 if halb else dt, world, is_day)
			if fe.is_legendary and not was_legendary:
				GameState.ferret_became_legendary.emit(fe)
	ResourceSys.use_colony(ColonySys.active_id)
	if not world.is_empty():
		WorldGenerator.tick_resource_nodes(world, dt)

	for cid_v in groups.keys():
		var cid: int = int(cid_v)
		ResourceSys.use_colony(cid)
		_update_colony(cid, groups[cid_v] as Array, dt, is_day)

	# Tote entfernen
	var prev_size: int = ferrets.size()
	var to_die: Array = []
	for f in ferrets:
		var fe: FerretEntity = f
		if fe.health <= 0.0: to_die.append(fe)
	var eigene: int = 0
	for f in to_die:
		ResourceSys.use_colony((f as FerretEntity).colony_id)
		if ResourceSys.team == 0: eigene += 1
		_kill_ferret(f, "Hunger/Durst")
	ResourceSys.use_colony(ColonySys.active_id)
	var alive: Array = []
	for f in ferrets:
		var fe: FerretEntity = f
		if fe.health > 0.0: alive.append(fe)
	ferrets = alive

	if ferrets.size() < prev_size:
		_death_count += eigene
	if _death_count != _last_death_count:
		SoundSys.play_death()
		_last_death_count = _death_count

	for t in ColonySys.teams():                                  # Freunde mit eigener Kolonie: eigene Forschung, also eigener Rhythmus
		if t == 0 or not ColonySys.wach.has(t): continue
		var cids: Array = ColonySys.team_ids(t); ResourceSys.use_colony(cids[0])
		_wachstum[t] = float(_wachstum.get(t, 0.0)) + dt
		if _wachstum[t] <= 90.0 / (1.0 + TechTreeSys.get_global_bonus("growth_rate_bonus")) or not is_day: continue
		_wachstum[t] = 0.0
		for c in cids: ResourceSys.use_colony(c); _try_grow(c)
	ResourceSys.use_colony(ColonySys.active_id)
	growth_timer += dt
	# Feature (Tech Tree): "Meister der Zucht" (BREEDING) verkürzt das
	# Intervall zwischen zwei Wachstumsversuchen - die Kolonie wächst dadurch
	# spürbar schneller.
	var growth_interval: float = 90.0 / (1.0 + TechTreeSys.get_global_bonus("growth_rate_bonus"))
	if growth_timer > growth_interval and is_day:
		growth_timer = 0.0
		for cid_v in groups.keys():
			if ColonySys.team_von(int(cid_v)) != 0: continue
			ResourceSys.use_colony(int(cid_v))
			_try_grow(int(cid_v))

	ResourceSys.use_colony(ColonySys.active_id)
	total_happiness = float(colony_happiness.get(ColonySys.active_id, 50.0))

	if dead_ferrets.size() > 0 and not ferrets.any(func(f): return ColonySys.team_von((f as FerretEntity).colony_id) == 0):
		GameState.game_over_triggered.emit("Alle Frettchen sind gestorben!")

## Frettchen nach Kolonie gruppiert (jede bekannte Kolonie ist enthalten, auch
## ohne Frettchen - dort kann trotzdem Nachwuchs entstehen, wie bisher).
var _wachstum: Dictionary = {}                    # Team -> Zeit seit dem letzten Nachwuchs
func _group_by_colony() -> Dictionary:
	var groups: Dictionary = {}
	for cid in ColonySys.ids():
		if ColonySys.is_npc(int(cid)) or ColonySys.ruht(int(cid)): continue   # v16.7: Nachbarn haben keine simulierten Frettchen
		groups[int(cid)] = []
	for f in ferrets:
		var fe: FerretEntity = f
		if ColonySys.ruht(fe.colony_id): continue
		if not groups.has(fe.colony_id): fe.colony_id = 0 if not ColonySys.is_npc(fe.colony_id) else ColonySys.player_ids()[0]
		(groups[fe.colony_id] as Array).append(fe)
	return groups

## Versorgung (Essen/Wasser), Glück, Arbeits- und Wohnungsvergabe EINER Kolonie.
## `cf` = die Frettchen dieser Kolonie; der Ressourcen-Kontext ist bereits gesetzt.
func _update_colony(cid: int, cf: Array, dt: float, is_day: bool) -> void:
	# Nahrung konsumieren
	# Bug-Fix (Frettchen sterben viel zu schnell): FerretEntity.update() lässt
	# needs["food"] mit -0.8/Sek und needs["water"] mit -1.1/Sek verfallen.
	# Die bisherigen Konsum-Konstanten (0.01 bzw. 0.018) ergaben selbst mit
	# vollen Lagern nur ca. +0.05-0.08 Nahrung/Sek und +0.07 Wasser/Sek -
	# zehn- bis fünfzehnmal zu wenig, um den Verfall jemals auszugleichen.
	# Frettchen sind dadurch unabhängig vom Spielerverhalten innerhalb
	# weniger Minuten verhungert/verdurstet. Jetzt großzügig genug bemessen,
	# damit ausreichende Produktion den Bedarf tatsächlich decken kann.
	# Bug-Fix (v14.6, intensives Bugfixing): der Verbrauch war bisher vom
	# tatsächlichen Bedarf entkoppelt - JEDES Frettchen "trank/ass" mit voller
	# Maximalrate (0.6 Wasser/s bzw. 0.4 Nahrung/s), auch wenn sein Bedürfnis-
	# Balken schon bei 100 stand (der Überschuss verpuffte). Gemessen: 5
	# Frettchen verbrauchten ~3 Wasser/s bei einem echten Bedarf von ~0.5/s
	# (Zerfall 0.43/s ÷ Effizienz 4) - Brunnen konnten das nie decken.
	# Jetzt nimmt jedes Frettchen höchstens so viel auf, wie ihm bis 100 fehlt;
	# die MAXIMALE Aufnahmerate pro Sekunde bleibt unverändert.
	if not cf.is_empty():
		for opt in EAT_OPTIONS:
			var opt_d: Dictionary = opt
			var res: String = str(opt_d["r"])
			var eff: float = float(opt_d["eff"])
			var avail: float = float(ResourceSys.resources.get(res, 0.0))
			if avail < 0.5: continue
			var max_gain: float = 0.4 * dt * eff   # max. Bedürfnispunkte je Frettchen in diesem Tick
			var total_gain: float = 0.0
			for fv in cf:
				var fe: FerretEntity = fv
				total_gain += minf(max_gain, maxf(0.0, 100.0 - float(fe.needs["food"])))
			if total_gain <= 0.0:
				break   # alle satt - nichts verbrauchen
			var units: float = minf(avail, total_gain / eff)
			var scale: float = (units * eff) / total_gain
			ResourceSys.remove(res, units)
			for fv in cf:
				var fe: FerretEntity = fv
				var gain: float = minf(max_gain, maxf(0.0, 100.0 - float(fe.needs["food"]))) * scale
				fe.needs["food"] = minf(100.0, float(fe.needs["food"]) + gain)
			break

		# Wasser (gleiches Prinzip: nur so viel trinken, wie bis 100 fehlt)
		var w_avail: float = ResourceSys.water
		if w_avail > 0.0:
			const WATER_EFF: float = 4.0
			var w_total_gain: float = 0.0
			for fv in cf:
				var fe: FerretEntity = fv
				w_total_gain += _drink_gain(fe, dt * WATER_EFF)
			if w_total_gain > 0.0:
				var w_units: float = minf(w_avail, w_total_gain / WATER_EFF)
				var w_scale: float = (w_units * WATER_EFF) / w_total_gain
				ResourceSys.remove_water(w_units)
				for fv in cf:
					var fe: FerretEntity = fv
					var w_gain: float = _drink_gain(fe, dt * WATER_EFF) * w_scale
					fe.needs["water"] = minf(100.0, float(fe.needs["water"]) + w_gain)

	_apply_happiness_bonuses(cid, cf, dt)
	colony_happiness[cid] = _calculate_happiness(cf)
	if is_day:
		_assign_work(cid, cf)
		_balance_in[cid] = float(_balance_in.get(cid, 0.0)) - dt
		if float(_balance_in[cid]) <= 0.0:
			_balance_in[cid] = 1.0
			_balance_staff(cid, cf)
			_plenty[cid] = food_days(cid) >= PLENTY_FOOD_DAYS
			_warn_food(cid, cf)
			_warn_water(cid, cf)
	_assign_homes(cid, cf)

## Wer richtig Durst hat, trinkt schnell; danach nur noch gemächlich. Sonst tranken alle den Tank minutenlang auf 0, und es sah
## aus, als käme aus dem Brunnen kein Wasser. DRINK_CALM liegt über dem Bedarf (rund 0,11 je Sekunde).
const DRINK_FAST: float = 0.6
const DRINK_CALM: float = 0.16
const DRINK_CALM_FROM: float = FerretEntity.THIRST_LIMIT + 5.0
func _drink_gain(fe: FerretEntity, factor: float) -> float:
	var have: float = float(fe.needs["water"])
	return minf((DRINK_FAST if have < DRINK_CALM_FROM else DRINK_CALM) * factor, maxf(0.0, 100.0 - have))

## Bug-Fix (v10.16): "Frettchen vermehren sich nicht" - Gebäude mit
## happiness_bonus/happiness_radius (Versammlungsplatz, Taverne, Wohnhaus,
## Statue, etc.) lasen ihre Werte zwar aus BuildingData.gd in BuildingEntity
## ein, wurden aber NIRGENDS tatsächlich auf needs["happiness"] angewendet.
## Dieser Bedarf sank seit Spielstart nur noch (-0.4/Sek, FerretEntity.gd)
## und erreichte nach 100-175 Sek. dauerhaft 0, ohne je wieder zu steigen.
## Da total_happiness der Durchschnitt aus food/water/happiness ist
## (_calculate_happiness), blieb die Kolonie dadurch praktisch immer unter
## der 50%-Wachstumsschwelle in _try_grow() - die Bevölkerung konnte kaum
## je wachsen, unabhängig von Nahrungsversorgung. Jetzt erhalten Frettchen
## im happiness_radius eines fertigen Gebäudes kontinuierlich
## happiness_bonus * 0.08 Punkte/Sek (z.B. Wohnhaus mit Bonus 5: +0.4/Sek,
## gleicht die Abklingrate genau aus; Versammlungsplatz/Taverne mit
## Bonus 8-15: deutlicher Überschuss in ihrer Reichweite).
## v16.52 (Tempo): In jedem Bild ist nur jedes achte Frettchen dran, dafür mit achtfacher Zeit. Die Gebäude, die Freude machen, werden einmal
## herausgesucht statt für jedes Frettchen neu. Bei 150 Frettchen und 117 Gebäuden sind das 0,3 statt 19 ms je Bild.
const LAUNE_TEILE: int = 8
var _laune_takt: Dictionary = {}
func _apply_happiness_bonuses(cid: int, cf: Array, dt: float) -> void:
	var orte: PackedVector2Array = []; var weite: PackedFloat32Array = []; var plus: PackedFloat32Array = []
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.happiness_bonus <= 0.0 or be.is_under_construction or be.colony_id != cid: continue
		orte.append(Vector2(be.tile_x, be.tile_y)); weite.append(be.happiness_radius * be.happiness_radius); plus.append(be.happiness_bonus)
	var takt: int = (int(_laune_takt.get(cid, -1)) + 1) % LAUNE_TEILE; _laune_takt[cid] = takt
	for i in range(takt, cf.size(), LAUNE_TEILE):
		var fe: FerretEntity = cf[i]; var summe: float = 0.0
		for k in orte.size():
			if fe.pos.distance_squared_to(orte[k]) <= weite[k]: summe += plus[k]
		# "Glückspilz" hat mehr davon, "Eigenbrötler" weniger (siehe FerretEntity.get_happiness_bonus_multiplier())
		if summe > 0.0: fe.needs["happiness"] = minf(100.0, float(fe.needs["happiness"]) + summe * 0.08 * dt * LAUNE_TEILE * fe.get_happiness_bonus_multiplier())

## Feature (v10.13): bisher bekamen NUR neu geborene Frettchen (_try_grow())
## ein Haus zugewiesen. Die Start-Population (und Frettchen, deren Haus
## abgerissen/verkauft wurde) blieb dauerhaft heimatlos und musste laut
## Spielwunsch dann nächtlich "auf dem Boden schlafen" - das ist als
## Fallback so gewollt, aber sobald ein freies Bett verfügbar ist, soll es
## auch tatsächlich vergeben werden. Wird jeden Frame aufgerufen, ist aber
## für Frettchen mit Haus ein reines No-Op (continue sofort).
func _assign_homes(cid: int, cf: Array) -> void:
	var ohne: Array = cf.filter(func(f): return f.home == null)
	if ohne.is_empty(): return
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.btype != "HOUSING" or be.colony_id != cid or not be.laeuft(): continue
		while be.residents.size() < be.max_residents:
			var fe: FerretEntity = ohne.pop_front(); be.residents.append(fe); fe.home = be
			if ohne.is_empty(): return

func _kill_ferret(f: FerretEntity, cause: String) -> void:
	f.is_alive = false
	if f.assigned_building != null:
		var ab: BuildingEntity = f.assigned_building
		ab.remove_worker(f)
	if f.home != null:
		var hb: BuildingEntity = f.home
		hb.residents.erase(f)
	var entry: Dictionary = {
		"name": f.ferret_name, "cause": cause,
		"day": DayNight.day_count, "age": int(f.age_days)
	}
	# Feature (v11.9, Legendäre Frettchen): prominenterer Eintrag mit
	# Titel + kurzer Karriere-Zusammenfassung statt nur Name/Tag/Ursache.
	if f.is_legendary:
		entry["is_legendary"] = true
		entry["legendary_title"] = f.legendary_title
		entry["career_days"] = int(f.career_days)
	dead_ferrets.append(entry)
	GameState.ferret_died.emit(f, cause)

func _calculate_happiness(cf: Array) -> float:
	if cf.is_empty(): return 50.0
	var base: float = 0.0
	for f in cf:
		var fe: FerretEntity = f
		base += (float(fe.needs["food"]) + float(fe.needs["water"]) + float(fe.needs["happiness"])) / 3.0
	return base / float(cf.size())

## Vom Spieler über die Gebäude-UI ("+"-Button) aufgerufen: weist sofort ein
## freies Frettchen der Kolonie diesem Gebäude zu, falls eines verfügbar ist
## und noch ein Arbeitsplatz frei ist.
func try_fill_building(b: BuildingEntity) -> bool:
	if b.assigned_workers.size() >= b.get_effective_worker_cap(): return false
	for f in ferrets:
		var fe: FerretEntity = f
		if fe.colony_id != b.colony_id: continue   # v16.0: nur Frettchen der eigenen Kolonie
		if fe.assigned_building == null and fe.current_construction_site == null:
			return b.assign_worker(fe)
	return false

## v16.24: Wasser und Essen zuerst. Vorher bekam das zuerst gebaute Gebäude alle freien Frettchen - mit
## fünf Siedlern füllten Bauhof und Holzfäller alle Stellen, Brunnen und Beerensammler blieben leer.
func _is_vital(be: BuildingEntity) -> bool:
	return be.collects_resource == "WATER" or be.collects_resource == "BERRIES"

## Verteilt Arbeiter um, wenn ein Betrieb ganz leer steht (höchstens 1x je Spielsekunde und Kolonie):
##  1. Wasser/Essen: holt notfalls den einzigen Arbeiter eines anderen Betriebs (nie den letzten Bauarbeiter).
##  2. alle übrigen: nur aus Betrieben mit mindestens zwei Arbeitern.
## Von Hand auf 0 gesetzte Gebäude bleiben leer; eine höhere Priorität wird nie bestohlen.
const NO_STAFF_TYPES: Array = ["STORAGE", "HAPPINESS", "DECO", "GRAVEYARD", "HOUSING"]
var _balance_in: Dictionary = {}     # colony_id -> Sekunden bis zur nächsten Prüfung

func _balance_staff(cid: int, cf: Array) -> void:
	var empty_vital: Array = []
	var empty_other: Array = []
	var supplied: Dictionary = {}       # Rohstoff -> schon ein besetzter Betrieb
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.colony_id != cid or not be.laeuft() or be.max_workers <= 0 or be.btype in NO_STAFF_TYPES: continue
		if not be.assigned_workers.is_empty():
			if _is_vital(be): supplied[be.collects_resource] = true
		elif be.get_effective_worker_cap() > 0:
			(empty_vital if _is_vital(be) else empty_other).append(be)
	for e in empty_vital:
		var ev: BuildingEntity = e
		if supplied.has(ev.collects_resource): empty_other.append(ev); continue
		if _move_worker_to(ev, cf, 1): supplied[ev.collects_resource] = true
	var lager: BuildingEntity = _traeger_fehlt(cid, cf.size())
	if lager != null: _move_worker_to(lager, cf, 1 if _stau.get(cid, 0) >= 4 and _traeger_zahl(cid) == 0 else 2)
	for e2 in empty_other: _move_worker_to(e2 as BuildingEntity, cf, 2)
	if empty_other.is_empty(): _ueberschuss_umsetzen(cid, cf)

## v16.52: Was braucht die Kolonie? Ware -> Zuschlag beim Verteilen: 6 = dringend, 2 = knapp, -4 = reichlich da.
## Wasser zählt nach dem Tank, Beeren nach den Tagen, die das Essen noch reicht (im Herbst mehr, wegen des Winters).
func _bedarf(cid: int, zahl: int) -> Dictionary:
	var aus: Dictionary = {}; var w: float = ResourceSys.water; var tage: float = food_days(cid); var herbst: float = 1.5 if SeasonSys.current_season == 2 else 0.0
	if w < maxf(ResourceSys.water_capacity * 0.25, zahl * 3.0): aus["WATER"] = 6.0
	elif w > ResourceSys.water_capacity * 0.6 and w > zahl * 6.0: aus["WATER"] = -4.0
	if tage < 1.2 + herbst or zahl < 8: aus["BERRIES"] = 6.0
	elif tage > 2.5 + herbst: aus["BERRIES"] = -4.0
	for r in ["WOOD", "STONE", "PLANKS", "IRON", "COAL", "IRON_BARS", "STEEL", "MACHINES", "TOOLS"]:
		var da: float = float(ResourceSys.resources.get(r, 0.0))
		if da < 25.0 * TechTreeSys.get_epoch(): aus[r] = 2.0
		elif da > maxf(300.0, ResourceSys.storage_capacity * 0.25): aus[r] = -3.0
	return aus

## Betriebe, deren Ware reichlich da ist (Pumpen, Gärten, Holzfäller …), geben Leute ab, wenn anderswo die halbe Belegschaft fehlt: alle paar Sekunden ein Frettchen
var _umsetzen_in: Dictionary = {}
func _ueberschuss_umsetzen(cid: int, cf: Array) -> void:
	_umsetzen_in[cid] = int(_umsetzen_in.get(cid, 5)) - 1
	if _umsetzen_in[cid] > 0: return
	_umsetzen_in[cid] = 5
	var satt: Dictionary = _bedarf(cid, cf.size())
	for r in satt.keys(): if float(satt[r]) > 0.0: satt.erase(r)
	if satt.is_empty(): return
	var ziel: BuildingEntity = null; var wenig: float = 0.5; var je: Dictionary = {}
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.colony_id != cid or not be.laeuft() or be.max_workers <= 0 or be.btype in NO_STAFF_TYPES: continue
		if satt.has(be.collects_resource): je[be.collects_resource] = int(je.get(be.collects_resource, 0)) + be.assigned_workers.size(); continue
		var voll: float = float(be.assigned_workers.size()) / maxf(1.0, be.get_effective_worker_cap())
		if be.get_effective_worker_cap() > 0 and voll < wenig and be.get_problem().is_empty(): wenig = voll; ziel = be
	if ziel == null: return
	for f in cf:
		var fe: FerretEntity = f
		var von: BuildingEntity = fe.assigned_building
		if von == null or not satt.has(von.collects_resource) or von.work_priority > ziel.work_priority or not fe.carry_inventory.is_empty(): continue
		if int(je[von.collects_resource]) <= maxi(1, cf.size() / 12): continue                  # ein Grundstock arbeitet immer weiter
		von.remove_worker(fe); fe.work_state = "IDLE"; ziel.assign_worker(fe); return

## v16.52: Träger fürs Lager. Sonst liegt die Ware bei den Betrieben, und deren einziger Arbeiter läuft, statt zu arbeiten.
## Gibt das Lager zurück, das den nächsten Träger bekommen soll, oder null. Je drei volle Betriebe einer, höchstens jedes achte Frettchen.
var _stau: Dictionary = {}               # colony_id -> so viele Betriebe sind mehr als halb voll

func _traeger_zahl(cid: int) -> int:
	var n: int = 0
	for b in BuildingSys.buildings:
		if b.colony_id == cid and b.btype == "STORAGE": n += b.assigned_workers.size()
	return n

func _traeger_fehlt(cid: int, zahl: int) -> BuildingEntity:
	var voll: Array = []; var lager: Array = []
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.colony_id != cid or not be.laeuft(): continue
		if be.btype == "STORAGE":
			if be.storage_filter == "" and be.storage_capacity > 0.0 and be.assigned_workers.size() < be.get_effective_worker_cap(): lager.append(be)
		elif be.local_storage_capacity > 0.0 and be.get_local_storage_total() > be.local_storage_capacity * 0.5: voll.append(be)
	_stau[cid] = voll.size()
	if voll.is_empty() or lager.is_empty() or ResourceSys.get_free_space() <= 0.0 or _traeger_zahl(cid) >= mini(ceili(voll.size() / 3.0), zahl / 8): return null
	var beste: BuildingEntity = null; var wert: float = -1.0
	for l: BuildingEntity in lager:                                       # das Lager mit den meisten vollen Betrieben in der Nähe, möglichst noch ohne Träger
		var w: float = 0.0
		for v: BuildingEntity in voll:
			if DistrictSys.are_linked(l.district_id, v.district_id): w += 1.0 / (2.0 + Vector2(l.tile_x - v.tile_x, l.tile_y - v.tile_y).length())
		w /= 1.0 + l.assigned_workers.size()
		if w > wert: wert = w; beste = l
	return beste if wert > 0.0 else null

func _move_worker_to(be: BuildingEntity, cf: Array, donor_min: int) -> bool:
	var donor: FerretEntity = null
	var most: int = donor_min - 1
	for f in cf:
		var fe: FerretEntity = f
		if fe.assigned_building == null: donor = fe; break
		var from: BuildingEntity = fe.assigned_building
		var n: int = from.assigned_workers.size()
		if from.work_priority > be.work_priority or not fe.carry_inventory.is_empty(): continue
		if n < 2 and (_is_vital(from) or from.btype == "BUILDER"): continue
		if n > most: most = n; donor = fe
	if donor == null: return false
	if donor.assigned_building != null: (donor.assigned_building as BuildingEntity).remove_worker(donor)
	donor.work_state = "IDLE"
	return be.assign_worker(donor)

func _assign_work(cid: int, cf: Array) -> void:
	if not cf.any(func(f): return f.assigned_building == null): return
	var satt: Dictionary = _bedarf(cid, cf.size())
	for f in cf:
		var fe: FerretEntity = f
		if fe.assigned_building != null: continue
		if fe.current_construction_site != null: continue
		var best: BuildingEntity = null
		var best_pri: float = -1.0
		for b in BuildingSys.buildings:
			var be: BuildingEntity = b
			if not be.laeuft(): continue
			if be.colony_id != cid: continue
			if be.btype in ["STORAGE","HAPPINESS","DECO","GRAVEYARD","HOUSING"]: continue
			if be.assigned_workers.size() >= be.get_effective_worker_cap(): continue
			# v16.52: Priorität zuerst, dann was gebraucht wird. Bei Gleichstand der Betrieb mit den wenigsten Leuten, sonst bekam der zuerst gebaute alle.
			var ware: String = be.collects_resource if be.collects_resource != "" else be.produces
			var pri: float = be.work_priority * 10.0 + float(satt.get(ware, 0.0))
			pri += 3.0 * (1.0 - float(be.assigned_workers.size()) / maxf(1.0, be.get_effective_worker_cap()))
			if pri > best_pri:
				best_pri = pri
				best = be
		if best == null or best_pri < best.work_priority * 10.0 + 6.0:                                                   # nichts Dringendes: vielleicht fehlt ein Träger
			var lager: BuildingEntity = _traeger_fehlt(cid, cf.size())
			if lager != null: best = lager
		if best != null:
			best.assign_worker(fe)

const EAT_OPTIONS: Array = [
	{"r": "STEW", "eff": 8.0}, {"r": "COOKED_MEAT", "eff": 6.0}, {"r": "BREAD", "eff": 5.0},
	{"r": "FOOD", "eff": 5.0}, {"r": "BERRIES", "eff": 3.0}, {"r": "MEAT", "eff": 2.0}]
const GROW_FOOD_DAYS: float = 0.25
const GROW_FOOD_DAYS_WINTER: float = 2.0
var _food_warn_day: Dictionary = {}
## Reicht das Essen so lange, legen Beerensammler und Gärten eine Pause ein (der Winter dauert 8 Tage mit kleinerem Appetit).
const PLENTY_FOOD_DAYS: float = 6.0
var _plenty: Dictionary = {}            # colony_id -> genug Vorrat? (jede Spielsekunde neu)

func has_plenty_food(cid: int) -> bool: return bool(_plenty.get(cid, false))

## Für wie viele Tage reicht der Essensvorrat der Kolonie, wenn nichts dazukommt? (Pool-Kontext gesetzt)
func food_days(cid: int) -> float:
	var n: int = get_count(cid)
	if n == 0: return 99.0
	var points: float = 0.0
	for o in EAT_OPTIONS: points += float(ResourceSys.resources.get(str(o["r"]), 0.0)) * float(o["eff"])
	return points / (float(n) * FerretEntity.HUNGER_RATE * SeasonSys.appetite() * DayNight.day_length)

## Einmal am Tag warnen, bevor es ernst wird.
func _warn_food(cid: int, cf: Array) -> void:
	if cf.is_empty() or DayNight.day_count < 3 or int(_food_warn_day.get(cid, -1)) == DayNight.day_count: return
	var hungry: int = 0
	for f in cf: if float((f as FerretEntity).needs["food"]) < 35.0: hungry += 1
	if hungry * 3 < cf.size() or food_days(cid) > 0.5: return
	_food_warn_day[cid] = DayNight.day_count
	GameState.notify("🍲 Deine Frettchen haben Hunger! Mehr Beerensammler, Jäger oder Felder helfen, im Winter auch das Gewächshaus.", Color(0.85, 0.4, 0.2))

var _water_warn_day: Dictionary = {}
## Genauso beim Wasser: Ein leerer Tank drückt die Laune, ohne dass man sonst den Grund sieht.
func _warn_water(cid: int, cf: Array) -> void:
	if cf.is_empty() or DayNight.day_count < 1 or int(_water_warn_day.get(cid, -1)) == DayNight.day_count: return
	var thirsty: int = 0
	for f in cf: if float((f as FerretEntity).needs["water"]) < 35.0: thirsty += 1
	if thirsty * 3 < cf.size() or ResourceSys.water > float(cf.size()): return
	_water_warn_day[cid] = DayNight.day_count
	GameState.notify("💧 Deine Frettchen haben Durst! Sie arbeiten langsamer und bekommen keinen Nachwuchs. Baue mehr Brunnen, am besten nah am Wasser.", Color(0.85, 0.4, 0.2))

func _try_grow(cid: int) -> void:
	var free_beds: int = BuildingSys.get_total_beds(cid) - BuildingSys.get_occupied_beds(cid)
	var who: String = "" if ColonySys.player_count() <= 1 else " in %s" % ColonySys.get_name_of(cid)
	if free_beds <= 0:
		# Feature (v13.7, gemeldet: "verstehe nicht, wieso keine neuen
		# Frettchen kommen"): Nachwuchs braucht IMMER ein freies Bett - das
		# stand bisher nirgends klar sichtbar, wenn es der einzige blockierende
		# Grund war. Einmal pro Tag (nicht öfter, sonst nervt es) ein
		# Hinweis, statt dass die Kolonie einfach stillschweigend nicht wächst.
		if DayNight.day_count != int(_last_bed_hint_day.get(cid, -1)):
			_last_bed_hint_day[cid] = DayNight.day_count
			GameState.notify("Kein Nachwuchs%s möglich: alle Betten belegt. Baue ein weiteres Wohnhaus!" % who)
		return
	# v16.24: Der Vorrat muss für alle reichen (vorher genügten 15 Beeren, egal ob für 5 oder 50 Frettchen -
	# die Kolonie wuchs dadurch in die Hungersnot hinein).
	var has_food: bool = food_days(cid) >= (GROW_FOOD_DAYS_WINTER if SeasonSys.current_season == SeasonSys.WINTER else GROW_FOOD_DAYS)
	if not has_food:
		if DayNight.day_count != int(_last_growth_block_hint_day.get(cid, -1)):
			_last_growth_block_hint_day[cid] = DayNight.day_count
			GameState.notify("Kein Nachwuchs%s möglich: zu wenig Nahrung im Lager." % who)
		return
	var water_sum: float = 0.0
	var members: Array = ferrets_of(cid)
	for m in members: water_sum += float((m as FerretEntity).needs["water"])
	if DayNight.day_count >= FerretEntity.THIRST_GRACE_DAYS and not members.is_empty() and water_sum / float(members.size()) < FerretEntity.THIRST_LIMIT:
		if DayNight.day_count != int(_last_growth_block_hint_day.get(cid, -1)):
			_last_growth_block_hint_day[cid] = DayNight.day_count
			GameState.notify("Kein Nachwuchs%s möglich: zu wenig Wasser." % who)
		return
	# Feature (Tech Tree): "Familienplanung" (BREEDING) senkt die nötige
	# Glückschwelle für Nachwuchs; "Meister der Zucht" beschleunigt das
	# Wachstum zusätzlich per Wahrscheinlichkeits-Bonus pro Aufruf.
	var threshold: float = 50.0 - TechTreeSys.get_global_bonus("growth_happiness_threshold_reduction")
	if float(colony_happiness.get(cid, 50.0)) < threshold:
		if DayNight.day_count != int(_last_growth_block_hint_day.get(cid, -1)):
			_last_growth_block_hint_day[cid] = DayNight.day_count
			GameState.notify("Kein Nachwuchs%s möglich: Glück zu niedrig (mind. %d%% nötig)." % [who, int(threshold)])
		return
	var f: FerretEntity = FerretEntity.create_random()
	f.colony_id = cid
	# Neugeborene starten bei ihrem Wohnhaus (Kolonie-Gebiet), nicht in der Kartenmitte.
	var hall_tile: Vector2i = ColonySys.get_hall_tile(cid)
	if hall_tile.x >= 0:
		f.pos = Vector2(float(hall_tile.x) + randf_range(-2.0, 2.0), float(hall_tile.y) + randf_range(-2.0, 2.0))
		f.target_pos = f.pos
	# Feature (Tech Tree): "Ammenpflege" (BREEDING) gibt neugeborenen
	# Frettchen einen Gesundheits-Vorsprung.
	f.health = minf(100.0, f.health + TechTreeSys.get_global_bonus("newborn_health_bonus"))
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.colony_id != cid: continue
		if be.btype == "HOUSING" and be.laeuft():
			if be.residents.size() < be.max_residents:
				be.residents.append(f)
				f.home = be; break
	ferrets.append(f)
	GameState.ferret_born.emit(f)
	if ResourceSys.team == 0: SoundSys.play_born()
	GameState.notify("Ein neues Frettchen ist geboren!")

## cid < 0 = alle Kolonien (bisheriges Verhalten), sonst nur diese Kolonie.
func get_count(cid: int = -1) -> int:
	if cid < 0: return ferrets.size()
	var n: int = 0
	for f in ferrets:
		if (f as FerretEntity).colony_id == cid: n += 1
	return n

func ferrets_of(cid: int) -> Array:
	var out: Array = []
	for f in ferrets:
		if (f as FerretEntity).colony_id == cid: out.append(f)
	return out

## Feature (v16.0, Kolonie-Gründung): schickt `count` Siedler von Kolonie `from_id`
## nach `to_id` an die Kachel `dest` (Tile-Koordinaten). Bevorzugt Frettchen ohne
## Arbeit/Baustelle. Löst Arbeit, Wohnung und Trageauftrag sauber. Gibt zurück,
## wie viele tatsächlich umgezogen sind.
func transfer_ferrets(from_id: int, to_id: int, count: int, dest: Vector2) -> int:
	var picked: Array = []
	for pass_idx in 2:
		for f in ferrets:
			if picked.size() >= count: break
			var fe: FerretEntity = f
			if fe.colony_id != from_id or picked.has(fe): continue
			var idle: bool = fe.assigned_building == null and fe.current_construction_site == null
			if pass_idx == 0 and not idle: continue
			picked.append(fe)
	for f in picked:
		var fe2: FerretEntity = f
		if fe2.assigned_building != null:
			(fe2.assigned_building as BuildingEntity).remove_worker(fe2)
		fe2.assigned_building = null
		if fe2.home != null:
			(fe2.home as BuildingEntity).residents.erase(fe2)
		fe2.home = null
		fe2.current_construction_site = null
		fe2.construction_site = null
		fe2.haul_target = null
		fe2.carry_inventory.clear()
		fe2.work_state = "IDLE"
		fe2.colony_id = to_id
		fe2.pos = dest + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
		fe2.target_pos = fe2.pos
	return picked.size()

func serialize() -> Dictionary:
	var f_data: Array = []
	for f in ferrets:
		var fe: FerretEntity = f
		f_data.append(fe.serialize())
	var fest: Dictionary = {}
	for cid in feste: fest[str(cid)] = feste[cid]
	return {"ferrets": f_data, "dead": dead_ferrets.duplicate(true), "feste": fest}

func deserialize(data: Dictionary) -> void:
	ferrets = []; feste = {}
	var fest: Dictionary = data.get("feste", {}) as Dictionary
	for c in fest: feste[int(str(c))] = {"rest": float(fest[c]["rest"]), "tempo": float(fest[c]["tempo"])}
	var dead = data.get("dead", [])
	dead_ferrets = (dead as Array).duplicate(true)
	var flist = data.get("ferrets", [])
	for fd in flist:
		ferrets.append(FerretEntity.deserialize(fd as Dictionary))
