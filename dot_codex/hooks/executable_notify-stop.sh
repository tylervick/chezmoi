#!/usr/bin/env bash
# Codex `notify` program — play a short sound when Codex finishes a turn.
# Codex passes the event JSON as the last argument (not on stdin) and currently
# only emits "agent-turn-complete". No-op if afplay is unavailable (e.g.
# non-macOS). Always exits 0.
set -uo pipefail

case "${*: -1}" in
  *agent-turn-complete*) ;;
  *) exit 0 ;;
esac

if command -v afplay >/dev/null 2>&1; then
  afplay /System/Library/Sounds/Glass.aiff >/dev/null 2>&1 &
fi

exit 0
