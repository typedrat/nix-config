{
  lib,
  python3Packages,
  fetchFromGitHub,
  bd-materials,
  dejavu_fonts,
  lib3mf-python,
  makeFontsConf,
  nanocct,
  ocp-gordon,
  ocpsvg,
  threejs-materials,
  trianglesolver,
  writableTmpDirAsHomeHook,
  nix-update-script,
}:
python3Packages.buildPythonPackage (finalAttrs: {
  pname = "build123d";
  version = "0.15.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "gumyr";
    repo = "build123d";
    tag = "v${finalAttrs.version}";
    hash = "sha256-32BWdH8tyPyHSwyiFA4LvoGEqLawxRXW9K4W2DGqi60=";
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

    # text.py points fontconfig at /etc/fonts even when the environment already
    # names a configuration.
    substituteInPlace src/build123d/text.py \
      --replace-fail 'os.environ["FONTCONFIG_FILE"] = "/etc/fonts/fonts.conf"' \
                     'os.environ.setdefault("FONTCONFIG_FILE", "/etc/fonts/fonts.conf")' \
      --replace-fail 'os.environ["FONTCONFIG_PATH"] = "/etc/fonts/"' \
                     'os.environ.setdefault("FONTCONFIG_PATH", "/etc/fonts/")'
  '';

  dependencies =
    [
      bd-materials
      lib3mf-python
      nanocct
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

  # Without an outline font to stand in for Arial, text falls back to a bundled
  # single-line font whose glyphs have no faces. The font needs a bold face too:
  # test_clock's script exits silently when only a regular one is found.
  env.FONTCONFIG_FILE = makeFontsConf {fontDirectories = [dejavu_fonts];};

  # Deliberately no pytest-xdist: pytestCheckHook would then hand pytest a
  # --numprocesses, and several tests round-trip through a shared "test.step" in
  # the working directory, so they delete each other's files at random.
  nativeCheckInputs = [
    python3Packages.packaging
    python3Packages.pytestCheckHook
    writableTmpDirAsHomeHook
  ];

  disabledTests = [
    # Needs the sample assembly whose download is stubbed out above.
    "test_assembly_with_oriented_parts"
    # Fetches a NIST STEP archive itself rather than in setUpClass, so the
    # stub above doesn't cover it.
    "test_unnamed_component"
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
    platforms = lib.intersectLists nanocct.meta.platforms lib3mf-python.meta.platforms;
  };
})
