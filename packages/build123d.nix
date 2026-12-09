{
  lib,
  python3Packages,
  fetchFromGitHub,
  bd-materials,
  cadquery-ocp-novtk,
  lib3mf-python,
  ocp-gordon,
  ocpsvg,
  threejs-materials,
  trianglesolver,
  nix-update-script,
}:
python3Packages.buildPythonPackage (finalAttrs: {
  pname = "build123d";
  version = "0.14.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "gumyr";
    repo = "build123d";
    tag = "v${finalAttrs.version}";
    hash = "sha256-LAQexd2HoN6toKeE1RJas4tVbBF1UqXtDc74FYzx2no=";
  };

  # setuptools_scm derives the version from git metadata that the tarball drops.
  env.SETUPTOOLS_SCM_PRETEND_VERSION = finalAttrs.version;

  build-system = with python3Packages; [
    setuptools
    setuptools-scm
  ];

  # build123d pins webcolors to the 24.8 series; the colour tables and the
  # name_to_rgb/rgb_to_name surface it uses are unchanged in 25.x.
  pythonRelaxDeps = [
    "webcolors"
  ];

  # ImportSTEP downloads a sample assembly in setUpClass, which fails the whole
  # class in the sandbox even though only one of its tests reads the file.
  postPatch = ''
    substituteInPlace tests/test_importers.py \
      --replace-fail "lambda: download(url)" 'lambda: b""'
  '';

  dependencies =
    [
      bd-materials
      cadquery-ocp-novtk
      lib3mf-python
      ocp-gordon
      ocpsvg
      threejs-materials
      trianglesolver
    ]
    ++ (with python3Packages; [
      anytree
      ezdxf
      ipython
      numpy
      requests
      scikit-learn
      scipy
      svgpathtools
      sympy
      typing-extensions
      webcolors
    ]);

  # Deliberately no pytest-xdist: pytestCheckHook would then hand pytest a
  # --numprocesses, and several tests round-trip through a shared "test.step" in
  # the working directory, so they delete each other's files at random.
  nativeCheckInputs = with python3Packages; [
    packaging
    pytestCheckHook
  ];

  disabledTests = [
    # Needs the sample assembly whose download is stubbed out above.
    "test_assembly_with_oriented_parts"
    # Fetches a NIST STEP archive itself rather than in setUpClass, so the
    # stub above doesn't cover it.
    "test_unnamed_component"
    # Runs examples/clock.py, whose bold Text dies without a traceback when
    # the sandbox offers no fontconfig configuration.
    "test_clock"
  ];

  disabledTestPaths = [
    # Needs VTK, which the novtk bindings deliberately leave out.
    "tests/test_direct_api/test_vtk_poly_data.py"
    # Needs a live Jupyter kernel.
    "tests/test_direct_api/test_jupyter.py"
  ];

  pythonImportsCheck = [
    "build123d"
  ];

  # Without --flake, nix-update resolves this file to its store path and then
  # fails to `git diff` it against the working tree.
  passthru.updateScript = nix-update-script {extraArgs = ["--flake"];};

  meta = {
    description = "Python CAD programming library built on OpenCASCADE";
    homepage = "https://github.com/gumyr/build123d";
    changelog = "https://github.com/gumyr/build123d/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [];
    platforms = lib.intersectLists cadquery-ocp-novtk.meta.platforms lib3mf-python.meta.platforms;
  };
})
