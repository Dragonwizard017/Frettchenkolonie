## FerretEntity.gd
class_name FerretEntity
extends RefCounted

const FIRST_NAMES: Array = ["Freddy","Fido","Fiona","Franz","Frieda","Felix","Frida","Frank","Finn","Flora","Frodo","Franzi","Filou","Feli","Fips"]
const LAST_NAMES: Array  = ["Frettchen","Pfote","Flausch","Fell","Schnüffel","Hüpfer","Schwanz","Nase","Kralle","Zahn"]

# ── Feature (v10.10): Frettchen gehen jetzt tatsächlich zu ihrem Arbeitsplatz
# bzw. zu einer Ressourcenülle, statt nur zufällig durch die Karte zu
# wandern. Bei Sammel-Gebäuden (COLLECTOR mit WOOD/STONE/BERRIES/IRON) pendeln
# sie zwischen Gebäude und einer konkreten, im Tile gespeicherten
# Resource-Node hin und her, "ernten" sie dort (sichtbar als kurze Pause +
# Wipp-Animation in WorldRenderer3D, siehe harvest_anim_t) und die Quelle
# verliert dabei "amount" - bis sie erschöpft ist und eine Zeit lang
# regenerieren muss (siehe WorldGenerator.tick_resource_nodes).
const NODE_RESOURCE_TYPES: Array = ["WOOD", "STONE", "BERRIES", "IRON"]
const HARVEST_DURATION: float = 3.0   # Sekunden pro Ernte-Aktion an einer Quelle
const HARVEST_AMOUNT:   float = 18.0  # wie viel "amount" eine Ernte-Aktion abbaut

var ferret_name: String = ""
## Feature (v16.0, Kolonie-Fundament): zu welcher Kolonie das Frettchen gehört
## (Arbeit, Wohnung, Versorgung und Lagersuche bleiben innerhalb der Kolonie).
var colony_id: int = 0
var health: float = 100.0
var needs: Dictionary = {"food": 80.0, "water": 80.0, "happiness": 75.0}
## Feature (v11.8, Frettchen-Persönlichkeiten): jedes Frettchen trägt genau
## einen Trait aus FerretTraits.TRAITS, zufällig zugewiesen bei der Geburt
## (siehe create_random()) mit Abwärtskompatibilitäts-Fallback beim Laden
## alter Saves (siehe deserialize()).
var trait_id: String = ""
## v16.25: bestimmt Fellfarbe und Kleidung (siehe FerretLook.aus_zahl), wird gespeichert.
var look_seed: int = randi()
var assigned_building = null
var current_construction_site = null
var home = null
var specialization: String = ""
var spec_days: float = 0.0
## Feature (v11.9, Legendäre Frettchen): siehe update() für die genaue
## Zähl-Logik. Schwellwert bewusst konservativ (Nutzer-Entscheidung:
## strenger als der ursprüngliche 30-Tage-Vorschlag) - realistisch nur
## 1-3 legendäre Frettchen pro Kolonie über eine sehr lange Spielzeit.
const EXPERT_DAYS: float = 2.0
const LEGENDARY_THRESHOLD_DAYS: float = 15.0   # Spieltage; entspricht in Echtzeit etwa den alten 50 "60-Sekunden-Tagen"
var career_building_id: String = ""
var career_days: float = 0.0
var is_legendary: bool = false
var legendary_title: String = ""
## Array von Accessoire-IDs aus FerretAccessories.ACCESSORIES - individuell
## gewürfelt beim Legendär-Werden, siehe pick_random_set().
var legendary_accessories: Array = []
var age_days: float = 0.0
var is_alive: bool = true
var pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var move_speed: float = 2.0   # Tiles pro Sekunde

# ── Arbeits-/Ernte-Zustand (nicht persistiert, baut sich nach dem Laden von
# selbst wieder auf, genau wie assigned_building) ────────────────────────────
var work_state: String = "IDLE"        # IDLE, TO_BUILDING, WORKING, TO_NODE, HARVESTING, RETURN
var harvest_tile: Vector2i = Vector2i(-1, -1)
var aufgabe: String = ""               # Arbeit draußen an der Quelle, siehe FieldWork.AUFGABEN ("" = Baum, Fels, Busch)
var korb: int = 0                      # Felder bzw. Beute im Korb, siehe FieldWork.heim()
var _such_in: float = 0.0
var work_timer: float = 0.0
var harvest_anim_t: float = 0.0        # Lese-Flag für den Renderer (Wipp-Animation)
# Feature (v10.11): generische, kontinuierlich laufende "Arbeits-Uhr" -
# zählt während der gesamten Zeit am Gebäude (work_state == "WORKING")
# hoch, im Gegensatz zu harvest_anim_t, das nur während des Node-Pendelns
# (work_state == "HARVESTING") läuft. Wird z.B. von WaterCollectAnimation
# genutzt, da Wasser-Gebäude keine physischen Resource-Nodes zum Pendeln
# haben und stattdessen direkt am Gebäude "arbeiten".
var work_anim_t: float = 0.0

# ── Feature (v10.13): Schlafzyklus ───────────────────────────────────────────
# Nachts (DayNight.is_day == false) unterbrechen alle Frettchen ihre Arbeit
# und gehen schlafen: mit zugewiesenem Haus (siehe `home`) laufen sie dort
# hin, ohne Haus legen sie sich einfach dort hin, wo sie gerade stehen ("auf
# dem Boden schlafen"). is_sleeping wird true, sobald das Ziel erreicht ist;
# der Renderer nutzt das für eine liegende Pose + langsames Atem-Wippen.
var is_sleeping: bool = false
## v15.6: einmalige Reaktions-Animation (Streicheln -> "Pet"/"Jump_Joy", Geburt -> "Jump_Joy").
## Wird vom Renderer bis react_until (Sekunden, Time.get_ticks_msec()/1000) abgespielt.
var react_clip: String = ""
var react_until: float = 0.0
var sleep_anim_t: float = 0.0

# ── Feature (v10.13): Bau-Frettchen gehen jetzt zur Baustelle ───────────────
# Frettchen, die einem BUILDER-Gebäude (Bauhof) zugewiesen sind, suchen sich
# eine aktive Baustelle im Umkreis (siehe BUILDER_SEARCH_RANGE) und laufen
# dort hin, statt nur am Bauhof zu stehen. construction_site zeigt auf die
# BuildingEntity, an der gerade gebaut wird - GameController._process_construction()
# zählt darüber pro Baustelle, wie viele Frettchen tatsächlich vor Ort
# sind, und skaliert den Baufortschritt entsprechend (siehe dort).
# ── v16.24: Spieltrieb ── Frettchen ohne Aufgabe toben herum: im Kreis flitzen, Freudensprung oder
# unter der Erde verschwinden und woanders auftauchen. dig_depth (0..1) liest der Renderer.
const HUNGER_RATE: float = 0.31        # Sättigungspunkte je Sekunde
const PLAY_HAPPY_MIN: float = 40.0
var play_state: String = ""        # "" | "ZOOM" | "HOP" | "DIG" | "REST"
var play_clip: String = ""         # Bewegung während "REST", siehe RAST
const RAST: Dictionary = {"Look": 3.4, "Groom": 3.4, "Eat": 4.0}   # Bewegung -> Dauer in Sekunden
var play_t: float = 0.0
var play_in: float = randf_range(4.0, 20.0)
var play_center: Vector2 = Vector2.ZERO
var play_exit: Vector2 = Vector2.ZERO
var dig_depth: float = 0.0

