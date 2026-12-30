# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**Note for Claude Code**: When making significant changes to the repository structure, build commands, module organization, service architecture, or flake inputs, update this file to keep it accurate and helpful.

## System Architecture

This is a NixOS configuration flake using `flake-parts` with a custom `nixos-hosts` module for modular system definitions. The configuration supports three main systems:

- `hyperion`: Old desktop (semi-decommissioned) - Ryzen 9 2700X, 48GB DDR4, RX 5700XT 8GB
- `iserlohn`: Server/homelab - Xeon Gold 6132, 96GB RAM, Quadro P1000, ZFS RAID-Z2 HDD array
- `ulysses`: Main desktop/workstation - Ryzen 9 9950X3D, 128GB DDR5, RTX 5090, 8TB NVMe

### Key Architecture Components

- **Flake Structure**: Uses `flake-parts` for modular flake organization. The flake outputs are split into modules under `flake/`:
  - `flake/default.nix` - Imports all flake modules
  - `flake/checks.nix` - Flake checks (e.g., package updateScript validation)
  - `flake/formatter.nix` - treefmt configuration
  - `flake/github-actions.nix` - GitHub Actions workflow generation
  - `flake/outputs.nix` - Flake-level outputs (lib, nixosModules, hydraJobs)
  - `flake/packages.nix` - Local package discovery via `local-packages` module
  - `flake/rebuild.nix` - `nix run .#switch` and `.#boot` apps
  - `flake/systems.nix` - NixOS host configurations and home-manager
  - `flake/terranix.nix` - Terraform/terranix configuration
  - `flake/tweakcc.nix` - `nix run .#tweakcc`: the tweakcc-fixed configurator, editing `packages/claude-code-patched/config.json` in place
- **Module System**: Organized into multiple categories:
  - `modules/nixos/` - NixOS system modules (boot, games, gui, hardware, security, services, theming, virtualisation)
  - `modules/home-manager/` - Home Manager user modules
  - `modules/shared/` - Shared modules across systems
  - `modules/extra/` - Extra modules for flake-parts integration
- **User Configuration**: Home Manager integration with user-specific configs in `users/`
- **Secrets Management**: SOPS-nix for encrypted secrets stored in `secrets/`
- **Custom Packages**: Local package definitions in `packages/` directory with automatic discovery via `local-packages` flake-parts module
- **Terraform Integration**: Infrastructure as code with `terranix` module for service configuration

### Service Architecture

The server (`iserlohn`) runs a comprehensive media, development, and home automation stack:

- **Core Services**: Traefik reverse proxy, Authentik SSO (with LDAP), PostgreSQL/MySQL databases, ACME/Let's Encrypt
- **Media Stack**:
  - Streaming: Jellyfin
  - Content management: Sonarr/Sonarr-Anime, Radarr/Radarr-Anime, Lidarr, Prowlarr, Shoko
  - Download: qBittorrent, autobrr, cross-seed
  - Configuration: configarr
- **Development**:
  - GitHub Actions runner
  - Hydra CI (available but not currently enabled)
- **Monitoring**: Grafana, Prometheus, Loki with custom exporters (exportarr, authentik, traefik, qbittorrent, ipmi, postgres, node, zfs)
- **Communication**:
  - Matrix (Synapse) with Element web client
  - soju IRC bouncer
  - SillyTavern AI chat interface
- **Home Automation**: Home Assistant with MQTT support (Mosquitto)

## Common Development Commands

### System Management

```bash
# Local system rebuild (current host or hyperion)
nix run .#switch
nix run .#switch hyperion

# Server rebuild (iserlohn, via SSH)
nix run .#switch iserlohn

# Build on iserlohn (recommended for faster builds)
# Use -- to pass flags to the script, not to nix run
nix run .#switch -- --build-host iserlohn
nix run .#switch hyperion -- --build-host iserlohn

# Boot-time configuration changes (safer than immediate switch)
nix run .#boot
nix run .#boot iserlohn

# Pass additional flags to nixos-rebuild
nix run .#switch -- --show-trace
nix run .#switch iserlohn -- --show-trace --build-host iserlohn
```

