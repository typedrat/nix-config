{
  python3,
  lib,
  callPackage,
  writeShellScript,
  makeWrapper,
  nix-update-script,
}: let
  common = callPackage ./common.nix {};
  frontend = callPackage ./frontend.nix {};

  # sqlalchemy-cockroachdb does not support SQLAlchemy 2.1. This is the release
  # in Spoolman's own lock file.
  python = python3.override {
    self = python;
    packageOverrides = _final: prev: {
      sqlalchemy = prev.sqlalchemy.overridePythonAttrs (old: rec {
        version = "2.0.54";
        src = old.src.override {
          tag = "rel_${lib.replaceStrings ["."] ["_"] version}";
          hash = "sha256-sAVr3h7c+S30p4SVTmz/cWCKqMlDG+H33vPHIMMlEns=";
        };
        # Needs mypy, which is not among the test inputs.
        disabledTestPaths = (old.disabledTestPaths or []) ++ ["test/ext/mypy"];
      });
    };
  };

  hishel_0_1 = python.pkgs.hishel.overrideAttrs (old: rec {
    version = "0.1.5";
    src = old.src.override {
      tag = version;
      hash = "sha256-OyQR/ruowNk5z4ITRHcIJn1kc0xLZiofmxajf6hNR9k=";
    };
    # Asserts on entries that expire within milliseconds, which fails under load.
    disabledTests = (old.disabledTests or []) ++ ["test_filestorage_ttl_after_hits"];
  });
in
  python.pkgs.buildPythonPackage rec {
    pname = "spoolman";
    inherit (common) version src;

    pyproject = true;

    nativeBuildInputs = [
      makeWrapper
      python.pkgs.setuptools
      python.pkgs.pythonRelaxDepsHook
    ];

    pythonRelaxDeps = [
      "cbor2"
      "setuptools"
      "websockets"
    ];

    postPatch = ''
      substituteInPlace pyproject.toml --replace-fail psycopg2-binary psycopg2

      # Upstream dropped [build-system] in 0.23.x, which makes setuptools fail on
      # the flat layout with several top-level directories.
      cat >> pyproject.toml <<EOF

      [build-system]
      requires = ["setuptools"]
      build-backend = "setuptools.build_meta"

      [tool.setuptools.packages.find]
      include = ["spoolman*"]
      EOF
    '';

    propagatedBuildInputs = with python.pkgs; [
      uvloop
      alembic
      aiomysql
      anysqlite
      asyncpg
      cbor2
      fastapi
      hishel_0_1
      httptools
      httpx
      influxdb-client
      aiosqlite
      platformdirs
      prometheus-client
      psycopg2
      pydantic
      scheduler
      setuptools
      sqlalchemy
      sqlalchemy-cockroachdb
      uvicorn
      websockets
    ];

    pythonImportsCheck = ["spoolman"];

    postInstall = let
      start_script = writeShellScript "start-spoolman" ''
        ${lib.getExe python.pkgs.uvicorn} "$@" spoolman.main:app;
      '';
    in ''
      mkdir -p $out/runpath/client_v2/build $out/bin
      cp -r $src/* $out/runpath
      cp -r ${frontend}/* $out/runpath/client_v2/build

      makeWrapper ${start_script} $out/bin/spoolman \
      --chdir $out/runpath \
      --prefix PYTHONPATH : "$out/${python.sitePackages}" \
      --prefix PYTHONPATH : "${python.pkgs.makePythonPath propagatedBuildInputs}" \
      --prefix PATH : "${python.pkgs.alembic}/bin"
    '';

    passthru.frontend = frontend;
    passthru.updateScript = nix-update-script {
      extraArgs = ["--flake" "--override-filename" "packages/spoolman/common.nix" "--subpackage" "frontend"];
    };

    meta =
      common.meta
      // {
        description = "Spoolman server";
      };
  }
