#!/bin/sh
export PYTHONPATH="/app/share/desktop-shortcut-manager${PYTHONPATH:+:$PYTHONPATH}"
cd /app/share/desktop-shortcut-manager || exit 1
exec python3 /app/share/desktop-shortcut-manager/manager.py "$@"