The rebuild apps automatically:
- Detect the current hostname if none is provided
- Add `--target-host` for remote builds
- Use `nix-output-monitor` for prettier build output
- Use Determinate Systems Nix with the new experimental CLI

**Tip**: Use `--build-host iserlohn` to offload builds to the remote server, which is often faster than building locally. Remember to use `--` before the flag to pass it to nixos-rebuild rather than `nix run`.

### Watchable Builds

When an agent runs a nix command that builds derivations (`nix build`, `nix
flake check`, a system toplevel), it uses `scripts/nix-build-logged.sh` in
place of `nix`, so the user can follow the build with nom from another
terminal:

```bash
scripts/nix-build-logged.sh build .#nixosConfigurations.ulysses.config.system.build.toplevel --no-link

# In the user's terminal: the newest log, or a named one when several builds run
scripts/watch-nix-build.sh
scripts/watch-nix-build.sh "$XDG_RUNTIME_DIR/nix-build-logs/<log>.json"
```

`nix-build-logged.sh` passes its arguments through to `nix`, writes progress as
internal JSON to `$XDG_RUNTIME_DIR/nix-build-logs/` (RAM-backed), and keeps
nix's stdout and exit status. While the build runs, a `.pid` file beside the log
names the logging process; the watcher follows that one build and exits with
nom's final summary when it ends. On failure it prints nix's error messages; the
log file it names has the rest. When a build will take more than a minute, tell
the user they can run `scripts/watch-nix-build.sh`.

Not needed for `nix run .#switch` / `.#boot`, which already pipe through nom,
or for evaluation-only commands (`nix eval`, `nix flake metadata`).

### GitHub Actions Workflows

GitHub Actions workflows are generated from Nix configuration in `flake/github-actions.nix`:

```bash
# Regenerate .github/workflows/ from Nix configuration
nix run .#write-files
```

The generated workflows should be committed to the repository.

### Code Formatting and Linting

```bash
# Format all Nix code (uses alejandra, deadnix, statix via treefmt)
nix fmt

# Build specific outputs
nix build .#<package-name>

# Build a specific system configuration
nix build .#nixosConfigurations.hyperion.config.system.build.toplevel
nix build .#nixosConfigurations.iserlohn.config.system.build.toplevel
```

### Terraform Infrastructure

```bash
# Run from the repository root. The dev shell carries every subcommand;
# `plan` only exists here, not as a flake app.
nix develop .#terraform
plan
apply

# Apply directly without entering the shell (mainProgram is `apply`):
nix run .#terraform
```

There is no `.#terraform.wrapper` attribute — `nix run .#terraform.wrapper` fails with
"flake does not provide attribute". The flake exposes `packages.terraform` (the apply
script), `packages."terraform.tf.json"` (the generated config), and `devShells.terraform`
(`apply`, `destroy`, `init`, `plan`, `tofu`).

Each of those commands invokes a `tofu` wrapper that `cd`s into `terraform/` itself, so run
them from the repository root, not from inside `terraform/`.

The terranix wrapper automatically:
- Decrypts required secrets from `secrets/default.yaml` using SOPS
- Sets up SSH tunnels to iserlohn for service management (Lidarr, Prowlarr, Radarr, Sonarr, etc.)
- Exports B2 credentials for backend state storage
- Cleans up SSH connections on exit

## Key File Locations

- **Flake outputs**: `flake/` (modular flake-parts configuration)
- **System configs**: `systems/{hyperion,iserlohn,ulysses}/`
- **NixOS modules**: `modules/nixos/`
- **Home Manager modules**: `modules/home-manager/` (core/, cli/, desktop/, hardware/, theming/)
- **Shared option definitions**: `modules/shared/users/` (cli.nix, gui.nix, etc.)
- **User configs**: `users/awilliams/`
- **Custom packages**: `packages/`
- **Secrets**: `secrets/` (SOPS encrypted)
- **Terraform**: `terraform/` (uses terranix)

