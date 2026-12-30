extends Node
## Testspieler: gründet eine frische Kolonie und spielt nach Freddys Aufträgen, nur mit echten Spielregeln.  -- <Größe> <Saat> <Tage> [arbeit]
var gc: Node; var t: float = 0.0; var melde: Dictionary = {}; var tot: Array = []; var start_ms: int
var baum_seit: float = 0.0; var arbeit: bool = false; var letzte_arbeit: float = 0.0; var ertrag: Dictionary = {}
func n(id: String, bau: bool = true) -> int:
	return BuildingSys.buildings.filter(func(b): return b.id == id and b.colony_id == 0 and (bau or not b.is_under_construction)).size()
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); start_ms = Time.get_ticks_msec(); seed(hash(a[1])); arbeit = a.size() > 3
	await get_tree().process_frame
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 6: await get_tree().process_frame
	if main.get("_intro") != null: main.get("_intro").skip()
	gc = main.get("_game_ctrl"); GraphicsSettings.set_realistic(false)
	gc.call("start_new_game", a[0], a[1], "Bot"); await get_tree().process_frame
	(gc.get_node("GameUI/UIRoot/Tutorial")).call("_finish")
	GameState.notification_requested.connect(func(m, _c): 
		var k: String = str(m).left(60); melde[k] = int(melde.get(k, 0)) + 1
		if melde[k] == 1: print("   [%s] %s" % [zeit(), str(m).left(150)]))
	GoalSys.goal_completed.connect(func(id): print("*** %s ZIEL %s" % [zeit(), id]))
	GameState.game_over_triggered.connect(func(m): print("!!! GAME OVER ", m))
	GameState.baum_gewachsen.connect(func(b): print("+++ %s BAUM ist auf %d, Bauzeit %d min" % [zeit(), b.level, int((t - baum_seit) / 60.0)]))
	var tag: int = -1; var k: int = 0; gc.set_process(false)
	while DayNight.day_count < int(a[2]) and not PopMgr.ferrets.is_empty():
		GameState.current_state = GameState.State.PLAYING; GameState.game_speed = 1.0
		gc.call("_process", 0.1); t += 0.1; k += 1
		if k % 40 == 0: planen()
		if k % 60 == 0: await get_tree().process_frame
		if DayNight.day_count != tag: tag = DayNight.day_count; bericht()
	print("ENDE ", zeit(), " echt %d s" % ((Time.get_ticks_msec() - start_ms) / 1000), " Epoche ", TechTreeSys.get_epoch(), " Kapitel ", GoalSys.chapter, " Meldungen ", melde)
	print("AUSBAU ", ausbauten, " STUFEN ", BuildingSys.buildings.filter(func(b): return b.colony_id == 0 and BuildingData.GROESSE.has(b.id)).map(func(b): return "%s%d" % [b.id.left(6), b.level])); print("ERTRAG ", ertrag); get_tree().quit()
func zeit() -> String: return "Tag %d, %d min" % [DayNight.day_count, int(t / 60.0)]
func bericht() -> void:
	var r: Dictionary = ResourceSys.resources; var arbeitslos: int = PopMgr.ferrets.filter(func(f): return f.assigned_building == null).size()
	print("%s %s E%d K%d Frett %d (frei %d) Betten %d Laune %d Essen %.1f T Wasser %d Wissen %d Lager %d/%d | Holz %d Stein %d Beeren %d Bretter %d Werkz %d Eisen %d Kohle %d Barren %d Stahl %d Masch %d | Bau %d" % [zeit(), SeasonSys.get_season_name(), TechTreeSys.get_epoch(), GoalSys.chapter + 1, PopMgr.ferrets.size(), arbeitslos, BuildingSys.get_total_beds(0), PopMgr.total_happiness, PopMgr.food_days(0), ResourceSys.water, ResourceSys.science,
		ResourceSys.get_total_stored(), ResourceSys.storage_capacity, r["WOOD"], r["STONE"], r["BERRIES"], r["PLANKS"], r["TOOLS"], r["IRON"], r["COAL"], r["IRON_BARS"], r["STEEL"], r["MACHINES"], BuildingSys.get_construction_sites().size()])
	if DayNight.day_count % 5 == 0: print("    >> ", betriebe())
	var baum: BuildingEntity = BuildingSys.hauptbaum()
	if baum != null and baum.is_rebuild: print("    baum ", baum.stand_text())
