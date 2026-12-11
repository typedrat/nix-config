# Runs a nix command with its progress written as internal JSON to a file in
# the RAM-backed runtime directory, so `watch-nix-build` can render it with nom
# from another terminal. The file replays from its start, which lets nom build
# the complete activity tree even when a viewer attaches partway through.

log_directory="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/nix-build-logs"
retained_log_count=20

if [[ $# -eq 0 ]]; then
  echo "Usage: nix-build-logged <nix subcommand> [arguments...]" >&2
  exit 2
fi

mkdir -p "$log_directory"
log_file="$log_directory/$(date +%Y%m%d-%H%M%S)-$$.json"
: >"$log_file"
# Relative, so the link still resolves if the directory is reached by another path.
ln -sfn "$(basename "$log_file")" "$log_directory/latest.json"

find "$log_directory" -maxdepth 1 -type f -name '*.json' -printf '%T@ %p\n' |
  sort -rn |
  tail -n +"$((retained_log_count + 1))" |
  cut -d' ' -f2- |
  xargs -r rm -f --

echo "Progress log: $log_file" >&2

# The logging flags go before the subcommand so they never land after a `--`
# that hands the remaining arguments to a program.
status=0
nix --log-format internal-json -v "$@" 2>"$log_file" || status=$?

if [[ $status -ne 0 ]]; then
  echo "nix exited with status $status. Error messages:" >&2
  # Level 0 is an error. Lines without the prefix are stderr output that did
  # not go through the logger, such as messages from a wrapper.
  grep -v '^@nix ' "$log_file" >&2 || true
  sed -n 's/^@nix //p' "$log_file" |
    jq -r 'select(.action == "msg" and .level == 0) | .msg' >&2 || true
fi

exit "$status"
