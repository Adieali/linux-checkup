#!/usr/bin/env bash
# Chaque alerte de prometheus/rules/ a un runbook_url, et ce lien vise un fichier du dépôt.
set -euo pipefail
cd "$(dirname "$0")/.."

base=https://github.com/Adieali/linux-checkup/blob/main/
rc=0
for f in prometheus/rules/*.yml; do
  awk -v base="$base" -v file="$f" '
    function finish() { if (name != "" && !seen) { print file ": " name " n'\''a pas de runbook_url"; bad = 1 } }
    /^[[:space:]]*- alert:/ { finish(); name = $3; seen = 0; next }
    /^[[:space:]]*runbook_url:/ {
      seen = 1; url = $2; gsub(/"/, "", url)
      if (index(url, base) != 1) { print file ": " name " : " url " ne vise pas ce dépôt"; bad = 1; next }
      path = substr(url, length(base) + 1)
      if (system("test -f \"" path "\"") != 0) { print file ": " name " : " path " introuvable"; bad = 1 }
    }
    END { finish(); exit bad }
  ' "$f" || rc=1
done
[[ $rc == 0 ]] && echo "Runbooks : chaque alerte a le sien."
exit $rc
