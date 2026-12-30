## GoalSystem.gd (v16.16, Kapitel seit v16.22)
## Der rote Faden: Freddy gibt je Epoche einen kleinen Satz Aufträge ("Kapitel"). Sind alle erledigt,
## gibt es eine Belohnung und das nächste Kapitel; nach dem letzten folgt das Finale, danach darf frei
## weitergespielt werden. Der Zustand wird mitgespeichert; alte Spielstände werden beim Laden aus dem
## Weltzustand nachgezogen (ohne Meldungen und Belohnungen).
##
## Neues Ziel: Eintrag in CHAPTERS + ggf. neue Art in _progress(). "only": "fog" = nur Entdeckerkarte,
## "classic" = nur Karten ohne Nebel.
extends Node

signal goal_completed(id: String)
signal chapter_started(index: int)     # Freddy meldet sich (StoryPanel), Liste neu aufbauen (GoalPanel)
signal finale_reached

const CHAPTERS: Array = [
	{"title": "Ein neues Zuhause",
	 "text": "Unter diesem kleinen Baum lassen wir uns nieder! Zuerst brauchen wir Wasser, etwas zu essen und warme Betten.",
	 "reward": {"WOOD": 40, "STONE": 25}, "science": 40,
	 "goals": [
		{"id": "WELL", "icon": "💧", "title": "Brunnen bauen", "hint": "Wasser für alle Frettchen", "type": "building", "target": "WELL"},
		{"id": "BERRY_GATHERER", "icon": "🫐", "title": "Beerensammler bauen", "hint": "Essen sichern", "type": "building", "target": "BERRY_GATHERER"},
		{"id": "HOUSE", "icon": "🏠", "title": "Erstes Wohnhaus", "hint": "Ohne Betten kein Nachwuchs", "type": "building", "target": "HOUSE"},
		{"id": "RESEARCH_HUT", "icon": "🔬", "title": "Forschungsstube bauen", "hint": "Bringt uns in die nächste Epoche", "type": "building", "target": "RESEARCH_HUT"},
		{"id": "POP_10", "icon": "👥", "title": "10 Frettchen", "hint": "Die Kolonie wächst", "type": "population", "count": 10}]},
	{"title": "Ein richtiges Dorf",
	 "text": "Es läuft! Aber der Winter kommt bestimmt: Dann ruhen die Felder und Beeren werden knapp. Lass uns jetzt schon vorsorgen.",
	 "reward": {"PLANKS": 40, "TOOLS": 10}, "science": 200,
	 "goals": [
		{"id": "EPOCH_2", "icon": "🌳", "title": "Dorfzeit erreichen", "hint": "Forschen, dann den Frettchenbaum wachsen lassen (Knopf in der Bauleiste)", "type": "epoch", "count": 2},
		{"id": "SAWMILL", "icon": "🪚", "title": "Sägewerk bauen", "hint": "Macht aus Holz Bretter", "type": "building", "target": "SAWMILL"},
		{"id": "AUSBAU", "icon": "⬆️", "title": "Ein Gebäude ausbauen", "hint": "Anklicken, dann Ausbauen: Stufe 2 schafft doppelt so viel", "type": "ausbau", "count": 1},
		{"id": "ANPACKEN", "icon": "🧤", "title": "Selbst mit anpacken", "hint": "Als Frettchen ein Minispiel schaffen", "type": "spiele", "count": 1},
		{"id": "FIELDS", "icon": "🌾", "title": "6 Felder anlegen", "hint": "Braucht einen Bauernhof", "type": "fields", "count": 6},
		{"id": "COOKHOUSE", "icon": "🍲", "title": "Kochhaus bauen", "hint": "Gekochtes macht länger satt", "type": "building", "target": "COOKHOUSE"},
		{"id": "FOOD_150", "icon": "📦", "title": "150 Essen im Vorrat", "hint": "Beeren und alle Gerichte zählen", "type": "food", "count": 150}]},
	{"title": "Eisen und Glut",
	 "text": "Unser Dorf wächst und alle sind wohlauf! In den Bergen glitzert Erz. Damit bauen wir bald Großes.",
	 "reward": {"IRON_BARS": 15, "COAL": 20}, "science": 600,
	 "goals": [
		{"id": "EPOCH_3", "icon": "🌳", "title": "Eisenzeit erreichen", "hint": "Forschen und den Baum wachsen lassen", "type": "epoch", "count": 3},
		{"id": "SMELTER", "icon": "🔥", "title": "Schmelze bauen", "hint": "Macht aus Eisen und Holz Eisenbarren", "type": "building", "target": "SMELTER"},
		{"id": "BARS_20", "icon": "⚙️", "title": "20 Eisenbarren im Lager", "hint": "Eisenmine und Schmelze besetzen", "type": "resource", "target": "IRON_BARS", "count": 20},
		{"id": "STUFE_3", "icon": "⬆️", "title": "3 Gebäude auf Stufe 3", "hint": "Der Ausbau braucht Eisenbarren", "type": "stufe", "stufe": 3, "count": 3},
		{"id": "WINTER", "icon": "❄️", "title": "Einen Winter überstehen", "hint": "Durchhalten bis zum Frühling", "type": "winters", "count": 1},
		{"id": "DROUGHT", "icon": "🔥", "title": "Eine Dürre überstehen", "hint": "Wasser speichern: Reservoir oder Damm", "type": "droughts", "count": 1}]},
	{"title": "Auf Schienen",
	 "text": "Hörst du das Pfeifen schon? Mit der Bahn verbinden wir, was weit auseinander liegt.",
	 "reward": {"STEEL": 15, "MACHINES": 5}, "science": 2000,
	 "goals": [
		{"id": "EPOCH_4", "icon": "🌳", "title": "Eisenbahnzeit erreichen", "hint": "Forschen und den Baum wachsen lassen", "type": "epoch", "count": 4},
		{"id": "KARTENRAUM", "icon": "🧭", "title": "Den Kartenraum besuchen", "hint": "Als Frettchen in den Baum, dritte Etage", "type": "etage", "count": 3},
		{"id": "STUFE_4", "icon": "⬆️", "title": "3 Gebäude auf Stufe 4", "hint": "Der Ausbau braucht Stahl aus dem Hochofen", "type": "stufe", "stufe": 4, "count": 3},
		{"id": "OBSERVATORY", "icon": "🔭", "title": "Erkundungsstation bauen", "hint": "Lichtet den Nebel", "type": "building", "target": "OBSERVATORY", "only": "fog"},
		{"id": "FOUND_1", "icon": "🏘️", "title": "Ein Nachbardorf finden", "hint": "Irgendwo im Nebel wohnt jemand", "type": "neighbors", "count": 1, "only": "fog"},
		{"id": "COLONY_2", "icon": "🌳", "title": "Zweite Kolonie gründen", "hint": "Neuer Frettchenbaum, mind. 20 Kacheln entfernt", "type": "colonies", "count": 2, "only": "classic"},
		{"id": "DEPOT", "icon": "🚂", "title": "Depot bauen", "hint": "Hier kaufst du Züge", "type": "building", "target": "DEPOT"},
		{"id": "FREIGHT", "icon": "🚉", "title": "50 Waren per Zug liefern", "hint": "Zwei Bahnhöfe, Gleise, eine Linie", "type": "freight", "count": 50}]},
	{"title": "Das große Frettchenfest",
	 "text": "Weißt du noch, wie wir mit fünf Frettchen angefangen haben? Jetzt feiern wir das größte Fest aller Zeiten!",
	 "reward": {}, "science": 0,
	 "goals": [
		{"id": "EPOCH_5", "icon": "🌳", "title": "Goldene Zeit erreichen", "hint": "Der Baum wächst ein letztes Mal", "type": "epoch", "count": 5},
		{"id": "FRIENDS_2", "icon": "🤝", "title": "Zwei befreundete Dörfer", "hint": "Ruf 50 durch Lieferungen und Aufträge", "type": "friends", "count": 2, "only": "fog"},
		{"id": "FREIGHT_300", "icon": "🚂", "title": "300 Waren per Zug liefern", "hint": "Mehr Züge, mehr Linien", "type": "freight", "count": 300, "only": "classic"},
		{"id": "POP_80", "icon": "👥", "title": "80 Frettchen", "hint": "Alle Kolonien zählen zusammen", "type": "population_all", "count": 80},
		{"id": "STUFE_5", "icon": "⬆️", "title": "5 Gebäude auf Stufe 5", "hint": "Der Ausbau braucht Maschinen", "type": "stufe", "stufe": 5, "count": 5},
		{"id": "KUPPEL", "icon": "🔭", "title": "In die Sternenkuppel steigen", "hint": "Ganz oben im Frettchenbaum", "type": "etage", "count": 5},
		{"id": "STATUE", "icon": "🗿", "title": "Statue errichten", "hint": "Ein Denkmal für alle Frettchen", "type": "building", "target": "STATUE"},
		{"id": "KRONE", "icon": "👑", "title": "Goldene Krone für den Baum", "hint": "Den Frettchenbaum ganz ausbauen", "type": "baum", "count": 6}]},
]
const FOODS: Array = ["BERRIES", "FOOD", "BREAD", "COOKED_MEAT", "STEW"]

