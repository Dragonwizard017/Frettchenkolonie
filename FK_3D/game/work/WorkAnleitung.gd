class_name WorkAnleitung
extends RefCounted
## Anleitung zu jedem Minispiel (v16.41), gezeigt von ui/WorkLehrer.gd, vorgespielt von Vormacher.gd.
## x, y = in diese Richtungen wird bewegt, e = [E] wird gebraucht. n = nach so vielen Drücken ist die Vorführung vorbei, t = spätestens nach so viel Spielzeit.
## v = Zeigertempo der Vorführung, sprung = der Moment der Bewegung zählt, die Zeit hält davor an.
## s = Schritte: m bewegen, e drücken, s schauen. Der gerade passende leuchtet. Touch-Texte macht TouchControlsSettings.text().

const ALLE: Dictionary = {
	"PLANKS": {"x": true, "y": false, "e": false, "t": 7.0, "v": 9.0, "s": [
		["m", "Nach links und rechts bewegen: So schiebst du das Brett."],
		["s", "Die helle Kreidelinie muss immer genau auf das Sägeblatt treffen."]]},
	"STEW": {"x": true, "y": true, "e": true, "n": 2, "v": 16.0, "s": [
		["m", "Nach unten zu den Schalen: Wähle die Zutat, die hüpft."],
		["e", "[E] drücken: Die Zutat fliegt in den Topf."],
		["s", "Dann nach oben in den Topf und im Kreis rühren, sonst brennt es an."]]},
	"BREAD": {"x": true, "y": false, "e": true, "n": 4, "t": 22.0, "s": [
		["s", "Der Ring zieht sich zusammen. Warte, bis er den Teig berührt."],
		["e", "[E] drücken: genau in diesem Moment. Im Ofen genauso, sobald ein Laib goldbraun ist."],
		["m", "Im Ofen nach links und rechts: So wählst du den Laib."]]},
	"COOKED_MEAT": {"x": true, "y": false, "e": false, "t": 7.0, "v": 9.0, "s": [
		["m", "Nach rechts bewegen: Der Spieß dreht sich. Je weiter rechts, desto schneller."],
		["s", "Dreh gleichmäßig. Wird er zu schnell, geh wieder etwas zur Mitte."]]},
	"FOOD": {"x": true, "y": false, "e": true, "n": 3, "s": [
		["s", "Schau, welche Frucht kommt und welche Schale sie noch braucht."],
		["m", "Nach links und rechts: Wähle diese Schale."],
		["e", "[E] drücken: Die Frucht fällt hinein."]]},
	"IRON": {"x": true, "y": true, "e": true, "n": 4, "s": [
		["m", "In alle Richtungen bewegen: Such dir einen Stein aus."],
		["e", "[E] drücken: Klopf ihn an und hör hin."],
		["s", "Heller Klang heißt: Das Erz ist nah. Klopf dort weiter, bis du es findest."]]},
	"WOOD": {"x": true, "y": false, "e": true, "n": 3, "s": [
		["m", "Nach links und rechts bewegen: Der Klotz dreht sich."],
		["s", "Der dicke dunkle Riss muss genau zwischen den goldenen Kerben liegen. Dann leuchten sie."],
		["e", "[E] drücken: Die Axt schlägt zu."]]},
	"STONE": {"x": true, "y": false, "e": true, "n": 4, "s": [
		["m", "Nach links und rechts: Wähle den Keil, der am höchsten heraussteht."],
		["s", "Der Ring wird größer und kleiner. Warte, bis er klein und golden ist."],
		["e", "[E] drücken: Der Hammer trifft mit voller Kraft."]]},
	"BERRIES": {"x": true, "y": false, "e": false, "t": 7.0, "v": 16.0, "s": [
		["m", "Nach links und rechts bewegen: Der Korb fährt mit."],
		["s", "Fang die reifen Beeren. Die grünen lässt du vorbeifallen."]]},
	"WATER": {"x": false, "y": true, "e": false, "t": 7.0, "v": 30.0, "s": [
		["m", "Nach oben bewegen: Du kurbelst schneller. Nach unten: langsamer."],
		["s", "Kommt ein roter Knoten an die Winde, geh kurz herunter. Sonst schwappt der Eimer über."]]},
	"TOOLS": {"x": true, "y": false, "e": true, "n": 3, "s": [
		["m", "Nach links und rechts: Halte den Hammer über die Stelle, die hell glüht."],
		["e", "[E] drücken: Schlag zu, bevor sie dunkel wird."]]},
	"SCIENCE": {"x": true, "y": false, "e": true, "n": 3, "t": 20.0, "s": [
		["s", "Zuerst nur zuschauen: Die Kolben leuchten nacheinander auf. Merk dir die Reihenfolge."],
		["m", "Danach nach links und rechts: Wähle den Kolben, der dran ist."],
		["e", "[E] drücken: Er wird hineingegossen."]]},
	"BUILD": {"x": true, "y": false, "e": true, "n": 2, "s": [
		["m", "Nach links und rechts: Fahr den Kran über die Lücke."],
		["s", "Der Balken pendelt nach. Warte, bis er ruhig hängt."],
		["e", "[E] drücken: Der Balken wird abgelassen."]]},
	"WHEAT": {"x": true, "y": false, "e": true, "n": 2, "t": 16.0, "nach": 1.8, "s": [
		["s", "Schau auf das Band im Wind. Warte, bis es waagrecht weht."],
		["e", "[E] drücken: Das Korn fliegt hoch, der Wind trägt die Spreu weg."],
		["m", "Sofort nach links oder rechts: Halte die Wanne unter das fallende Korn."]]},
	"MEAT": {"x": true, "y": true, "e": true, "n": 2, "t": 16.0, "s": [
		["m", "In alle Richtungen bewegen: So zielst du. Halte dorthin, wo die Scheibe vorbeischwingt."],
		["s", "Halt still, bis der Ring klein wird. Der Pfeil braucht kurz, ziele also etwas voraus."],
		["e", "[E] drücken: Der Pfeil fliegt los."]]},
	"PUMP": {"x": false, "y": true, "e": false, "t": 6.0, "v": 16.0, "s": [
		["m", "Ganz nach unten, dann ganz nach oben, immer im Wechsel."],
		["s", "Mach volle Züge in ruhigem Takt. Halbe Züge bringen kaum Wasser."]]},
	"PACK": {"x": true, "y": false, "e": true, "n": 4, "s": [
		["s", "Rechts siehst du, welche Ware als Nächstes kommt."],
		["m", "Nach links und rechts: Wähle, wo sie in der Kiste stehen soll."],
		["e", "[E] drücken: Sie fällt hinunter. Lass möglichst keine Lücken."]]},
	"DANCE": {"x": true, "y": false, "e": false, "sprung": true, "n": 4, "t": 12.0, "s": [
		["s", "Eine Note fällt auf eine Platte. Warte, bis sie fast unten ist."],
		["m", "Genau wenn sie landet: hinüber auf diese Platte hüpfen. Nicht schon vorher."]]},
	"BATH": {"x": true, "y": false, "e": false, "t": 8.0, "v": 6.0, "s": [
		["m", "Nach rechts wird das Wasser wärmer, nach links kälter."],
		["s", "Halte die rote Säule im grünen Feld. Das Feld wandert, geh also mit."]]},
	"STAMP": {"x": true, "y": false, "e": true, "n": 3, "s": [
		["s", "Schau auf das Zeichen im Antrag. Fehlt das rote Siegel, muss er zurück."],
		["m", "Nach links und rechts: Wähle den Stempel mit demselben Zeichen, ohne Siegel das rote Kreuz."],
		["e", "[E] drücken: Stempel drauf."]]},
	"BEETE": {"x": true, "y": true, "e": true, "n": 3, "t": 18.0, "s": [
		["m", "Zu einem Beet bewegen: Es wird gegossen, bis der Ring grün ist."],
		["s", "Gut gegossene Pflanzen wachsen, bis die Beeren reif sind."],
		["e", "[E] drücken: Unkraut ausreißen oder reife Beeren pflücken."]]},
	"SCOUT": {"x": true, "y": true, "e": false, "t": 10.0, "s": [
		["s", "Irgendwo in der Landschaft blinkt es."],
		["m", "In alle Richtungen bewegen: Richte das Fernrohr dorthin und halt dann kurz still."]]},
	"COAL": {"x": true, "y": false, "e": true, "n": 4, "s": [
		["m", "Nach links und rechts: Fahr die Rutsche ein kleines Stück vor das leere Fach."],
		["e", "[E] drücken: Die Kohle fällt, und die Lore rollt genau darunter."],
		["s", "Jedes Fach soll voll werden, bevor die Lore weg ist."]]},
	"IRON_BARS": {"x": true, "y": false, "e": false, "t": 9.0, "v": 9.0, "s": [
		["m", "Nach rechts: Das Eisen fließt. Nach links: Es hört auf."],
		["s", "Fülle genau bis zum hellen Strich. Werde kurz davor langsamer, es läuft noch etwas nach."]]},
	"STEEL": {"x": true, "y": false, "e": true, "n": 5, "s": [
		["s", "Jede Flamme soll zwischen ihren zwei Marken stehen. Such die, die zu niedrig ist."],
		["m", "Nach links und rechts: Wähle diese Kammer."],
		["e", "[E] drücken: Ein Stoß Luft, und die Flamme wächst."]]},
	"MACHINES": {"x": true, "y": false, "e": true, "n": 2, "s": [
		["s", "Schau dir die Lücke neben dem letzten Rad an: Wie groß muss das nächste sein?"],
		["m", "Nach links und rechts: Wähle das Zahnrad, das genau hineinpasst."],
		["e", "[E] drücken: Es wird aufgesteckt."]]},
	"DYNAMITE": {"x": true, "y": true, "e": false, "t": 9.0, "v": 9.0, "s": [
		["m", "Nach links ins Fass: Der Löffel füllt sich."],
		["m", "Hochheben und ruhig nach rechts tragen, zur Hülse mit dem Ring. Dort absenken."],
		["s", "Nicht hetzen und nirgends anstoßen, sonst rieselt das Pulver herunter."]]},
	"HIDE": {"x": true, "y": false, "e": true, "n": 1, "t": 14.0, "s": [
		["s", "Merk dir, unter welchem Becher die Socke liegt, und folge ihm mit den Augen."],
		["m", "Sind alle Becher ruhig: nach links und rechts deinen Becher wählen."],
		["e", "[E] drücken: aufdecken."]]},
	"SEED": {"x": true, "y": false, "e": false, "t": 9.0, "v": 9.0, "s": [
		["m", "Nach links und rechts: Der Wind schiebt den Samen in diese Richtung."],
		["s", "Lenke ihn über den hellen Topf. Er schwebt nach, steuere also früh dagegen."]]},
	"CRADLE": {"x": false, "y": false, "e": true, "n": 4, "s": [
		["s", "Die Wiege schwingt hin und her. Warte, bis sie ganz links ist und umkehrt."],
		["e", "[E] drücken: Ein sanfter Schubs. Der Zeiger soll im grünen Bereich umkehren."]]},
	"SPOT": {"x": true, "y": true, "e": true, "n": 1, "t": 12.0, "v": 9.0, "s": [
		["m", "In alle Richtungen bewegen: Halte das Licht immer auf dem Star."],
		["s", "Ab und zu macht er ein Kunststück. Dann leuchtet ein Stern über ihm."],
		["e", "[E] drücken, solange der Stern leuchtet: Konfetti!"]]},
	"STARS": {"x": true, "y": true, "e": true, "n": 3, "s": [
		["s", "Die Karte rechts zeigt das Bild. Es geht am roten Punkt los, dann immer der Linie nach."],
		["m", "In alle Richtungen bewegen: Steuere den nächsten Stern an."],
		["e", "[E] drücken: Er wird verbunden."]]},
	"PLAN": {"x": true, "y": true, "e": true, "n": 4, "s": [
		["s", "Das Wasser soll vom Tank links bis zum Brunnen rechts fließen."],
		["m", "In alle Richtungen bewegen: Wähle ein Rohr, das falsch liegt."],
		["e", "[E] drücken: Es dreht sich ein Stück. So oft, bis es passt."]]},
	"SHUNT": {"x": false, "y": true, "e": false, "sprung": true, "n": 3, "t": 14.0, "nach": 2.4, "s": [
		["s", "Die Farbe des Wagens zeigt, in welchen Schuppen er gehört."],
		["m", "Nach oben und unten: Stell die Weiche auf dieses Gleis, bevor der Wagen dort ist."]]},
	"RINGS": {"x": true, "y": false, "e": true, "n": 3, "s": [
		["m", "Nach links und rechts: Ziele auf den hellen Pflock."],
		["s", "Der Kreis wandert vor und zurück. Warte, bis er genau auf dem Pflock liegt."],
		["e", "[E] drücken: Der Ring fliegt."]]},
	"CANDLE": {"x": true, "y": false, "e": true, "n": 1, "t": 9.0, "v": 6.0, "s": [
		["s", "Flackert eine Kerze, kommt dort gleich ein Windstoß."],
		["m", "Nach links und rechts: Halte schnell den Schirm vor diese Kerze."],
		["e", "[E] drücken: Eine erloschene Kerze wieder anzünden."]]},
	"POLISH": {"x": true, "y": true, "e": false, "t": 5.0, "v": 20.0, "s": [
		["m", "Zu einem Fleck bewegen und dort schnell hin und her reiben."],
		["s", "Ist er ganz weg, geht es zum nächsten."]]},
	"SLUICE": {"x": false, "y": true, "e": false, "t": 8.0, "v": 6.0, "s": [
		["m", "Nach oben: Das Tor geht auf, es kommt mehr Wasser. Nach unten: Es geht zu."],
		["s", "Rechts soll der Wasserspiegel zwischen den grünen Marken bleiben."]]},
}
