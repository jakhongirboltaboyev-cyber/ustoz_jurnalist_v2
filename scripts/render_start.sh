#!/bin/sh
set -eu
# Explicit opt-in only. Restored schemas must be adopted in a separate step.
if [ "${RUN_CLOUD_MIGRATIONS:-0}" = "1" ]; then
  python -m backend.cloud_migrate
fi
exec python -m backend.cloud_start