var completed: Dictionary = {}
var chapter: int = 0
var finished: bool = false           # Finale gesehen -> freies Spiel
var winters_survived: int = 0
var droughts_survived: int = 0
var _season_seen: int = 0
var _catch_up_pending: bool = false
var _timer: Timer = null

func _ready() -> void:
	init()
	_timer = Timer.new()
	_timer.name = "GoalCheck"
	_timer.wait_time = 1.0
	_timer.one_shot = false
	add_child(_timer)
	_timer.timeout.connect(func(): _check_all(); _fuer_andere(_check_all))
	GameState.state_changed.connect(_on_state_changed)
	GameState.season_changed.connect(_on_season_changed)
	GameState.drought_ended.connect(func(): droughts_survived += 1; merken("🌧️", "Die Dürre ist vorbei"); _check_all(); _fuer_andere(func(): droughts_survived += 1))
	GameState.baum_gewachsen.connect(_baum_merken)
	GameState.ferret_born.connect(func(_f): _zahl_merken())
	GameState.ferret_became_legendary.connect(func(f): merken("⭐", "%s ist legendär geworden" % f.ferret_name))
	if GameState.current_state == GameState.State.PLAYING:
		_timer.start()

## Mehrspieler, Stufe 4: Jedes Team hat seine eigenen Aufträge. Die Felder oben sind immer der Stand von `team`: beim Gastgeber
## seiner, beim Gast der seiner Kolonie. Die anderen liegen in _staende.
const FELDER: Array = ["completed", "chapter", "finished", "winters_survived", "droughts_survived", "chronik"]
var team: int = 0
var _staende: Dictionary = {}

