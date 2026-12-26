## SeasonSystem.gd
extends Node

const SEASONS: Array = [
	{"name": "Frühling", "icon": "🌸", "days": 8},
	{"name": "Sommer",   "icon": "☀️", "days": 8},
	{"name": "Herbst",   "icon": "🍂", "days": 8},
	{"name": "Winter",   "icon": "❄️", "days": 8}
]

## Jahreszeiten wirken auf den ERTRAG, nicht auf die Uhr. Bis v16.19 bremste ein Faktor die gesamte
## Spielzeit (auch Hunger und Tageslänge) - dadurch hatte der Winter spielerisch keine Wirkung.
## Werte je Jahreszeit [Frühling, Sommer, Herbst, Winter]; nicht genannte Rohstoffe sind wetterfest.
const YIELD: Dictionary = {
	"BERRIES": [1.1, 1.3, 1.0, 0.45],
	"MEAT":    [1.0, 1.1, 1.1, 0.8],
	"WOOD":    [1.0, 1.1, 1.0, 0.8],
	"WATER":   [1.1, 0.95, 1.0, 0.8],
}
## Im Winter ruhen die Frettchen viel und essen weniger.
const WINTER_APPETITE: float = 0.7
const FIELD_GROWTH: Array = [1.2, 1.3, 0.8, 0.0]
## Gebäude mit Dach über dem Beet: unabhängig von der Jahreszeit.
const WEATHERPROOF: Array = ["GARDEN_ADV"]
const WINTER: int = 3
const WINTER_WARNING_DAYS: int = 2

var current_season: int = 0
var season_day: int = 0

func init() -> void:
	current_season = 0
	season_day = 0

func update(day: int) -> void:
	var old_season := current_season
	var total_days := 0
	for i in SEASONS.size():
		total_days += SEASONS[i]["days"]
	var day_in_year := day % total_days
	var acc := 0
	for i in SEASONS.size():
		acc += SEASONS[i]["days"]
		if day_in_year < acc:
			current_season = i
			season_day = day_in_year - (acc - SEASONS[i]["days"])
			break
	if old_season != current_season:
		GameState.season_changed.emit(get_season_name())
		GameState.notify("%s %s: %s" % [get_season_icon(), get_season_name(), SEASON_HINTS[current_season]])
	elif current_season == WINTER - 1 and days_left() == WINTER_WARNING_DAYS:
		GameState.notify("❄️ In %d Tagen kommt der Winter. Sind die Vorräte voll?" % WINTER_WARNING_DAYS, Color(0.45, 0.7, 0.9))

const SEASON_HINTS: Array = [
	"Alles wächst wieder. Zeit zum Säen!",
	"Beeren und Felder geben jetzt am meisten her.",
	"Letzte Ernte einfahren und Vorräte anlegen!",
	"Felder ruhen, Beeren sind knapp. Jetzt zählen deine Vorräte."
]

## Ertragsfaktor der aktuellen Jahreszeit für einen Rohstoff.
func yield_for(res: String, building_id: String = "") -> float:
	if building_id in WEATHERPROOF or not YIELD.has(res): return 1.0
	return float((YIELD[res] as Array)[current_season])

func year_days() -> int:
	var n: int = 0
	for s in SEASONS: n += int((s as Dictionary)["days"])
	return n

func appetite() -> float:
	return WINTER_APPETITE if current_season == WINTER else 1.0

func field_growth() -> float:
	return float(FIELD_GROWTH[current_season])

## Verbleibende Tage der aktuellen Jahreszeit (heute mitgezählt).
func days_left() -> int:
	return maxi(1, int(SEASONS[current_season]["days"]) - season_day)

func get_season_name() -> String:
	return SEASONS[current_season]["name"]

func get_season_icon() -> String:
	return SEASONS[current_season]["icon"]

func serialize() -> Dictionary:
	return {"current_season": current_season, "season_day": season_day}

func deserialize(data: Dictionary) -> void:
	current_season = data.get("current_season", 0)
	season_day = data.get("season_day", 0)

