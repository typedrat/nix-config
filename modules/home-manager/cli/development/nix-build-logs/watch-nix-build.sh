# Renders a progress log from `nix-build-logged` with nom, following the most
# recent one unless a log file is given. tail never closes the pipe, so nom
# keeps showing the final state after the build ends; stop it with Ctrl-C.

log_directory="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/nix-build-logs"
log_file="${1:-$log_directory/latest.json}"

if [[ ! -e $log_file ]]; then
  echo "No progress log at $log_file" >&2
  exit 1
fi

# -F follows latest.json to the next build when the link moves.
tail -n +1 -F "$log_file" | nom --json