func use_team(t: int) -> void:
	if t == team: return
	_staende[team] = _stand(); team = t
	var s: Dictionary = _staende.get(t, {"completed": {}, "chapter": 0, "finished": false, "winters_survived": 0, "droughts_survived": 0, "chronik": []})
	for f in FELDER: set(f, s[f])

func _stand() -> Dictionary:
	var s: Dictionary = {}
	for f in FELDER: s[f] = get(f)
	return s

## f für jeden Freund mit eigener Kolonie, der gerade da ist, im Rahmen seiner Kolonie
func _fuer_andere(f: Callable) -> void:
	if GameState.gast or ColonySys.wach.is_empty(): return
	var vorher: int = ColonySys.active_id; var still: bool = _catch_up_pending; _catch_up_pending = false
	for t in ColonySys.wach:
		var cids: Array = ColonySys.team_ids(t)
		if cids.is_empty(): continue
		use_team(t); ColonySys.active_id = cids[0]; ResourceSys.use_colony(cids[0])
		f.call()
	use_team(0); ColonySys.active_id = vorher; ResourceSys.use_colony(vorher); _catch_up_pending = still

func init() -> void:
	team = 0; _staende = {}
	completed = {}
	chapter = 0
	finished = false
	_catch_up_pending = false
	winters_survived = 0
	droughts_survived = 0
	chronik = []
	_season_seen = 0

