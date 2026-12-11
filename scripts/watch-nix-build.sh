#!/usr/bin/env bash
# watch-nix-build.sh — Render a progress log from nix-build-logged.sh with
# nom, following the most recent one unless a log file is given.
#
# Usage: scripts/watch-nix-build.sh [log file]
#
# The log replays from its start, so nom shows the complete build even when
# attached partway through. tail never closes the pipe, so nom keeps showing
# the final state after the build ends; stop it with Ctrl-C.

set -euo pipefail

log_directory="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/nix-build-logs"
log_file="${1:-$log_directory/latest.json}"

if [[ ! -e $log_file ]]; then
  echo "No progress log at $log_file" >&2
  exit 1
fi

# -F follows latest.json to the next build when the link moves.
tail -n +1 -F "$log_file" | nom --json
