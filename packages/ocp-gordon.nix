{
  lib,
  python3Packages,
  fetchFromGitHub,
  cadquery-ocp-novtk,
  cadquery-ocp-proxy,
  nix-update-script,
}:
python3Packages.buildPythonPackage (finalAttrs: {
  pname = "ocp-gordon";
  version = "0.3.1";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "gongfan99";
    repo = "ocp_gordon";
    tag = "v${finalAttrs.version}";
    hash = "sha256-3WyyrjVPhAXbGyhYwfJDpkhNxz8DR8echX54aEFXaRA=";
  };

  # setuptools_scm derives the version from git metadata that the tarball drops.
  env.SETUPTOOLS_SCM_PRETEND_VERSION = finalAttrs.version;

  build-system = with python3Packages; [
    setuptools
    setuptools-scm
  ];

  # The proxy carries only the version constraint; the bindings themselves come
  # from the novtk build.
  dependencies =
    [
      cadquery-ocp-novtk
      cadquery-ocp-proxy
    ]
    ++ (with python3Packages; [
      numpy
      scipy
    ]);

  nativeCheckInputs = with python3Packages; [
    pytestCheckHook
  ];

  pythonImportsCheck = [
    "ocp_gordon"
  ];

  # Without --flake, nix-update resolves this file to its store path and then
  # fails to `git diff` it against the working tree. 0.4 ports to nanocct's
  # OpenCASCADE bindings, which build123d (requiring ocp_gordon < 0.4) does not use.
  passthru.updateScript = nix-update-script {
    extraArgs = ["--flake" "--version-regex" "v(0\\.3\\..*)"];
  };

  meta = {
    description = "Gordon surface interpolation with B-splines on OpenCASCADE geometry";
    homepage = "https://github.com/gongfan99/ocp_gordon";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [];
    inherit (cadquery-ocp-novtk.meta) platforms;
  };
})
