# Tresorli

Tresorli sichert externe Platten, interne Platten oder einzelne Ordner
automatisch nach **pCloud** – mit einer kleinen App in der Menüleiste.

- **Verschlüsselt (Standard):** mit [restic](https://restic.net). Ein Stand pro
  Backup, platzsparend (unveränderte Daten werden nie doppelt gespeichert), nur
  mit deinem Passwort lesbar – auch für pCloud nicht.
- **Unverschlüsselt (wahlweise):** mit [rclone](https://rclone.org) als normale,
  lesbare Dateien, direkt im pCloud-Web oder in pCloud Drive ansehbar.

**launchd** startet das Backup automatisch, beim Einstecken einer Platte und nach Zeitplan.

> Bis Version 1.1 hieß das Projekt „SSD-Backup“ (`ssd-backup`). Das Update auf
> 2.0 zieht Einstellungen, Quellen und Stände automatisch um; `ssd-backup`
> funktioniert als Befehl weiter.

## Installieren

Voraussetzung: [Homebrew](https://brew.sh). Die Platte anstecken, dann im Terminal:
```bash
zsh -c "$(curl -fsSL https://github.com/jonasmattteo/tresorli/releases/latest/download/get.sh)"
```
Das lädt das neueste [Release](https://github.com/jonasmattteo/tresorli/releases)
und startet die Einrichtung. Sie installiert restic, rclone, jq und auf Wunsch
macFUSE, fragt nach der Platte, verbindet pCloud und legt das Passwort im
Schlüsselbund ab. Die Menüleisten-App ist fertig gebaut dabei (Apple Silicon und Intel).

Ohne Terminal-Einzeiler: `tresorli-<version>.zip` aus dem Release laden,
entpacken und im Terminal `zsh install.sh` im entpackten Ordner ausführen.

## Aktualisieren

Was sich in jeder Version geändert hat, steht im [Changelog](CHANGELOG.md).

Die App prüft alle 6 Stunden auf neue Versionen und zeigt dann
**„Version X ist verfügbar – Aktualisieren“**. Manuell: ⚙︎ → **Nach Updates suchen**,
oder im Terminal:
```bash
tresorli update          # prüfen und installieren
tresorli update --check  # nur prüfen
```
Ein Update ersetzt nur Programm und App. Quellen, Ordnerlisten, Einstellungen,
pCloud-Verbindung und Passwort bleiben unverändert. Während ein Backup läuft,
wird nicht aktualisiert.

**Passwort zusätzlich im Passwort-Manager sichern.** Ohne es ist das Backup
unlesbar – auch für pCloud.

> Scheitert das automatische Backup mit „Operation not permitted“ (betrifft vor
> allem interne Ordner wie Dokumente oder Schreibtisch):
> Systemeinstellungen → Datenschutz & Sicherheit → **Festplattenvollzugriff**
> → `/bin/zsh` hinzufügen.

## Menüleisten-App „Tresorli“

Der Installer legt eine kleine App für die Menüleiste an (`~/Applications/Tresorli.app`)
und startet sie beim Anmelden. Ein Klick auf das Laufwerk-Symbol oben rechts zeigt:

- Zustand, Fortschritt mit Restzeit und welche Quelle gerade gesichert wird
- alle Quellen mit angesteckt ja/nein, letztem Backup und ▶︎ zum Einzeln-Sichern
- **Backup starten** (alle verfügbaren Quellen) / **Abbrechen** (bereits Hochgeladenes bleibt erhalten)
- **Durchstöbern**: hängt das Backup im Finder ein und öffnet einen Ordner pro Tag (unverschlüsselt: „In pCloud ansehen“);
  ⏏︎ hängt es wieder aus
- **Einstellungen …**: ein Fenster für alles – links die Seitenleiste mit
  - **Quellen**: Platten/Ordner hinzufügen (+) oder entfernen (−); je Quelle
    gesicherte und ausgeschlossene Ordner, „Automatisch sichern“, „Jetzt sichern“
  - **Zeitplan**: beim Einstecken, alle X Stunden oder täglich, Mindestabstand, pausieren
  - **Speicher & Stände**: Belegung auf pCloud, Größenlimit, Reserve; alle
    gesicherten Stände mit der Möglichkeit, einzelne zu löschen
  - **Aufbewahrung & Weiteres**: Stände behalten, Mitteilungen, Autostart, Uploads
- **Protokoll**, ⚙︎ als Abkürzung zu Quellen, Zeitplan, Pausieren, Updates und Beenden

Während des Backups zeigt das Symbol die Prozentzahl an. Neu bauen nach
Änderungen: `zsh app/build.sh`

## Durchstöbern: ein Ordner pro Tag

**Durchstöbern** hängt das Backup ein und öffnet im Finder den Ordner
`~/Tresorli-Stände`: **ein Ordner pro Tag**, darin alle Platten und Ordner, die
an diesem Tag gesichert wurden – mit ihrem Namen aus Tresorli:

```
Tresorli-Stände/
  2026-11-27/
    Fotos-Platte/       ← externe Platte
    Dokumente/          ← Ordner auf dem Mac
  2026-11-28/
    Fotos-Platte/
```

Wurde eine Quelle an einem Tag mehrmals gesichert, zeigt der Tagesordner den
letzten Stand. Ältere Tage dünnen sich nach den Aufbewahrungsregeln aus
(z. B. ein Stand pro Woche, pro Monat). Der Ordner wird beim Aushängen (⏏︎)
wieder entfernt; die eigentlichen Daten liegen im Mount `~/.tresorli-mount`.

**Wiederherstellen = Datei oder Ordner aus dem Finder herausziehen.** Das
eingehängte Backup ist schreibgeschützt; Öffnen dauert etwas, weil die Daten aus
pCloud geladen und entschlüsselt werden.

Solange das Backup eingehängt ist, können Prüfung und Reparatur nicht laufen.
Nach dem Stöbern also wieder aushängen.

## Stand anzeigen (Terminal)

```bash
tresorli status       # einmal anzeigen
tresorli status -w    # live mitverfolgen (Ctrl-C beendet)
```
```
Tresorli  → pCloud:Backups/Tresorli

  Zustand      ● läuft – Sichere Dateien  (seit 1 Std. 12 Min.)
  Fortschritt  ████████████████░░░░░░░░░░░░░░  55.0 %
  Daten        660.0 GB von 1.2 TB
  Dateien      137'500 von 250'000
  Restzeit     ca. 2 Std. 1 Min.
  Aktuell      Fotos/2025/Urlaub/IMG_4711.CR3

  Letztes erfolgreiches Backup   08.11.2026 12:03  (vor 1 Tg. 8 Std.)
  SSD                            angesteckt
  Umfang                         ganze SSD, 3 Ausschlüsse
```
Zusätzlich gibt es macOS-Mitteilungen bei Start, 25/50/75 %, Ende und Fehler
(abschaltbar in `settings.conf`). Ist das letzte Backup älter als 7 Tage,
weist die Statusanzeige darauf hin.

## Mehrere Platten oder Ordner (Quellen)

Jede Quelle ist eine Platte oder ein Ordner. Alle landen im selben
verschlüsselten pCloud-Backup (ein Passwort, gleiche Dateien werden nur einmal
hochgeladen), jede mit eigenem Stichwort, eigener Ordnerliste und eigenem
„zuletzt gesichert“.

```bash
tresorli sources                          # alle Quellen anzeigen
tresorli source add                       # Finder-Dialog: Platte oder Ordner wählen
tresorli source add "/Volumes/Archiv"     # externe Platte
tresorli source add ~/Documents           # interner Ordner
tresorli source add /                     # ganze interne Platte (ohne System/Caches)
tresorli source disable archiv            # vorübergehend nicht automatisch sichern
tresorli source remove archiv             # entfernen (Stände in pCloud bleiben)
tresorli start archiv                     # nur diese Quelle jetzt sichern
```

- Externe Platten werden gesichert, wenn sie angesteckt sind; interne Quellen
  sind immer da und laufen nach dem Zeitplan mit.
- Der Mindestabstand (`MIN_HOURS_BETWEEN`) gilt je Quelle.
- Beim Durchstöbern zeigt `tags/<stichwort>/` die Stände einer einzelnen Quelle.
- Bei einem Update wird die bisherige SSD zur ersten Quelle und behält das Stichwort `ssd`,
  damit ihre Versionsgeschichte weiterläuft.

## Ordner auswählen oder ausschließen

Gilt je Quelle – mit `-s ID` wählen (ohne Angabe: die erste Quelle). Ohne
Ordnerangabe öffnet sich ein **Finder-Dialog** (Mehrfachauswahl mit ⌘).

```bash
tresorli include -s meinessd add   # nur bestimmte Ordner sichern
tresorli include add Fotos "Projekte/2026"
tresorli exclude add              # Ordner ausschließen
tresorli exclude add "Filme/Rohmaterial" "*.tmp" "**/node_modules"
tresorli include remove           # zeigt Liste zum Auswählen
tresorli exclude remove "*.tmp"
tresorli lists                    # beide Listen anzeigen
tresorli edit                     # Einstellungen + Listen im Texteditor
```

Regeln:
- **include leer** → die ganze Quelle wird gesichert.
- **exclude ohne `* ? [ ]`** → genauer Pfad relativ zur Quelle.
- **exclude mit `* ? [ ]`** → Muster, gilt überall in der Quelle.
- Eine leere Datei **`.nobackup`** in einem Ordner schließt ihn ebenfalls aus.
- Änderungen gelten ab dem nächsten Backup. Bereits gesicherte Daten werden
  nicht neu hochgeladen (Deduplizierung).

Die Dateien liegen in `~/.config/tresorli/`: `settings.conf` und je Quelle
`sources/<id>/source.conf`, `include.txt`, `exclude.txt`.

## Wann läuft das Backup?

- Sobald eine Platte eingesteckt wird, **und**
- stündlich (für angesteckte Platten und interne Quellen). So werden abgebrochene oder
  fehlgeschlagene Backups (Internet weg, Mac im Ruhezustand) nachgeholt,
- aber nach einem erfolgreichen Backup erst wieder nach 20 Stunden
  (`MIN_HOURS_BETWEEN`).
- Sofort: `tresorli run --force`

Das ist die Standardeinstellung. Ändern lässt sie sich in der App unter
Einstellungen → Zeitplan, oder im Terminal:
```bash
tresorli schedule                                   # aktuellen Zeitplan anzeigen
tresorli set SCHEDULE daily DAILY_TIME 03:00        # täglich um 3 Uhr
tresorli set SCHEDULE interval INTERVAL_HOURS 6     # alle 6 Stunden
tresorli set RUN_ON_MOUNT 0 MIN_HOURS_BETWEEN 12    # nicht beim Einstecken, max. alle 12 Std.
tresorli schedule apply                             # Änderung aktivieren
```

Ein unterbrochenes Backup macht dort weiter, wo es aufgehört hat: Bereits
hochgeladene Daten werden erkannt und nicht erneut übertragen. Wird die SSD
während des Backups abgezogen, zählt das nicht als Erfolg – beim nächsten
Einstecken geht es weiter.

## Prüfung & automatische Reparatur

Nach jedem Backup prüft das Skript, ob alle Dateien vollständig auf pCloud
angekommen sind. pCloud antwortet gelegentlich mit Serverfehlern und kann
dabei abgeschnittene Dateien hinterlassen. Findet die Prüfung solche Dateien,
werden sie automatisch entfernt und die fehlenden Daten neu hochgeladen
(`restic repair packs` + erneutes Backup + erneute Prüfung). Klappt das nicht
sofort, wird es beim nächsten Lauf wiederholt.

Um solche Fehler seltener zu machen, lädt restic nur mit 2 parallelen
Verbindungen hoch (`RCLONE_CONNECTIONS` in `settings.conf`).

Aufbewahrt werden 7 tägliche, 4 wöchentliche, 12 monatliche und 3 jährliche
Stände. Einmal pro Woche werden alte Daten endgültig entfernt, einmal im Monat
wird eine 5-%-Stichprobe auf Integrität geprüft.

## Verschlüsselung ein- oder ausschalten

Unter **Einstellungen → Speicher & Stände → Backup verschlüsseln** (oder
`tresorli encryption on|off`). Standard ist **an**.

| | Verschlüsselt (an) | Unverschlüsselt (aus) |
|---|---|---|
| Werkzeug | restic | rclone |
| In pCloud | `Backups/…` – nur mit Passwort lesbar | `Backups/Tresorli-Dateien/<Quelle>/…` – normale Dateien |
| Frühere Stände | ein Stand pro Backup, Tagesordner beim Durchstöbern | Ordner `Versionen/<Datum>/` mit den an dem Tag ersetzten oder gelöschten Dateien |
| Aufbewahrung | täglich/wöchentlich/monatlich/jährlich | Versionen `PLAIN_KEEP_DAYS` Tage (Standard 30) |
| Platzbedarf | gering (keine Doppelten) | jede Datei einmal + Versionen |
| Wer kann es lesen | nur du (Passwort) | jeder mit Zugang zu deinem pCloud-Konto |

Beim Umschalten bleibt das jeweils andere Backup in pCloud bestehen; das neue
beginnt mit einem vollständigen Upload. Zum ersten Einschalten der
Verschlüsselung braucht es einmalig ein Passwort: `tresorli encryption on`
im Terminal.

## Speicher auf pCloud

Das Menü zeigt, wie groß das Backup ist und wie viel im pCloud-Konto noch frei
ist. Unter **Einstellungen → Speicher & Stände** lässt sich festlegen:

- **Größe des Backups begrenzen**: Höchstgröße in GB (`MAX_REPO_GB`, 0 = kein Limit)
- **Im Konto frei lassen**: Reserve, die nie belegt wird (`MIN_FREE_GB`, Standard 10 GB)

Der Speicher wird **vor jedem Backup und währenddessen alle 2 Minuten** geprüft
(`rclone about`, ein schneller Aufruf). Wird eine Grenze erreicht, entfernt das
Backup zuerst alte Stände nach den Aufbewahrungsregeln. Reicht das nicht, hält
es sauber an und meldet „Speicherlimit erreicht“. Bereits Hochgeladenes bleibt
erhalten und wird beim nächsten Lauf weiterverwendet. Ab 90 % gibt es eine Warnung.

**Stände löschen:** Auf derselben Seite stehen alle gesicherten Stände (unverschlüsselt: die Versionen-Tage) mit
Datum, Quelle und neu hochgeladener Datenmenge. Ausgewählte Stände lassen sich
löschen, danach wird der Speicher freigegeben (`restic prune`, kann einige
Minuten dauern). Während ein Backup läuft oder das Backup im Finder
eingehängt ist, geht das nicht.

```bash
tresorli storage              # Konto, Backup-Größe, Limit
tresorli set MAX_REPO_GB 500  # Limit setzen (0 = aus)
tresorli snapshots            # Stände mit ID
tresorli delete 2fb18f40      # Stand löschen + Speicher freigeben
```

## Wiederherstellen & Weiteres

| Was | Befehl |
|---|---|
| Alle Stände auflisten | `tresorli snapshots` |
| Protokoll live ansehen | `tresorli log` |
| Dateien eines Stands durchsuchen | `tresorli restic ls latest \| grep Urlaub` |
| Ordner zurückholen | `tresorli restic restore latest --target ~/Desktop/restore --include "/Volumes/MeineSSD/Fotos/2025"` |
| Alles auf eine neue Platte | `tresorli restic restore latest --target /Volumes/NeuePlatte` |
| Backup wie ein Laufwerk durchstöbern* | `tresorli restic mount ~/.tresorli-mount` |
| Speicherverbrauch in pCloud | `tresorli storage` |
| Stand löschen | `tresorli delete ID` |

\* braucht macFUSE (`brew install --cask macfuse`).

**Tipp:** Hol ab und zu testweise eine Datei zurück.

## Deinstallieren

```bash
launchctl bootout gui/$(id -u)/com.user.tresorli
rm ~/Library/LaunchAgents/com.user.tresorli.plist ~/bin/tresorli
```
(Backup in pCloud, Passwort im Schlüsselbund und `~/.config/tresorli`
bleiben erhalten.)

## Entwicklung & Releases

Aus dem Git-Checkout installieren: `zsh install.sh` (baut die App selbst,
braucht dafür `xcode-select --install`).

Neue Version veröffentlichen (braucht `gh auth login`): zuerst im
`CHANGELOG.md` einen Abschnitt `## [1.2.0] – Datum` anlegen, dann:
```bash
./release.sh 1.2.0 --publish
```
Das setzt die Versionsnummer, baut die App für beide Prozessoren, packt
`tresorli-1.2.0.zip`, taggt `v1.2.0` und legt das GitHub-Release an. Der
Changelog-Abschnitt wird zu den Release-Notizen.
Ohne `--publish` landet das Paket nur in `dist/`.
