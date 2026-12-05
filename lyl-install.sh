#!/usr/bin/env bash
# ============================================================================
#  LyL-Launcher (Live Your Life / Arma 3) für Linux – INSTALLATION
#
#  Einfach ausführen:   bash lyl-install.sh
#  (Optional: bash lyl-install.sh /pfad/zum/LyL-Installer.exe)
#
#  Voraussetzungen (einmalig in Steam):
#    1. Arma 3 installiert
#    2. Arma 3 → Eigenschaften → Kompatibilität → "Proton Experimental" erzwingen
#       und das Spiel EINMAL starten und wieder schließen
#  Den Rest erledigt das Skript.
#
#  Das Skript ändert nur den Proton-Ordner von Arma 3 – nichts am System.
# ============================================================================
set -euo pipefail

APPID=107410
BE_APPID=1161040   # Proton BattlEye Runtime
INSTALL_DIR="$HOME/.local/share/lyl-linux"
GITHUB_API="https://api.github.com/repos/lyl-gg/Launcher/releases/latest"

ok()   { printf '\e[1;32m✔\e[0m %s\n' "$*"; }
info() { printf '\e[1;34m➜\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!\e[0m %s\n' "$*"; }
die()  { printf '\n\e[1;31m✘ %s\e[0m\n\n' "$*"; read -rp "Enter zum Beenden ..." _ || true; exit 1; }

echo
echo "  ===  LyL-Launcher für Linux – Installation  ==="
echo

# ---------- Steam finden ----------
STEAM_ROOT=""
for c in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.steam/root"; do
  [[ -f "$c/steamapps/libraryfolders.vdf" ]] && { STEAM_ROOT="$(readlink -f "$c")"; break; }
done
if [[ -z "$STEAM_ROOT" ]]; then
  [[ -d "$HOME/.var/app/com.valvesoftware.Steam" ]] \
    && die "Flatpak-Steam wird nicht unterstützt. Bitte Steam aus den Paketquellen der Distribution nutzen." \
    || die "Steam wurde nicht gefunden."
fi
ok "Steam: $STEAM_ROOT"

# ---------- Arma 3 finden ----------
ARMA_LIB=""
while IFS= read -r lib; do
  [[ -f "$lib/steamapps/appmanifest_${APPID}.acf" ]] && { ARMA_LIB="$lib"; break; }
done < <(grep -oP '"path"\s+"\K[^"]+' "$STEAM_ROOT/steamapps/libraryfolders.vdf"; echo "$STEAM_ROOT")
[[ -n "$ARMA_LIB" ]] || die "Arma 3 ist nicht installiert."
ARMA_DIR="$ARMA_LIB/steamapps/common/Arma 3"
COMPAT="$ARMA_LIB/steamapps/compatdata/$APPID"
PREFIX="$COMPAT/pfx"
ok "Arma 3: $ARMA_DIR"

[[ -d "$PREFIX/drive_c" ]] || die "Arma 3 wurde noch nie mit Proton gestartet.
   In Steam: Arma 3 → Eigenschaften → Kompatibilität → Proton erzwingen,
   Arma 3 einmal starten, schließen – dann dieses Skript nochmal ausführen."

# ---------- Proton finden ----------
PROTON=""
if [[ -f "$COMPAT/config_info" ]]; then
  d="$(grep -m1 -oP '^/.*?(?=/files/|/dist/)' "$COMPAT/config_info" || true)"
  [[ -x "$d/proton" ]] && PROTON="$d"
fi
if [[ -z "$PROTON" ]]; then
  for d in "$STEAM_ROOT/steamapps/common/Proton - Experimental" \
           $(ls -d "$STEAM_ROOT"/compatibilitytools.d/*/ "$STEAM_ROOT"/steamapps/common/Proton*/ 2>/dev/null | sort -rV); do
    [[ -x "${d%/}/proton" ]] && { PROTON="${d%/}"; break; }
  done
fi
[[ -n "$PROTON" ]] || die "Keine Proton-Version gefunden."
ok "Proton: $(basename "$PROTON")"