var construction_site = null
const BUILDER_SEARCH_RANGE: float = 50.0

# ── Feature (v11.0, Timberborn-Lagersystem) ─────────────────────────────────
# Jedes Frettchen hat jetzt ein simuliertes Inventar mit fester Tragekapazität
# (gleich für ALLE Frettchen, siehe Nutzeranfrage). Genutzt von drei Rollen:
#  1) Produktions-Arbeiter, die das volle lokale Lager ihres Gebäudes zu
#     einem Lagerhaus tragen (work_state HAUL_TO_WAREHOUSE/HAUL_RETURN)
#  2) Bau-Frettchen, die fehlendes Baumaterial vom nächsten Lagerhaus zur
#     Baustelle tragen (FETCH_TO_WAREHOUSE/FETCH_TO_SITE)
#  3) Lagerarbeiter (Frettchen in einem Lagerhaus-Gebäude), die proaktiv
#     Produktionsgebäude abklappern UND Material zu Baustellen liefern
#     (WH_TO_SOURCE/WH_TO_WAREHOUSE/WH_TO_SITE)
const CARRY_CAPACITY: float = 30.0
var carry_inventory: Dictionary = {}
var haul_target = null
const WAREHOUSE_SEARCH_RANGE: float = 70.0

# Feature (v11.1, Betten): Frettchen ohne eigenes Bett (home == null) werden
# zusätzlich zur normalen Abklingrate unglücklicher - macht ausreichenden
# Wohnraum zu einer echten strategischen Notwendigkeit statt nur einer netten
# Option für schnelleres Wachstum.
# Feature (v13.7, Nutzerwunsch "spürbar entspannter Einstieg"): von 0.3 auf
# 0.18 gesenkt - Obdachlosigkeit tut in den ersten Kolonie-Tagen (bevor genug
# Betten stehen) dadurch spürbar weniger weh.
const HOMELESS_HAPPINESS_PENALTY: float = 0.18

## Feature (Tech Tree): effektive Tragkraft/Suchradius inkl. globaler Boni aus
## dem Themenbereich "Bauwesen & Logistik" (siehe TechTree.gd). Ersetzt die
## direkte Verwendung der CARRY_CAPACITY/WAREHOUSE_SEARCH_RANGE Konstanten an
## allen Stellen unten.
func get_carry_capacity() -> float:
	return (CARRY_CAPACITY + TechTreeSys.get_global_bonus("carry_capacity_bonus")) * pow(2.0, TechTreeSys.get_epoch() - 1)      # wächst mit den Erträgen, sonst kämen die Träger nicht nach

func get_warehouse_search_range() -> float:
	return WAREHOUSE_SEARCH_RANGE + TechTreeSys.get_global_bonus("warehouse_search_range_bonus")

## Feature (Tech Tree): "Schnelle Füsse" (LOGISTICS) erhöht das Lauftempo
## aller Frettchen global.
func get_effective_move_speed() -> float:
	return move_speed * (1.0 + TechTreeSys.get_global_bonus("move_speed_bonus"))

## Feature (v11.8, Frettchen-Persönlichkeiten): wie stark ein Glücklichkeits-
## Gebäude bei DIESEM Frettchen wirkt - "Glückspilz" profitiert deutlich
## mehr, "Eigenbrötler" deutlich weniger (siehe PopulationManager.
## _apply_happiness_bonuses()).
func get_happiness_bonus_multiplier() -> float:
	match trait_id:
		"LUCKY": return 1.6
		"LONER": return 0.6
		_: return 1.0

func get_trait_data() -> Dictionary:
	return FerretTraits.get_trait(trait_id)

static func create_random() -> FerretEntity:
	var f := FerretEntity.new()
	f.ferret_name = FIRST_NAMES[randi() % FIRST_NAMES.size()] + " " + LAST_NAMES[randi() % LAST_NAMES.size()]
	f.health = randf_range(80.0, 100.0)
	f.move_speed = randf_range(1.5, 2.8)
	f.trait_id = FerretTraits.pick_random_trait_id()
	f.needs = {
		"food": randf_range(50.0, 80.0),
		"water": randf_range(50.0, 80.0),
		"happiness": randf_range(40.0, 70.0)
	}
	# Startposition: isometrische Weltkoordinaten nahe Karte-Mitte (Tile 30,30)
	# tile_to_world(30,30) = (0, 2880) — wir randomisieren etwas drumherum
	f.pos = Vector2(30.0 + randf_range(-4.0, 4.0), 30.0 + randf_range(-4.0, 4.0))
	f.target_pos = f.pos
	return f

## Durst: unter THIRST_LIMIT arbeitet ein Frettchen langsamer (0 Wasser = THIRST_TEMPO), unter der Hälfte davon wird es schwach.
const THIRST_LIMIT: float = 35.0
const THIRST_TEMPO: float = 0.6
const THIRST_DAMAGE: float = 0.25
const THIRST_MIN_HEALTH: float = 30.0
const THIRST_GRACE_DAYS: int = 2        # die ersten Tage noch ohne Folgen

func thirst_tempo() -> float:
	if DayNight.day_count < THIRST_GRACE_DAYS: return 1.0
	return lerpf(THIRST_TEMPO, 1.0, clampf(float(needs["water"]) / THIRST_LIMIT, 0.0, 1.0))