## Wie gut läuft jede Sorte Betrieb? Besetzt/Plätze, davon gerade produzierend, und was auf Abholung wartet
func betriebe() -> String:
	var d: Dictionary = {}
	for b: BuildingEntity in BuildingSys.buildings:
		if b.colony_id != 0 or b.max_workers == 0 or b.is_under_construction: continue
		var e: Array = d.get(b.id, [0, 0, 0, 0, 0]); e[0] += 1; e[1] += b.assigned_workers.size(); e[2] += b.max_workers; e[3] += b.get_active_worker_count(); e[4] += int(b.get_local_storage_total()); d[b.id] = e
	return " ".join(d.keys().map(func(k): return "%s×%d %d/%d(%d)L%d" % [k.left(9), d[k][0], d[k][1], d[k][2], d[k][3], d[k][4]]))
func planen() -> void:
	# Forschen: billigster Knoten, Epoche sobald es geht
	var e: String = TechTreeSys.get_next_epoch_id()
	var baum: BuildingEntity = BuildingSys.hauptbaum()
	if baum != null and not baum.is_under_construction and baum.naechste_stufe() > 0 and BuildingSys.ausbau_hindernis(baum) == "" and BuildingSys.ausbauen(baum) == "":
		baum_seit = t; print("+++ %s BAUM wächst auf %d" % [zeit(), baum.ziel_stufe])
	if true:
		var best: String = ""; var preis: float = 1e9
		for tid in TechTreeSys.NODES:
			var nd: Dictionary = TechTreeSys.NODES[tid]
			if tid in TechTreeSys.unlocked or int(nd.get("epoch", 1)) > TechTreeSys.get_epoch(): continue
			var q: String = str(nd.get("requires_node", ""))
			if q != "" and not (q in TechTreeSys.unlocked): continue
			if float(nd["cost"]) < preis: preis = float(nd["cost"]); best = tid
		if best != "": TechTreeSys.unlock_node(best)
	if arbeit and t - letzte_arbeit > 90.0: mitarbeiten()
	if BuildingSys.get_construction_sites().filter(func(b): return b.btype != "TOWN_HALL").size() >= 2: return
	var w: String = wunsch()
	# Abwechselnd ausbauen und neu bauen, wie es jemand macht, der beides will
	if not BuildingSys.buildings.any(func(b): return b.is_rebuild and b.colony_id == 0 and b.btype != "TOWN_HALL") and (w == "" or dran): 
		if ausbauen(): dran = false; return
	# Lager voll: erst die vorhandenen ausbauen, ein neues gleich auf der höchsten Stufe, die man bezahlen kann
	if w != "" and BuildingData.GROESSE.has(w) and n(w) > 1 and w != "HOUSE":
		var ep: int = TechTreeSys.get_epoch()
		if ausbauen(w): return
		for s in range(ep, 1, -1):
			if s > BuildingData.start_stufe(w) and BuildingSys.can_build("%s@%d" % [w, s]): w = "%s@%d" % [w, s]; break
	if w != "" and BuildingSys.can_build(w): setzen(w); dran = true
var ausbauten: Dictionary = {}; var dran: bool = true
## Baut wie ein Mensch aus: erst was klemmt (Lager, Betten), dann das Billigste, das zurückliegt.
func ausbauen(nur: String = "") -> bool:
	var beste: BuildingEntity = null; var wert: float = 1e9
	for b: BuildingEntity in BuildingSys.buildings:
		var auf: int = b.naechste_stufe()
		if b.colony_id != 0 or auf == 0 or b.btype == "TOWN_HALL" or auf > TechTreeSys.get_epoch() or b.is_under_construction or (nur != "" and b.id != nur) or not ResourceSys.can_afford(BuildingData.ausbau_kosten(b.id, auf)): continue
		var preis: float = 0.0; var k: Dictionary = BuildingData.ausbau_kosten(b.id, auf)
		for r in k: preis += float(k[r])
		if b.id == "STORAGE" or b.id == "CONSTRUCTION_YARD_1": preis *= 0.3
		if b.id in ["SAWMILL", "LUMBERJACK", "QUARRY"]: preis *= 0.5
		if preis < wert: wert = preis; beste = b
	if beste != null and BuildingSys.ausbauen(beste) == "":
		var s: String = "%s auf %d" % [beste.id, beste.ziel_stufe]; ausbauten[s] = int(ausbauten.get(s, 0)) + 1
		if ausbauten[s] == 1: print("   [%s] Ausbau %s" % [zeit(), s])
		return true
	return false
