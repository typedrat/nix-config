{
  lib,
  python3,
  comfy-sdk,
  fetchFromGitHub,
  nix-update-script,
}: let
  pythonPkgs = python3.pkgs;
in
  pythonPkgs.buildPythonApplication rec {
    pname = "comfy-cli";
    version = "1.30.0";
    pyproject = true;

    src = fetchFromGitHub {
      owner = "Comfy-Org";
      repo = "comfy-cli";
      rev = "v${version}";
      hash = "sha256-8NpuAfzO3FhW4qD1PIg23MWdHeBjue2n+jQxb92VwUU=";
    };

    nativeBuildInputs = with pythonPkgs; [
      pythonRelaxDepsHook
    ];

    # Upstream ships a placeholder version for its release pipeline to fill in,
    # and `comfy version` reads it back out of the installed metadata.
    postPatch = ''
      substituteInPlace pyproject.toml \
        --replace-fail 'version = "0.0.0"' 'version = "${version}"'
    '';

    build-system = [
      pythonPkgs.setuptools
    ];

    dependencies = with pythonPkgs; [
      blake3
      charset-normalizer
      click
      comfy-sdk
      cookiecutter
      gitpython
      httpx
      imageio-ffmpeg
      mixpanel
      packaging
      pathspec
      posthog
      psutil
      pyyaml
      questionary
      requests
      rich
      ruff
      semver
      tomlkit
      typer
      typing-extensions
      uv
      websocket-client
    ];

    optional-dependencies = with pythonPkgs; {
      dev = [
        pre-commit
        pytest
        pytest-cov
        ruff
      ];
    };

    pythonImportsCheck = [
      "comfy_cli"
    ];

    # blake3 is a declared dependency nothing in the tree imports, so the
    # >=1.0.9 floor buys nothing over nixpkgs' 1.0.8. posthog is capped below 8,
    # but 8's breaking changes leave the constructor, capture(), flush() and
    # join() that tracking.py uses as they were.
    pythonRelaxDeps = ["blake3" "mixpanel" "posthog" "semver"];

    postFixup = ''
      rm $out/bin/comfy-cli $out/bin/comfycli
    '';

    passthru.updateScript = nix-update-script {extraArgs = ["--flake"];};

    meta = {
      description = "Command Line Interface for Managing ComfyUI";
      homepage = "https://github.com/Comfy-Org/comfy-cli";
      license = lib.licenses.gpl3Only;
      maintainers = with lib.maintainers; [typedrat];
      mainProgram = "comfy";
    };
  }