func update(dt: float, world: Array = [], is_day: bool = true) -> void:
	age_days += DayNight.to_days(dt)
	# Feature (Tech Tree): "Ausdauertraining" (BREEDING) lässt die Grund-
	# bedürfnisse global langsamer absinken.
	var decay_mult: float = 1.0 - clampf(TechTreeSys.get_global_bonus("needs_decay_reduction"), 0.0, 0.9)
	# Feature (v11.8, Frettchen-Persönlichkeiten): "Fleissig" (DILIGENT)
	# arbeitet mehr, dafür sinken die eigenen Grundbedürfnisse etwas
	# schneller (+15%) - kleiner Ausgleich für den Produktions-Bonus in
	# BuildingEntity.get_worker_trait_bonus().
	if trait_id == "DILIGENT": decay_mult *= 1.15
	# Feature (Tech Tree, Bugfix): "hunger_decay_reduction" (Landwirtschaft-
	# Kapstein) wurde bisher in TechTree.gd definiert, aber nirgends
	# abgefragt - der Bonus tat nichts. Wirkt zusätzlich zu decay_mult
	# NUR auf den Hunger-Bedarf, nicht auf Durst/Glücklichkeit.
	var hunger_mult: float = 1.0 - clampf(TechTreeSys.get_global_bonus("hunger_decay_reduction"), 0.0, 0.9)
	# Feature (v13.0, Anfänger-Freundlichkeit): Hunger-/Durst-Verschleiß
	# bereits um 35% reduziert.
	# Feature (v13.7, Nutzerwunsch "spürbar entspannter Einstieg"): nochmal
	# deutlich weiter gesenkt (Hunger/Durst zusätzlich ca. -40%, Glück -35%),
	# damit Kolonien auch bei nicht optimal getimtem Ausbau nicht mehr so
	# leicht wegsterben. Die Werte fühlen sich dadurch insgesamt gut halb so
	# schnell fallend an wie im ursprünglichen v10-Release.
	needs["food"] = maxf(0.0, float(needs["food"]) - dt * HUNGER_RATE * decay_mult * hunger_mult * SeasonSys.appetite())
	needs["water"] = maxf(0.0, float(needs["water"]) - dt * 0.43 * decay_mult)
	needs["happiness"] = maxf(0.0, float(needs["happiness"]) - dt * 0.26 * decay_mult)
	# Feature (v11.1, Betten): kein eigenes Bett -> zusätzlicher Glücksverlust.
	# Schläft ein Frettchen "auf dem Boden" (siehe _update_sleep()), spürt es
	# das stärker als eines mit eigenem Bett im Wohnhaus.
	if home == null:
		# Feature (Tech Tree): "Wärmende Decken" (BREEDING) lindert diesen
		# Zusatzverlust.
		var penalty_mult: float = 1.0 - clampf(TechTreeSys.get_global_bonus("homeless_penalty_reduction"), 0.0, 0.9)
		if is_sleeping: penalty_mult *= PILE_COMFORT
		needs["happiness"] = maxf(0.0, float(needs["happiness"]) - dt * HOMELESS_HAPPINESS_PENALTY * penalty_mult)
	var avg: float = (float(needs["food"]) + float(needs["water"])) / 2.0
	# Feature (v10.13): "zumindest am Anfang nicht so schnell sterben" - am
	# allerersten Tag (DayNight.day_count == 0) verursachen Hunger/Durst noch
	# KEINEN Gesundheitsschaden. Die Bedürfnis-Werte selbst sinken weiterhin
	# normal (sichtbar in der UI, motiviert schnell zu bauen), aber die
	# Kolonie bekommt einen vollen Tag Vorlauf, um die erste Nahrungs-/
	# Wasserproduktion aufzubauen, bevor das erste Frettchen sterben kann.
	# Feature (Tech Tree): "Gesunde Ernährung"/"Meister der Zucht" (BREEDING)
	# beschleunigen die Erholung bzw. verlangsamen den Gesundheitsverfall.
	var regen_bonus: float = TechTreeSys.get_global_bonus("health_regen_bonus")
	var mortality_mult: float = 1.0 - clampf(TechTreeSys.get_global_bonus("mortality_reduction"), 0.0, 0.9)
	# Feature (v11.8, Frettchen-Persönlichkeiten): "Zäh" (TOUGH) verliert bei
	# Hunger/Durst 30% langsamer Gesundheit als andere Frettchen.
	if trait_id == "TOUGH": mortality_mult *= 0.7
	# Feature (v13.0, Anfänger-Freundlichkeit): erste 2 Tage kein Hunger-Schaden.
	# Feature (v13.7, Nutzerwunsch "spürbar entspannter Einstieg"): Schonfrist
	# auf 4 Tage verdoppelt (mehr Zeit, die erste Versorgung aufzubauen), die
	# Schadensschwelle von "avg < 20" auf "avg < 12" gesenkt (Frettchen halten
	# spürbar länger durch, bevor überhaupt Gesundheit sinkt) und der
	# Schadensfaktor selbst von 0.1 auf 0.05 halbiert. Die Erholungsschwelle
	# wurde von "avg > 60" auf "avg > 45" gesenkt, damit sich Frettchen schon
	# bei mittelmässiger statt nur guter Versorgung wieder erholen.
	# Durst schwächt auch bei vollem Bauch (vorher glich Essen ihn ganz aus), aber nie bis zum Tod.
	if DayNight.day_count > 4 and avg >= 12.0 and float(needs["water"]) < THIRST_LIMIT * 0.5:
		if health > THIRST_MIN_HEALTH: health = maxf(THIRST_MIN_HEALTH, health - dt * THIRST_DAMAGE * mortality_mult)
	elif DayNight.day_count > 4:
		if avg < 12.0:
			health = maxf(0.0, health - dt * (12.0 - avg) * 0.025 * mortality_mult)
		elif avg > 45.0:
			health = minf(100.0, health + dt * (0.7 + regen_bonus))
	elif avg > 45.0:
		health = minf(100.0, health + dt * (0.7 + regen_bonus))

	if PopMgr.fest_tanz(colony_id) > 0.0:                      # auch nachts: Schlafen kann man nach dem Fest
		is_sleeping = false; sleep_anim_t = 0.0; _feiern(dt); return
	if not is_day:
		stop_playing()
		_update_sleep(dt, world)
		return
	is_sleeping = false
	sleep_anim_t = 0.0

	if assigned_building != null:
		var ab: BuildingEntity = assigned_building
		if not ab.is_under_construction:
			spec_days += DayNight.to_days(dt)
			# Feature (v11.8, Frettchen-Persönlichkeiten): "Naturtalent"
			# (TALENTED) überspringt die übliche 5-Tage-Wartezeit komplett
			# und wird an jedem neuen Arbeitsplatz sofort zum Experten.
			var spec_threshold: float = 0.0 if trait_id == "TALENTED" else EXPERT_DAYS
			if spec_days >= spec_threshold and specialization != ab.btype:
				specialization = ab.btype
			# Feature (v11.9, Legendäre Frettchen): eigener, präziserer
			# Zähler als spec_days - trackt Tage im SELBEN konkreten Gebäude
			# (ab.id, z.B. "SMELTER"), nicht nur derselben Gebäude-Kategorie
			# (ab.btype). Wird bei Job-Wechsel (anderes Gebäude) zurückgesetzt,
			# NICHT bei kurzer Abwesenheit (siehe "else"-Zweig unten) - eine
			# 50-Tage-Legendären-Karriere soll nicht durch eine einzelne
			# Umverteilung des Arbeiters zunichte gemacht werden.
			if ab.id != career_building_id:
				career_building_id = ab.id
				career_days = 0.0
			else:
				career_days += DayNight.to_days(dt)
			if not is_legendary and career_days >= LEGENDARY_THRESHOLD_DAYS:
				is_legendary = true
				legendary_title = "%s-Legende" % ab.name
				legendary_accessories = FerretAccessories.pick_random_set()
	else:
		spec_days = 0.0
	_update_work(dt, world)

## Nachts: zum zugewiesenen Haus laufen und dort schlafen, oder - falls kein
## Haus zugewiesen ist - einfach an der aktuellen Position liegen bleiben.
## v16.24: Wer kein Bett hat, kuschelt sich mit den anderen am Frettchenbaum zu einem Schlafhaufen zusammen
## (statt einzeln irgendwo zu liegen). Das tröstet: weniger Glücksverlust als allein auf dem Boden.
const PILE_COMFORT: float = 0.4
static var _pile_spots: Dictionary = {}     # colony_id -> Kachelmitte

func _pile_spot(world: Array) -> Vector2:
	if world.is_empty(): return pos
	var c: Vector2 = _pile_spots.get(colony_id, Vector2(-1, -1))
	var hall: Vector2i = ColonySys.get_hall_tile(colony_id)
	if hall.x < 0: return pos
	if c.x < 0.0 or not _walkable(world, c) or c.distance_to(Vector2(hall)) > 5.0:
		c = Vector2(-1, -1)
		for r in range(1, 4):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					var q := Vector2(float(hall.x + dx) + 0.5, float(hall.y + dy) + 0.5)
					if c.x < 0.0 and _walkable(world, q): c = q
		if c.x < 0.0: return pos
		_pile_spots[colony_id] = c
	var h: int = absi(hash(ferret_name))
	return c + Vector2(cos(float(h % 628) / 100.0), sin(float(h % 628) / 100.0)) * (0.12 + 0.05 * float(h % 7))

