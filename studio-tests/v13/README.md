# Inxv Hub V13.0 Beta · Studio-Prüfstand

Der Prüfstand untersucht drei Fragen aus V12. Wann wechselt ein markiertes Ziel? Wie viel Weg legt eine Figur tatsächlich zurück? Woran erkennt man, dass eine Eingabe freigegeben wurde? Die Datei ist ein eigenständiges Roblox-Studio-Projekt mit einem Messdummy, zwei synthetischen Zielmarkern im Replay und einer eigenen Testtaste. Der Hub-Loader lädt weiterhin V12.0 Beta.

## Befunde im bisherigen Hub

Geprüft wurde die vollständige `hub.lua` aus Commit `7d0041d8b393df01e9b6ab7816619ec406eb0b6c` mit 3.861 Zeilen und 207.472 Bytes. Der lokale Git-Blob stimmt mit GitHub überein. V11.4 enthielt bereits den gehaltenen Angriff und die Geschwindigkeitsanforderung. Der Vergleich zu V12 zeigt 158 hinzugefügte und 75 entfernte Zeilen in dieser Datei. [Ausgangsstand](https://github.com/aziz0102x/RobloxAI/commit/7d0041d8b393df01e9b6ab7816619ec406eb0b6c) · [Vergleich mit V11.4](https://github.com/aziz0102x/RobloxAI/compare/922aefeb...7d0041d8)

| Beobachtung im Quellcode | Auswirkung |
| --- | --- |
| Der Hub ändert nach dem Kamera-Update die Blickrichtung. Der Bewegungsvektor hängt anschließend von der Kamerarichtung ab. | Eine Drehung kann die Eingaberichtung verändern, obwohl Ziel und Figur stehen. Ob im konkreten Spiel zusätzlich der native Lock gegen diese Drehung arbeitet, ist ohne Laufzeitmessung offen. [Kamerazugriff](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L2855-L2866) · [Bewegungsbezug](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L3063-L3078) |
| Die Auswahl priorisiert beim erneuten Scan jede kleinere Distanz. Ein Wechsel verwirft den bisherigen Halte- und Wegzustand. | Zwei beinahe gleich entfernte Figuren können wiederholt die Reihenfolge tauschen. Jeder Wechsel unterbricht einen laufenden Vorgang. [Auswahl](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L2982-L3007) · [Folgen eines Wechsels](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L3138-L3153) |
| Bei fehlenden Wegpunkten liefert die Wegfunktion die Richtung zum Ziel. | Solange die Berechnung läuft oder nachdem sie fehlgeschlagen ist, kann wieder die Richtung der bereits erkannten Wand angefordert werden. Die lokale Hindernisprüfung kann die Bewegung dann erneut stoppen. [Wegfunktion](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L3009-L3038) |
| Die Tempoanzeige verwendet die horizontale Verschiebung zwischen zwei Messzeitpunkten. Beim benutzerdefinierten Modell kann der angeforderte Humanoid aus einer anderen Modellreferenz stammen als der vermessene Torso. | Richtungswechsel verkürzen die gemessene Strecke. Ein geänderter Sollwert belegt weder die Wirkung am beobachteten Körper noch eine Verdopplung gegenüber einem gemessenen Ausgangstempo. [Messung](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L2810-L2840) · [Figur und Messkörper](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L3155-L3168) |
| Die Anzeige „Angriff gehalten“ verwendet den lokalen Eingabezustand. Ein beobachteter Lebensverlust hat keine Zuordnung zum Verursacher. | Aus dem Log lassen sich weder der intern gewählte Gegner noch Animation, Ausführung oder eigener Treffer bestätigen. [Statusanzeige](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L3205-L3217) |

V12 räumt beim Verlassen des Moduls die Kamerabindung und den Worker auf. Die Existenz dieser Aufräumroutine belegt noch keine erfolgreiche Freigabe auf einem konkreten Endgerät. [Modulabbau](https://github.com/aziz0102x/RobloxAI/blob/7d0041d8b393df01e9b6ab7816619ec406eb0b6c/hub.lua#L3256-L3264)

## In Roblox Studio öffnen

1. Lade [Pruefstand.rbxlx](./Pruefstand.rbxlx) über **Download raw file** herunter und öffne die Datei in Roblox Studio.
2. Öffne das Fenster **Output** und starte **Play**. Unter `[INXV Studio]` erscheinen die Replayfälle, zwei Wandprüfungen und die drei Tempomessungen am eigenen Dummy. Der Physiktest fährt eine gerade, ebene Strecke mit Sollwerten von 16, 32 und wieder 16 Studs/s. Er gibt Istwerte und Verhältnis aus. Die Toleranz beträgt zehn Prozent.
3. Halte oben die Testtaste, bewege die Kamera und öffne während eines weiteren Tastendrucks das Roblox-Menü. Die Client-Ausgabe meldet den Grund einer beobachteten Freigabe. Die Kamera wird acht Sekunden lang gelesen. Der größte gemessene Drehwinkel umfasst auch gewollte Kamerabewegungen.

Der Servercode steht im Explorer unter `ServerScriptService → Pruefstand`, die Replaylogik im gleichnamigen Skript unter `Replay`. Das Skript `StarterPlayer → StarterPlayerScripts → Beobachtung` liest die Kamera und beobachtet nur die eigene Testtaste. Für den Prüfstand werden keine externen Skripte oder Assets geladen.

## Ausgeführte Prüfungen

| Prüfung | Ergebnis |
| --- | --- |
| Vollständige V12-Datei und die drei eingebetteten Studio-Skripte | Mit Compiler und VM aus Luau 0.750 in Bytecode übersetzt und geladen. Die komplette V12-Datei wurde dabei nur kompiliert. |
| 16 Replayfälle | Alle bestanden. Geprüft wurden unter anderem 15 gegen 5 Studs, 240 knappe Distanzwechsel, die Grenze bei 1.000 Studs, verdeckte und geschützte Marker, Entfernen, Respawn, Menü, Ausschalten, verspätete Rückmeldung und doppelte Bestätigung. Erreichbarkeit und Sicht sind im Replay vorgegebene Beobachtungen. |
| Originaler V12-Messblock mit bekanntem Positionsverlauf | Bei 60 Positionsmessungen in einer Sekunde bewegte sich der Messpunkt je halbe Sekunde 2,5 Studs hin und zurück. Insgesamt waren es 10 Studs. V12 meldete 0 Studs/s. Die aufsummierten Teilschritte ergaben gerundet 10 Studs/s. |
| Abtastrate | Auf derselben geraden synthetischen Strecke ergaben 30, 60 und 120 Positionsmessungen pro Sekunde jeweils 32 Studs/s. Die Wegmessung summiert horizontale Teilschritte. Bewegungen zwischen zwei Beobachtungen bleiben grundsätzlich unsichtbar. |
| Clientskript mit nachgebildeten Ereignissen | Reguläres Loslassen, Abbruch, Fokusverlust, Menü, Respawn und zweiter Finger bestanden. Der Kameratest erfasste eine vorgegebene Drehung um 90 Grad, eine fehlende Kamera und den Wechsel des Kameratyps. Nach Ende der acht Sekunden kamen keine weiteren Kamerameldungen. Beim Abbau wurden alle registrierten Verbindungen freigegeben. |
| Lokaler Lasttest | 2.000 vollständige Replay-Durchläufe in 1,379 Sekunden. Lua-Heap zu Beginn 169 KiB, größte Stichprobe am Ende eines Durchlaufs 234 KiB, letzte Stichprobe 209 KiB. Während eines einzelnen Durchlaufs kann der Bedarf höher liegen. Die Messung umfasst die Testdaten und die lokale VM. |
| Paket | XML eingelesen, alle drei eingebetteten Quellen bytegenau mit den geprüften Skripten verglichen und ihre Positionen im Studio-Projekt kontrolliert. |

**Offen sind die Messungen mit Roblox-Physik, dem Studio-Navigationsnetz, echten Touch-Eingaben und einem Mobilgerät.** Auf dem Prüfhost war Roblox Studio nicht installiert. Für den nativen Lock, tatsächliche Treffer, FPS und die vom konkreten Spiel unterstützte Laufgeschwindigkeit gibt es deshalb hier kein Laufzeitergebnis.

### Offline wiederholen

Mit Python 3 sowie `luau` und `luau-compile` aus der Luau-CLI im Suchpfad genügt im Repository-Stamm:

```sh
python3 studio-tests/v13/offline.py --benchmark --v12 hub.lua
```

Der optionale Altvergleich prüft zuerst den Git-Blob der Datei und verwendet daraus ausschließlich die sieben Zeilen der historischen Positionsmessung. Ohne `--v12` laufen die Studio-Replays und der Clienttest unabhängig vom Stand des Hubs.

## Recherchequellen

- Roblox dokumentiert die Reihenfolge von Eingabe, Kamera, Simulation und nachfolgenden Messungen. [RenderPriority](https://create.roblox.com/docs/reference/engine/enums/RenderPriority) · [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService) · [Kamera](https://create.roblox.com/docs/reference/engine/classes/Camera)
- Der Creator Hub beschreibt `WalkSpeed` als Geschwindigkeitsvorgabe eines Humanoids. Eine teilweise Auslenkung des mobilen Sticks kann zu geringerem Tempo führen. Das archivierte Core-Scripts-Beispiel zeigt die Verarbeitung von Touch-Zuständen in einer älteren Roblox-Steuerung. [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid) · [Eingabe](https://create.roblox.com/docs/input) · [Roblox auf GitHub](https://github.com/Roblox/Core-Scripts/blob/master/PlayerScripts/StarterPlayerScripts_NewStructure/RobloxPlayerScript/ControlScript/DynamicThumbstick.lua)
- Erfolgreiche Wegberechnung, später blockierte Wegpunkte und freie Sicht werden in Roblox über verschiedene Mechanismen beobachtet. Entfernte Geometrie kann auf einem Client mit Streaming fehlen. [Pathfinding](https://create.roblox.com/docs/characters/pathfinding) · [Raycasting](https://create.roblox.com/docs/workspace/raycasting)
- Die Roblox-Dokumentation trennt Client-Eingaben von serverseitiger Validierung. [Client-Server-Grenze](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Das Forum beschreibt Kamerazittern bei konkurrierenden Aktualisierungen als Praxisbeispiel. Die Engine-Dokumentation und der konkrete V12-Code sind die Grundlage für den Befund oben. [Roblox Developer Forum](https://devforum.roblox.com/t/why-does-my-script-for-making-the-camera-follow-the-head-glitch-in-first-person-view/4647187)
- Luau beschreibt Optimierungen für Tabellen und Iteration. Für Aussagen über mobile Framezeiten stellt Roblox den MicroProfiler und eigene Testmodi bereit. [Luau-Performance](https://luau.org/performance/) · [Luau-Quellstand für die Offline-Tests](https://github.com/luau-lang/luau/tree/d87dca357ec377579c12e68651356f7d08fbedfb) · [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler) · [Studio-Testmodi](https://create.roblox.com/docs/studio/testing-modes)
