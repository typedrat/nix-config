{
  lib,
  python3Packages,
  fetchFromGitHub,
  nix-update-script,
}:
python3Packages.buildPythonPackage (finalAttrs: {
  pname = "comfy-sdk";
  version = "0.7.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "Comfy-Org";
    repo = "comfy-python-sdk";
    tag = "v${finalAttrs.version}";
    hash = "sha256-EZoXuD16KMzdSW+Nhq/8WnnSGgNNi0fDNLqO/XTC41g=";
  };

  # Upstream ships a placeholder version for its release pipeline to fill in.
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail 'version = "0.1.0"' 'version = "${finalAttrs.version}"'
  '';

  build-system = with python3Packages; [
    hatchling
  ];

  dependencies = with python3Packages; [
    blake3
    httpx
    pydantic
  ];

  optional-dependencies = with python3Packages; {
    pil = [pillow];
    realtime = [websockets];
  };

  nativeCheckInputs = with python3Packages; [
    pillow
    pytest-asyncio
    pytestCheckHook
    pyyaml
    websockets
  ];

  pythonImportsCheck = [
    "comfy_sdk"
    "comfy_low"
  ];

  passthru.updateScript = nix-update-script {extraArgs = ["--flake"];};

  meta = {
    description = "Python SDK for running ComfyUI workflows through the Comfy API";
    homepage = "https://github.com/Comfy-Org/comfy-python-sdk";
    changelog = "https://github.com/Comfy-Org/comfy-python-sdk/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [typedrat];
  };
})
