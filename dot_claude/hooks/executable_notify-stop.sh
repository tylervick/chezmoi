#!/usr/bin/env bash
# Stop hook — play a short sound when Claude finishes a turn.
# Silent for fleet sessions Tyler doesn't talk to (11-12): headless steward runs (FLEET_WORK_ID set) and worker
# workspaces listed in ~/agent-fleet/state/quiet-workspaces.json (bin/quiet_workers.py).
# No-op if afplay is unavailable (e.g. non-macOS). Always exits 0.
set -uo pipefail

cat >/dev/null 2>&1 || true   # drain the hook's JSON payload on stdin

[ -n "${FLEET_WORK_ID:-}" ] && exit 0
quiet="$HOME/agent-fleet/state/quiet-workspaces.json"
if [ -n "${CMUX_WORKSPACE_ID:-}" ] && [ -f "$quiet" ] && grep -qi "\"${CMUX_WORKSPACE_ID}\"" "$quiet"; then
  exit 0
fi

# Orca sessions get Orca's own chime (Tyler, 2026-12-04); don't double it.
[ -n "${ORCA_AGENT_SESSION_ID:-}" ] && exit 0

# Stay silent while a macOS Focus / Do Not Disturb mode is active (afplay ignores Focus).
# Fails open (plays) if the file can't be read.
if python3 - <<'PY' 2>/dev/null
import json, os, sys
try:
    d = json.load(open(os.path.expanduser("~/Library/DoNotDisturb/DB/Assertions.json")))
    sys.exit(0 if any(r for e in d.get("data", []) for r in e.get("storeAssertionRecords", [])) else 1)
except Exception:
    sys.exit(1)
PY
then exit 0; fi

if command -v afplay >/dev/null 2>&1; then
  afplay /System/Library/Sounds/Glass.aiff >/dev/null 2>&1 &
fi

exit 0
