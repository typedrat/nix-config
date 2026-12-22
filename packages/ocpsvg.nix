{
  lib,
  python3Packages,
  fetchFromGitHub,
  nanocct,
  nix-update-script,
}:
python3Packages.buildPythonPackage (finalAttrs: {
  pname = "ocpsvg";
  version = "0.8.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "snoyer";
    repo = "ocpsvg";
    tag = finalAttrs.version;
    hash = "sha256-qL/owmOfF7CBOVizTqpfgMFTrnBG2U2WxFn32GrFxI4=";
  };

  build-system = with python3Packages; [
    setuptools
    setuptools-scm
  ];

  dependencies = [
    nanocct
    python3Packages.svgelements
  ];

  nativeCheckInputs = with python3Packages; [
    pytestCheckHook
  ];

  pythonImportsCheck = [
    "ocpsvg"
  ];

  # Without --flake, nix-update resolves this file to its store path and then
  # fails to `git diff` it against the working tree.
  passthru.updateScript = nix-update-script {extraArgs = ["--flake"];};

  meta = {
    description = "SVG to OpenCASCADE geometry conversion";
    homepage = "https://github.com/snoyer/ocpsvg";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [];
    inherit (nanocct.meta) platforms;
  };
})
