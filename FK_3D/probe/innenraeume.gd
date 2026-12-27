extends Probe
## Probierwelt zu "Begehbare Gebäude mit Minispielen" (v16.26)

func titel() -> String: return "Begehbare Gebäude"

func neues() -> Array: return [
	"Sägewerk, Kochhaus und Eisenmine kann man im Frettchen-Modus betreten. Man läuft einfach durch die Tür.",
	"Drinnen arbeiten die echten Arbeiter des Gebäudes.",
	"Sechs Minispiele am Arbeitsplatz: Bretter sägen, Eintopf rühren, Brot backen, Braten drehen, Schalen füllen, Erzader erlauschen.",
	"Eine gute Runde bringt etwa so viel wie 1 Minute Produktion. Verarbeitete Waren brauchen nur die Hälfte der Rohstoffe.",
	"Im Fenster dieser Gebäude gibt es den Knopf \"Hinlaufen und reingehen\".",
	"Die Säge ist viel leiser und klingt weicher.",
	"Pausemenü, Grafik: \"Türen ohne Durchblick (schneller)\" für schwache Rechner.",
]

func liste() -> Array: return [
	{"text": "Durch die Tür ins Sägewerk laufen und wieder hinaus, auch schräg hineinschauen. Kein Ruck, keine Streifen, läuft flüssig?", "wo": "saege", "frettchen": true},
	{"text": "Im Sägewerk mit [E] Bretter sägen. Macht es Spaß, ist es zu leicht oder zu schwer?", "wo": "saege", "frettchen": true},
	{"text": "Beim Sägen zuhören: Ist der Ton jetzt angenehm, aber noch zu hören?", "wo": "saege", "frettchen": true},
	{"text": "Im Kochhaus alle vier Spiele spielen: Eintopf, Brot, Braten, Schalen", "wo": "koch", "frettchen": true},
	{"text": "In der Eisenmine die Erzader nach Gehör finden. Hört man den Unterschied?", "wo": "mine", "frettchen": true},
	{"text": "Gefallen Größe, Licht und Einrichtung der drei Räume?", "wo": "koch", "frettchen": true},
	{"text": "Lohnt sich der Ertrag? Vorher und nachher auf die Vorräte schauen"},
	{"text": "Das Sägewerk zwischen den vier Häusern anklicken: Dort steht \"Kein Platz für eine Tür\"", "wo": "zu"},
	{"text": "Pausemenü, Grafik: \"Türen ohne Durchblick\" einschalten und noch einmal durch eine Tür laufen", "wo": "saege", "frettchen": true},
]

func welt() -> void:
	technik(3)
	for x in 3: baue("LARGE_STORAGE", -8 + x * 2, -8)
	vorrat({"WOOD": 120, "STONE": 40, "BERRIES": 100, "WHEAT": 60, "MEAT": 60, "FOOD": 30, "COOKED_MEAT": 20, "WATER": 40})
	baue("SAWMILL", 7, 4, "saege", 2)
	baue("COOKHOUSE", 0, 8, "koch", 2)
	baue("IRON_MINE", -7, 4, "mine", 2)
	baue("SAWMILL", 9, -6, "zu")
	for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: baue("HOUSE", 9 + s.x, -6 + s.y)
