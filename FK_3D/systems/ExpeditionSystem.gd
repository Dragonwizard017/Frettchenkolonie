## ExpeditionSystem.gd
extends Node

const MIN_DAYS: int = 1
const MAX_DAYS: int = 4

class Expedition extends RefCounted:
	var ferrets: Array = []
	var days_total: float = 0.0
	var days_elapsed: float = 0.0
	var exp_name: String = ""
	var colony_id: int = 0   # v16.0: Kolonie, die die Expedition losgeschickt hat (Beute geht dorthin)

	func update(dt: float) -> bool:
		days_elapsed += DayNight.to_days(dt)
		return days_elapsed >= days_total

	func get_rewards() -> Dictionary:
		var diff: float = days_total / float(MAX_DAYS)
		var r: Dictionary = {}
		# v16.23: mehr Frettchen tragen mehr heim, längere Reisen lohnen sich.
		var team: float = 0.6 + 0.4 * float(maxi(1, ferrets.size()))
		r["WOOD"] = randi_range(8, 20) * (1.0 + diff)
		r["STONE"] = randi_range(6, 15) * (1.0 + diff)
		r["BERRIES"] = randi_range(8, 25) * (1.0 + diff)
		if diff > 0.4:
			r["TOOLS"] = randi_range(2, 5)
			r["IRON"] = randi_range(3, 10)
		if diff > 0.7:
			r["IRON_BARS"] = randi_range(2, 5)
			r["COAL"] = randi_range(3, 8)
		for k in r: r[k] = roundf(float(r[k]) * team)
		return r

	# Bug-Fix (v10.14): "Expeditionen werden nicht gespeichert" - bisher gab
	# es für eine einzelne Expedition gar keine Serialisierung, und die
	# mitgereisten Frettchen (die zu diesem Zeitpunkt NICHT mehr in
	# PopMgr.ferrets stehen, siehe send()) wären beim Speichern schlicht
	# verschwunden.
	func serialize() -> Dictionary:
		var f_data: Array = []
		for f in ferrets:
			f_data.append((f as FerretEntity).serialize())
		return {
			"exp_name": exp_name, "days_total": days_total,
			"days_elapsed": days_elapsed, "ferrets": f_data, "colony_id": colony_id, "day_unit": 180
		}

	static func deserialize(data: Dictionary) -> Expedition:
		var e := Expedition.new()
		e.exp_name = str(data.get("exp_name", "Expedition"))
		e.days_total = float(data.get("days_total", 5.0))
		e.days_elapsed = float(data.get("days_elapsed", 0.0))
		e.colony_id = int(data.get("colony_id", 0))
		if not data.has("day_unit"):   # vor v16.20: 60-Sekunden-Tage
			e.days_total /= 3.0; e.days_elapsed /= 3.0
		for fd in (data.get("ferrets", []) as Array):
			e.ferrets.append(FerretEntity.deserialize(fd as Dictionary))
		return e

var active_expeditions: Array = []

func init() -> void:
	active_expeditions = []

func can_send() -> bool:
	# v16.0: das Expeditionslager muss in der AKTIVEN Kolonie stehen.
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.btype == "EXPEDITION" and not be.is_under_construction and be.colony_id == ColonySys.active_id:
			return true
	return false

func send(ferret_count: int, days: float) -> bool:
	if not can_send(): return false
	if PopMgr.get_count(ColonySys.active_id) < ferret_count + 2:
		GameState.notify("Nicht genug Frettchen!"); return false
	if not ResourceSys.has("TOOLS", 2):
		GameState.notify("Brauche 2 Werkzeuge für Expedition!"); return false
	ResourceSys.remove("TOOLS", 2)
	var expd := Expedition.new()
	expd.days_total = days
	expd.exp_name = "Expedition %d" % (active_expeditions.size() + 1)
	expd.colony_id = ColonySys.active_id
	# v16.0: es ziehen nur Frettchen der aktiven Kolonie mit (von hinten, wie bisher).
	for _i in ferret_count:
		var f: FerretEntity = null
		for k in range(PopMgr.ferrets.size() - 1, -1, -1):
			if (PopMgr.ferrets[k] as FerretEntity).colony_id == ColonySys.active_id:
				f = PopMgr.ferrets[k] as FerretEntity
				PopMgr.ferrets.remove_at(k)
				break
		if f == null: break
		if f.assigned_building != null:
			var ab: BuildingEntity = f.assigned_building
			ab.remove_worker(f)
		expd.ferrets.append(f)
	active_expeditions.append(expd)
	GameState.notify("%s gestartet! (%d Frettchen, %d Tage)" % [expd.exp_name, ferret_count, int(days)])
	return true