func _update_sleep(dt: float, world: Array = []) -> void:
	work_state = "SLEEPING"
	harvest_anim_t = 0.0
	work_anim_t = 0.0
	var target: Vector2 = pos
	if home != null:
		var hb: BuildingEntity = home
		target = Vector2(float(hb.tile_x) + 0.5, float(hb.tile_y) + 0.5)
	elif not is_sleeping:
		target = _pile_spot(world)
	if is_sleeping:
		sleep_anim_t += dt
		return
	if _move_toward(target, dt):
		is_sleeping = true
		sleep_anim_t = 0.0

## Bewegt pos einen Schritt Richtung target und hält target_pos synchron, da
## WorldRenderer3D daraus die Blickrichtung des Frettchens berechnet
## (fe.target_pos - fe.pos).
func _move_toward(target: Vector2, dt: float) -> bool:
	target_pos = target
	var diff: Vector2 = target - pos
	var step: float = get_effective_move_speed() * dt
	# v16.24: auch ankommen, wenn der nächste Schritt über das Ziel hinausginge. Vorher pendelten Frettchen
	# bei 3x Tempo und niedriger Bildrate endlos um ihr Ziel und die Kolonie stand still.
	if diff.length() < maxf(0.08, step):
		pos = target
		return true
	pos += diff.normalized() * step
	return false

static func _walkable(world: Array, p: Vector2) -> bool:
	var x: int = int(floor(p.x)); var y: int = int(floor(p.y))
	if x < 0 or y < 0 or x >= world.size() or y >= (world[x] as Array).size(): return false
	var t: Dictionary = (world[x] as Array)[y] as Dictionary
	return str(t.get("biome", "")) != "WATER" and t.get("building") == null and ExploreSys.is_revealed(x, y)

## Fest auf dem Platz (v16.45): Alle laufen zum Frettchenbaum und tanzen im Kreis darum. Arbeit und Ladung bleiben, wie sie sind.
const FEST_CLIPS: Array = ["Dance", "Jump_Joy", "Dance", "Pet"]
func _feiern(dt: float) -> void:
	stop_playing(); harvest_anim_t = 0.0; work_anim_t = 0.0
	var h: Vector2i = ColonySys.get_hall_tile(colony_id); var i: int = absi(hash(ferret_name + str(look_seed)))
	var w: float = float(i % 628) / 100.0; var mitte := Vector2(h) + Vector2(0.5, 0.5)
	if not _move_toward(mitte + Vector2(cos(w), sin(w)) * (1.02 + 0.09 * float(i % 5)), dt * 1.4): return
	target_pos = mitte
	var jetzt: float = Time.get_ticks_msec() / 1000.0
	if react_until < jetzt: react_clip = str(FEST_CLIPS[(int(jetzt / 1.6) + i) % FEST_CLIPS.size()]); react_until = jetzt + 1.6

func stop_playing() -> void:
	play_state = ""; dig_depth = 0.0

func _start_playing(world: Array) -> void:
	play_t = 0.0; play_center = pos
	var roll: float = randf()
	if roll < 0.5:
		play_state = "REST"; play_clip = RAST.keys()[randi() % RAST.size()]
	elif roll < 0.72:
		# Kreisbahn frei? (sonst flitzt es durch Häuser)
		for o in [Vector2(-0.9, 0.9), Vector2(-0.9, -0.9), Vector2(-1.8, 0.0)]:
			if not _walkable(world, pos + o): return
		play_state = "ZOOM"
	elif roll < 0.88:
		play_state = "HOP"
		react_clip = "Jump_Joy"; react_until = Time.get_ticks_msec() / 1000.0 + 1.6
	else:
		for i in 8:
			var a: float = randf() * TAU
			var e: Vector2 = pos + Vector2(cos(a), sin(a)) * randf_range(2.0, 4.0)
			if _walkable(world, e) and _walkable(world, pos): play_exit = e; play_state = "DIG"; break

func _play(dt: float) -> void:
	play_t += dt
	match play_state:
		"ZOOM":
			var a: float = play_t * 5.5
			var np: Vector2 = play_center + Vector2(cos(a) - 1.0, sin(a)) * 0.9
			target_pos = np + (np - pos).normalized() * 0.5   # Blick in Laufrichtung
			pos = np
			if play_t > 3.4: stop_playing()
		"REST":
			target_pos = pos
			if play_t > float(RAST.get(play_clip, 3.0)): stop_playing()
		"HOP":
			target_pos = pos
			if play_t > 1.6: stop_playing()
		"DIG":
			target_pos = pos
			if play_t < 0.6: dig_depth = play_t / 0.6
			elif play_t < 1.8: dig_depth = 1.0; pos = play_center.lerp(play_exit, (play_t - 0.6) / 1.2)
			elif play_t < 2.4: pos = play_exit; dig_depth = 1.0 - (play_t - 1.8) / 0.6
			else: pos = play_exit; stop_playing()
		_: stop_playing()

func _wander(dt: float, world: Array = []) -> void:
	if play_state != "":
		_play(dt); return
	play_in -= dt
	if play_in <= 0.0:
		play_in = randf_range(8.0, 22.0)
		if not world.is_empty() and float(needs["happiness"]) >= PLAY_HAPPY_MIN:
			_start_playing(world); return
	var diff: Vector2 = target_pos - pos
	if diff.length() < 0.15:
		var next: Vector2 = pos + Vector2(randf_range(-3.5, 3.5), randf_range(-3.5, 3.5))
		# nicht mehr ins Wasser oder in Häuser spazieren (außer man steht schon drin)
		if world.is_empty() or _walkable(world, next) or not _walkable(world, pos): target_pos = next
	else:
		pos += diff.normalized() * get_effective_move_speed() * dt

