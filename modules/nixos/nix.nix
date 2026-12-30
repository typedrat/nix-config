{
  config,
  inputs,
  inputs',
  lib,
  ...
}: {
  options.rat.nix-config.enable = lib.mkEnableOption "opinionated Nix configuration" // {default = true;};

  config = lib.mkIf config.rat.nix-config.enable {
    nixpkgs = {
      overlays = [
        inputs.vscode-extensions.overlays.default

        (_final: prev: {
          inherit (prev) nix-update;
          nix = inputs'.nix.packages.default;
        })

        # nixpkgs' cargo setup hook stops -sys crates from building their
        # bundled C libraries, and these packages don't provide system copies
        # (SQLite for rainfrog), so they no longer build.
        (_final: prev:
          lib.genAttrs ["rainfrog" "samply"] (name:
            prev.${name}.overrideAttrs {dontCargoUseSystemLibs = true;}))

        # pandas-stubs' only pyiceberg test is disabled, but pyiceberg stays in
        # its check inputs and drags in geopandas, whose tests fail against
        # nixpkgs' Shapely.
        (_final: prev: {
          pythonPackagesExtensions =
            prev.pythonPackagesExtensions
            ++ [
              (_python-final: python-prev: {
                pandas-stubs = python-prev.pandas-stubs.overridePythonAttrs (oldAttrs: {
                  nativeCheckInputs = lib.remove python-prev.pyiceberg oldAttrs.nativeCheckInputs;
                });
              })
            ];
        })

        # Disable openldap tests on i686
        (_final: prev: {
          openldap = prev.openldap.overrideAttrs {
            doCheck = !prev.stdenv.hostPlatform.isi686;
          };
        })

        # Remove unsupported environment warning popup
        (_final: prev: {
          bottles = prev.bottles.override {
            removeWarningPopup = true;
          };
        })

        # Disable flaky concurrency test in python-mpv that intermittently fails
        # with MPV_ERROR_NOMEM (-12) under the build sandbox.
        (_final: prev: {
          pythonPackagesExtensions =
            prev.pythonPackagesExtensions
            ++ [
              (_python-final: python-prev: {
                mpv = python-prev.mpv.overridePythonAttrs (_oldAttrs: {
                  disabledTests = ["test_wait_for_property_concurrency"];
                });
              })
            ];
        })

        # PyTables' ThreadingTestCase reads one array from ten threads at once,
        # locking only open and close, against an HDF5 built without thread
        # safety. On many-core hosts the race corrupts HDF5 state: the test
        # fails and the interpreter segfaults closing the leaked file at exit.
        # The suite runs under unittest, so disabledTests can't reach it.
        (_final: prev: {
          pythonPackagesExtensions =
            prev.pythonPackagesExtensions
            ++ [
              (_python-final: python-prev: {
                tables = python-prev.tables.overridePythonAttrs (oldAttrs: {
                  postPatch =
                    (oldAttrs.postPatch or "")
                    + ''
                      substituteInPlace tables/tests/test_basics.py \
                        --replace-fail \
                          'class ThreadingTestCase(' \
                          '@common.unittest.skip("races a non-thread-safe HDF5")
                      class ThreadingTestCase('
                    '';
                });
              })
            ];
        })

        # gradio's streaming-video tests assert on timings ffmpeg doesn't hold to:
        # the lead-tolerance test on audio padding, which comes out longer than
        # its bound with the ffmpeg in nixpkgs (0.1587 s vs 0.128 s at 16 kHz),
        # and the continuous-stream test on segment durations, which drift past
        # its 0.3 s bound on slower CPUs (0.35 s on iserlohn).
        (_final: prev: {
          pythonPackagesExtensions =
            prev.pythonPackagesExtensions
            ++ [
              (_python-final: python-prev: {
                gradio = python-prev.gradio.overrideAttrs (oldAttrs: {
                  disabledTests =
                    (oldAttrs.disabledTests or [])
                    ++ [
                      "test_the_first_segment_s_padding_stays_inside_the_lead_tolerance"
                      "test_streamed_video_is_one_continuous_stream"
                    ];
                });
              })
            ];
        })

        # The yargs that zwave-js-server builds with fails to load on Node.js 26.
        (final: prev: {
          zwave-js-server = prev.zwave-js-server.override {
            buildNpmPackage = prev.buildNpmPackage.override {nodejs = final.nodejs_24;};
          };
        })

        (_final: prev: {
          pythonPackagesExtensions =
            prev.pythonPackagesExtensions
            ++ [
              (_python-final: python-prev: {
                # The expected record lacks the `issuer` field that the installed
                # MCP SDK adds to registered clients.
                fastmcp = python-prev.fastmcp.overridePythonAttrs (oldAttrs: {
                  disabledTests = (oldAttrs.disabledTests or []) ++ ["test_storage_data_structure"];
                });

                # pytest 9.2 restores a patched attribute from the instance's
                # `__dict__` and deletes it when it is missing there. This test
                # proxy keeps its attributes in other modules, so expose those.
                # Mocks have the same problem, which the conftest addition handles.
                ha-mcp = python-prev.ha-mcp.overridePythonAttrs (oldAttrs: {
                  postPatch =
                    (oldAttrs.postPatch or "")
                    + ''
                      substituteInPlace tests/src/unit/_component_ws_api.py \
                        --replace-fail \
                          'class _CommandSurface:' \
                          'class _CommandSurface:
                          @property
                          def __dict__(self) -> dict[str, Any]:
                              names = dict(vars(const))
                              for module in reversed(list(_command_modules())):
                                  names.update(vars(module))
                              return names
                      '

                      cat ${./ha-mcp-conftest.py} >> tests/src/unit/conftest.py
                    '';

                  # Python's recursion limit for JSON follows the stack size. The
                  # tests assume the usual 8 MiB, which the build sandbox exceeds.
                  preCheck =
                    (oldAttrs.preCheck or "")
                    + ''
                      ulimit -S -s 8192
                    '';
                });
              })
            ];
        })

        # nodejs 20 (bundled by github-runner for the Actions Node 20 runtime)
        # fails its check phase on this host: test-fs-readdir-ucs2 creates a file
        # with an invalid UCS-2 byte sequence as its name, but iserlohn's ZFS
        # datasets use utf8only=on, so the kernel rejects the open() with EILSEQ.
        # The test only treats EINVAL as "filesystem doesn't support UCS-2 -> skip".
        # Upstream declined to fix this (NixOS maintainer typedrat's report, #57209,
        # was closed as not planned), so patch the test to also skip on EILSEQ.
        #
        # The check phase runs in nodejs-slim_20 (the real build); nodejs_20 is
        # just a symlinkJoin wrapper over it, so we must patch the slim derivation
        # and rebuild the wrapper from the patched slim.
        (_final: prev: let
          nodejs-slim_20 = prev.nodejs-slim_20.overrideAttrs (oldAttrs: {
            postPatch =
              (oldAttrs.postPatch or "")
              + ''
                substituteInPlace test/parallel/test-fs-readdir-ucs2.js \
                  --replace-fail \
                    "if (e.code === 'EINVAL')" \
                    "if (e.code === 'EINVAL' || e.code === 'EILSEQ')"
              '';
          });
        in {
          inherit nodejs-slim_20;
          # nodejs_20 = callPackage symlink.nix { nodejs-slim = nodejs-slim_20; },
          # so rebuild the symlinkJoin wrapper against the patched slim derivation.
          nodejs_20 = prev.nodejs_20.override {nodejs-slim = nodejs-slim_20;};
        })
      ];

      config = {
        allowUnfree = true;

        permittedInsecurePackages = [
          "olm-3.2.16"
          # github-runner bundles nodejs_20 for the Actions Node 20 runtime;
          # nodejs 20 is EOL but still required by GitHub Actions itself.
          "nodejs-20.20.2"
          "nodejs-slim-20.20.2"
          # Zotero 10 runs on Firefox ESR 140, which nixpkgs only keeps as an
          # EOL prebuilt binary.
          "firefox-esr-140-bin-unwrapped-140.17.0esr"
          # Flagged because private-repository traffic between nodes is
          # unencrypted; only public repositories are used.
          "radicle-node-1.11.0"
        ];
      };
    };

    nix = {
      settings = {
        experimental-features = ["nix-command" "flakes" "pipe-operators"];
        trusted-users = ["awilliams"];
      };

      # Trim old Nix generations to free up space.
      gc = {
        automatic = true;
        persistent = true;
        dates = "daily";
        options = "--delete-older-than 7d";
      };

      extraOptions = ''
        !include ${config.sops.templates.nix-access-tokens.path}
      '';
    };

    sops = {
      secrets = {
        civitaiApiToken = {};
        github-api-key = {
          key = "miseGithubToken";
        };
        hfToken = {};
      };

      templates = {
        nix-access-tokens = {
          content =
            "access-tokens = "
            + (lib.strings.concatMapAttrsStringSep " " (name: value: "${name}=${value}") {
              "github.com" = config.sops.placeholder.github-api-key;
            });
          mode = "0444";
        };

        nix-daemon-env = {
          content = ''
            CIVITAI_API_TOKEN=${config.sops.placeholder.civitaiApiToken}
            HF_TOKEN=${config.sops.placeholder.hfToken}
          '';
          mode = "0400";
        };
      };
    };

    systemd.services.nix-daemon.serviceConfig.EnvironmentFile = [config.sops.templates.nix-daemon-env.path];
  };
}