func wunsch() -> String:
	var p: int = PopMgr.ferrets.size(); var frei: Array = TechTreeSys.get_unlocked_buildings(); var ep: int = TechTreeSys.get_epoch()
	var plan: Array = [["LUMBERJACK", 1], ["BERRY_GATHERER", 1], ["WELL", 1], ["QUARRY", 1], ["HOUSE", 1], ["RESEARCH_HUT", 1], ["HOUSE", 2], ["RESEARCH_HUT", 1], ["GATHERING_PLACE", 1]]
	if p >= 8: plan += [["BERRY_GATHERER", 2], ["LUMBERJACK", 2], ["WELL", 2], ["SAWMILL", 1], ["FORESTER", 1]]
	if BuildingSys.get_total_beds(0) - p <= 1: plan.append(["HOUSE", n("HOUSE") + 1])
	if ResourceSys.get_total_stored() > ResourceSys.storage_capacity * 0.8 and ResourceSys.storage_capacity < [0, 700, 1800, 5000, 9000, 14000][ep]: plan.append(["STORAGE", n("STORAGE") + 1])
	# wie ein aufmerksamer Mensch: Wasser leer -> noch ein Brunnen oder eine Pumpe, solange es Leute dafür gibt
	if ResourceSys.water < p * 2.0 and p >= 7:
		var wo: String = "WATER_PUMP" if "WATER_PUMP" in frei else "WELL"
		if n("WELL") + n("WATER_PUMP") * 2 < ceili(p / 4.0): plan.insert(6, [wo, n(wo) + 1])
	if p >= 9:                                              # Engpass sehen und nachbauen
		for q in [["STONE", "QUARRY", 7.0], ["WOOD", "LUMBERJACK", 7.0], ["PLANKS", "SAWMILL", 12.0]]:
			if float(ResourceSys.resources[q[0]]) < 40.0 and n(q[1]) < ceili(p / float(q[2])) and n(q[1], false) == n(q[1]): plan.insert(0, [q[1], n(q[1]) + 1])
	if ep >= 3 and n("SMELTER") > 0:
		for q in [["IRON_BARS", "SMELTER", 25.0], ["IRON", "IRON_MINE", 30.0], ["STEEL", "BLAST_FURNACE", 45.0], ["MACHINES", "MACHINE_FACTORY", 60.0]]:
			if not q[1] in frei: continue
			if float(ResourceSys.resources[q[0]]) < 40.0 and n(q[1]) < ceili(p / float(q[2])) and n(q[1], false) == n(q[1]): plan.insert(0, [q[1], n(q[1]) + 1])
	if ep >= 3: plan += [["IRON_MINE", 1], ["COAL_MINE", 1], ["SMELTER", 1]]
	if p >= 11: plan += [["WORKSHOP", 1], ["RESEARCH_HUT", 2]]
	if ep >= 2: plan += [["COOKHOUSE", 1], ["FARMHOUSE", 1], ["TAVERN", 1], ["RESERVOIR", 1], ["WATER_PUMP", 1], ["GARDEN", 1], ["HUNTER_HUT", 1], ["BATHHOUSE", 1]]
	if PopMgr.food_days(0) < 1.5 and p > 8: plan.append(["GARDEN" if "GARDEN" in frei else "BERRY_GATHERER", ceili(p / 5.0)])
	if ep >= 3: plan += [["SMELTER", 2], ["RESEARCH_HUT", 3], ["THEATER", 1]]
	if ep >= 4: plan += [["STATION", 1], ["BLAST_FURNACE", 1], ["DEPOT", 1], ["OBSERVATORY", 1]]
	if ep >= 5: plan += [["MACHINE_FACTORY", 1], ["STATUE", 1]]
	for q in plan:
		if q[0] in frei and n(q[0]) < int(q[1]): return q[0]
	return ""