func _on_state_changed(state: GameState.State) -> void:
	if state == GameState.State.PLAYING:
		if _timer != null: _timer.start()
		_check_all()
	elif _timer != null: _timer.stop()

func _on_season_changed(_name: String) -> void:
	# Winter -> Frühling heißt: überstanden.
	if _season_seen == SeasonSys.WINTER and SeasonSys.current_season == 0 and not PopMgr.ferrets.is_empty():
		winters_survived += 1; merken("❄️", "Den Winter überstanden"); _fuer_andere(func(): winters_survived += 1)
	_season_seen = SeasonSys.current_season
	_check_all()

## Ziele des laufenden Kapitels (passend zur Kartenart).
func current_goals() -> Array:
	return goals_of(chapter)

func goals_of(index: int) -> Array:
	var out: Array = []
	if index < 0 or index >= CHAPTERS.size(): return out
	for g in ((CHAPTERS[index] as Dictionary)["goals"] as Array):
		var only: String = str((g as Dictionary).get("only", ""))
		if only == "fog" and not ExploreSys.enabled: continue
		if only == "classic" and ExploreSys.enabled: continue
		out.append(g)
	return out

func chapter_title() -> String:
	return str((CHAPTERS[clampi(chapter, 0, CHAPTERS.size() - 1)] as Dictionary)["title"])

func is_complete(id: String) -> bool:
	return bool(completed.get(id, false))

func get_completed_count() -> int:
	var n: int = 0
	for g in current_goals():
		if is_complete(str((g as Dictionary)["id"])): n += 1
	return n

func get_total_count() -> int:
	return current_goals().size()

## "3/10" für zählbare Ziele, "" für Ja/Nein-Ziele.
func progress_text(g: Dictionary) -> String:
	var need: int = int(g.get("count", 1))
	if str(g.get("type", "")) == "epoch":
		var cur: int = TechTreeSys.get_epoch()
		if cur >= need: return ""
		var baum: BuildingEntity = BuildingSys.hauptbaum()
		if baum != null and baum.is_rebuild: return baum.stand_text()
		return "Forschung %d/%d" % [mini(TechTreeSys.get_epoch_unlocked_count(cur), TechTreeSys.get_epoch_unlock_requirement(cur)), TechTreeSys.get_epoch_unlock_requirement(cur)]
	if str(g.get("type", "")) == "baum":
		var b2: BuildingEntity = BuildingSys.hauptbaum()
		return b2.stand_text() if b2 != null and b2.is_rebuild else ""
	if need <= 1 or str(g.get("type", "")) == "etage": return ""
	return "%d/%d" % [mini(int(_progress(g)), need), need]

## Prüft das laufende Kapitel. "silent" unterdrückt Meldungen und Belohnungen (Laden, Testwelt).
func _check_all(silent: bool = false) -> void:
	if not is_inside_tree() or finished or GameState.gast: return
	if not silent and GameState.current_state != GameState.State.PLAYING: return
	if _catch_up_pending: _catch_up_pending = false; silent = true
	while chapter < CHAPTERS.size():
		var all_done: bool = true
		for g in current_goals():
			var gd: Dictionary = g as Dictionary
			var id: String = str(gd["id"])
			if is_complete(id): continue
			if _progress(gd) < float(gd.get("count", 1)):
				all_done = false
				continue
			completed[id] = true
			if not silent: GameState.notify("✅ " + str(gd.get("title", id)), Color(0.35, 0.65, 0.35))
			if team == 0: goal_completed.emit(id)
		if not all_done: return
		if chapter == CHAPTERS.size() - 1:
			if silent: return      # das Finale soll man erleben, nicht verpassen
			finished = true; merken("🎉", "Das große Frettchenfest")
			if team == 0: finale_reached.emit()
			else: GameState.notify("🎉 Alle Aufträge geschafft! Ab jetzt baust du, was dir Spaß macht.", Color(0.9, 0.66, 0.25))
			return
		if not silent: _give_reward(CHAPTERS[chapter] as Dictionary); merken("📜", "Kapitel „%s“ geschafft" % str((CHAPTERS[chapter] as Dictionary)["title"]))
		chapter += 1
		if not silent and team == 0: chapter_started.emit(chapter)

