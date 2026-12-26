# Derived from blood-nix, Copyright (c) 2026 grisetio, MIT License.
{
  lib,
  blood-lang,
  runCommand,
  runtimeShell,
  stdenv,
}: let
  inherit (blood-lang) cc wasmCC sdk version;
in
  runCommand "blood-lang-wrapper-test" {} ''
    export HOME=$TMPDIR/home BLOOD_OFFLINE=1
    mkdir -p $HOME
    cd $TMPDIR
    PATH=${blood-lang}/bin:$PATH

    fail() {
      printf '%s: status %s\n' "$1" "$status" >&2
      cat $TMPDIR/log >&2
      exit 1
    }
    capture() {
      status=0
      "$@" >$TMPDIR/log 2>&1 || status=$?
    }
    refuses() {
      capture "$@"
      if [ $status -ne 2 ] || ! grep -Fq Nix-managed $TMPDIR/log; then
        fail "expected the wrapper to refuse: $*"
      fi
    }
    succeeds() {
      capture "$@"
      if [ $status -ne 0 ] || grep -Fq Nix-managed $TMPDIR/log; then
        fail "expected success: $*"
      fi
    }

    for program in blood blood-dev; do
      succeeds $program --version
      refuses $program update
      refuses $program toolchain install ${version}
      refuses $program toolchain default ${version}
    done
    refuses blood --json update
    refuses blood --db $TMPDIR/x --color never update --check
    refuses blood --json toolchain --format=json install ${version}
    refuses blood toolchain -- default ${version}
    succeeds blood --db update --version
    succeeds blood toolchain list
    succeeds blood help update
    succeeds blood guide

    mkdir probe
    substitute ${blood-lang}/bin/blood probe/wrapper \
      --replace-fail ${blood-lang}/libexec/blood $TMPDIR/probe
    printf '#!%s\necho "cc=''${BLOOD_CC-} sdk=''${SDKROOT-} hardening=''${NIX_HARDENING_ENABLE-default}"\n' \
      ${runtimeShell} >probe/blood
    chmod +x probe/wrapper probe/blood
    environment() {
      expected=$1
      shift
      capture env -i "$@"
      [ "$(cat $TMPDIR/log)" = "$expected" ] || fail "expected '$expected': $*"
    }
    wrapper=$TMPDIR/probe/wrapper
    environment "cc=${cc}/bin/clang sdk=${sdk} hardening=default" $wrapper build
    environment "cc=/my/clang sdk=${sdk} hardening=default" BLOOD_CC=/my/clang $wrapper build
    environment "cc=${cc}/bin/clang sdk=/my/sdk hardening=default" SDKROOT=/my/sdk $wrapper build
    environment "cc=${cc}/bin/clang sdk= hardening=default" DEVELOPER_DIR=/my/xcode $wrapper build
    environment "cc=${cc}/bin/clang sdk=${sdk} hardening=default" $wrapper run -- --target wasm32
    for target in wasm32 wasm32-unknown-unknown wasi; do
      environment "cc=${wasmCC}/bin/clang sdk=${sdk} hardening=" $wrapper build --target $target
    done
    for target in android-arm64 ios-arm64 maccatalyst-arm64 tvos-arm64 visionos-sim-arm64 arm64-apple-xros1.0 watchos-arm64; do
      environment "cc= sdk= hardening=default" $wrapper build --target $target
      environment "cc= sdk= hardening=default" $wrapper build --target=$target
    done

    succeeds blood new hello
    cd hello
    succeeds blood lint
    succeeds blood build -o $TMPDIR/hello-native
    [ "$($TMPDIR/hello-native)" = "hello from hello" ]
    succeeds blood build --target wasm32 -o $TMPDIR/hello.wasm
    [ "$(head -c 4 $TMPDIR/hello.wasm | od -An -tx1 | tr -d ' ')" = 0061736d ]

    # The pin names a release that is not installed.
    succeeds blood toolchain use 99.0.0
    succeeds blood check
    ${lib.optionalString stdenv.hostPlatform.isLinux ''
      # External packages may include only headers beside the compiler.
      test -e ${cc}/include/stdio.h
      test -e ${cc}/include/linux/version.h
      printf '#include <stdio.h>\nint main(void) { return puts("") < 0; }\n' >$TMPDIR/warnings.c
      succeeds ${cc}/bin/clang -O0 -Werror $TMPDIR/warnings.c -o $TMPDIR/warnings
      env -i ANDROID_HOME=$TMPDIR/no-sdk HOME=$HOME ${blood-lang}/bin/blood build --target android-arm64 -o $TMPDIR/android \
        >$TMPDIR/log 2>&1 && exit 1
      grep -Fq "no complete Android NDK found" $TMPDIR/log
    ''}
    touch $out
  ''
