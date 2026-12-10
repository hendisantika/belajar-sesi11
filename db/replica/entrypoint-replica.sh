#!/bin/sh
# Entrypoint replica: bila data directory kosong, salin data dari primary dengan
# pg_basebackup -R (membuat standby.signal + primary_conninfo), lalu jalankan postgres.
set -eu

PGDATA="${PGDATA:-/var/lib/postgresql/19/docker}"   # di-set oleh image postgres:19

if [ ! -s "$PGDATA/PG_VERSION" ]; then
  echo "[replica] Menunggu primary ${PRIMARY_HOST} ..."
  until pg_isready -h "$PRIMARY_HOST" -p 5432 -U replicator >/dev/null 2>&1; do sleep 1; done

  mkdir -p "$PGDATA"
  chown postgres:postgres "$(dirname "$PGDATA")" "$PGDATA"
  chmod 700 "$PGDATA"

  echo "[replica] pg_basebackup dari primary (slot replica1) ..."
  # -R  : tulis standby.signal + primary_conninfo
  # -X stream : ikut stream WAL selama backup
  # -S replica1 : pakai physical replication slot yang dibuat di primary
  PGPASSWORD="$REPLICATOR_PASS" gosu postgres \
    pg_basebackup -h "$PRIMARY_HOST" -U replicator -D "$PGDATA" -R -X stream -S replica1 -P
  echo "[replica] Basebackup selesai."
fi

exec docker-entrypoint.sh "$@"