# ---------- Steam muss laufen ----------
if ! pgrep -x steam >/dev/null; then
  info "Starte Steam ..."
  (steam -silent >/dev/null 2>&1 &)
  for _ in $(seq 1 60); do pgrep -x steam >/dev/null && break; sleep 1; done
  sleep 15
fi

# ---------- Proton BattlEye Runtime ----------
find_be() {
  local d
  for d in "$STEAM_ROOT/steamapps/common/Proton BattlEye Runtime" "$ARMA_LIB/steamapps/common/Proton BattlEye Runtime"; do
    [[ -d "$d" ]] && { echo "$d"; return 0; }
  done
  return 1
}
if ! find_be >/dev/null; then
  info "Proton BattlEye Runtime fehlt – Steam öffnet jetzt den Installationsdialog."
  info "Bitte dort auf \"Installieren\" klicken. Ich warte ..."
  xdg-open "steam://install/$BE_APPID" >/dev/null 2>&1 || steam "steam://install/$BE_APPID" >/dev/null 2>&1 &
  for _ in $(seq 1 300); do find_be >/dev/null && break; sleep 2; done
  find_be >/dev/null || die "BattlEye Runtime wurde nicht installiert. In Steam unter Bibliothek → Tools installieren und Skript erneut starten."
  sleep 5
fi
ok "BattlEye Runtime: vorhanden"

# ---------- Hilfsfunktion: Programm im Arma-Prefix ausführen ----------
proton_run() {
  STEAM_COMPAT_DATA_PATH="$COMPAT" \
  STEAM_COMPAT_CLIENT_INSTALL_PATH="$STEAM_ROOT" \
  STEAM_COMPAT_INSTALL_PATH="$ARMA_DIR" \
  STEAM_COMPAT_LIBRARY_PATHS="$ARMA_LIB/steamapps" \
  SteamAppId="$APPID" SteamGameId="$APPID" \
    "$PROTON/proton" run "$@"
}

# ---------- Launcher-Installer besorgen ----------
find_launcher() {
  find "$PREFIX/drive_c/users" -iname 'LyL-Launcher.exe' -print -quit 2>/dev/null | grep .
}

