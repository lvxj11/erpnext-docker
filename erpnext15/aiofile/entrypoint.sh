#!/bin/bash
set -euo pipefail

BENCH_DIR=/home/frappe/frappe-bench
SITE_NAME=site1.local
VERSION_FILE="${BENCH_DIR}/sites/.image_version"
BACKUP_ROOT="${BENCH_DIR}/backups"
CURRENT_VERSION="${ERPNEXT_IMAGE_VERSION:-unknown}"
KEEP_BACKUPS="${MIGRATION_BACKUP_KEEP:-2}"

case "$KEEP_BACKUPS" in
    ''|*[!0-9]*) KEEP_BACKUPS=2 ;;
esac
if [ "$KEEP_BACKUPS" -lt 1 ]; then
    KEEP_BACKUPS=1
fi

TEMP_SUPERVISOR_PID=""

log() {
    printf '[entrypoint] %s\n' "$*"
}

cleanup() {
    if [ -n "$TEMP_SUPERVISOR_PID" ] && kill -0 "$TEMP_SUPERVISOR_PID" 2>/dev/null; then
        log "Stopping temporary MariaDB and Redis"
        kill -TERM "$TEMP_SUPERVISOR_PID" 2>/dev/null || true
        wait "$TEMP_SUPERVISOR_PID" || true
        TEMP_SUPERVISOR_PID=""
    fi
}
trap cleanup EXIT INT TERM

if [ -f "$VERSION_FILE" ]; then
    PREVIOUS_VERSION="$(tr -d '\r\n' < "$VERSION_FILE")"
else
    PREVIOUS_VERSION="unknown"
fi

if [ "$PREVIOUS_VERSION" = "$CURRENT_VERSION" ]; then
    trap - EXIT INT TERM
    exec /usr/bin/supervisord -n -c /etc/supervisor/supervisord.conf
fi

log "Image version changed: ${PREVIOUS_VERSION} -> ${CURRENT_VERSION}; running pre-migration backup and migrate"

mkdir -p "$BACKUP_ROOT"
chown frappe:frappe "$BACKUP_ROOT"

log "Starting temporary MariaDB and Redis"
/usr/bin/supervisord -n -c /aiofile/supervisord-migrate.conf &
TEMP_SUPERVISOR_PID=$!

wait-for-it -q -t 60 127.0.0.1:3306
wait-for-it -q -t 60 127.0.0.1:11000
wait-for-it -q -t 60 127.0.0.1:13000

backup_dir="${BACKUP_ROOT}/migration-$(date +%Y%m%d-%H%M%S)"
log "Creating pre-migration backup at ${backup_dir}"
if ! su -s /bin/bash frappe -c "export HOME=/home/frappe; cd '${BENCH_DIR}' && /usr/local/bin/bench --site '${SITE_NAME}' backup --with-files --backup-path '${backup_dir}'"; then
    log "Pre-migration backup failed; aborting before migration"
    exit 1
fi

if ! find "$backup_dir" -maxdepth 1 -type f -name '*-database*.sql.gz' -size +0c | grep -q .; then
    log "Pre-migration backup verification failed: database dump not found in ${backup_dir}"
    exit 1
fi

log "Running bench migrate for ${SITE_NAME}"
if ! su -s /bin/bash frappe -c "export HOME=/home/frappe; cd '${BENCH_DIR}' && /usr/local/bin/bench --site '${SITE_NAME}' migrate"; then
    log "Migration failed; backup kept at ${backup_dir}"
    exit 1
fi

log "Rebuilding frontend assets"
if ! su -s /bin/bash frappe -c "export HOME=/home/frappe; cd '${BENCH_DIR}' && /usr/local/bin/bench build"; then
    log "Asset build failed; backup kept at ${backup_dir}"
    exit 1
fi

printf '%s\n' "$CURRENT_VERSION" > "$VERSION_FILE"
chown frappe:frappe "$VERSION_FILE"

mapfile -t backups < <(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d -name 'migration-*' -printf '%T@ %p\n' | sort -rn | cut -d' ' -f2-)
if [ "${#backups[@]}" -gt "$KEEP_BACKUPS" ]; then
    for old_backup in "${backups[@]:$KEEP_BACKUPS}"; do
        log "Pruning old migration backup: ${old_backup}"
        rm -rf -- "$old_backup"
    done
fi

cleanup
trap - EXIT INT TERM
log "Migration completed; starting services"
exec /usr/bin/supervisord -n -c /etc/supervisor/supervisord.conf
