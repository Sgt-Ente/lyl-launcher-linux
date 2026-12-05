#!/usr/bin/env bash
# ============================================================================
#  LyL-Launcher (Live Your Life / Arma 3) für Linux – START
#  Startet den Launcher über Proton MIT BattlEye-Runtime (sonst Absturz beim Joinen).
#
#  Optional:  lyl-start.sh swiftshader   (falls das Fenster schwarz bleibt)
#             lyl-start.sh normal        (volle GPU-Beschleunigung)
# ============================================================================
set -uo pipefail
APPID=107410
LOG_DIR="$HOME/.local/share/lyl-linux/logs"; mkdir -p "$LOG_DIR"

notify() { notify-send "LyL Launcher" "$1" 2>/dev/null || echo "$1"; }
die()    { notify "Fehler: $1"; echo "FEHLER: $1" >&2; exit 1; }

# Steam
STEAM_ROOT=""
for c in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.steam/root"; do
  [[ -f "$c/steamapps/libraryfolders.vdf" ]] && { STEAM_ROOT="$(readlink -f "$c")"; break; }
done
[[ -n "$STEAM_ROOT" ]] || die "Steam nicht gefunden."

# Arma 3
ARMA_LIB=""
while IFS= read -r lib; do
  [[ -f "$lib/steamapps/appmanifest_${APPID}.acf" ]] && { ARMA_LIB="$lib"; break; }
done < <(grep -oP '"path"\s+"\K[^"]+' "$STEAM_ROOT/steamapps/libraryfolders.vdf"; echo "$STEAM_ROOT")
[[ -n "$ARMA_LIB" ]] || die "Arma 3 nicht gefunden."
COMPAT="$ARMA_LIB/steamapps/compatdata/$APPID"

# Proton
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
[[ -n "$PROTON" ]] || die "Proton nicht gefunden."

# BattlEye Runtime
BE=""
for d in "$STEAM_ROOT/steamapps/common/Proton BattlEye Runtime" "$ARMA_LIB/steamapps/common/Proton BattlEye Runtime"; do
  [[ -d "$d" ]] && { BE="$d"; break; }
done
[[ -n "$BE" ]] || die "Proton BattlEye Runtime fehlt – bitte lyl-install.sh erneut ausführen."

# Launcher
LAUNCHER="$(find "$COMPAT/pfx/drive_c/users" -iname 'LyL-Launcher.exe' -print -quit 2>/dev/null)"
[[ -n "$LAUNCHER" ]] || die "LyL-Launcher nicht installiert – bitte lyl-install.sh ausführen."

# Schon offen?
pgrep -f 'LyL-Launcher.exe' >/dev/null && { notify "Der LyL Launcher läuft bereits."; exit 0; }

# Steam starten, falls nötig
if ! pgrep -x steam >/dev/null; then
  notify "Steam wird gestartet ..."
  (steam -silent >/dev/null 2>&1 &)
  for _ in $(seq 1 60); do pgrep -x steam >/dev/null && break; sleep 1; done
  sleep 15
fi

# Chromium-Optionen gegen schwarzes Fenster
case "${1:-gpu-off}" in
  gpu-off)     FLAGS=(--disable-gpu --disable-gpu-compositing --disable-direct-composition --in-process-gpu) ;;
  swiftshader) FLAGS=(--use-angle=swiftshader --use-gl=angle --disable-direct-composition --in-process-gpu) ;;
  normal)      FLAGS=() ;;
  *)           FLAGS=() ;;
esac

LOG="$LOG_DIR/start-$(date +%Y%m%d-%H%M%S).log"
ls -t "$LOG_DIR"/start-*.log 2>/dev/null | tail -n +6 | xargs -r rm -f   # nur die letzten 5 Logs behalten

STEAM_COMPAT_DATA_PATH="$COMPAT" \
STEAM_COMPAT_CLIENT_INSTALL_PATH="$STEAM_ROOT" \
STEAM_COMPAT_INSTALL_PATH="$ARMA_LIB/steamapps/common/Arma 3" \
STEAM_COMPAT_LIBRARY_PATHS="$ARMA_LIB/steamapps" \
SteamAppId="$APPID" SteamGameId="$APPID" \
PROTON_BATTLEYE_RUNTIME="$BE" \
  "$PROTON/proton" run "$LAUNCHER" "${FLAGS[@]}" >"$LOG" 2>&1
