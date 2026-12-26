#!/bin/sh
set -eu
# Explicit opt-in only. Restored schemas must be adopted in a separate step.
if [ "${RUN_CLOUD_MIGRATIONS:-0}" = "1" ]; then
  python -m backend.cloud_migrate
fi
# Idempotent, additive schema for Telegram Mini App only.
python -m backend.mini
exec python -m backend.cloud_start
