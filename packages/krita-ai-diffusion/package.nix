{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  writeShellApplication,
  curl,
  jq,
  gnused,
  coreutils,
  nix-prefetch-git,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "krita-ai-diffusion";
  version = "2.1.0";

  # Pinned by commit: upstream moves pre-release tags to new commits without
  # changing the version.
  src = fetchFromGitHub {
    owner = "Acly";
    repo = "krita-ai-diffusion";
    rev = "0e3439538c8759c4cd938e3d33adacb02617d5c4";
    fetchSubmodules = true;
    hash = "sha256-dqs4kUJJgJjfmnPzaAcIMb3z2Zy6r/IjtlpgzZIW430=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/krita/pykrita
    cp -r ai_diffusion $out/share/krita/pykrita/
    cp ai_diffusion.desktop $out/share/krita/pykrita/

    runHook postInstall
  '';

  passthru.updateScript = lib.getExe (writeShellApplication {
    name = "krita-ai-diffusion-update";
    runtimeInputs = [
      curl
      jq
      gnused
      coreutils
      nix-prefetch-git
    ];
    text = builtins.readFile ./update.sh;
  });

  meta = {
    description = "Generative AI for Krita - image generation plugin using ComfyUI as backend";
    homepage = "https://github.com/Acly/krita-ai-diffusion";
    changelog = "https://github.com/Acly/krita-ai-diffusion/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.all;
    maintainers = [];
  };
})
