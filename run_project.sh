#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
MYSQL=${MYSQL_BIN:-/opt/miniconda3/bin/mysql}
if [[ ! -x "$MYSQL" ]]; then MYSQL=$(command -v mysql || true); fi
if [[ -z "$MYSQL" ]]; then echo 'MySQL client not found.'; exit 1; fi
printf 'WARNING: this will permanently replace the shop database on 127.0.0.1:3306.\nOnly proceed if it contains assignment data and you have backed up anything needed.\nType RESET SHOP to continue: '
read -r confirm
[[ "$confirm" == 'RESET SHOP' ]] || { echo 'Cancelled.'; exit 0; }
printf 'Run optional index benchmark too? [y/N]: '
read -r benchmark
mkdir -p local_output
# A single authenticated client session; no password is stored by this script.
{
 for n in 01 02 03 04 06; do
   for f in sql/"$n"_*.sql; do printf '\nSELECT '\''Running %s'\'' AS script_stage;\n' "$f"; cat "$f"; printf '\n'; done
 done
 if [[ "$benchmark" == y || "$benchmark" == Y ]]; then cat sql/05_index_evidence.sql; fi
 printf '\nSHOW FULL TABLES FROM shop;\nSHOW TRIGGERS FROM shop;\n'
} | "$MYSQL" --protocol=TCP --host=127.0.0.1 --port=3306 --user=root --password --default-character-set=utf8mb4 --table --show-warnings --verbose 2>&1 | tee local_output/run.log
printf '\nSQL execution finished. Review local_output/run.log for all ten REFUSED outcomes and verification values.\n'
