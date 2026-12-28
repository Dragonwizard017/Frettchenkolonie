extends Probe
## Probierwelt zu "Aufgeräumte Touch-Bedienung"

func titel() -> String: return "Aufgeräumte Touch-Bedienung"

func neues() -> Array: return [
	"Mit Touch-Knöpfen gibt es Tempo, Pause und Menüs nur noch einmal: rechts oben, dort jetzt größer. Das Bild ist dadurch viel freier.",
	"In der Kolonie-Ansicht reichen die Finger: Mit einem verschieben, mit zweien zoomen, tippen zum Anklicken. Das Pfeilkreuz ist dort weg.",
	"Wege, Gleise und Felder malt man mit einem Finger, ohne dass die Karte mitwandert.",
	"Als Frettchen kann man gleichzeitig laufen, umsehen und springen. Vorher ging nur ein Finger auf einmal.",
	"Behoben: Nach dem Antippen eines Gebäudes fehlten im Frettchen-Modus alle Knöpfe. Ein Tipp zählt außerdem nicht mehr doppelt.",
	"Freddys Aufträge sind jetzt auch mit Touch-Knöpfen zu sehen.",
]

func liste() -> Array: return [
	{"text": "Am Handy oder Tablet testen, falls es geht. Am PC: Pause, Einstellungen, Steuerung, \"Touch-Knöpfe anzeigen\" einschalten. Dort gehen die Knöpfe mit der Maus."},
	{"text": "Rechts unten sind nur noch wenige runde Knöpfe. Nichts verdeckt ein Menü, und kein Knopf ist doppelt da."},
	{"text": "Ein Gebäude antippen: Das Fenster links geht auf, und die runden Knöpfe bleiben da.", "wo": "haus"},
	{"text": "Nur mit Handy oder Tablet: mit einem Finger verschieben, mit zwei Fingern zoomen. Fühlt es sich natürlich an?"},
	{"text": "Im Baumenü \"Feld setzen\" wählen und mit einem Finger über die Wiese malen. Die Karte bleibt stehen. ✖ beendet das Malen."},
	{"text": "Auf \"Als Frettchen\" tippen: Links ist das Steuerkreuz, rechts E und Springen, oben ✖ und Pause. Mit dem Handy gleichzeitig laufen und springen.", "wo": "saege", "frettchen": true},
	{"text": "Ins Sägewerk gehen und das Minispiel spielen: Klappt es mit Wischen und E?", "wo": "saege", "frettchen": true},
	{"text": "Zum Schluss die Touch-Knöpfe wieder ausschalten: Rechts oben ist alles wieder in normaler Größe."},
]

func welt() -> void:
	technik(2, 3)
	baue("SAWMILL", 4, 3, "saege", 2)
	baue("HOUSE", -4, 3, "haus")
	baue("STORAGE", 4, -4); baue("FARMHOUSE", -4, -4, "", 1)
	vorrat({"WOOD": 120, "STONE": 60, "BERRIES": 150, "WATER": 200})
