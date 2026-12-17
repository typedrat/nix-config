#!/usr/bin/env bash
# ephemeral-home.sh — Find files in $HOME that will be lost on reboot.
#
# On an impermanent NixOS system, /home is rolled back on every boot.
# Persisted paths are bind-mounted from /persist into the live filesystem,
# and Nix store paths appear as symlinks into /nix.
#
# This script finds everything that is NOT one of those — i.e., real files
# sitting on the ephemeral filesystem that will disappear on next reboot.
#
# Strategy:
#   1. Use find with -xdev so we never descend into bind mounts (persisted dirs).
#   2. Prune symlinks pointing into /nix or /persist (nix-managed / persisted).
#   3. Report what remains grouped by top-level directory, descending into
#      XDG base directories (".local/share" rather than ".local").

set -euo pipefail

home="${HOME:?HOME is not set}"
home_device="$(stat -c %d "$home")"

# Collect ephemeral files:
#   -xdev:  stay on the same filesystem, skipping bind mounts from /persist
#   -not -type d: skip directories themselves (we care about files/symlinks)
#   Then drop bind-mounted files and symlinks into /nix or /persist.
mapfile -t files < <(
  # find reports each file's device and first link hop itself: a stat or
  # readlink per file would fork tens of thousands of processes.
  find "$home" -xdev -not -type d -printf '%D\037%y\037%l\037%p\n' 2>/dev/null |
    while IFS=$'\037' read -r device type link path; do
      if [[ "$type" != l ]]; then
        # -xdev stops find descending into a bind mount but still lists a
        # bind-mounted file, which reports the device of the filesystem it
        # comes from.
        if [[ "$device" == "$home_device" ]]; then
          printf '%s\n' "$path"
        fi
        continue
      fi
      # Home Manager links go through the store even when they end somewhere
      # persisted, so the first hop decides whether a link is managed.
      case "$link" in
        /nix/*|/persist/*) continue ;;
      esac
      case "$(readlink -f "$path" 2>/dev/null || true)" in
        /nix/*|/persist/*) ;;
        *) printf '%s\n' "$path" ;;
      esac
    done
)

if [[ ${#files[@]} -eq 0 ]]; then
  echo "No ephemeral files found in $home."
  exit 0
fi

# XDG base directories, honouring the environment where it overrides a default.
xdg_dirs=(
  "${XDG_CONFIG_HOME:-$home/.config}"
  "${XDG_CACHE_HOME:-$home/.cache}"
  "${XDG_DATA_HOME:-$home/.local/share}"
  "${XDG_STATE_HOME:-$home/.local/state}"
  "${XDG_BIN_HOME:-$home/.local/bin}"
)

# Ancestors of those directories, e.g. ".local". Grouping descends through an
# ancestor so the XDG directory itself becomes the heading and the per-app
# directories inside it become its entries.
declare -A xdg_ancestors
for xdg_dir in "${xdg_dirs[@]}"; do
  xdg_rel="${xdg_dir#"$home"/}"
  [[ "$xdg_rel" == "$xdg_dir" ]] && continue # not under $HOME
  while [[ "$xdg_rel" == */* ]]; do
    xdg_rel="${xdg_rel%/*}"
    xdg_ancestors["$xdg_rel"]=1
  done
done

# Two-level grouping: heading dir -> sub-dir -> count
# Also track files directly in a heading dir (no further nesting)
declare -A top_counts       # top -> total file count
declare -A sub_counts       # top/sub -> file count
declare -A top_direct_files # top -> newline-separated list of filenames directly in top
root_files=()
total=0

for f in "${files[@]}"; do
  rel="${f#"$home"/}"
  if [[ "$rel" != */* ]]; then
    # File directly in $HOME
    root_files+=("$rel")
  else
    dir="${rel%/*}"
    fname="${rel##*/}"

    top="${dir%%/*}"
    rest=""
    [[ "$dir" == */* ]] && rest="${dir#*/}"
    # Keep absorbing components while the heading is only an ancestor of an
    # XDG directory, so ".local" grows into ".local/share".
    while [[ -n "$rest" && -n "${xdg_ancestors["$top"]:-}" ]]; do
      top="$top/${rest%%/*}"
      if [[ "$rest" == */* ]]; then rest="${rest#*/}"; else rest=""; fi
    done

    top_counts["$top"]=$(( ${top_counts["$top"]:-0} + 1 ))
    if [[ -n "$rest" ]]; then
      # Has a subdirectory under the heading
      sub="${rest%%/*}"
      sub_counts["$top/$sub"]=$(( ${sub_counts["$top/$sub"]:-0} + 1 ))
    else
      # File directly in the heading dir
      top_direct_files["$top"]+="$fname"$'\n'
    fi
  fi
  (( ++total ))
done

# Sort top-level groups by count descending
mapfile -t sorted_tops < <(
  for key in "${!top_counts[@]}"; do
    printf '%d\t%s\n' "${top_counts[$key]}" "$key"
  done | sort -rn | cut -f2
)

echo "Ephemeral files in $home (will be lost on reboot): $total"
echo

for top in "${sorted_tops[@]}"; do
  count="${top_counts[$top]}"
  echo "$top/ ($count files)"

  # Collect and sort subdirectories by count descending
  mapfile -t sorted_subs < <(
    for key in "${!sub_counts[@]}"; do
      if [[ "${key%/*}" == "$top" ]]; then
        printf '%d\t%s\n' "${sub_counts[$key]}" "${key##*/}"
      fi
    done | sort -rn | cut -f2
  )

  for sub in "${sorted_subs[@]}"; do
    printf '  %s/ (%d files)\n' "$sub" "${sub_counts["$top/$sub"]}"
  done

  # Show files directly in the top-level dir (not in a subdirectory)
  if [[ -n "${top_direct_files["$top"]+x}" ]]; then
    while IFS= read -r fname; do
      [[ -z "$fname" ]] && continue
      echo "  $fname"
    done <<< "${top_direct_files[$top]}"
  fi

  echo
done

# Show root-level files last
if [[ ${#root_files[@]} -gt 0 ]]; then
  echo "./ (${#root_files[@]} files)"
  for rf in "${root_files[@]}"; do
    echo "  $rf"
  done
  echo
fi