## Important Patterns

### Module Organization

- Each service/component has its own module file
- Default imports are handled in `default.nix` files within each category
- Services are logically grouped in `modules/nixos/services/`:
  - `core/` - Essential services (Traefik, Authentik, databases, monitoring)
  - `media/` - Media management and streaming services
  - `development/` - Development tools and CI/CD
  - `communication/` - Matrix and chat services
  - `home/` - Home Assistant and IoT
  - `monitoring/` - Grafana, Prometheus, Loki, and exporters
- NixOS modules use `rat.*` namespace for configuration options
- Home Manager modules are organized in `modules/home-manager/` by domain:
  - `core/` - Foundational modules (accounts, impermanence, SOPS, XDG, MIME)
  - `cli/` - CLI tools and shell config (`development/`, `networking/`, `shell/`, `tools/`, `ai.nix`)
  - `desktop/` - GUI applications (`ai/`, `browsers/`, `chat/`, `development/`, `gaming/`, `hyprland/`, `media/`, `productivity/`, `terminals/`)
  - `hardware/` - Hardware-specific config (security keys, OpenRGB, CoolerControl)
  - `theming/` - Visual theming (Catppuccin, KDE colors, cursors, Steam)
- Home Manager modules use three-level cascading enable options:
  - System-level: `rat.gui.enable`, `rat.gui.development.enable`
  - User-level: `rat.users.<name>.gui.enable`, `rat.users.<name>.gui.development.enable`
  - Per-app: `rat.users.<name>.gui.development.vscode.enable`
- Option sub-keys match directory names: `development`, `gaming`, `terminals` (not `devtools`, `games`, `terminal`)
- Any Home Manager module can add to the scripting `python3` on PATH with `rat.python.packages = ps: [ ... ];` (declared in `cli/python.nix`; definitions are concatenated, local packages come from `pkgs`)

### Nixpkgs/Home-Manager Patches

To apply an unmerged nixpkgs PR as a patch:

1. Add an input to `flake.nix` in the `#region nixpkgs patches` section:
   ```nix
   # <short description of what the patch does> (NixOS/nixpkgs#<PR number>)
   nixpkgs-patch-<PR number> = {
     url = "https://github.com/NixOS/nixpkgs/pull/<PR number>.diff?full_index=1";
     flake = false;
   };
   ```
   Keep `?full_index=1`. Without it, GitHub's servers abbreviate the blob hashes on
   `index` lines to different lengths, so the same diff comes back with different
   bytes and the locked `narHash` fails at random.
2. That's it — the custom patcher module (`modules/extra/flake-parts/patcher.nix`) auto-discovers all inputs prefixed with `nixpkgs-patch-` and applies them. The integration happens in `modules/extra/flake-parts/nixos-hosts.nix`.

The same pattern works for home-manager patches using the `home-manager-patch-` prefix in the `#region home-manager patches` section.

When adding a patch, fetch the PR details to write a useful comment describing what it does.

**Checking which nixpkgs commit is actually in use:**

