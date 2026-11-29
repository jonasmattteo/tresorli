#!/bin/zsh
# ============================================================================
#  install.sh – richtet Tresorli ein (Backup nach pCloud) oder aktualisiert es.
#  Kann gefahrlos mehrfach ausgeführt werden: erledigte Schritte werden
#  übersprungen, vorhandene Einstellungen und Ordnerlisten bleiben erhalten.
#
#  install.sh --update   nur Programm + App ersetzen, keine Rückfragen
#                        (wird von 'tresorli update' benutzt)
# ============================================================================
set -e
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

HERE="${0:A:h}"
UPDATE=0; [[ "$1" == --update ]] && UPDATE=1
LABEL="com.user.tresorli"
BIN_DIR="$HOME/bin"
CMD="$BIN_DIR/tresorli"
OLD_SCRIPT="$BIN_DIR/ssd-backup.sh"     # allererste Version
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
CONF_DIR="$HOME/.config/tresorli"
SETTINGS="$CONF_DIR/settings.conf"

step() { print -P "\n%F{cyan}==> $*%f"; }
ok()   { print -P "    %F{green}✓%f $*"; }

# 1) Programme ----------------------------------------------------------------
step "1/8  restic, rclone und jq installieren"
for tool in restic rclone jq; do
  if command -v $tool >/dev/null; then ok "$tool vorhanden"; continue; fi
  if ! command -v brew >/dev/null; then
    print "    Homebrew fehlt. Erst installieren (https://brew.sh):"
    print '    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    print "    und danach dieses Skript erneut starten."
    exit 1
  fi
  brew install $tool
done
if [[ -d /Library/Filesystems/macfuse.fs ]]; then
  ok "macFUSE vorhanden (zum Durchstöbern)"
elif (( ! UPDATE )); then
  read "fuse?    macFUSE installieren? Wird nur zum Durchstöbern im Finder gebraucht. [J/n]: "
  if [[ "$fuse" != [nN]* ]]; then
    brew install --cask macfuse
    print "    Wichtig: unter Systemeinstellungen → Datenschutz & Sicherheit die Systemerweiterung erlauben und den Mac neu starten."
  fi
fi

# Umzug von "ssd-backup" (bis 1.1) auf "Tresorli" -----------------------------
UID_NUM=$(id -u)
OLD_LABEL="com.user.ssd-backup"; OLD_PLIST="$HOME/Library/LaunchAgents/$OLD_LABEL.plist"
OLD_APP_AGENT="$HOME/Library/LaunchAgents/com.user.ssd-backup-app.plist"
had_old_autostart=0; old_app_running=0
if [[ -f "$OLD_PLIST" || -d "$HOME/Applications/SSD-Backup.app" || -d "$HOME/.config/ssd-backup" ]]; then
  step "Umzug: aus SSD-Backup wird Tresorli"
  launchctl bootout "gui/$UID_NUM/$OLD_LABEL" 2>/dev/null || true
  rm -f "$OLD_PLIST"
  if [[ -f "$OLD_APP_AGENT" ]]; then had_old_autostart=1; rm -f "$OLD_APP_AGENT"; fi
  pgrep -x SSD-Backup >/dev/null && old_app_running=1
  pkill -x SSD-Backup 2>/dev/null && sleep 1 || true
  rm -rf "$HOME/Applications/SSD-Backup.app"
  # Einstellungen, Zustand und Protokoll übernimmt der neue Befehl selbst (migrate_legacy)
  [[ -d "$HOME/restic-mount" ]] && ! mount | grep -q " on $HOME/restic-mount " && rmdir "$HOME/restic-mount" 2>/dev/null
  ok "alte App und Automatik entfernt – Einstellungen und Stände bleiben"
fi

# 2) Befehl installieren + Standard-Konfiguration anlegen ----------------------
step "2/8  Befehl 'tresorli' installieren"
mkdir -p "$BIN_DIR" "${PLIST:h}" "$HOME/Library/Logs"
install -m 755 "$HERE/tresorli" "$CMD"
"$CMD" help >/dev/null          # legt ~/.config/tresorli/* an bzw. übernimmt ssd-backup
# alter Befehlsname funktioniert weiter
if [[ -e "$BIN_DIR/ssd-backup" || -L "$BIN_DIR/ssd-backup" ]]; then
  rm -f "$BIN_DIR/ssd-backup"; ln -s "$CMD" "$BIN_DIR/ssd-backup"
  ok "'ssd-backup' ist jetzt ein Verweis auf 'tresorli'"
