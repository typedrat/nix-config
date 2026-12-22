{
  lib,
  stdenv,
  python3Packages,
  fetchurl,
  autoPatchelfHook,
  expat,
  libGL,
  libx11,
  zlib,
  nix-update-script,
}:
python3Packages.buildPythonPackage (finalAttrs: {
  pname = "nanocct";
  version = "8.0.2.2";
  format = "wheel";

  # Upstream publishes no generated sources: a source build runs a libclang
  # binding generator over an exactly matching OCCT tree inside a manylinux
  # container. The wheel targets the stable ABI, so it serves every Python from
  # 3.12 on, and bundles the OCCT it was generated against.
  src = fetchurl {
    url = "https://github.com/build123d/nanocct/releases/download/v${finalAttrs.version}/nanocct-${finalAttrs.version}-cp312-abi3-manylinux_2_28_x86_64.whl";
    hash = "sha256-BdfythKKErpz+9q+w/GQug1cAosa3J16K3ZJliwNe2s=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  buildInputs = [
    expat
    libGL
    libx11
    stdenv.cc.cc.lib
    zlib
  ];

  dependencies = with python3Packages; [
    numpy
  ];

  # Submodules load their toolkit libraries lazily, so importing the top-level
  # package alone would not show an unresolved library.
  pythonImportsCheck = [
    "nanocct"
    "nanocct.gp"
    "nanocct.BRepPrimAPI"
    "nanocct.OpenGl"
    "nanocct.STEPControl"
  ];

  # Without --flake, nix-update resolves this file to its store path and then
  # fails to `git diff` it against the working tree.
  passthru.updateScript = nix-update-script {extraArgs = ["--flake"];};

  meta = {
    description = "Python bindings for Open CASCADE Technology built with nanobind";
    homepage = "https://github.com/build123d/nanocct";
    changelog = "https://github.com/build123d/nanocct/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = with lib.licenses; [
      asl20
      lgpl21Only
    ];
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    maintainers = with lib.maintainers; [];
    platforms = ["x86_64-linux"];
  };
})
