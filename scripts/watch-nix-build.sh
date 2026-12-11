#!/usr/bin/env bash
# watch-nix-build.sh — Render a progress log from nix-build-logged.sh with
# nom, following the most recent one unless a log file is given.
#
# Usage: scripts/watch-nix-build.sh [log file]
#
# The log replays from its start, so nom shows the complete build even when
# attached partway through. Following stops when the build's nix-build-logged.sh
# process exits, so nom prints its final summary and exits with it; a finished
# build is replayed once.

set -euo pipefail

log_directory="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/nix-build-logs"
log_file="${1:-$log_directory/latest.json}"

if [[ ! -e $log_file ]]; then
  echo "No progress log at $log_file" >&2
  exit 1
fi

# Resolve latest.json now: the watcher belongs to one build, and the link moves
# when the next one starts.
log_file="$(realpath -- "$log_file")"
pid_file="${log_file%.json}.pid"

build_pid=""
if [[ -r $pid_file ]]; then
  build_pid="$(<"$pid_file")"
  # A pidfile from a killed run can name a PID since reused by another process.
  if ! tr '\0' ' ' <"/proc/$build_pid/cmdline" 2>/dev/null | grep -q 'nix-build-logged'; then
    build_pid=""
  fi
fi

if [[ -n $build_pid ]]; then
  # tail reads what remains in the file after the process exits, then closes
  # the pipe, which ends nom.
  tail -n +1 -f --pid="$build_pid" "$log_file" | nom --json
else
  nom --json <"$log_file"
fi
