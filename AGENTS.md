# Arbeitsanleitung – FrettchenKolonie

Gilt für alle: Leander, Freddy und jede KI (Claude, Mistral, …). **Bei Widersprüchen zu Skills oder älteren Texten gilt diese Datei.** Antworte auf Deutsch.

FrettchenKolonie ist ein gemütliches 3D-Aufbauspiel in Godot 4.7 (GDScript).

## Die vier Regeln
1. **`FK_3D/` ist das Spiel.** Hier wird direkt bearbeitet. ZIPs baut GitHub.
2. **Nie direkt auf `main`.** Jede Aufgabe bekommt einen eigenen Branch und einen Pull Request.
3. **Es gibt kein Lock.** Mehrere dürfen gleichzeitig arbeiten. Die Datei `User` ist nur noch ein Hinweis.
4. **Jede Änderung am Spiel bringt eine Probierwelt mit** (siehe unten). Ohne sie schlägt die Prüfung fehl.

## Was liegt wo?
| Pfad | Inhalt |
|---|---|
| `FK_3D/` | das aktuelle Spiel |
| `FK_3D/probe/` | Probierwelten zu den aktuellen Änderungen, je eine Datei |
| `General` | Technik und Fallstricke. Passenden Abschnitt vor der Arbeit lesen |
| `Changes` | Archiv bis v16.19, nicht mehr ergänzen |
| Releases auf GitHub | fertige ZIPs und Änderungsliste ab v16.19 |
| `tools/` | Tests und Bauskripte, siehe `tools/README.md` |
| `FrettchenKolonie_Godot4_v10_6_water_drought.zip` | Referenzstand, nie ändern oder löschen |
| `FrettchenKolonie_performance.html` | alte Browser-Version, nicht bearbeiten |

## Ablauf
1. **Aufgabe wählen.** Offene Issues und Pull Requests ansehen. Arbeitet schon jemand an denselben Dateien, erst absprechen.
2. **Branch vom neuesten `main`:** `leander/…`, `freddy/…` oder `mistral/…`, z. B. `leander/winter-fix`.
   ```bash
   git fetch origin && git switch -c leander/winter-fix origin/main
   ```
3. **Bearbeiten.** Nur, was zur Aufgabe gehört. Lieber viele kleine Pull Requests als ein großer.
4. **Probierwelt anlegen** für genau diese Änderung (siehe unten).
5. **Prüfen:** `pip install gdtoolkit`, dann
   ```bash
   GODOT=/pfad/zu/godot bash tools/pruefen.sh
   ```
6. **Pull Request öffnen** und die Vorlage ausfüllen. Der Titel landet in der Änderungsliste, also verständlich schreiben.
7. **Mergen**, wenn die Prüfung grün ist und ein Mensch zugestimmt hat. KIs mergen nur, wenn Leander oder Freddy es für diesen Pull Request gesagt hat.
8. Danach baut GitHub automatisch die nächste Version.

**Version:** nicht selbst hochzählen, das macht die Automatik. Nur für einen großen Sprung (z. B. 17.0) `config/version` in `project.godot` setzen.

**ZIP zum Testen vor dem Merge:** `bash tools/bauen.sh` legt sie in `build/` ab.

## Probierwelt: Pflicht bei jeder Änderung an `FK_3D/`
Damit Leander und Freddy jede Änderung sofort ausprobieren können, zeigt das Hauptmenü einen Knopf "Neu ausprobieren: …". Er öffnet eine kleine Welt nur für diese Änderung, mit Changelog und Testliste zum Abhaken. Das gilt für alle, besonders für jede KI, auch bei kleinen Korrekturen.

1. **Vorlage kopieren:** `tools/probe_vorlage.gd` nach `FK_3D/probe/<kurzname>.gd`. Der Knopf erscheint von selbst.
2. **Jedes Mal neu bauen.** `welt()` stellt genau das hin, was man für diese Änderung braucht: Gebäude, Arbeiter, Rohstoffe, Tageszeit. Fehlt ein Helfer, in `systems/Probe.gd` ergänzen.
3. **Changelog** (`neues()`): alles, was sich für Spieler ändert, in einfachen Sätzen.
4. **Testliste** (`liste()`): 3 bis 10 Punkte. Je Punkt: was man tut und woran man sieht, dass es klappt. Immer dabei: alles, was die KI selbst nicht prüfen konnte (Aussehen, Ton, Tempo, Spielgefühl). Mit `"wo"` führt ein Knopf direkt hin.
5. **Alte Dateien löschen:** Alles, was beim Abzweigen vom neuesten `main` schon in `FK_3D/probe/` lag, gehört zu einer früheren Version und kommt im selben Pull Request weg. Dateien aus anderen offenen Pull Requests bleiben.
6. **Weitere Änderung im selben Pull Request:** dieselbe Datei ergänzen.
7. **Im Pull Request und im Chat** kurz sagen, wie der Knopf heißt und worauf man achten soll.

Schickt jemand das kopierte Ergebnis der Testliste, zuerst die Punkte mit "STIMMT NICHT" beheben.

## Damit ihr euch nicht in die Quere kommt
- `GameController.gd`, `WorldRenderer3D.gd` und `Main.gd` sind sehr groß. Immer nur eine Person gleichzeitig.
- 3D-Modelle, Videos, Musik und Bilder kann Git nicht zusammenführen. Vorher absprechen.
- Bei einem Konflikt nie blind eine Seite nehmen: beide Änderungen verstehen und erhalten, sonst nachfragen.

## Code-Regeln
- Neue Oberflächen nur über `ui/UITheme.gd`.
- Schleifen über Gebäude oder Frettchen nach `colony_id` filtern und den Ressourcen-Pool beachten (`General`, Abschnitt Kolonien).
- Kein `get_tree().create_timer()`, sondern `Timer` als Kind-Knoten.
- Bekannte `gdparse`-Fehlalarme stehen in `tools/pruefen.sh`.
- Behaupte nie, etwas sei getestet, wenn Godot nicht wirklich lief.

## Verboten
- Tokens, Passwörter oder persönliche Daten ins Repo schreiben (es ist öffentlich).
- Force-Push auf `main`.
- Dateien löschen, die nicht zur Aufgabe gehören (Ausnahme: alte Probierwelten, siehe oben).
