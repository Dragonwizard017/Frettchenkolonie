# Arbeitsanleitung – FrettchenKolonie

Gilt für alle: Leander, Freddy und jede KI (Claude, Mistral, …). **Bei Widersprüchen zu Skills oder älteren Texten gilt diese Datei.** Antworte auf Deutsch.

FrettchenKolonie ist ein gemütliches 3D-Aufbauspiel in Godot 4.7 (GDScript).

## Die drei Regeln
1. **`FK_3D/` ist das Spiel.** Hier wird direkt bearbeitet. ZIPs baut GitHub.
2. **Nie direkt auf `main`.** Jede Aufgabe bekommt einen eigenen Branch und einen Pull Request.
3. **Es gibt kein Lock.** Mehrere dürfen gleichzeitig arbeiten. Die Datei `User` ist nur noch ein Hinweis.

## Was liegt wo?
| Pfad | Inhalt |
|---|---|
| `FK_3D/` | das aktuelle Spiel |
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
4. **Prüfen:** `pip install gdtoolkit`, dann
   ```bash
   GODOT=/pfad/zu/godot bash tools/pruefen.sh
   ```
5. **Pull Request öffnen** und die Vorlage ausfüllen. Der Titel landet in der Änderungsliste, also verständlich schreiben.
6. **Mergen**, wenn die Prüfung grün ist und ein Mensch zugestimmt hat. KIs mergen nur, wenn Leander oder Freddy es für diesen Pull Request gesagt hat.
7. Danach baut GitHub automatisch die nächste Version.

**Version:** nicht selbst hochzählen, das macht die Automatik. Nur für einen großen Sprung (z. B. 17.0) `config/version` in `project.godot` setzen.

**ZIP zum Testen vor dem Merge:** `bash tools/bauen.sh` legt sie in `build/` ab.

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
- Dateien löschen, die nicht zur Aufgabe gehören.
