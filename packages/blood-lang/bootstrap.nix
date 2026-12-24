{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}: let
  # A copy of upstream's .github/release/seed.json.
  seed = lib.importJSON ./seed.json;

  targets = {
    x86_64-linux = "linux-x86_64";
    aarch64-linux = "linux-arm64";
    aarch64-darwin = "macos-arm64";
  };

  target =
    targets.${stdenv.hostPlatform.system}
    or (throw "blood-lang-bootstrap: unsupported system ${stdenv.hostPlatform.system}");
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "blood-lang-bootstrap";
    version = lib.removePrefix "v" seed.tag;

    src = fetchurl {
      url = "https://github.com/anomalyco/blood/releases/download/${seed.tag}/blood-${finalAttrs.version}-${target}.tar.gz";
      sha256 = seed.sha256.${target};
    };

    sourceRoot = ".";

    strictDeps = true;
    __structuredAttrs = true;

    nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [autoPatchelfHook];

    dontConfigure = true;
    dontBuild = true;
    # Stripping would also invalidate the signature macOS requires.
    dontStrip = true;

    # The bundled std-store is keyed to the unpatched executable, so it is
    # unusable here; the bootstrap compiles the standard library from source.
    installPhase = ''
      runHook preInstall
      install -Dm755 blood -t $out/bin
      runHook postInstall
    '';

    meta = {
      description = "Prebuilt Blood compiler used to bootstrap Blood";
      homepage = "https://blood-lang.org";
      license = lib.licenses.mit;
      sourceProvenance = with lib.sourceTypes; [binaryNativeCode];
      maintainers = with lib.maintainers; [typedrat];
      mainProgram = "blood";
      platforms = lib.attrNames targets;
    };
  })
