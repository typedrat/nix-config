# Run long Nix builds through `nix-build-logged`

The user often wants to watch a build you start with nix-output-monitor (nom)
from their own terminal. Nix has no way to attach to another client's build,
so the progress has to be written somewhere they can read it.

For any `nix build`, `nix flake check`, or other nix command that will build
derivations rather than only evaluate, put `nix-build-logged` in place of
`nix`:

```bash
nix-build-logged build .#nixosConfigurations.ulysses.config.system.build.toplevel --no-link
```

It passes every argument through to `nix`, writes the progress as internal
JSON to `$XDG_RUNTIME_DIR/nix-build-logs/` (a RAM-backed tmpfs), points
`latest.json` there at the newest log, and exits with nix's status. Stdout,
such as `--print-out-paths`, is unchanged. On failure it prints nix's error
messages to stderr; for more detail, read the log file it names.

When you start a build that will take more than a minute, tell the user they
can follow it with `watch-nix-build` (newest log) or `watch-nix-build <log
file>` (a specific one, when several builds run at once).

Not for:

- `nix run .#switch` and `.#boot`, which already pipe through nom themselves.
- Pure evaluation (`nix eval`, `nix flake metadata`), where there is no build
  progress to watch.
