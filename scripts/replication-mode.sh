#!/usr/bin/env bash
# Ubah mode replikasi: ./scripts/replication-mode.sh sync|async
source "$(dirname "$0")/_lib.sh"

case "${1:-}" in
  sync)  VALUE="FIRST 1 (replica1)" ;;
  async) VALUE="" ;;
  *) echo "Pakai: $0 sync|async" >&2; exit 1 ;;
esac

log "synchronous_standby_names = '$VALUE'"
psql_primary postgres -c "ALTER SYSTEM SET synchronous_standby_names = '$VALUE';" -c "SELECT pg_reload_conf();" >/dev/null
sleep 1
psql_primary postgres -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
