#!/bin/zsh
set -eu
project_root="${0:A:h:h}"
cd "$project_root"
"$project_root/backend/.venv/bin/python" -m backend.setup_telegram
printf '\nTugadi. Oynani yopishingiz mumkin.\n'
read -r '?Enter bosing: '