## Chronik der Kolonie (v16.51): [Tag, Zeichen, Satz], zu lesen in der Sternenkuppel des Frettchenbaums
const CHRONIK_MAX: int = 200
var chronik: Array = []
func merken(zeichen: String, satz: String) -> void:
	if GameState.gast: return
	chronik.append([DayNight.day_count + 1, zeichen, satz])
	if chronik.size() > CHRONIK_MAX: chronik.remove_at(1)                # die Gründung bleibt stehen

func _baum_merken(b: BuildingEntity) -> void:
	if b.colony_id in ColonySys.team_ids(team): merken("🌳", "Der Frettchenbaum ist gewachsen: %s" % (BuildingData.zeitalter(b.level) if b.level <= BuildingData.STUFE_MAX else "goldene Krone"))

func _zahl_merken() -> void:
	for n in [10, 25, 50, 75, 100, 150, 200]:
		var satz: String = "%d Frettchen leben hier" % n
		if PopMgr.get_count() == n and not chronik.any(func(e): return e[2] == satz): merken("🐾", satz)

func _chronik_lesen(d: Dictionary) -> Array:
	var aus: Array = []
	for e in (d.get("chronik", []) as Array):
		if e is Array and (e as Array).size() == 3: aus.append([int(e[0]), str(e[1]), str(e[2])])
	return aus

func _give_reward(ch: Dictionary) -> void:
	var parts: PackedStringArray = []
	var prev: int = ResourceSys.current_colony
	ResourceSys.use_colony(ColonySys.active_id)
	for res in (ch["reward"] as Dictionary):
		ResourceSys.force_add(str(res), float((ch["reward"] as Dictionary)[res]))
		parts.append("%d %s" % [int((ch["reward"] as Dictionary)[res]), BuildingData.res_name(str(res))])
	ResourceSys.use_colony(prev)
	var sc: int = int(ch.get("science", 0))
	if sc > 0:
		ResourceSys.add_science(float(sc)); parts.append("%d Wissenspunkte" % sc)
	GameState.notify("🎁 „%s“ geschafft! Belohnung: %s" % [str(ch["title"]), ", ".join(parts)], Color(0.9, 0.66, 0.25))

