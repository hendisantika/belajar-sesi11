#!/usr/bin/env bash
# Mematikan lab. Tambahkan --volumes untuk menghapus data (mulai dari nol).
source "$(dirname "$0")/_lib.sh"
"${DC[@]}" --profile restore down "$@"
