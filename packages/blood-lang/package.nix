{
  lib,
  callPackage,
  symlinkJoin,
  wrapBintoolsWith,
  fetchFromGitHub,
  llvmPackages,
  installAgentSkills,
  runtimeShell,
  gitMinimal,
  versionCheckHook,
  apple-sdk_15,
  cctools,
  darwin,
}: let
  inherit (llvmPackages.stdenv) hostPlatform;

  # Blood targets macOS 15 by default, which is newer than the default SDK.
  runtimeClang =
    if hostPlatform.isDarwin
    then
      llvmPackages.clang.override {
        apple-sdk = apple-sdk_15;
        bintools = llvmPackages.clang.bintools.override {apple-sdk = apple-sdk_15;};
      }
    else llvmPackages.clang;

  darwinBintools = runtimeClang.bintools.bintools;

  # Blood lets the C sources of external packages include only their own files
  # and the headers beside the compiler, so libc's headers are copied there.
  cc = runtimeClang.override (previous: {
    extraBuildCommands =
      previous.extraBuildCommands
      + ''
        mkdir $out/lib
        ln -s ${lib.getLib runtimeClang.cc}/lib/clang $out/lib/clang
      ''
      + lib.optionalString hostPlatform.isLinux ''
        cp -rL --no-preserve=mode ${libcHeaders} $out/include
        substituteInPlace $out/nix-support/libc-cflags --replace-fail ${libcHeaders} $out/include
        printf %s ${lib.escapeShellArg dropFortifyWithoutOptimization} >>$out/nix-support/add-local-cc-cflags-before.sh
      ''
      # Blood passes its own deployment target, which the wrapper warns about.
      + lib.optionalString hostPlatform.isDarwin ''
        printf ' -Wno-overriding-option' >>$out/nix-support/cc-cflags
        sed -i '1i NIX_CC_WRAPPER_SUPPRESS_TARGET_WARNING=1' $out/nix-support/add-local-cc-cflags-before.sh
      '';
  });
  libcHeaders = "${lib.getDev runtimeClang.libc}/include";

  # _FORTIFY_SOURCE warns in unoptimized builds, which fails C sources compiled
  # with -Werror.
  dropFortifyWithoutOptimization = ''
    optimization=
    for param in "''${params[@]}"; do
      case "$param" in
        -O*) optimization="$param" ;;
      esac
    done
    if [[ "$optimization" == -O0 ]]; then
      extraAfter+=(-U_FORTIFY_SOURCE)
    fi
  '';

  # The wrapped ld.lld records a runtime search path for each Nix library it
  # links, so that programs find them outside a Nix build.
  lld = symlinkJoin {
    name = "blood-lld-${llvmPackages.lld.version}";
    paths = [llvmPackages.lld];
    postBuild = lib.optionalString hostPlatform.isLinux ''
      ln -sf ${wrapBintoolsWith {bintools = llvmPackages.lld;}}/bin/ld.lld $out/bin/ld.lld
    '';
    meta = {
      inherit (llvmPackages.lld.meta) license platforms;
      # Yields to an LLD that the user installs in the same profile.
      priority = (llvmPackages.lld.meta.priority or lib.meta.defaultPriority) + 1;
      description = "LLD that records a runtime search path for each Nix library it links";
    };
  };

  # On macOS the wrapped Clang adds flags meant for macOS programs.
  wasmCC =
    if hostPlatform.isDarwin
    then runtimeClang.cc
    else cc;

  sdk = lib.optionalString hostPlatform.isDarwin apple-sdk_15.sdkroot;

  fallbackPath = lib.makeBinPath (
    [
      gitMinimal
      lld
      llvmPackages.llvm
    ]
    ++ lib.optionals hostPlatform.isLinux [cc]
  );

  stripExecutable = path:
    if hostPlatform.isDarwin
    then ''
      $STRIP -x ${path}
      codesign --force --sign - ${path}
    ''
    else "$STRIP --strip-all ${path}";