fi
ok "installiert: $CMD"
ok "Einstellungen: $CONF_DIR"
source "$SETTINGS"

# Werte aus der allerersten Version (ssd-backup.sh) übernehmen
if (( ! UPDATE )) && [[ -f "$OLD_SCRIPT" ]]; then
  old_name=$(sed -n 's/^SSD_NAME="\(.*\)".*/\1/p' "$OLD_SCRIPT" | head -1)
  if [[ -n "$old_name" && "$SSD_NAME" == "MeineSSD" ]]; then
    SSD_NAME="$old_name"
    ok "SSD-Name aus alter Version übernommen: $SSD_NAME"
  fi
fi

set_setting() {   # set_setting KEY WERT
  local tmp="$SETTINGS.tmp"
  awk -v k="$1" -v v="$2" 'BEGIN{FS="="; gsub(/&/, "\\\\&", v)} $1==k {sub(/=[^#]*/, "=\"" v "\"   "); print; next} {print}' "$SETTINGS" > "$tmp"
  mv "$tmp" "$SETTINGS"
}

if (( UPDATE )); then
  print "\n    (Update: Quellen, pCloud, Passwort und Repository bleiben unverändert)"
else
# 3) Quellen (Platten/Ordner) ----------------------------------------------
step "3/8  Was soll gesichert werden?"
if [[ -n "$("$CMD" sources 2>/dev/null | grep -v 'Noch keine')" ]]; then
  "$CMD" sources | sed 's/^/  /'
  ok "Weitere Platten/Ordner: in der App unter „Quellen & Ordner …“ oder mit 'tresorli source add'"
