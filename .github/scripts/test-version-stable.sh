#!/bin/sh
# Tests de version-stable.sh, et garde-fou sur la DESCRIPTION et le NEWS.md du dépôt.
D="$(cd "$(dirname "$0")" && pwd)"
S="$D/version-stable.sh"
ECHECS=0
verifie() { # nom attendu obtenu
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "ECHEC $1 : attendu '$2', obtenu '$3'"; ECHECS=$((ECHECS+1)); fi
}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cas() { echo "Version: $1" > "$T/D"; echo "# typopeuplement $2" > "$T/N"; "$S" "$T/D" "$T/N" 2>/dev/null; }
verifie "stable : release" "release: v2026.12.9" "$(cas 2026.12.9 2026.12.9)"
verifie ".9000 : rien" "pas de release: version « 2026.12.8.9000 » non stable" "$(cas 2026.12.8.9000 2026.12.8.9000)"
verifie "0.1.0 : rien" "pas de release: version « 0.1.0 » non stable" "$(cas 0.1.0 0.1.0)"
cas 2026.12.9 2026.12.8.9000 >/dev/null; verifie "NEWS en retard : échec" 1 "$?"
"$S" "$D/../../DESCRIPTION" "$D/../../NEWS.md" >/dev/null; verifie "dépôt cohérent" 0 "$?"
grep -q 'version-stable.sh' "$D/../workflows/release.yml"; verifie "release.yml passe par ce script" 0 "$?"
if [ "$ECHECS" -eq 0 ]; then echo "Tous les tests passent."; else echo "$ECHECS échec(s)."; exit 1; fi