in
  llvmPackages.stdenv.mkDerivation (finalAttrs: {
    pname = "blood-lang";
    version = "0.0.23";

    src = fetchFromGitHub {
      owner = "anomalyco";
      repo = "blood";
      tag = "v${finalAttrs.version}";
      hash = "sha256-C40fsI6Ntp9S4sW0sI/bCtBG4T1dXuRvnLr0YodxAQE=";
    };

    strictDeps = true;
    __structuredAttrs = true;

    nativeBuildInputs =
      [
        finalAttrs.passthru.bootstrap
        llvmPackages.llvm
        installAgentSkills
      ]
      ++ lib.optionals hostPlatform.isLinux [llvmPackages.lld]
      ++ lib.optionals hostPlatform.isDarwin [darwin.sigtool];

    env = {
      BLOOD_CALLS = "off";
      # Blood prefers a versioned clang on PATH, which would be the unwrapped
      # compiler that cannot find libc.
      BLOOD_CC = lib.getExe llvmPackages.clang;
      # The same baselines as upstream's own release builds.
      BLOOD_CPU =
        if hostPlatform.isDarwin
        then "apple-m1"
        else if hostPlatform.isx86_64
        then "x86-64-v3"
        else "generic";
      BLOOD_TOOLCHAIN = "local";
    };

    # Blood ignores BLOOD_CC and PATH for these tools and runs the Xcode ones
    # (anomalyco/blood#1518). Hot-reload dylibs keep /usr/bin/clang, because
    # only Apple's current linker accepts their thread-local relocations.
    postPatch = lib.optionalString hostPlatform.isDarwin ''
      substituteInPlace compiler/emit/std_archive/build.blood \
        --replace-fail 'blood.drive_core.apple_xcrun_find("libtool", "/usr/bin/libtool")' \
          '"${lib.getExe' cctools.libtool "libtool"}"'
      substituteInPlace compiler/drive_core/toolchain/link_apple.blood \
        --replace-fail 'apple_xcrun_find("libtool", "/usr/bin/libtool")' \
          '"${lib.getExe' cctools.libtool "libtool"}"' \
        --replace-fail 'apple_xcrun_find("ld", "/usr/bin/ld")' \
          '"${lib.getExe' darwinBintools "ld"}"' \
        --replace-fail 'find_host_tool("dsymutil", ToolKind.Plain)' \
          'Option<str>.Some("${lib.getExe' darwinBintools "dsymutil"}")'
      substituteInPlace compiler/drive_core/toolchain/link_toolchain.blood \
        --replace-fail 'if link_is_shared(kind) && target.obj_format() is compiler.ObjFormat.MachO {' \
          'if kind is LinkKind.Dylib && target.obj_format() is compiler.ObjFormat.MachO {'
    '';

    dontConfigure = true;

    # std-store is keyed to the bytes of the blood executable, so nothing may
    # modify the executable once the store has been built.
    dontStrip = true;
    dontPatchELF = true;

    # The skill in the source tree lacks the generated API signatures, so only
    # the staged copy is installed.
    dontInstallAgentSkills = true;

    buildPhase = ''
      runHook preBuild

      export HOME=$TMPDIR/home BLOOD_JOBS=$NIX_BUILD_CORES
      mkdir -p $HOME dist

      sh tools/stage-bootstrap-ws.sh $TMPDIR/compiler .
      (
        cd $TMPDIR/compiler
        BLOOD_LTO=thin BLOOD_STD_STORE=0 blood --db $TMPDIR/compiler-db build blood.drive.main -o $NIX_BUILD_TOP/blood
      )
      install -Dm755 $NIX_BUILD_TOP/blood dist/blood
      ${stripExecutable "dist/blood"}
      # The stdenv's deployment target is older than the one Blood builds for by
      # default, and std-store has to match the latter.
      env -u MACOSX_DEPLOYMENT_TARGET dist/blood build --std-store $PWD/dist/std-store

      mkdir -p $TMPDIR/developer/{apps,pkg}
      cp -r std $TMPDIR/developer/
      cp -r pkg/{binfmt,tar} $TMPDIR/developer/pkg/
      cp -r apps/bdev $TMPDIR/developer/apps/
      echo 'Workspace { members: ["std", "pkg/binfmt", "pkg/tar", "apps/bdev"] }' \
        > $TMPDIR/developer/workspace.blood
      (
        cd $TMPDIR/developer
        BLOOD_STD_STORE=0 $OLDPWD/dist/blood --db $TMPDIR/developer-db build bdev.main -o $NIX_BUILD_TOP/blood-dev
      )
      install -Dm755 $NIX_BUILD_TOP/blood-dev dist/blood-dev
      ${stripExecutable "dist/blood-dev"}

      bash tools/stage-compiler-share.sh --stage --root $PWD --version ${finalAttrs.version} \
        --bdev $PWD/dist/blood-dev --share-out $PWD/dist/share --readme-out $PWD/dist/README.md --epoch 0

      runHook postBuild
    '';

    # blood finds std-store beside its own executable.
    installPhase = ''
      runHook preInstall

      mkdir -p $out/libexec/blood
      cp -r dist/{blood,blood-dev,std-store} $out/libexec/blood/
      mv dist/share/skill dist/share/blood
      installSkill dist/share/blood
      install -Dm644 LICENSE THIRD-PARTY-NOTICES.md UNICODE-LICENSE.txt -t $out/share/licenses/blood-lang

      mkdir -p $out/bin
      for program in blood blood-dev; do
        substitute ${./wrapper.sh} $out/bin/$program \
          --replace-fail '@shell@' ${runtimeShell} \
          --replace-fail '@program@' $program \
          --replace-fail '@cc@' ${lib.getExe' cc "clang"} \
          --replace-fail '@wasmCC@' ${lib.getExe' wasmCC "clang"} \
          --replace-fail '@sdk@' '${sdk}' \
          --replace-fail '@fallbackPath@' '${fallbackPath}' \
          --replace-fail '@git@' ${lib.getExe gitMinimal} \
          --replace-fail '@libexec@' $out/libexec/blood
        chmod 0555 $out/bin/$program
      done

      runHook postInstall
    '';

    doInstallCheck = true;
    nativeInstallCheckInputs = [versionCheckHook];

    installCheckPhase = ''
      runHook preInstallCheck

      sh tools/check-packaged-std.sh $out/bin/blood

      (
        cd $TMPDIR
        env -i HOME=$HOME PATH=${lib.makeBinPath [gitMinimal]} TMPDIR=$TMPDIR $out/bin/blood new hello
        cd hello
        env -i HOME=$HOME PATH=/no-such-path TMPDIR=$TMPDIR $out/bin/blood test
        env -i HOME=$HOME PATH=/no-such-path TMPDIR=$TMPDIR $out/bin/blood run
      )

      runHook postInstallCheck
    '';

    passthru = {
      bootstrap = callPackage ./bootstrap.nix {};
      inherit cc lld sdk wasmCC;
      tests.wrapper = callPackage ./tests.nix {blood-lang = finalAttrs.finalPackage;};
      updateScript = ./update.sh;
    };

    meta = {
      description = "Systems programming language with incremental checking and compile-time ownership";
      longDescription = ''
        Blood is a pre-alpha systems programming language that compiles to
        native code and WebAssembly. On x86-64 it needs an Intel Haswell or AMD
        Zen CPU or newer (x86-64-v3). On macOS, the programs it builds target
        macOS 15 unless MACOSX_DEPLOYMENT_TARGET is set.
      '';
      homepage = "https://blood-lang.org";
      changelog = "https://github.com/anomalyco/blood/releases/tag/v${finalAttrs.version}";
      license = with lib.licenses; [
        mit
        unicode-30
      ];
      maintainers = with lib.maintainers; [typedrat];
      mainProgram = "blood";
      inherit (finalAttrs.passthru.bootstrap.meta) platforms;
    };
  })