func _update_work(dt: float, world: Array) -> void:
	harvest_anim_t = 0.0
	if assigned_building == null:
		work_state = "IDLE"
		harvest_tile = Vector2i(-1, -1); aufgabe = ""; korb = 0
		work_anim_t = 0.0
		construction_site = null
		_wander(dt, world)
		return
	stop_playing()
	var ab: BuildingEntity = assigned_building
	if not ab.laeuft():
		work_anim_t = 0.0
		construction_site = null
		_wander(dt)
		return

	var building_pos: Vector2 = Vector2(float(ab.tile_x) + 0.5, float(ab.tile_y) + 0.5)

	if ab.btype == "BUILDER":
		_update_builder_work(dt, building_pos)
		return

	# Feature (v11.0): Frettchen in einem Lagerhaus ("Lagerarbeiter") holen
	# proaktiv Ressourcen aus nahen Produktionsgebäuden und liefern Material
	# an Baustellen - komplett eigene Logik, siehe _update_warehouse_work().
	if ab.btype == "STORAGE" and ab.storage_capacity > 0.0:
		_update_warehouse_work(dt, ab, building_pos)
		return

	# Feature (v11.0): ist das lokale Lager dieses Produktionsgebäudes voll
	# und trägt noch kein anderes zugewiesenes Frettchen gerade ab, wird
	# DIESES Frettchen zum Träger - es produziert in der Zeit nichts (siehe
	# BuildingEntity.get_active_worker_count()).
	if work_state == "HAUL_TO_WAREHOUSE" or work_state == "HAUL_RETURN":
		_update_haul_work(dt, ab, building_pos)
		return
	if work_state == "WORKING" and ab.local_storage_capacity > 0.0 \
			and ab.is_local_storage_full() and not ab.has_hauler():
		var haul_res: String = "" if ab.local_storage.is_empty() else str(ab.local_storage.keys()[0])
		var wh: BuildingEntity = _find_nearest_storage_building(building_pos, haul_res, ab)
		if wh != null:
			haul_target = wh
			_pickup_from_building(ab, wh.storage_filter)
			work_state = "HAUL_TO_WAREHOUSE"
			_update_haul_work(dt, ab, building_pos)
			return

	if FieldWork.hat(ab):
		_update_draussen(dt, ab, building_pos, world)
		return
	aufgabe = ""; korb = 0

	var is_node_collector: bool = (ab.btype == "COLLECTOR"
		and ab.collects_resource in NODE_RESOURCE_TYPES)

	if not is_node_collector:
		# Einfacher Fall (Werkstätten, Bauernhöfe, Brunnen, ...): das
		# Frettchen geht ins/zum Gebäude und bleibt dort "drinnen" stehen,
		# während die eigentliche Produktion über den Gebäude-Timer läuft.
		if work_state != "WORKING" and work_state != "TO_BUILDING":
			work_state = "TO_BUILDING"
		if _move_toward(building_pos, dt):
			work_state = "WORKING"
			work_anim_t += dt
		else:
			work_anim_t = 0.0
		return

	# Sammel-Gebäude mit physischen Ressourcen-Quellen im Terrain: zwischen
	# Gebäude und Quelle hin- und herpendeln.
	match work_state:
		"TO_NODE":
			var target: Vector2 = Vector2(float(harvest_tile.x) + 0.5, float(harvest_tile.y) + 0.5)
			if _node_still_valid(world):
				if _move_toward(target, dt):
					work_state = "HARVESTING"
					work_timer = 0.0
			else:
				work_state = "WORKING"
		"HARVESTING":
			work_timer += dt
			harvest_anim_t = work_timer
			if work_timer >= HARVEST_DURATION:
				_finish_harvest(world)
				work_state = "RETURN"
		"RETURN":
			if _move_toward(building_pos, dt):
				work_state = "WORKING"
		_:
			_such_in -= dt                                    # v16.52: ohne Quelle nur alle 0,6 s neu suchen, nicht in jedem Bild
			var node_tile: Vector2i = _find_harvestable_node(world, ab) if _such_in <= 0.0 else Vector2i(-1, -1)
			if _such_in <= 0.0: _such_in = 0.0 if node_tile.x >= 0 else randf_range(0.5, 0.8)
			if node_tile.x >= 0:
				harvest_tile = node_tile
				work_state = "TO_NODE"
			else:
				# Keine erntbare Quelle in der Nähe (alle gerade erschöpft) -
				# am Gebäude warten, bis wieder eine verfügbar ist.
				work_state = "WORKING"
				_move_toward(building_pos, dt)

## v16.34: Feld, Wald und Jagd. Das Frettchen läuft zur Quelle, arbeitet dort und erst dann ändert sich etwas (siehe FieldWork.gd).
func _update_draussen(dt: float, ab: BuildingEntity, building_pos: Vector2, world: Array) -> void:
	match work_state:
		"TO_NODE", "HARVESTING":
			if not FieldWork.AUFGABEN.has(aufgabe) or not FieldWork.gueltig(aufgabe, harvest_tile, world):
				work_state = "RETURN" if korb > 0 else "WORKING"; _such_in = 0.0
				return
			if work_state == "TO_NODE":
				if _move_toward(Vector2(harvest_tile) + Vector2(0.5, 0.5), dt):
					work_state = "HARVESTING"; work_timer = 0.0
				return
			work_timer += dt; harvest_anim_t = work_timer
			if work_timer < FieldWork.dauer(aufgabe, ab): return
			FieldWork.fertig(self, ab, world)
			if FieldWork.heim(self, ab): work_state = "RETURN"
			else: _naechste_aufgabe(ab, world)
		"RETURN":
			if _move_toward(building_pos, dt):
				work_state = "WORKING"; korb = 0; _such_in = 0.0
		_:
			_such_in -= dt
			if _such_in <= 0.0:
				_such_in = 0.6
				if _naechste_aufgabe(ab, world): return
			if work_state != "WORKING": work_state = "TO_BUILDING"
			if _move_toward(building_pos, dt): work_state = "WORKING"; work_anim_t += dt

func _naechste_aufgabe(ab: BuildingEntity, world: Array) -> bool:
	var neu: Array = FieldWork.suche(self, ab, world)
	if neu.is_empty():
		work_state = "RETURN" if korb > 0 else "WORKING"
		return false
	aufgabe = neu[0]; harvest_tile = neu[1]; work_state = "TO_NODE"
	return true

## Anteil der laufenden Ernte 0..1, -1 = erntet gerade kein Feld. Die Darstellung lässt so viele Halme verschwinden.
func schnitt() -> float:
	if work_state != "HARVESTING" or aufgabe != "ERNTEN" or assigned_building == null: return -1.0
	return clampf(work_timer / FieldWork.dauer(aufgabe, assigned_building), 0.0, 1.0)

## Feature (v10.13): Frettchen, die einem Bauhof (btype "BUILDER") zugewiesen
## sind, suchen sich eine aktive Baustelle im Umkreis und laufen dorthin,
## statt nur am Bauhof zu stehen. Die tatsächliche Fortschritts-Berechnung
## (abhängig davon, wie viele Frettchen GERADE an einer Baustelle stehen)
## passiert zentral in GameController._process_construction(), die dafür
## über alle Frettchen mit work_state == "BUILDING" iteriert.
##
## Feature (v11.0, Lagersystem): bevor überhaupt gebaut werden kann, muss das
## komplette Baumaterial an der Baustelle liegen (siehe BuildingEntity.
## is_fully_supplied()). Fehlt noch etwas, holt das Bau-Frettchen es zuerst
## vom nächsten Lagerhaus (FETCH_TO_WAREHOUSE/FETCH_TO_SITE), bevor es
## überhaupt in den eigentlichen "BUILDING"-Zustand wechselt.
func _update_builder_work(dt: float, yard_pos: Vector2) -> void:
	match work_state:
		"TO_SITE":
			if construction_site == null or not is_instance_valid(construction_site) or not (construction_site as BuildingEntity).is_under_construction:
				construction_site = null
				work_state = "WORKING"
				return
			var site: BuildingEntity = construction_site
			var target: Vector2 = Vector2(float(site.tile_x) + 0.5, float(site.tile_y) + 0.5)
			if site.is_fully_supplied():
				if _move_toward(target, dt):
					work_state = "BUILDING"
					work_anim_t = 0.0
			else:
				_try_start_material_fetch(dt, site, target)
		"FETCH_TO_WAREHOUSE":
			if haul_target == null or not is_instance_valid(haul_target) or construction_site == null or not is_instance_valid(construction_site):
				haul_target = null; work_state = "TO_SITE"; return
			var wh: BuildingEntity = haul_target
			if _move_toward(Vector2(float(wh.tile_x) + 0.5, float(wh.tile_y) + 0.5), dt):
				_pickup_resource_for_site(wh, construction_site)
				work_state = "FETCH_TO_SITE"
		"FETCH_TO_SITE":
			if construction_site == null or not is_instance_valid(construction_site):
				_deposit_inventory_to_resourcesys()
				work_state = "WORKING"; return
			var site3: BuildingEntity = construction_site
			if _move_toward(Vector2(float(site3.tile_x) + 0.5, float(site3.tile_y) + 0.5), dt):
				_deliver_inventory_to_site(site3)
				work_state = "TO_SITE"
		"BUILDING":
			if construction_site == null or not is_instance_valid(construction_site) or not (construction_site as BuildingEntity).is_under_construction or not (construction_site as BuildingEntity).is_fully_supplied():      # auch wenn derselbe Ausbau abgebrochen und neu begonnen wurde
				construction_site = null
				work_state = "WORKING"
			else:
				work_anim_t += dt
		_:
			construction_site = null
			var site2: BuildingEntity = _find_construction_site(yard_pos)
			if site2 != null:
				construction_site = site2
				work_state = "TO_SITE"
			else:
				# Kein aktives Bauprojekt - am Bauhof warten
				work_state = "WORKING"
				_move_toward(yard_pos, dt)

