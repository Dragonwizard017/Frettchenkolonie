extends Probe
## Probierwelt zu "Minispiele machen sich in Zeitlupe vor" und zum Kolonie-Knopf

func titel() -> String: return "Minispiele lernen in Zeitlupe"

func neues() -> Array: return [
	"Beim ersten Mal spielt sich jedes Minispiel selbst in Zeitlupe vor. Links unten siehst du, was deine Hand tun muss: Maus, Pfeiltasten und E.",
	"Vor jedem wichtigen Druck bleibt die Zeit kurz stehen, dann steht dort „Jetzt!“. Du darfst mitdrücken.",
	"Danach kommt „Jetzt du!“: In deiner ersten Runde zeigt das Bild deine eigenen Bewegungen.",
	"Mit [H] siehst du die Vorführung jederzeit noch einmal, oder du überspringst sie. Verbraucht wird dabei nichts.",
	"Im Pause-Menü unter „Hilfe & Tutorial“ lassen sich alle Vorführungen wieder einschalten.",
	"Fehler behoben: Die Testliste lag über der aufgeklappten Kolonie-Liste, deshalb ging dort kein Knopf. Außerdem gingen im Kolonien-Fenster manchmal Klicks verloren.",
	"Absturz behoben: Nach einem Minispiel draußen neben einem Haus konnte das Spiel abstürzen, sobald man von der Tür wegging.",
]

func liste() -> Array: return [
	{"text": "Rechts auf „Kolonie“ klicken: Die Testliste rückt zur Seite. „Kolonien“ öffnet das Fenster, und „Anzeigen“ bringt dich zur zweiten Kolonie."},
	{"text": "Als Frettchen ins Sägewerk und mit [E] anfangen: Das Spiel macht sich vor. Verstehst du ohne Lesen, was die Hand tut?", "wo": "saege"},
	{"text": "Im Holzfäller zusehen, bis „Jetzt!“ kommt, und dabei selbst [E] drücken: Es geht sofort weiter.", "wo": "holz"},
	{"text": "Im Steinbruch die Vorführung mit [H] überspringen. Noch einmal [H]: Sie beginnt von vorn.", "wo": "stein"},
	{"text": "In der Taverne: Ist zu sehen, wann genau man hüpfen muss?", "wo": "tanz"},
	{"text": "Im Kochhaus drei verschiedene Spiele ansehen. Ist die Zeitlupe angenehm, oder zu langsam oder zu schnell?", "wo": "kochen"},
	{"text": "Draußen am Baum anfangen: Die Vorführung kommt nur, wenn du sie dort noch nicht gesehen hast. [H] zeigt sie wieder.", "wo": "baum"},
	{"text": "Am Baum neben dem Holzfäller spielen, danach weit weglaufen und zurück, das drei- bis viermal: Das Spiel darf nicht abstürzen, und das Haus darf nicht flackern.", "wo": "baum", "frettchen": true},
	{"text": "Verdeckt die Tafel links unten irgendwo etwas Wichtiges? Dann bitte dazuschreiben, bei welchem Spiel."},
	{"text": "iPhone: Zeigt das Bild einen Finger statt der Maus, und klappt der neue Knopf „?“ oben rechts?"},
]

func welt() -> void:
	TutorialManager.reset_spiele()                                       # hier soll sich jedes Spiel wieder vormachen
	technik(5, 5)
	for p in [Vector2i(-6, 3), Vector2i(-7, 4)]: vorkommen("WOOD", p.x, p.y)
	orte["baum"] = mitte + Vector2i(-6, 3)
	baue("SAWMILL", -4, 0, "saege", 1); baue("LUMBERJACK", -7, 0, "holz", 1); baue("QUARRY", -8, -4, "stein", 1); baue("COOKHOUSE", 3, 0, "kochen", 1)
	baue("TAVERN", 6, -4, "tanz", 1); baue("WORKSHOP", 6, 3, "", 1); baue("COAL_MINE", 9, 0, "", 1); baue("RESEARCH_HUT", 2, -5, "", 1)
	for i in 3: baue("STORAGE", -4 + i * 3, 6)
	for i in 3: baue("HOUSE", -4 + i * 3, -8)
	var frei: bool = GameState.dev_unlimited_storage
	gc.call("dev_rail_test_line"); GameState.dev_unlimited_storage = frei
	ColonySys.set_active(0)                                              # die Testlinie gründet die zweite Kolonie und füllt das Lager übervoll
	for w in ResourceSys.resources: ResourceSys.resources[w] = 0.0
	vorrat({"BERRIES": 80, "WOOD": 120, "STONE": 60, "MEAT": 40, "WHEAT": 40, "IRON": 40, "WATER": 200})