func setzen(id: String) -> void:
	var d: Dictionary = BuildingData.get_building(id); var res: String = str(d.get("collects_resource", "")); var r: int = int(d.get("collection_radius", 6))
	var h: Vector2i = ColonySys.get_hall_tile(0); var best := Vector2i(-1, -1); var wert: float = -1e9
	for x in range(maxi(1, h.x - 16), mini(gc.world_gen.w - 1, h.x + 17)):
		for y in range(maxi(1, h.y - 16), mini(gc.world_gen.h - 1, h.y + 17)):
			var k: Dictionary = gc.world[x][y]
			if k.get("building") != null or str(k["biome"]) == "WATER" or FarmSys.has_field(x, y) or ColonySys.ist_platz(x, y) or ColonySys.colony_of_tile(x, y) != 0: continue
			if k.get("resource_node") != null and float(k["resource_node"]["amount"]) > 1.0: continue
			var s: float = -Vector2(x, y).distance_to(Vector2(h))
			if res != "" and res != "SCIENCE" and res != "WHEAT":
				var da: float = 0.0
				for ax in range(maxi(0, x - r), mini(gc.world_gen.w, x + r + 1)):
					for ay in range(maxi(0, y - r), mini(gc.world_gen.h, y + r + 1)):
						var z: Dictionary = gc.world[ax][ay]
						if res == "WATER": da += 40.0 if str(z["biome"]) == "WATER" else 0.0
						elif z.get("resource_node") != null and str(z["resource_node"]["type"]) == res: da += float(z["resource_node"]["amount"])
				s = s * 1.5 + minf(da, 900.0) * 0.1
				if da <= 0.0: s -= 500.0
			if s > wert: wert = s; best = Vector2i(x, y)
	if best.x < 0: print("   kein Platz für ", id); return
	if wert < -300.0 and not melde.has("fern" + id): melde["fern" + id] = 1; print("   [%s] %s: kein Vorkommen im Gebiet" % [zeit(), id])
	gc.call("_place_building", best.x, best.y, id); print("   [%s] baue %s" % [zeit(), id])
	if id == "FARMHOUSE":
		var f: int = 0
		for rr in range(1, 14):
			for x in range(best.x - rr, best.x + rr + 1):
				for y in range(best.y - rr, best.y + rr + 1):
					if f < 14 and x > 0 and y > 0 and x < gc.world_gen.w and y < gc.world_gen.h and gc.world[x][y].get("building") == null and str(gc.world[x][y]["biome"]) == "PLAINS" and not FarmSys.has_field(x, y): gc.call("_place_field", x, y, "SET", true); f += 1
## Alle 90 Sekunden eine mittelgute Runde im passenden Gebäude: wie viel bringt das wirklich?
func mitarbeiten() -> void:
	letzte_arbeit = t; var knapp: String = ""; var wenig: float = 1e9; var wo: BuildingEntity = null
	for b in BuildingSys.buildings:
		if b.is_under_construction or not InteriorData.WAREN.has(b.aussehen): continue
		for w in InteriorData.WAREN[b.aussehen]:
			var da: float = ResourceSys.science if w == "SCIENCE" else float(ResourceSys.resources.get(w, 1e6))
			if w == "SCIENCE": da *= 0.3
			if da < wenig and float(WorkRewards.moeglich(b, w)["menge"]) > 0.0: wenig = da; knapp = w; wo = b
	if wo == null: return
	var e: Dictionary = WorkRewards.abrechnen(wo, knapp, 0.7, float(WorkRewards.moeglich(wo, knapp)["menge"])); ertrag[knapp] = float(ertrag.get(knapp, 0.0)) + float(e["menge"])
	AchievementSys.report_player_minigame(float(e["menge"]), false, false, knapp); AchievementSys.report_player_etage(BuildingSys.hauptbaum().level)
