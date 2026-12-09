{
  lib,
  python3Packages,
  fetchFromGitHub,
  makeWrapper,
  curl,
  deno,
  nodejs,
  yt-dlp,
  nix-update-script,
}:
python3Packages.buildPythonApplication rec {
  pname = "research-sources";
  version = "0.3.1";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "SamuelZ12";
    repo = "research-sources";
    rev = "v${version}";
    hash = "sha256-7WhNeqi3DT55GQrsaygd9Is3W+hbe2VTvZv54UuqRtM=";
  };

  # The login-wall phrase screen also ran on X posts parsed from FxTwitter's
  # JSON, so a post quoting "Access Denied" was rejected as a block page.
  patches = [./x-structured-block-check.patch];

  build-system = [python3Packages.uv-build];

  # The pin is a guard for upstream's own release pipeline, not an API floor.
  pythonRelaxBuildDeps = ["uv_build"];

  nativeBuildInputs = [makeWrapper];

  nativeCheckInputs = [
    nodejs
    python3Packages.pytestCheckHook
  ];

  # Python 3.14's json parses arbitrarily deep nesting without a
  # RecursionError, so the oversized answer this expects to reject parses.
  disabledTests = ["test_read_answer_nested_too_deep_to_parse_is_upstream_error"];

  pythonImportsCheck = ["rsrc"];

  # The PyPI update check would tell agents to run `uv tool upgrade` on a
  # Nix-managed install.
  makeWrapperArgs = [
    "--set-default"
    "RSRC_NO_UPDATE_CHECK"
    "1"
    "--suffix"
    "PATH"
    ":"
    (lib.makeBinPath [curl deno yt-dlp])
  ];

  postInstall = ''
    mkdir -p $out/share/research-sources
    cp -r skills/research-sources $out/share/research-sources/skill
  '';

  passthru.updateScript = nix-update-script {extraArgs = ["--flake"];};

  meta = {
    description = "Read-only research sources (X, Reddit, Hacker News, YouTube, LinkedIn, App Store) for agents, as one JSON CLI";
    homepage = "https://github.com/SamuelZ12/research-sources";
    license = lib.licenses.mit;
    mainProgram = "rsrc";
  };
}