else
  vols=()
  for v in /Volumes/*(N/); do [[ "${v:t}" != "Macintosh HD" ]] && vols+=("${v:t}"); done
  if (( ${#vols} )); then
    print "    Eingehängte Laufwerke:"
    for i in {1..${#vols}}; do print "      $i) ${vols[$i]}"; done
  fi
  read "ans?    Nummer, Name oder Pfad (z. B. ~/Documents) eingeben: "
  if [[ "$ans" == <-> ]] && (( ans >= 1 && ans <= ${#vols} )); then src="/Volumes/${vols[$ans]}"
  elif [[ "$ans" == /* || "$ans" == ~* ]]; then src="${~ans}"
  else src="/Volumes/$ans"; fi
  [[ -n "$ans" ]] || { print "Nichts angegeben – Abbruch."; exit 1; }
  "$CMD" source add "$src" | sed 's/^/    /'
  [[ "$src" == /Volumes/* ]] && set_setting SSD_NAME "${${src#/Volumes/}%%/*}"
fi

# 4) pCloud verbinden ---------------------------------------------------------
step "4/8  pCloud mit rclone verbinden"
if rclone listremotes | grep -qx "${RCLONE_REMOTE}:"; then
  ok "rclone-Remote '$RCLONE_REMOTE' existiert bereits"
else
  read "region?    Liegt dein pCloud-Konto in der EU (e) oder den USA (u)? [e/u]: "
  host="eapi.pcloud.com"; [[ "$region" == [uU]* ]] && host="api.pcloud.com"
  print "    Gleich öffnet sich der Browser – dort bei pCloud anmelden und Zugriff erlauben."
  rclone config create "$RCLONE_REMOTE" pcloud hostname "$host"
  ok "Remote '$RCLONE_REMOTE' angelegt"
fi

# 5) Verschlüsselung + Passwort ---------------------------------------------
step "5/8  Verschlüsselung"
if [[ -z "$PASSWORD_COMMAND" ]] && ! security find-generic-password -a "$USER" -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1; then
  print "    Verschlüsselt (empfohlen): Stände pro Tag, platzsparend, nur mit Passwort lesbar."
  print "    Unverschlüsselt: normale Dateien in pCloud, im pCloud-Web direkt ansehbar."
  read "enc?    Backup verschlüsseln? [J/n]: "
  if [[ "$enc" == [nN]* ]]; then "$CMD" set ENCRYPTION 0; ENCRYPTION=0; else "$CMD" set ENCRYPTION 1; ENCRYPTION=1; fi
fi
if (( ! ${ENCRYPTION:-1} )); then
  ok "unverschlüsselt: lesbare Dateien in pCloud → ${PLAIN_PATH:-Backups/Tresorli-Dateien} (umschaltbar in der App)"
elif [[ -n "$PASSWORD_COMMAND" ]]; then
  ok "eigener PASSWORD_COMMAND in settings.conf"
elif security find-generic-password -a "$USER" -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1; then
  ok "Passwort bereits im Schlüsselbund"
else
  print "    Wähle ein langes Passwort und speichere es ZUSÄTZLICH im Passwort-Manager."
  print "    Ohne dieses Passwort ist das Backup für immer unlesbar!"
  security add-generic-password -a "$USER" -s "$KEYCHAIN_SERVICE" -w
  ok "Passwort gespeichert"
fi

# 6) Repository anlegen -------------------------------------------------------
step "6/8  Backup-Repository auf pCloud"
if (( ! ${ENCRYPTION:-1} )); then
  ok "nicht nötig (unverschlüsselt)"
elif "$CMD" restic cat config >/dev/null 2>&1; then
  ok "Repository existiert bereits (pCloud → $REPO_PATH)"
else
  "$CMD" restic init
  ok "Repository angelegt: pCloud → $REPO_PATH"
fi
fi   # UPDATE

# 7) launchd ------------------------------------------------------------------
step "7/8  Automatik einrichten"
# Zeitplan aus settings.conf (in der App unter ⚙︎ → Einstellungen änderbar)
"$CMD" schedule apply | sed 's/^/    /'
ok "launchd-Job '$LABEL' aktiv"

if [[ -f "$OLD_SCRIPT" ]]; then rm -f "$OLD_SCRIPT"; ok "alte Version ssd-backup.sh entfernt"; fi

# ~/bin in den PATH, damit 'tresorli' überall funktioniert
if (( ! UPDATE )) && [[ ":$PATH:" != *":$BIN_DIR:"* ]] && ! grep -qs 'HOME/bin' "$HOME/.zshrc"; then
  read "addp?    '~/bin' zum PATH in ~/.zshrc hinzufügen (damit 'tresorli' direkt geht)? [J/n]: "
  if [[ "$addp" != [nN]* ]]; then
    print '\nexport PATH="$HOME/bin:$PATH"   # tresorli' >> "$HOME/.zshrc"
    ok "PATH ergänzt – gilt in neuen Terminal-Fenstern"
  fi
fi

# 8) Menüleisten-App ----------------------------------------------------------
step "8/8  Menüleisten-App"
APP_DEST="$HOME/Applications/Tresorli.app"
have_app=0
if [[ -d "$HERE/Tresorli.app" ]]; then
  # fertig gebaute App aus dem Release-Paket
  was_running=0; pgrep -x Tresorli >/dev/null && was_running=1
  mkdir -p "${APP_DEST:h}"
  pkill -x Tresorli 2>/dev/null && sleep 1 || true
  rm -rf "$APP_DEST"
  ditto "$HERE/Tresorli.app" "$APP_DEST"
  xattr -dr com.apple.quarantine "$APP_DEST" 2>/dev/null || true
  (( ! UPDATE || was_running || old_app_running )) && open "$APP_DEST"
  ok "installiert: $APP_DEST"
  have_app=1
elif command -v swiftc >/dev/null; then
  zsh "$HERE/app/build.sh" | sed 's/^/    /'
  have_app=1
else
  print "    ⚠︎ swiftc fehlt – App übersprungen. Installieren mit: xcode-select --install"
fi
if (( have_app )); then
  APP_AGENT="$HOME/Library/LaunchAgents/com.user.tresorli-app.plist"
  if [[ ! -f "$APP_AGENT" ]] && (( ! UPDATE || had_old_autostart )); then
    cat > "$APP_AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.user.tresorli-app</string>
  <key>ProgramArguments</key><array><string>/usr/bin/open</string><string>-g</string><string>$HOME/Applications/Tresorli.app</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
EOF
  fi
  ok "App startet beim Anmelden (abschaltbar im App-Menü ⚙︎)"
fi

if (( UPDATE )); then print -P "\n%F{green}Update fertig – Version $("$CMD" version).%f"; exit 0; fi

print -P "\n%F{green}Fertig!%f"
print "  Hilfe:                       tresorli help"
print "  Weitere Platte/Ordner:       tresorli source add"
print "  Ordner auswählen:            tresorli include add"
print "  Ordner ausschließen:         tresorli exclude add"
print "  Backup jetzt starten:        tresorli run --force"
print "  Fortschritt live ansehen:    tresorli status -w"
