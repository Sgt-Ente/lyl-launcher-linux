# LyL-Launcher für Linux

Inoffizielles Installations- und Startskript, mit dem der **LyL-Launcher** des Arma-3-Servers
[Live Your Life (LYL.gg)](https://lyl.gg) unter **Linux mit Steam/Proton** läuft, inklusive
BattlEye, sodass du ohne Absturz auf den Server kommst.

> ⚠️ **Inoffiziell.** Dieses Projekt ist **nicht** von LyL bzw. Live Your Life und wird von dort
> nicht unterstützt. Bei Problemen mit dem Skript bitte hier ein
> [Issue](../../issues) erstellen und **nicht** den LyL-Support anschreiben.

---

## Was macht das Skript?

- Findet automatisch Steam, Arma 3 (auch auf anderen Festplatten) und deine Proton-Version
- Installiert bei Bedarf die **Proton BattlEye Runtime**
- Lädt den **offiziellen** LyL-Launcher aus dem GitHub-Repo von LyL
  ([lyl-gg/Launcher](https://github.com/lyl-gg/Launcher)) und installiert ihn in den Proton-Ordner von Arma 3
- Trägt dort die echten Daten ein, die der Launcher unter Windows an festen Orten sucht:
  Arma-3-Pfad und deine Steam-Accounts
- Legt die Verknüpfung **„LyL Launcher“** im Startmenü und auf dem Desktop an

Das Skript ändert **nur den Proton-Ordner von Arma 3**, nichts an deinem System, und braucht
**keine Root-Rechte**. Der Launcher selbst wird nicht verändert.

## Voraussetzungen

- Linux mit **Steam aus den Paketquellen** (Flatpak-Steam wird nicht unterstützt)
- **Arma 3** in Steam installiert
- `curl` (bei fast allen Distributionen schon vorhanden)

Getestet unter CachyOS. Andere Distributionen (Arch, Fedora, Ubuntu, Mint …) sollten auch funktionieren.

## Installation

### 1. Einmalig in Steam

1. Rechtsklick auf **Arma 3** → **Eigenschaften** → **Kompatibilität**
2. Haken bei **„Verwendung eines bestimmten Steam Play-Kompatibilitätstools erzwingen“**
3. **Proton Experimental** auswählen
4. Arma 3 **einmal starten und wieder schließen**

### 2. Skript ausführen

Terminal öffnen und eingeben:

```bash
git clone https://github.com/sgt-ente/lyl-launcher-linux
cd lyl-launcher-linux
bash lyl-install.sh
```

Ohne git: oben auf **Code → Download ZIP** klicken, entpacken, im Ordner ein Terminal öffnen
(Rechtsklick → „Terminal hier öffnen“) und `bash lyl-install.sh` eingeben.

Falls sich Steam mit einem Installationsdialog für die *Proton BattlEye Runtime* meldet:
auf **Installieren** klicken. Das Skript wartet so lange.

Wenn du den LyL-Installer schon heruntergeladen hast, kannst du ihn direkt angeben:

```bash
bash lyl-install.sh ~/Downloads/Launcher.exe
```

### 3. Spielen

**„LyL Launcher“** im Startmenü oder auf dem Desktop anklicken. Fertig.

## Probleme & Lösungen

| Problem | Lösung |
|---|---|
| Launcher-Fenster bleibt schwarz | `~/.local/share/lyl-linux/lyl-start.sh swiftshader` |
| Absturz beim Beitritt zum Server | Launcher **nur** über „LyL Launcher“ starten, nicht über Wine, Lutris oder alte `.lnk`-Verknüpfungen. Dort fehlt die BattlEye-Runtime. |
| „Arma 3 wurde noch nie mit Proton gestartet“ | Schritt 1 (Proton erzwingen + einmal starten) nachholen |
| „Flatpak-Steam wird nicht unterstützt“ | Steam aus den Paketquellen deiner Distribution installieren |
| Etwas anderes | Issue erstellen und das neueste Log anhängen (siehe unten) |

**Logs** findest du hier:

```
~/.local/share/lyl-linux/logs/
```

Arma-3-Absturzberichte (`.rpt`, `.mdmp`) liegen im Proton-Ordner von Arma 3:

```
<Steam-Bibliothek>/steamapps/compatdata/107410/pfx/drive_c/users/steamuser/AppData/Local/Arma 3/
```

## Deinstallation

```bash
rm -rf ~/.local/share/lyl-linux
rm -f ~/.local/share/applications/lyl-launcher-linux.desktop
rm -f "$(xdg-user-dir DESKTOP)/LyL Launcher.desktop"
```

Um auch den LyL-Launcher selbst zu entfernen, im Proton-Ordner von Arma 3 diesen Ordner löschen:

```
<Steam-Bibliothek>/steamapps/compatdata/107410/pfx/drive_c/users/steamuser/AppData/Local/Programs/lyl-launcher
```

## Dateien

| Datei | Zweck |
|---|---|
| `lyl-install.sh` | Einmalige Einrichtung |
| `lyl-start.sh` | Startet den Launcher über Proton mit BattlEye-Runtime (wird bei der Installation nach `~/.local/share/lyl-linux/` kopiert) |

## Lizenz

[MIT](LICENSE). Gilt nur für die Skripte in diesem Repository.
Der LyL-Launcher, Arma 3 und BattlEye gehören ihren jeweiligen Rechteinhabern.

## Credits

Erstellt von Sgt-Ente mit Unterstützung von [Claude](https://claude.ai) (Anthropic).
