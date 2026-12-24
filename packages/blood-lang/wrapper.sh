#!@shell@
# Derived from blood-nix, Copyright (c) 2026 grisetio, MIT License.
set -euo pipefail

args=("$@")
position=0

# Moves `position` past global options, to the next word of the command.
seek_word() {
  while ((position < ${#args[@]})); do
    case "${args[position]}" in
      --db | --store-branch | --color | --format | --self-profile-trace)
        position=$((position + 2))
        ;;
      --db=* | --store-branch=* | --color=* | --format=* | --self-profile-trace=* | --json | --no-color | --frozen | --self-profile | --self-profile-json | --all-errors)
        position=$((position + 1))
        ;;
      *)
        return
        ;;
    esac
  done
}

refuse() {
  printf '%s %s is disabled in Nix-managed installs; update the blood-lang package instead.\n' "@program@" "$1" >&2
  exit 2
}

seek_word
case "${args[position]:-}" in
  update)
    refuse update
    ;;
  toolchain)
    position=$((position + 1))
    seek_word
    if [[ "${args[position]:-}" == -- ]]; then
      position=$((position + 1))
    fi
    case "${args[position]:-}" in
      install | default)
        refuse "toolchain ${args[position]}"
        ;;
    esac
    ;;
esac

targets=()
for ((index = 0; index < ${#args[@]}; index++)); do
  case "${args[index]}" in
    --)
      break
      ;;
    --target)
      index=$((index + 1))
      targets+=("${args[index]:-}")
      ;;
    --target=*)
      targets+=("${args[index]#--target=}")
      ;;
  esac
done

cc="@cc@"
for target in "${targets[@]}"; do
  case "$target" in
    # Blood locates the Android NDK or Xcode itself unless BLOOD_CC is set.
    *android* | *ios* | *maccatalyst* | *tvos* | *visionos* | *xros* | *watchos*)
      cc=
      ;;
    # Clang rejects some of the default hardening flags for WebAssembly.
    wasm* | wasi*)
      cc="@wasmCC@"
      export NIX_HARDENING_ENABLE=
      ;;
  esac
done
if [[ -n "$cc" ]]; then
  export BLOOD_CC="${BLOOD_CC:-$cc}"
  sdk="@sdk@"
  if [[ -n "$sdk" && -z "${SDKROOT:-}${DEVELOPER_DIR:-}" ]]; then
    export SDKROOT="$sdk"
  fi
fi

export PATH="${PATH:+$PATH:}@fallbackPath@"
export BLOOD_GIT="${BLOOD_GIT:-@git@}"
# A project's `toolchain` pin would otherwise download another compiler.
export BLOOD_TOOLCHAIN="${BLOOD_TOOLCHAIN:-local}"
exec "@libexec@/@program@" "$@"