## Sucht eine zufällige, aktuell im Bau befindliche Baustelle im Umkreis von
## BUILDER_SEARCH_RANGE Tiles um den Bauhof.
func _find_construction_site(yard_pos: Vector2) -> BuildingEntity:
	var candidates: Array = []; var baum: BuildingEntity = null
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if not be.is_under_construction: continue
		if be.colony_id != colony_id: continue
		var d: float = yard_pos.distance_to(Vector2(float(be.tile_x), float(be.tile_y)))
		if be.btype == "TOWN_HALL": baum = be
		elif d <= BUILDER_SEARCH_RANGE and _kommt_voran(be): candidates.append(be)
	if baum != null and (candidates.is_empty() or randi() % 4 == 0) and _kommt_voran(baum): return baum      # jeder vierte Gang gehört dem Baum
	if candidates.is_empty(): return null
	return candidates[randi() % candidates.size()]

## Kann hier gerade jemand etwas tun: bauen oder Material holen, das da ist?
static func _kommt_voran(site: BuildingEntity) -> bool:
	return site.is_fully_supplied() or _pick_missing_resource(site) != ""

## So viel darf für diese Baustelle aus dem Lager. Für den Baum bleibt immer ein Grundstock übrig, sonst stünde der Alltag still.
static func _verfuegbar(site: BuildingEntity, res: String) -> float:
	var da: float = float(ResourceSys.resources.get(res, 0.0))
	if site.btype != "TOWN_HALL": return da
	# v16.52: von Barren, Stahl und Maschinen bleibt nur wenig zurück. Vorher blieben immer 90 Barren liegen, und der Baum bekam nie welche.
	# v16.54: Solange andere Baustellen offen sind, nehmen die sich ohnehin alles. Dann bekäme der Baum tagelang nichts, wenn eine Ware
	# immer knapp ist. Er darf deshalb tiefer ins Lager greifen, ihm gehört ja nur jeder vierte Gang.
	return maxf(0.0, da - baum_grundstock(res) * (0.25 if _andere_baustelle(site) else 1.0))

static func _andere_baustelle(baum: BuildingEntity) -> bool:
	for s: BuildingEntity in BuildingSys.get_construction_sites():
		if s != baum and s.colony_id == baum.colony_id: return true
	return false

## So viel lässt der Baum im Lager: genug für einen Ausbau in dieser Epoche. Sonst reichte es neben der goldenen Krone nie für die
## Maschinenfabrik, und ohne Maschinen wird die Krone nicht fertig.
static func baum_grundstock(res: String) -> float:
	if res in ["IRON_BARS", "STEEL", "MACHINES"]: return 6.0
	var ep: int = TechTreeSys.get_epoch(); var k: Dictionary = (BuildingData.AUSBAU.get(ep, {}) as Dictionary).get("costs", {})
	return maxf(30.0 * ep, float(k.get(res, 0.0)))

## Feature (v11.0): entscheidet, ob ein Bau-Frettchen jetzt los soll, um
## fehlendes Material vom nächsten Lagerhaus zu holen, oder ob es lieber an
## der Baustelle wartet (kein Lagerhaus vorhanden, oder die fehlende
## Ressource ist nirgends im Lagernetzwerk verfügbar - sinnloses Hin- und
## Herlaufen wäre sonst die Folge).
func _try_start_material_fetch(dt: float, site: BuildingEntity, site_target: Vector2) -> void:
	var res: String = _pick_missing_resource(site)
	if res == "":                                           # nichts zu holen: neu umsehen, vielleicht geht es woanders weiter
		construction_site = null; work_state = "WORKING"
		return
	var wh: BuildingEntity = _find_nearest_storage_building(site_target, res, site)
	if wh == null:
		_move_toward(site_target, dt)
		return
	haul_target = wh
	work_state = "FETCH_TO_WAREHOUSE"

## Erstes Material, das noch fehlt und im Lager liegt (Reihenfolge der costs-Keys).
static func _pick_missing_resource(site: BuildingEntity) -> String:
	for res in site.costs:
		if site.get_missing_amount(str(res)) > 0.01 and _verfuegbar(site, str(res)) > 0.01:
			return str(res)
	return ""

@warning_ignore("unused_parameter")
func _pickup_resource_for_site(wh: BuildingEntity, site: BuildingEntity) -> void:
	var res: String = _pick_missing_resource(site)
	if res == "": return
	var need: float = site.get_missing_amount(res)
	var avail: float = _verfuegbar(site, res)
	var take: float = minf(get_carry_capacity(), minf(need, avail))
	if take > 0.0:
		ResourceSys.remove(res, take)
		carry_inventory[res] = float(carry_inventory.get(res, 0.0)) + take

func _deliver_inventory_to_site(site: BuildingEntity) -> void:
	for res in carry_inventory.keys().duplicate():
		site.deliver_resource(str(res), float(carry_inventory[res]))
	carry_inventory.clear()

func _deposit_inventory_to_resourcesys() -> void:
	for res in carry_inventory.keys().duplicate():
		ResourceSys.add(str(res), float(carry_inventory[res]))
	carry_inventory.clear()

## Nimmt bis zu CARRY_CAPACITY aus dem lokalen Lager eines Gebäudes auf
## (genutzt sowohl vom selbst-abtragenden Produktions-Arbeiter als auch vom
## Lagerarbeiter, der fremde Gebäude abklappert). Optionaler filter_res
## (v11.1, Lagerhaus-Spezialisierung): ist er gesetzt, wird NUR diese eine
## Ressource aufgenommen - relevant, wenn das Zieleagerhaus auf einen
## bestimmten Rohstoff spezialisiert ist und andere im lokalen Lager liegende
## Resten nicht mitgenommen werden sollen.
func _pickup_from_building(src: BuildingEntity, filter_res: String = "") -> void:
	var amt_taken: float = 0.0
	for res in src.local_storage.keys().duplicate():
		if amt_taken >= get_carry_capacity(): break
		if filter_res != "" and str(res) != filter_res: continue
		var avail: float = float(src.local_storage[res])
		var take: float = minf(avail, get_carry_capacity() - amt_taken)
		if take > 0.0:
			carry_inventory[res] = float(carry_inventory.get(res, 0.0)) + take
			src.local_storage[res] = avail - take
			if float(src.local_storage[res]) <= 0.001:
				src.local_storage.erase(res)
			amt_taken += take

