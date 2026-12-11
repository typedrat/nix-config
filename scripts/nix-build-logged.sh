#!/usr/bin/env bash
# nix-build-logged.sh — Run a nix command with its progress written as
# internal JSON to a log file, so watch-nix-build.sh can render it with nom
# from another terminal.
#
# Usage: scripts/nix-build-logged.sh <nix subcommand> [arguments...]
#
# Logs go to $XDG_RUNTIME_DIR/nix-build-logs (a RAM-backed tmpfs), falling
# back to $TMPDIR or /tmp where there is no runtime directory. latest.json
# points at the newest log, and only the most recent 20 are kept. While the
# build runs, a pidfile beside the log (the same name with .pid) holds this
# script's PID, which tells the watcher when to stop following. Stdout and the
# exit status are nix's own; on failure, nix's error messages are printed to
# stderr.

set -euo pipefail

log_directory="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/nix-build-logs"
retained_log_count=20

if [[ $# -eq 0 ]]; then
  echo "Usage: $0 <nix subcommand> [arguments...]" >&2
  exit 2
fi

mkdir -p "$log_directory"
log_file="$log_directory/$(date +%Y%m%d-%H%M%S)-$$.json"
: >"$log_file"
pid_file="${log_file%.json}.pid"
echo "$$" >"$pid_file"
trap 'rm -f -- "$pid_file"' EXIT
# Relative, so the link still resolves if the directory is reached by another path.
ln -sfn "$(basename "$log_file")" "$log_directory/latest.json"

find "$log_directory" -maxdepth 1 -type f -name '*.json' -printf '%T@ %p\n' |
  sort -rn |
  tail -n +"$((retained_log_count + 1))" |
  cut -d' ' -f2- |
  while IFS= read -r expired_log; do
    # A pidfile left by a killed run goes with its log.
    rm -f -- "$expired_log" "${expired_log%.json}.pid"
  done

echo "Progress log: $log_file" >&2

# The logging flags go before the subcommand so they never land after a `--`
# that hands the remaining arguments to a program.
status=0
nix --log-format internal-json -v "$@" 2>"$log_file" || status=$?

if [[ $status -ne 0 ]]; then
  echo "nix exited with status $status. Error messages:" >&2
  # Lines without the prefix are stderr output that did not go through the
  # logger, such as messages from a wrapper.
  grep -v '^@nix ' "$log_file" >&2 || true
  # Level 0 is an error.
  if command -v jq >/dev/null; then
    sed -n 's/^@nix //p' "$log_file" |
      jq -r 'select(.action == "msg" and .level == 0) | .msg' >&2 || true
  else
    grep '^@nix {"action":"msg",.*"level":0,' "$log_file" >&2 || true
  fi
fi

exit "$status"