func _progress(g: Dictionary) -> float:
	match str(g.get("type", "")):
		"building":
			var want: String = str(g.get("target", ""))
			for b in BuildingSys.buildings:
				var be: BuildingEntity = b
				if ColonySys.is_npc(be.colony_id) or ColonySys.fremd(be.colony_id) or be.is_under_construction: continue
				if be.id == want: return 1.0
		"ausbau": return float(BuildingSys.buildings.filter(func(b): return b.btype != "TOWN_HALL" and b.level > BuildingData.start_stufe(b.id) and not ColonySys.is_npc(b.colony_id) and not ColonySys.fremd(b.colony_id)).size())
		"stufe":
			var ab: int = int(g["stufe"])
			return float(BuildingSys.buildings.filter(func(b): return b.btype != "TOWN_HALL" and b.level >= ab and BuildingData.start_stufe(b.id) < ab and not b.is_under_construction and not ColonySys.is_npc(b.colony_id) and not ColonySys.fremd(b.colony_id)).size())
		# Was man selbst als Frettchen tut, zählt nur beim Gastgeber mit. Freunde sollen daran nicht hängen bleiben.
		"spiele": return float(AchievementSys.player_minigames_completed) if team == 0 else 99.0
		"etage": return float(AchievementSys.player_etage) if team == 0 else 99.0
		"baum":
			var baum: BuildingEntity = BuildingSys.hauptbaum(team)
			return float(baum.level) if baum != null else 0.0
		"population": return float(PopMgr.get_count(ColonySys.active_id))
		"population_all": return float(PopMgr.ferrets.filter(func(f): return not ColonySys.fremd((f as FerretEntity).colony_id)).size())
		"epoch": return float(TechTreeSys.get_epoch())
		"fields": return float(FarmSys.fields.values().filter(func(f): return not ColonySys.fremd(DistrictSys.district_colony(int((f as Dictionary).get("district_id", 0))))).size())
		"food":
			var sum: float = 0.0
			for r in FOODS: sum += float(ResourceSys.resources.get(r, 0.0))
			return sum
		"resource": return float(ResourceSys.resources.get(str(g.get("target", "")), 0.0))
		"winters": return float(winters_survived)
		"droughts": return float(droughts_survived)
		"colonies": return float(ColonySys.player_count())
		"neighbors":
			var n: int = 0
			for cid in NeighborSys.cids():
				if NeighborSys.is_discovered(int(cid)): n += 1
			return float(n)
		"friends":
			var f: int = 0
			for cid2 in NeighborSys.cids():
				if NeighborSys.rep_of(int(cid2)) >= 50.0 or bool((NeighborSys.neighbors[cid2] as Dictionary).get("annexed", false)): f += 1
			return float(f)
		"freight": return freight_total()
		"happiness": return float(PopMgr.colony_happiness.get(ColonySys.active_id, PopMgr.total_happiness))
	return 0.0

func freight_total() -> float:
	var t: float = 0.0
	for lid in RailSys.meine_linien(): t += float((RailSys.lines[lid] as Dictionary).get("delivered", 0.0))
	return t

## Weltzustand still übernehmen (Laden alter Stände, Testwelt).
func catch_up() -> void:
	_season_seen = SeasonSys.current_season
	_check_all(true)

# ── Speichern / Laden ─────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	_staende[team] = _stand()
	var aus: Dictionary = {"version": 2}; var andere: Dictionary = {}
	for t in _staende:
		var s: Dictionary = _staende[t]
		var d: Dictionary = {"completed": (s["completed"] as Dictionary).duplicate(), "chapter": s["chapter"], "finished": s["finished"],
			"winters": s["winters_survived"], "droughts": s["droughts_survived"], "chronik": (s["chronik"] as Array).duplicate(true)}
		if t == 0: aus.merge(d)
		else: andere[str(t)] = d
	aus["teams"] = andere
	return aus

func deserialize(data) -> void:
	init()
	var d: Dictionary = data as Dictionary if data is Dictionary else {}
	var saved: Dictionary = d.get("completed", {}) as Dictionary
	for id in saved:
		if bool(saved[id]): completed[str(id)] = true
	_season_seen = SeasonSys.current_season
	for t in (d.get("teams", {}) as Dictionary):
		var s: Dictionary = d["teams"][t]
		_staende[int(t)] = {"completed": (s.get("completed", {}) as Dictionary).duplicate(), "chapter": clampi(int(s.get("chapter", 0)), 0, CHAPTERS.size() - 1),
			"finished": bool(s.get("finished", false)), "winters_survived": int(s.get("winters", 0)), "droughts_survived": int(s.get("droughts", 0)), "chronik": _chronik_lesen(s)}
	if int(d.get("version", 1)) >= 2:
		chapter = clampi(int(d.get("chapter", 0)), 0, CHAPTERS.size() - 1)
		finished = bool(d.get("finished", false))
		winters_survived = int(d.get("winters", 0))
		droughts_survived = int(d.get("droughts", 0))
		chronik = _chronik_lesen(d)
	else:
		# Stände vor v16.22 haben Winter und Dürren nicht gezählt -> aus dem Tag ableiten.
		winters_survived = 1 if DayNight.day_count >= SeasonSys.year_days() else 0
		droughts_survived = 1 if DayNight.day_count >= 11 else 0
		_catch_up_pending = true   # erst prüfen, wenn alle Systeme geladen sind
