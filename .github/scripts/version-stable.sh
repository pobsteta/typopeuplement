#!/bin/sh
# La version de DESCRIPTION doit-elle être publiée ? Mêmes règles que nemeton (ADR 0017,
# note du 2026-12-29) : seule une version stable AAAA.MM.N l'est ; AAAA.MM.N.9000 ne publie rien.
# Usage : version-stable.sh [DESCRIPTION [NEWS.md]]
# Sortie : « release: vAAAA.MM.N » ou « pas de release: <raison> », code 0.
# Code 1 : version stable différente de la tête de NEWS.md.
V=$(sed -n 's/^Version:[[:space:]]*//p' "${1:-DESCRIPTION}" | tr -d ' \r')
if ! printf '%s\n' "$V" | grep -Eq '^[0-9]{4}\.[0-9]{1,2}\.[0-9]+$'; then
  echo "pas de release: version « $V » non stable"; exit 0
fi
TETE=$(grep -m1 '^# ' "${2:-NEWS.md}" 2>/dev/null)
if [ "$TETE" != "# typopeuplement $V" ]; then
  echo "erreur : DESCRIPTION porte $V, la tête de NEWS.md est « $TETE »" >&2; exit 1
fi
echo "release: v$V"