The root `nixpkgs` input uses FlakeHub's semver URL (`flakehub.com/f/NixOS/nixpkgs/0.1`), which resolves to a specific pinned commit of nixos-unstable. To find that commit, you **must** follow the root node's input mapping in the lock file — do NOT just read `.locks.nodes.nixpkgs.locked.rev`, because that key often belongs to a different transitive nixpkgs (e.g. a dependency's pinned older nixpkgs) and will give a misleading answer.

The correct lookup is two steps:

```bash
# 1. Find which lock node the root's `nixpkgs` input points to (e.g. "nixpkgs_12")
nix flake metadata --json | jq -r '.locks.nodes.root.inputs.nixpkgs'

# 2. Read that node's locked rev
nix flake metadata --json | jq -r '.locks.nodes.<node-name>.locked.rev'
```

Or as a one-liner:

```bash
nix flake metadata --json | jq -r '.locks.nodes[.locks.nodes.root.inputs.nixpkgs].locked.rev'
```

Use this when deciding whether a merged nixpkgs PR is already in your locked nixpkgs (and therefore whether its patch entry under `#region nixpkgs patches` can be removed). To confirm a merged PR is included, compare its merge commit to the root nixpkgs rev with `gh api repos/NixOS/nixpkgs/compare/<merge-sha>...<root-nixpkgs-rev>` — a `behind_by: 0` result means the merge commit is an ancestor and the patch is safe to drop.

### Secret Management

- All secrets use SOPS encryption stored in `secrets/`
- Reference secrets in configurations using `config.sops.secrets.<name>.path`
- Never commit unencrypted secrets
- SOPS configuration is in `modules/nixos/sops.nix`
- Terraform secrets are decrypted by the terranix wrapper at runtime

### Lovelace Custom Cards

Custom Lovelace modules are packages in `packages/`, installed to
`$out/<pname>.js` and listed in `rat.services.home-assistant.customLovelaceModules`.

Setting that option to a non-empty list makes the nixpkgs module set
`lovelace.resource_mode = "yaml"`, which means Home Assistant loads resources
from `configuration.yaml` and **ignores `.storage/lovelace_resources`**. The
UI's Settings → Dashboards → Resources page stops working; add packages to
`customLovelaceModules` instead. Any resource registered through the UI must be
deleted *before* the list becomes non-empty, because the resource-management
websocket API disappears with the switch to YAML mode.

Give each card a content-hashed `version` — the module appends it to the
resource URL as a query string, so a card edited without a version bump is
served from browser cache.

### Coding Agent Configuration

Claude Code policy is machine-wide: `modules/nixos/ai/` writes drop-ins to
`/etc/claude-code/managed-settings.d/`, which Claude Code applies above each
user's `~/.claude/settings.json`. Add hooks, permissions and other policy keys
through `rat.ai.claude-code.settings` (one attribute per drop-in file). Lists
such as `hooks` merge with the user's own; scalar keys set there can no longer
be changed from Claude Code's UI, so keep preferences like `theme`, `model` and
plugins out of it.

The same two shell guards (`modules/nixos/ai/hooks/`) also run in OpenCode:
`modules/nixos/ai/plugins/rat-guards.ts` is installed as
`/etc/opencode/plugins/rat-guards.ts`, a server plugin that loads for every
user. It calls the guard binaries the `10-guards` drop-in uses, so a guard
changes in one place for both agents.

Each user's agent instructions are layered. `rat.users.<name>.cli.ai` holds
what every coding agent gets: `context` (the global CLAUDE.md / AGENTS.md),
`rules` and `skills`. `cli.ai.claude-code`, `cli.ai.opencode`, `cli.ai.codex`
and `cli.ai.antigravity-cli` take the same three options for one harness only.
A harness's context is appended after the shared one, and a harness rule or
skill replaces a shared one of the same name.
`modules/home-manager/cli/ai-layering.nix` does the merge for every harness.
Shared files live in `users/<name>/ai/`; Claude-only ones in
`users/<name>/claude/`.

Codex gets them through `modules/home-manager/cli/codex.nix`
(home-manager's `programs.codex`, with `package = null` because `ai.nix`
installs Codex in the agent slice). Codex's `rules/` holds command-approval
policy, not instructions, so the rules are appended to `~/.codex/AGENTS.md`
after the context. The Codex desktop application also writes `config.toml`, so
`mutableSettings` merges the shared MCP servers into it at activation (the
shared `linear-server` under Codex's existing name, `linear`). A server
removed from Nix stays in the file until deleted by hand.

Antigravity CLI gets them through `modules/home-manager/cli/antigravity-cli.nix`,
which writes `~/.gemini/config/{AGENTS.md,rules/,skills/}` directly: that is
the global root `agy` 1.5 reads, and home-manager's `programs.antigravity-cli`
puts skills elsewhere. A rule without frontmatter gets `trigger: always_on`,
since Antigravity otherwise loads it only on request. That home-manager module
is enabled (without a package) only to merge the shared MCP servers into
`~/.gemini/config/mcp_config.json` with `mutableSettings`.

Claude Code gets the merged values through
`modules/home-manager/cli/development/claude-code.nix`, plus its own
`cli.ai.claude-code.settings`. `settings.json` is read-only: anything changed
from Claude Code's UI (theme, `/model`, plugin toggles) lasts one session, so
make lasting changes in the user's Nix config. Permission approvals are
unaffected; Claude Code saves them to each project's
`.claude/settings.local.json`.

For `awilliams`, `users/awilliams/claude/web-tools.nix` denies Claude Code's
WebSearch and WebFetch. Parallel (a claude.ai connector, added on the account
rather than in Nix), Exa's plugin, `fetch-doc`, `agent-browser` and a `browser`
subagent take their place. The subagent starts its own `chrome-devtools` MCP
server with a separate Chrome profile;
`rat.claude-code.excludedMcpServers` keeps a shared server out of Claude Code's
ordinary sessions.

OpenCode (2.x) gets them through `modules/home-manager/cli/ai.nix`: context
becomes `~/.config/opencode/AGENTS.md`, rules go to
`~/.config/opencode/rules/` and are listed in `instructions`. The module
writes V2-native `opencode.json` (`plugins`, `permissions`, `agents`,
`mcp.servers`) itself rather than using home-manager's `enableMcpIntegration`,
which still emits OpenCode 1's flat `mcp.<name>`. `cli.ai.opencode.settings`
and `cli.ai.opencode.cli` add to `opencode.json` and `cli.json`. List
settings (`plugins`, `permissions`, `instructions`, `skills`) are appended,
because the last matching permission wins. Both files are checked against the
package's JSON schema at build time.

OpenCode also discovers everything under `~/.claude/skills`, which is how
Claude Code's plugin skills (comfy-cli, Exa, claude.ai's synced skills) reach
it. Skills declared only in `cli.ai.claude-code.skills` are hidden from
OpenCode with a `skill` deny permission. When OpenCode has no context of its
own, it falls back to `~/.claude/CLAUDE.md`, so Claude-only context is only
kept out of OpenCode while shared or OpenCode context exists.

gstack is off by default (`rat.ai.gstack.enable`; it conflicted with Claude
Code's native tools). When enabled, `packages/gstack` (its own `./setup` runs
inside the build) is linked into each AI user's Claude Code, Codex and OpenCode
skill directories by `modules/home-manager/cli/gstack.nix`, and its hooks come
from the same build as the `20-gstack` drop-in. With it off, the module's
activation removes the symlinks an earlier run left behind.

### Custom Package Development

- Add new packages to `packages/` directory
- The `local-packages` flake-parts module (`modules/extra/flake-parts/local-packages.nix`) provides automatic package discovery
- Packages are automatically available as `pkgs.<name>` after being added
- Follow existing package patterns for consistency
- All packages should have `passthru.updateScript` set

### Blood

`packages/blood-lang/` compiles Blood from source, using upstream's release
binary (`bootstrap.nix`, `seed.json`) only as the seed. It is self-contained so
that it can be copied into nixpkgs: keep flake inputs out of it.
`nix build .#blood-lang.tests.wrapper` tests its command wrapper.
`modules/home-manager/cli/development/blood.nix` enables the `blood-nix`
input's Home Manager module with that package. The agent skill goes through
`cli.ai.skills` instead of the module's `skill` option, with the input's Nix
section added to the package's skill.

### Terraform Service Configuration

- Infrastructure definitions in `terraform/` using terranix
- Automatically integrates with NixOS configuration via `config.links` for service discovery
- Uses SSH tunneling for secure remote management to services not exposed publicly
- Terraform state is stored in Backblaze B2
- Service configurations in `terraform/arrs/` and `terraform/authentik/`

### NixOS Configuration Patterns

- System-specific configurations in `systems/{hyperion,iserlohn}/default.nix`
- Use `lib.mkAfter` and `lib.mkBefore` for careful ordering of lists
- Hardware-specific modules: Disko for disk partitioning, ZFS management, Lanzaboote for Secure Boot
- TPM2 integration for system identity and secret unsealing
- Impermanence enabled on iserlohn with ZFS for ephemeral root

## Key Flake Inputs

The configuration sources most inputs from [FlakeHub](https://flakehub.com) for improved reliability and semantic versioning. When adding or updating inputs:

- **Prefer FlakeHub URLs**: Use `https://flakehub.com/f/<org>/<repo>/*` for inputs available on FlakeHub
- **Version patterns**: Use `/*` for latest compatible version; for nixpkgs, `/0.1` is a special FlakeHub convention meaning "current nixos-unstable"
- **Fallback to GitHub**: Use `github:<org>/<repo>` only for inputs not published to FlakeHub

The configuration uses several important flake inputs:

- **Core Inputs**:
  - `nixpkgs` - Main package repository (unstable channel)
  - `determinate` - Determinate Systems Nix for improved CLI and features
  - `home-manager` - User environment management
  - `flake-parts` - Modular flake organization
  - `sops-nix` - Secrets management

- **NixOS Extensions**:
  - `lanzaboote` - Secure Boot support
  - `disko` - Declarative disk partitioning
  - `impermanence` - Ephemeral root filesystem support
  - `microvm` - MicroVM virtualization
  - `nixvirt` - Libvirt/KVM declarative configuration
  - `nixos-wsl` - WSL support (available but not currently used)

- **Theming**:
  - `catppuccin` - Catppuccin theme integration
  - `spicetify-nix` - Spotify theming
  - `apple-fonts` / `apple-emoji` - Apple fonts and emoji
  - Various Catppuccin themes for specific applications

- **Desktop Environment**:
  - `hyprland` - Wayland compositor
  - `hyprlock` - Screen locker
  - `hyprland-plugins` - Additional Hyprland functionality
  - `pyprland` - Hyprland extensions in Python

- **External Software**:
  - `authentik-nix` - Authentik SSO
  - `anime-game-launcher` - Game launcher
  - `zen-browser` - Zen browser

- **Development Tools**:
  - `terranix` - Terraform configuration in Nix
  - `treefmt-nix` - Code formatting
  - `fenix` - Rust toolchain management
  - `flake-compat` - Enables importing flake as traditional Nix expression (for nix-update compatibility)

## Testing Changes

Always test system changes safely:

1. Use `nix run .#boot` for boot-time testing rather than immediate switch
2. Test package builds with `nix build .#<package>` before system rebuild
3. Verify formatting with `nix fmt` before commits
4. For server deployments (iserlohn), ensure SSH access before deploying changes
5. Check `nix flake check` for basic validation (may take a while)
6. Use `--show-trace` flag for debugging evaluation errors

## Local Source Repositories

- **nixpkgs source**: `~/Development/nixpkgs` — Local checkout of the nixpkgs repository. Use this when you need to look up package definitions, NixOS module implementations, or service option details.
- **home-manager source**: `~/Development/home-manager` — Local checkout of the home-manager repository. Use this when you need to look up home-manager module implementations or option definitions.

## Additional Notes

- Both systems use ZFS with the `rpool` pool name
- The configuration uses Catppuccin theming extensively across applications
- Custom fonts include Apple SF Pro, SF Mono, and New York
- The `rat.*` namespace is used for custom NixOS options throughout the configuration
- Nixpkgs patches: see "Nixpkgs/Home-Manager Patches" section under Important Patterns
- Root `default.nix` uses `flake-compat` to expose the flake for `nix-update` compatibility
