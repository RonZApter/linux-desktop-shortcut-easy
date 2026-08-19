#!/bin/sh
export PYTHONPATH="/usr/share/desktop-shortcut-manager${PYTHONPATH:+:$PYTHONPATH}"
exec python3 /usr/share/desktop-shortcut-manager/manager.py "$@"