func update(dt: float) -> void:
	var returned: Array = []
	for expd in active_expeditions:
		var e: Expedition = expd
		if ColonySys.ruht(e.colony_id): continue
		if e.update(dt): returned.append(e)
	for expd in returned:
		active_expeditions.erase(expd)
		_finish_expedition(expd as Expedition)

func _finish_expedition(expd: Expedition) -> void:
	for f in expd.ferrets:
		PopMgr.ferrets.append(f)
	var rewards: Dictionary = expd.get_rewards()
	# v16.0: Beute geht in den Pool der Kolonie, die die Expedition losgeschickt hat.
	var prev_colony: int = ResourceSys.current_colony
	ResourceSys.use_colony(expd.colony_id if ColonySys.has_colony(expd.colony_id) else 0)
	for res in rewards:
		ResourceSys.force_add(str(res), float(rewards[res]))
	_scout(expd)
	if expd.days_total >= 2.0 and randf() < 0.15 * expd.days_total:
		var stray: FerretEntity = FerretEntity.create_random()
		stray.colony_id = expd.colony_id if ColonySys.has_colony(expd.colony_id) else 0
		var hall: Vector2i = ColonySys.get_hall_tile(stray.colony_id)
		stray.pos = Vector2(hall) + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)); stray.target_pos = stray.pos
		PopMgr.ferrets.append(stray)
		GameState.notify("🐾 %s hat sich der Expedition angeschlossen und zieht bei euch ein!" % stray.ferret_name, Color(0.9, 0.66, 0.25))
	GameState.expedition_returned.emit(rewards)
	GameState.notify("%s zurück! Beute erhalten!" % expd.exp_name)
	ResourceSys.use_colony(prev_colony)
	GameState.hud_update_requested.emit()

## v16.23: Auf der Entdeckerkarte kundschaften Expeditionen einen Weg in den Nebel aus. Lange Reisen
## (ab 3 Tagen) finden bevorzugt ein unbekanntes Nachbardorf.
func _scout(expd: Expedition) -> void:
	if not ExploreSys.enabled: return
	var hall: Vector2i = ColonySys.get_hall_tile(expd.colony_id if ColonySys.has_colony(expd.colony_id) else 0)
	if hall.x < 0: return
	var target := Vector2(-1, -1)
	if expd.days_total >= 3.0:
		var best: float = INF
		for cid in NeighborSys.cids():
			if NeighborSys.is_discovered(int(cid)): continue
			var nh: Vector2i = ColonySys.get_hall_tile(int(cid))
			var d: float = Vector2(hall).distance_to(Vector2(nh))
			if nh.x >= 0 and d < best: best = d; target = Vector2(nh)
	if target.x < 0.0:
		var reach: float = 24.0 + 6.0 * expd.days_total
		for i in 24:
			var a: float = randf() * TAU
			var c := Vector2(hall) + Vector2(cos(a), sin(a)) * reach
			c = c.clamp(Vector2(3, 3), Vector2(ExploreSys.w - 4, ExploreSys.h - 4))
			target = c
			if not ExploreSys.is_revealed(int(c.x), int(c.y)): break
	var steps: int = maxi(1, int(Vector2(hall).distance_to(target) / 3.0))
	var added: int = 0
	for s in steps + 1:
		var p: Vector2 = Vector2(hall).lerp(target, float(s) / float(steps))
		added += ExploreSys.reveal_circle(int(p.x), int(p.y), 3.0)
	added += ExploreSys.reveal_circle(int(target.x), int(target.y), 5.0 + expd.days_total)
	if added > 0: GameState.notify("🧭 Die Expedition hat neues Land erkundet!", Color(0.45, 0.7, 0.9))

func serialize() -> Array:
	var result: Array = []
	for expd in active_expeditions:
		var e: Expedition = expd
		result.append(e.serialize())
	return result

func deserialize(data: Array) -> void:
	# Bug-Fix (v10.14): bisher hat deserialize() den Parameter komplett
	# ignoriert und IMMER auf eine leere Liste zurückgesetzt - laufende
	# Expeditionen (inkl. der Frettchen darin) gingen beim Laden verloren.
	# Jetzt werden sie inklusive ihrer Frettchen wiederhergestellt; diese
	# Frettchen dürfen NICHT zusätzlich in PopMgr.ferrets auftauchen (sie
	# waren beim Speichern bereits dort entfernt, siehe send()).
	active_expeditions = []
	for ed in data:
		active_expeditions.append(Expedition.deserialize(ed as Dictionary))
