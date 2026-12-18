#!/usr/bin/env bash
# Exports REDLINE for Windows, Linux and macOS and packs one zip per platform, ready for a GitHub release.
# Usage: tools/export_all.sh <version> [path/to/godot]
# Output: exports/v<version>/REDLINE_Windows.zip, REDLINE_Linux.zip, REDLINE_macOS.zip,
#         REDLINE_Server_Windows.zip, REDLINE_Server_Linux.zip (dedicated server, 0.9.0)
# (stable file names so .../releases/latest/download/REDLINE_<OS>.zip always points to the newest build)
set -e
cd "$(dirname "$0")/.."
V="${1:?version, e.g. 0.4.0}"
G="${2:-godot}"
OUT="exports/v$V"
TMP="$(mktemp -d)"
mkdir -p "$OUT" "$TMP/win" "$TMP/linux"

readme() {  # $1 = platform text
cat <<TXT
REDLINE Alpha $V
================
Fast, bloody, style-driven arena FPS.

$1

LAN co-op (up to 4 players): main menu -> MULTIPLAYER. One player hosts, the others pick the game
from the LAN list (or type the host's IP). Allow REDLINE through your firewall (UDP ports 24565 and 24566).

Controls: WASD move, Space jump, Shift dash, Ctrl slide/slam, LMB/RMB fire/alt, 1-5 weapons,
F punch/parry, E grapple, G switch arm, Esc pause. All keys can be rebound in Settings.
TXT
}

echo "== Windows"
"$G" --headless --path . --export-release "Windows Desktop" "$TMP/win/REDLINE.exe"
readme "Windows: run REDLINE.exe. If SmartScreen warns, click 'More info' -> 'Run anyway' (the build is unsigned)." > "$TMP/win/README.txt"
(cd "$TMP/win" && zip -q -9 "$OLDPWD/$OUT/REDLINE_Windows.zip" REDLINE.exe README.txt)

echo "== Linux"
"$G" --headless --path . --export-release "Linux" "$TMP/linux/REDLINE.x86_64"
chmod +x "$TMP/linux/REDLINE.x86_64"
readme "Linux (x86_64): unzip, then run ./REDLINE.x86_64 (chmod +x it if your unzip dropped the flag). Needs Vulkan or OpenGL 3.3 drivers." > "$TMP/linux/README.txt"
(cd "$TMP/linux" && zip -q -9 "$OLDPWD/$OUT/REDLINE_Linux.zip" REDLINE.x86_64 README.txt)

echo "== macOS"
"$G" --headless --path . --export-release "macOS" "$TMP/REDLINE_macOS_raw.zip"
mkdir -p "$TMP/mac" && (cd "$TMP/mac" && unzip -q "$TMP/REDLINE_macOS_raw.zip")
readme "macOS (Intel + Apple Silicon): unzip and open REDLINE.app. It is not notarized: the first time, right-click the app -> Open -> Open (or run: xattr -dr com.apple.quarantine REDLINE.app)." > "$TMP/mac/README.txt"
(cd "$TMP/mac" && zip -q -9 -r -y "$OLDPWD/$OUT/REDLINE_macOS.zip" REDLINE.app README.txt)

# ---- 0.9.0 dedicated server (headless, no graphics): Windows + Linux
server_readme() {  # $1 = how to start
cat <<TXT
REDLINE Dedicated Server $V
===========================
Headless co-op server for REDLINE $V (players must run the same version).

$1

Settings: edit server.cfg next to the server (name, port, difficulty 0-4), or pass
  --name="My Server" --port=24565 --difficulty=2
Players find it in MULTIPLAYER -> JOIN (LAN list, marked SERVER) or type its IP.
Open UDP 24565 (game) and 24566 (LAN discovery) in the firewall / router.
The run starts when every connected player is READY, restarts 15 s after a game over and
returns to the lobby 60 s after the last player leaves. Players who drop (crash) can rejoin
the running game from the same IP: their upgrades come back.
TXT
}
server_cfg() {
cat <<CFG
[server]
name="REDLINE SERVER"
port=24565
; 0 HARMLESS, 1 LENIENT, 2 STANDARD, 3 VIOLENT, 4 BRUTAL
difficulty=2
CFG
}
mkdir -p "$TMP/swin" "$TMP/slinux"
echo "== Windows Server"
"$G" --headless --path . --export-release "Windows Server" "$TMP/swin/REDLINE_Server.exe"
printf '@echo off\r\ncd /d "%%~dp0"\r\nREDLINE_Server.console.exe --headless -- --server %%*\r\npause\r\n' > "$TMP/swin/start_server.bat"
server_readme "Windows: double-click start_server.bat (a console window shows the log)." > "$TMP/swin/README.txt"
server_cfg > "$TMP/swin/server.cfg"
(cd "$TMP/swin" && zip -q -9 "$OLDPWD/$OUT/REDLINE_Server_Windows.zip" ./*)
echo "== Linux Server"
"$G" --headless --path . --export-release "Linux Server" "$TMP/slinux/REDLINE_Server.x86_64"
chmod +x "$TMP/slinux/REDLINE_Server.x86_64"
printf '#!/bin/sh\ncd "$(dirname "$0")"\nexec ./REDLINE_Server.x86_64 --headless -- --server "$@"\n' > "$TMP/slinux/start_server.sh"
chmod +x "$TMP/slinux/start_server.sh"
server_readme "Linux (x86_64): ./start_server.sh  (runs in the foreground; use screen/tmux/systemd to keep it up)." > "$TMP/slinux/README.txt"
server_cfg > "$TMP/slinux/server.cfg"
(cd "$TMP/slinux" && zip -q -9 "$OLDPWD/$OUT/REDLINE_Server_Linux.zip" ./*)

rm -rf "$TMP"
ls -la "$OUT"
