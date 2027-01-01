<img src="assets/icon.svg" width="64" height="64" alt="">

# ProfessionGuide

Addon für **World of Warcraft: Forever**, das dich in jedem Beruf auf dem günstigsten Weg von Skill 1 auf 300 führt. Die Routen stammen aus den Guides von GoldGoblin und Wowhead.

> **Status:** für Interface 16001. Die automatischen Tests laufen in einer nachgebildeten WoW-Umgebung, im Spiel ist das Addon noch kaum erprobt.

## Funktionen

- **Route:** zeigt für deinen aktuellen Skill, was du wie oft herstellst oder wo du sammelst, und welches Material du schon hast.
- **Einkaufsliste:** nennt das Rohmaterial für den Rest der Route mit geschätzten Kosten. Der Inhalt von Taschen und Bank ist abgezogen.
- **Lehrer:** listet Lehrer und Rangvoraussetzungen auf. Ein Klick auf einen Lehrer oder Rezepthändler setzt einen Wegpunkt.
- **Chat-Hinweis:** meldet, sobald der ausgewählte Beruf den nächsten Schritt erreicht.

| Art | Berufe | Quelle der Route |
| --- | --- | --- |
| Herstellung | Alchemie, Schmiedekunst, Verzauberkunst, Ingenieurskunst, Lederverarbeitung, Schneiderei | GoldGoblin und Wowhead |
| Nebenberufe | Kochkunst, Erste Hilfe | GoldGoblin und Wowhead |
| Sammeln | Bergbau, Kräuterkunde, Kürschnerei, Angeln | GoldGoblin |

Die Oberfläche ist auf Deutsch und Englisch verfügbar.

## Installation

1. Den Ordner `ProfessionGuide` nach `World of Warcraft/_forever_/Interface/AddOns/` kopieren.
2. Das Spiel neu starten.
3. In der Charakterauswahl unter „AddOns“ prüfen, ob ProfessionGuide aktiviert ist.

Das Addon läuft ohne weitere Addons. Diese werden genutzt, falls sie installiert sind:

- **TradeSkillMaster** oder **Auctionator** liefern die Preise für die günstigste Route und die Kostenschätzung. Sind beide installiert, gilt TradeSkillMaster.
- **TomTom** übernimmt die Wegpunkte. Sonst wird die Karte des Spiels verwendet.

## Bedienung

| Befehl | Wirkung |
| --- | --- |
| `/pg` oder `/professionguide` | Fenster öffnen oder schließen |
| `/pg minimap` | Minikarten-Knopf ein- oder ausblenden |

Mit dem Knopf „Route“ unten im Fenster wechselst du zwischen drei Varianten:

- **Günstigste** (Standard): vergleicht beide Guides Abschnitt für Abschnitt mit deinen Auktionshauspreisen und meidet schwer erhältliche Rezepte. Ohne Preise folgt sie GoldGoblin.
- **GoldGoblin** oder **Wowhead**: folgt nur diesem Guide.

„Preise neu laden“ berechnet die günstigste Route mit aktuellen Preisen neu.

**Gut zu wissen:** Gelbe und grüne Rezepte geben nicht bei jeder Herstellung einen Punkt. Die Mengen sind deshalb Durchschnittswerte, kauf also lieber in kleinen Portionen.

## Entwicklung

| Pfad | Inhalt |
| --- | --- |
| `ProfessionGuide/Data/` | Routen, Lehrer und Rezeptdaten |
| `ProfessionGuide/Engine.lua` | Routenvergleich und Materialberechnung |
| `ProfessionGuide/Game.lua` | Zugriff auf Spiel, Preise und Wegpunkte |
| `ProfessionGuide/UI.lua`, `Main.lua` | Fenster, Ereignisse und Befehle |
| `ProfessionGuide/Locale.lua` | Deutsche und englische Texte |
| `tests/` | Tests mit nachgebildeter WoW-API |
| `tools/` | Generator für die Rezeptdaten |

Tests ausführen (benötigt Node.js):

```sh
cd tests
npm install
npm test
```

`Data/Recipes.lua` wird erzeugt und sollte nicht von Hand geändert werden. Wenn `Data/Crafting.lua` neue Rezepte enthält, erzeugst du die Datei mit Python 3 neu. Dafür muss „What's Training?“ installiert sein:

```sh
python tools/build-recipes.py "<WoW>/_forever_/Interface/AddOns"
```

## Release

Jeder Push auf `master` und jeder Pull Request führt die Tests aus und baut das Paket zur Probe. Ein Versions-Tag veröffentlicht es auf CurseForge und als GitHub-Release.

Einmalig einrichten, auf GitHub unter **Settings → Secrets and variables → Actions**:

| Art | Name | Wert |
| --- | --- | --- |
| Secret | `CF_API_KEY` | [API-Token von CurseForge](https://legacy.curseforge.com/account/api-tokens) |
| Variable | `CURSEFORGE_PROJECT_ID` | Projekt-ID von der CurseForge-Projektseite |

Neue Version veröffentlichen:

1. In `CHANGELOG.md` einen Abschnitt `## 1.0.1` ergänzen, committen und pushen.
2. Den Tag mit derselben Nummer setzen und pushen:

   ```sh
   git tag -a 1.0.1 -m "1.0.1"
   git push origin 1.0.1
   ```

Tags wie `1.1.0-beta1` oder `1.1.0-alpha1` erscheinen auf CurseForge als Beta oder Alpha. Die Versionsnummer im Addon wird beim Paketieren aus dem Tag eingesetzt.

## Quellen

- [GoldGoblin](https://classic.goldgoblin.net/en/professions/): Routen für alle Berufe, Lehrer
- [Wowhead](https://www.wowhead.com/forever/profession-leveling-guides): Routen für Herstellungs- und Nebenberufe
- „What's Training?“ von Sveng ([MIT-Lizenz](ProfessionGuide/Data/LICENSE-WhatsTraining.txt)): Rezept-IDs, Lernstufen und Händler

Einzelne Angaben weichen bewusst von GoldGoblin ab: Veraltete Lehrerkoordinaten in Sturmwind und der Kochlehrer in Goldhain sind korrigiert. In der Schmiedekunst ersetzt ab Skill 290 das vorherige Rezept eines, das erst ab 300 lernbar ist. Die Menge dafür ist geschätzt.