SETUP="${1:-}"
if [[ -z "$SETUP" ]] && ! find_launcher >/dev/null; then
  # 1) im Downloads-Ordner suchen
  for dl in "$HOME/Downloads" "$(xdg-user-dir DOWNLOAD 2>/dev/null || true)"; do
    [[ -d "$dl" ]] || continue
    SETUP="$(ls -t "$dl"/*[Ll]y[Ll]*.exe "$dl"/Launcher*.exe 2>/dev/null | head -1 || true)"
    [[ -n "$SETUP" ]] && break
  done
  # 2) sonst offizielle Version von GitHub (lyl-gg/Launcher) laden
  if [[ -z "$SETUP" ]]; then
    info "Lade aktuellen LyL-Launcher von GitHub (lyl-gg/Launcher) ..."
    url="$(curl -fsSL "$GITHUB_API" | grep -oP '"browser_download_url":\s*"\K[^"]+\.exe' | head -1 || true)"
    [[ -n "$url" ]] || die "Download fehlgeschlagen. Lade den Launcher von lyl.gg herunter und starte:
   bash lyl-install.sh /pfad/zur/Launcher.exe"
    SETUP="$(mktemp -d)/LyL-Setup.exe"
    curl -fL --progress-bar -o "$SETUP" "$url" || die "Download fehlgeschlagen."
  fi
fi

if [[ -n "$SETUP" ]]; then
  [[ -f "$SETUP" ]] || die "Datei nicht gefunden: $SETUP"
  info "Installiere LyL-Launcher in den Arma-3-Prefix ($(basename "$SETUP")) ..."
  proton_run "$SETUP" /S >/dev/null 2>&1 || true
  for _ in $(seq 1 60); do find_launcher >/dev/null && break; sleep 2; done
fi
LAUNCHER="$(find_launcher)" || die "LyL-Launcher konnte nicht installiert werden."
ok "Launcher: installiert"

# ---------- Echte Daten für den Launcher bereitstellen ----------
info "Richte Arma-Pfad und Steam-Daten ein ..."
P="$(readlink -f "$ARMA_DIR")"; ARMA_W="Z:${P//\//\\\\}"
REG="$(mktemp --suffix=.reg)"
{
  echo "REGEDIT4"
  for k in 'Software\\Wow6432Node\\bohemia interactive\\arma 3' 'Software\\bohemia interactive\\arma 3'; do
    printf '\n[HKEY_LOCAL_MACHINE\\%s]\n"main"="%s"\n' "$k" "$ARMA_W"
  done
  for k in 'Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Steam App 107410' \
           'Software\\Wow6432Node\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Steam App 107410'; do
    printf '\n[HKEY_LOCAL_MACHINE\\%s]\n"InstallLocation"="%s"\n' "$k" "$ARMA_W"
  done
  printf '\n[HKEY_CURRENT_USER\\Software\\Valve\\Steam]\n"SteamPath"="c:/program files (x86)/steam"\n'
  for id64 in $(grep -oP '^\s*"\K7656119\d{10}(?=")' "$STEAM_ROOT/config/loginusers.vdf" 2>/dev/null || true); do
    printf '\n[HKEY_CURRENT_USER\\Software\\Valve\\Steam\\Users\\%s]\n' "$(( id64 - 76561197960265728 ))"
  done
} > "$REG"
proton_run regedit /S "Z:${REG//\//\\}" >/dev/null 2>&1 || warn "Registry-Import meldete einen Fehler."
rm -f "$REG"

PSTEAM="$PREFIX/drive_c/Program Files (x86)/Steam"
mkdir -p "$PSTEAM"
for d in logs config; do
  [[ -L "$PSTEAM/$d" ]] && continue
  [[ -e "$PSTEAM/$d" ]] && mv "$PSTEAM/$d" "$PSTEAM/$d.proton-backup"
  ln -s "$STEAM_ROOT/$d" "$PSTEAM/$d"
done
ok "Arma-Pfad und Steam-Daten eingerichtet"

# ---------- Startskript + Menüeintrag ----------
mkdir -p "$INSTALL_DIR" "$HOME/.local/share/applications"
SELF_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
if [[ -f "$SELF_DIR/lyl-start.sh" ]]; then
  cp "$SELF_DIR/lyl-start.sh" "$INSTALL_DIR/lyl-start.sh"
else
  die "lyl-start.sh muss im selben Ordner wie lyl-install.sh liegen."
fi
chmod +x "$INSTALL_DIR/lyl-start.sh"

ICON="steam_icon_$APPID"

cat > "$HOME/.local/share/applications/lyl-launcher-linux.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=LyL Launcher
Comment=Live Your Life – Arma 3 Launcher (Proton)
Exec="$INSTALL_DIR/lyl-start.sh"
Icon=$ICON
Terminal=false
Categories=Game;
EOF
DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
if [[ -d "$DESKTOP_DIR" ]]; then
  cp "$HOME/.local/share/applications/lyl-launcher-linux.desktop" "$DESKTOP_DIR/LyL Launcher.desktop"
  chmod +x "$DESKTOP_DIR/LyL Launcher.desktop"
  gio set "$DESKTOP_DIR/LyL Launcher.desktop" metadata::trusted true 2>/dev/null || true
fi
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
ok "Startmenü- und Desktop-Verknüpfung \"LyL Launcher\" angelegt"

echo
echo "  ===  Fertig!  ==="
echo "  Starte ab jetzt einfach \"LyL Launcher\" aus dem Startmenü oder vom Desktop."
echo "  (Nicht mehr über Wine / alte .lnk-Verknüpfungen starten!)"
echo
read -rp "Jetzt starten? [J/n] " a || true
[[ "${a,,}" == "n" ]] || exec "$INSTALL_DIR/lyl-start.sh"
