#!/bin/zsh
# ============================================================================
#  release.sh – baut das Installationspaket und veröffentlicht es auf GitHub
#
#    ./release.sh 1.2.0             Paket nur bauen (landet in dist/)
#    ./release.sh 1.2.0 --publish   Version setzen, committen, taggen, pushen
#                                   und das GitHub-Release mit Paket anlegen
#
#  Vorher im CHANGELOG.md einen Abschnitt „## [1.2.0] – Datum“ anlegen –
#  er wird zu den Release-Notizen auf GitHub.
#
#  Das Paket (tresorli-<version>.zip) enthält das Programm, install.sh,
#  die fertig gebaute App (Apple Silicon + Intel) und die App-Quellen.
#  'tresorli update' und die App laden es von dort.
# ============================================================================
set -e
HERE="${0:A:h}"; cd "$HERE"
VER="$1"; PUBLISH=0; [[ "$2" == --publish ]] && PUBLISH=1
[[ "$VER" == <->.<->.<-> ]] || { print "Aufruf: ./release.sh 1.2.0 [--publish]"; exit 1; }

if (( PUBLISH )); then
  [[ -z "$(git status --porcelain)" ]] || { print "Erst alle Änderungen committen."; exit 1; }
  git rev-parse -q --verify "refs/tags/v$VER" >/dev/null && { print "Tag v$VER gibt es schon."; exit 1; }
  command -v gh >/dev/null || { print "GitHub-CLI fehlt: brew install gh && gh auth login"; exit 1; }
fi

# Release-Notizen = Abschnitt dieser Version im CHANGELOG.md
notes=$(awk -v v="$VER" '
  /^## \[/ { if (on) exit; if (index($0, "## [" v "]") == 1) { on = 1; next } }
  on { print }' CHANGELOG.md | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')
if [[ -z "${notes//[[:space:]]/}" ]]; then
  print "Im CHANGELOG.md fehlt ein Abschnitt „## [$VER] – Datum“."; (( PUBLISH )) && exit 1
fi

# Version eintragen
sed -i '' "s/^TRESORLI_VERSION=\"[^\"]*\"/TRESORLI_VERSION=\"$VER\"/" tresorli
zsh -n tresorli

# App für beide Prozessoren bauen
zsh app/build.sh --no-install --universal

# Paket zusammenstellen
rm -rf dist; mkdir -p dist/tresorli/app
cp tresorli install.sh README.md CHANGELOG.md dist/tresorli/
cp app/Tresorli.swift app/build.sh dist/tresorli/app/
ditto app/build/Tresorli.app dist/tresorli/Tresorli.app
(cd dist && ditto -c -k --keepParent tresorli "tresorli-$VER.zip")
# Übergangspaket für Installationen von vor der Umbenennung (ssd-backup ≤ 1.1):
# deren Update sucht "ssd-backup-*.zip" mit Ordner "ssd-backup/" und Datei "ssd-backup"
mv dist/tresorli dist/ssd-backup && cp dist/ssd-backup/tresorli dist/ssd-backup/ssd-backup
(cd dist && ditto -c -k --keepParent ssd-backup "ssd-backup-$VER.zip")
rm -rf dist/ssd-backup
cp get.sh dist/
print "Paket: $HERE/dist/tresorli-$VER.zip (+ Übergangspaket ssd-backup-$VER.zip)"

if (( PUBLISH )); then
  if [[ -n "$(git status --porcelain tresorli)" ]]; then
    git commit -q -m "Version $VER" tresorli
  fi
  git tag -a "v$VER" -m "Version $VER"
  git push -q && git push -q origin "v$VER"
  print -r -- "$notes" > dist/notes.md
  gh release create "v$VER" "dist/tresorli-$VER.zip" "dist/ssd-backup-$VER.zip" dist/get.sh \
    --title "Version $VER" --notes-file dist/notes.md
  print "Veröffentlicht: Version $VER"
fi