## Feature (v11.1, Logistik-Feinschliff): "res" optional - wird ein
## Ressourcentyp angegeben, werden Lagerhäuser mit einer Spezialisierung auf
## eine ANDERE Ressource (storage_filter) übersprungen (siehe
## BuildingEntity.accepts_resource()). Ohne Angabe (res == "") zählt nur die
## Distanz, wie bisher.
## Feature (v11.11, Distrikt-System): "from_building" optional - wird es
## angegeben, werden nur Lagerhäuser im SELBEN Bezirk ODER einem per
## Bezirkstor verbundenen Bezirk berücksichtigt (siehe DistrictSys.are_linked()).
## Ohne Angabe (from_building == null) gilt weiterhin nur die Distanz, wie bisher
## (z.B. für Aufrufstellen, die keinen sinnvollen "Herkunfts-Bezirk" haben).
func _find_nearest_storage_building(from_pos: Vector2, res: String = "", from_building: BuildingEntity = null) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d: float = INF
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.btype != "STORAGE" or not be.laeuft() or be.storage_capacity <= 0.0: continue
		if be.colony_id != colony_id: continue
		if res != "" and not be.accepts_resource(res): continue
		if from_building != null and not DistrictSys.are_linked(from_building.district_id, be.district_id): continue
		var d: float = from_pos.distance_to(Vector2(float(be.tile_x), float(be.tile_y)))
		if d < best_d:
			best_d = d; best = be
	return best

## Feature (v11.0): ein Produktions-Arbeiter, dessen Gebäude-Lager voll ist,
## trägt es selbst zum nächsten Lagerhaus - währenddessen produziert er
## nichts (siehe BuildingEntity.get_active_worker_count()).
@warning_ignore("unused_parameter")
func _update_haul_work(dt: float, ab: BuildingEntity, building_pos: Vector2) -> void:
	if haul_target == null or not is_instance_valid(haul_target):
		carry_inventory.clear(); haul_target = null; work_state = "WORKING"; return
	work_anim_t += dt
	var wh: BuildingEntity = haul_target
	match work_state:
		"HAUL_TO_WAREHOUSE":
			if _move_toward(Vector2(float(wh.tile_x) + 0.5, float(wh.tile_y) + 0.5), dt):
				_deposit_inventory_to_resourcesys()
				work_state = "HAUL_RETURN"
		"HAUL_RETURN":
			if _move_toward(building_pos, dt):
				haul_target = null
				work_state = "WORKING"

## Feature (v11.0): Frettchen, die einem Lagerhaus zugewiesen sind
## ("Lagerarbeiter"). Zwei Aufgaben, geprüft in dieser Reihenfolge:
##  1) liegt eine Baustelle mit fehlendem, im Lagernetzwerk verfügbarem
##     Material in Reichweite - Material direkt vom Lager zur Baustelle tragen
##  2) sonst: nahes Produktionsgebäude mit gefülltem lokalem Lager abklappern
##     und dessen Bestand ins Lagerhaus bringen
func _update_warehouse_work(dt: float, wh: BuildingEntity, wh_pos: Vector2) -> void:
	match work_state:
		"WH_TO_SOURCE":
			if haul_target == null or not is_instance_valid(haul_target) \
					or (haul_target as BuildingEntity).get_local_storage_total() <= 0.0:
				haul_target = null; work_state = "WORKING"; return
			var src: BuildingEntity = haul_target
			work_anim_t += dt
			if _move_toward(Vector2(float(src.tile_x) + 0.5, float(src.tile_y) + 0.5), dt):
				_pickup_from_building(src, wh.storage_filter)
				work_state = "WH_TO_WAREHOUSE"
		"WH_TO_WAREHOUSE":
			work_anim_t += dt
			if _move_toward(wh_pos, dt):
				_deposit_inventory_to_resourcesys()
				haul_target = null
				work_state = "WORKING"
		"WH_TO_SITE":
			if haul_target == null or not is_instance_valid(haul_target) \
					or not (haul_target as BuildingEntity).is_under_construction:
				_deposit_inventory_to_resourcesys()
				haul_target = null; work_state = "WORKING"; return
			var site: BuildingEntity = haul_target
			work_anim_t += dt
			if _move_toward(Vector2(float(site.tile_x) + 0.5, float(site.tile_y) + 0.5), dt):
				_deliver_inventory_to_site(site)
				haul_target = null
				work_state = "WORKING"
		_:
			work_anim_t = 0.0
			_move_toward(wh_pos, dt)
			if not carry_inventory.is_empty(): return
			var site_needs: BuildingEntity = _find_site_needing_materials(wh_pos, wh)
			if site_needs != null:
				var res: String = _pick_missing_resource(site_needs)
				# Feature (v11.1): ein spezialisiertes Lagerhaus liefert nur
				# noch die Ressource, auf die es spezialisiert ist.
				if res != "" and wh.accepts_resource(res):
					var need: float = site_needs.get_missing_amount(res)
					var avail: float = _verfuegbar(site_needs, res)
					var take: float = minf(get_carry_capacity(), minf(need, avail))
					if take > 0.0:
						ResourceSys.remove(res, take)
						carry_inventory[res] = take
						haul_target = site_needs
						work_state = "WH_TO_SITE"
						return
			var src2: BuildingEntity = _find_building_to_collect(wh_pos, wh)
			if src2 != null:
				haul_target = src2
				work_state = "WH_TO_SOURCE"

## Feature (v11.11, Distrikt-System): "wh" (das Lagerhaus, dem dieser
## Lagerarbeiter zugeordnet ist) liefert jetzt NUR NOCH an Baustellen im
## selben oder einem per Bezirkstor verbundenen Bezirk - "Lagerarbeiter holen
## nur innerhalb ihres Bezirks ab" (Nutzeranfrage), analog zu Timberborns
## getrennten Lager-Netzwerken pro Distrikt.
func _find_site_needing_materials(from_pos: Vector2, wh: BuildingEntity) -> BuildingEntity:
	var baum_zuerst: bool = randi() % 4 == 0               # jeder vierte Gang gehört dem Baum
	var best: BuildingEntity = null
	var best_d: float = INF
	for b in BuildingSys.get_construction_sites():
		var be: BuildingEntity = b
		if be.is_fully_supplied() or not _kommt_voran(be): continue
		if not DistrictSys.are_linked(wh.district_id, be.district_id): continue
		var d: float = from_pos.distance_to(Vector2(float(be.tile_x), float(be.tile_y)))
		if be.btype == "TOWN_HALL": d += -1000.0 if baum_zuerst else 1000.0                # sonst erst die anderen Baustellen
		elif d > get_warehouse_search_range(): continue
		if d < best_d: best_d = d; best = be
	return best

