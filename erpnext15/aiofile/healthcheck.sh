#!/bin/bash
set -euo pipefail

curl -fsS -o /dev/null http://127.0.0.1/

db_config=/home/frappe/frappe-bench/sites/site1.local/site_config.json
db_user="$(jq -r '.db_user // .db_name' "$db_config")"
db_password="$(jq -r '.db_password' "$db_config")"
mariadb-admin --protocol=tcp -h127.0.0.1 -u"$db_user" -p"$db_password" ping >/dev/null 2>&1

wait-for-it -q -t 2 127.0.0.1:13000
wait-for-it -q -t 2 127.0.0.1:11000

status="$(supervisorctl status)" || exit 1
echo "$status" | awk '$2 != "RUNNING" { print; bad = 1 } END { exit bad }'