## Feature (v11.1, Logistik-Feinschliff): ist das Lagerhaus "wh" auf eine
## Ressource spezialisiert, werden Produktionsgebäude übersprungen, deren
## lokales Lager NICHTS von dieser Ressource enthält - sonst würde der
## Lagerarbeiter dort sinnlos ankommen und nichts mitnehmen können.
## Feature (v11.11, Distrikt-System): zusätzlich auf denselben/verbundenen
## Bezirk eingeschränkt (siehe _find_site_needing_materials() oben).
func _find_building_to_collect(from_pos: Vector2, wh: BuildingEntity) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d: float = INF
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.is_under_construction or be.local_storage_capacity <= 0.0: continue
		if be.get_local_storage_total() <= 0.5: continue
		if wh.storage_filter != "" and not be.local_storage.has(wh.storage_filter): continue
		if not DistrictSys.are_linked(wh.district_id, be.district_id): continue
		var d: float = from_pos.distance_to(Vector2(float(be.tile_x), float(be.tile_y)))
		if d > get_warehouse_search_range(): continue
		for r in be.local_storage:                                       # v16.52: zuerst holen, was im Lager knapp ist
			if float(be.local_storage[r]) >= 5.0 and float(ResourceSys.resources.get(r, 0.0)) < 25.0 * TechTreeSys.get_epoch(): d -= 1000.0; break
		if d < best_d: best_d = d; best = be
	return best

func _node_still_valid(world: Array) -> bool:
	var nd: Dictionary = _get_node_dict(world, harvest_tile)
	if nd.is_empty(): return false
	if bool(nd.get("depleted", false)): return false
	return float(nd.get("amount", 0.0)) > 0.5

func _get_node_dict(world: Array, t: Vector2i) -> Dictionary:
	if t.x < 0 or t.x >= world.size(): return {}
	var col: Array = world[t.x]
	if t.y < 0 or t.y >= col.size(): return {}
	var tile: Dictionary = col[t.y]
	var nd = tile.get("resource_node")
	if nd == null or not (nd is Dictionary): return {}
	return nd

## Sucht eine zufällige, aktuell erntbare Resource-Node desselben Typs wie
## `ab.collects_resource` im Sammelradius des Gebäudes.
func _find_harvestable_node(world: Array, ab: BuildingEntity) -> Vector2i:
	var candidates: Array = []
	var r: int = ab.collection_radius
	var bx: int = ab.tile_x
	var by: int = ab.tile_y
	var ww: int = world.size()
	for dx in range(-r, r + 1):
		var tx: int = bx + dx
		if tx < 0 or tx >= ww: continue
		var col: Array = world[tx]
		var hh: int = col.size()
		for dy in range(-r, r + 1):
			var ty: int = by + dy
			if ty < 0 or ty >= hh: continue
			var nd: Dictionary = _get_node_dict(world, Vector2i(tx, ty))
			if nd.is_empty(): continue
			if str(nd.get("type", "")) != ab.collects_resource: continue
			if bool(nd.get("depleted", false)): continue
			if float(nd.get("amount", 0.0)) <= 1.0: continue
			candidates.append(Vector2i(tx, ty))
	if candidates.is_empty(): return Vector2i(-1, -1)
	return candidates[randi() % candidates.size()]

## Baut die geerntete Quelle ab; wird sie leer, gilt sie als "depleted" und
## braucht danach Zeit zum Regenerieren (siehe WorldGenerator.tick_resource_nodes).
func _finish_harvest(world: Array) -> void:
	var nd: Dictionary = _get_node_dict(world, harvest_tile)
	if nd.is_empty(): return
	var amt: float = float(nd.get("amount", 0.0)) - HARVEST_AMOUNT
	if amt <= 0.0:
		nd["amount"] = 0.0
		nd["depleted"] = true
		nd["regen_timer"] = 0.0
	else:
		nd["amount"] = amt

func get_happiness() -> float:
	return float(needs["happiness"])

func serialize() -> Dictionary:
	return {
		"name": ferret_name, "health": health,
		"needs": needs.duplicate(), "age_days": age_days, "day_unit": 180,
		"specialization": specialization, "spec_days": spec_days,
		"pos_x": pos.x, "pos_y": pos.y,
		"trait_id": trait_id, "look_seed": look_seed,
		"colony_id": colony_id,
		# Feature (v11.9, Legendäre Frettchen):
		"career_building_id": career_building_id, "career_days": career_days,
		"is_legendary": is_legendary, "legendary_title": legendary_title,
		"legendary_accessories": legendary_accessories.duplicate()
	}

static func deserialize(data: Dictionary) -> FerretEntity:
	var f := FerretEntity.new()
	f.ferret_name = str(data.get("name", "Unbekannt"))
	f.health = float(data.get("health", 100.0))
	var n = data.get("needs", {"food": 60.0, "water": 60.0, "happiness": 60.0})
	f.needs = (n as Dictionary).duplicate()
	f.age_days = float(data.get("age_days", 0.0))
	f.specialization = str(data.get("specialization", ""))
	f.spec_days = float(data.get("spec_days", 0.0))
	# Feature (v11.8, Frettchen-Persönlichkeiten): Abwärtskompatibilität -
	# alte Saves (vor diesem Feature) haben kein "trait_id" Feld. Fallback:
	# nachträglich zufällig einen Trait zuweisen, statt das Frettchen ohne
	# Persönlichkeit zu lassen.
	f.trait_id = str(data.get("trait_id", ""))
	f.look_seed = int(data.get("look_seed", hash(f.ferret_name + f.trait_id)))   # alte Saves: aus dem Namen
	f.colony_id = int(data.get("colony_id", 0))
	if f.trait_id == "" or not FerretTraits.TRAITS.has(f.trait_id):
		f.trait_id = FerretTraits.pick_random_trait_id()
	# Feature (v11.9, Legendäre Frettchen): fehlt bei alten Saves komplett -
	# Standardwerte (nicht legendär, leere Karriere) sind bereits die
	# deklarierten Feld-Defaults, .get() mit Fallback reicht hier aus.
	f.career_building_id = str(data.get("career_building_id", ""))
	f.career_days = float(data.get("career_days", 0.0))
	# Alte Stände (vor v16.20) zählten Alter und Erfahrung in 60-Sekunden-Tagen.
	if not data.has("day_unit"):
		f.age_days /= 3.0; f.spec_days /= 3.0; f.career_days /= 3.0
	f.is_legendary = bool(data.get("is_legendary", false))
	f.legendary_title = str(data.get("legendary_title", ""))
	f.legendary_accessories = (data.get("legendary_accessories", []) as Array).duplicate()
	# Pos: ältere Saves hatten Pixel-Koordinaten (~2880) – sicher auf Tile-Range clampen
	var raw_x: float = float(data.get("pos_x", 30.0))
	var raw_y: float = float(data.get("pos_y", 30.0))
	# Heuristik: Pixel-Koordinaten > 200 stammen aus altem Format
	if absf(raw_x) > 200.0 or absf(raw_y) > 200.0:
		raw_x = 30.0 + randf_range(-3.0, 3.0)
		raw_y = 30.0 + randf_range(-3.0, 3.0)
	f.pos = Vector2(raw_x, raw_y)
	f.target_pos = f.pos
	return f
