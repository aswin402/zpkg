# Changelog

All notable changes to **zpkg** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.2.0] - 2026-12-31

Adds native environment and project diagnostics (`zpkg doctor`), a native Blood stdio MCP server (`zpkg serve`), and an interactive fuzzy TUI stack picker (`pkg/tui`), while tightening trust and read-only guarantees across all entrypoints.

### Added

- **Environment & Project Diagnostics (`zpkg doctor`)**
  - Diagnoses host toolchain binaries (`git`, `sh`, `blood`) using bounded 5-second executable probes, verifying that tools on `PATH` execute cleanly rather than merely existing.
  - Inspects `ZPKG_HOME` / `config.toml` without mutating uninitialized homes, validates all registered taps and `catalog.toml` manifests, summarizes cached Git repos and BLAKE3 snapshots, and checks `./zpkg.json` locks, base snapshots, and tracked files.
  - Supports both human-readable reports and structured `--json` output with accurate exit codes (`0` healthy/warnings, `1` failures).
- **Native Blood MCP Stdio Server (`zpkg serve`)**
  - Built directly on Blood `v0.0.24`'s `pkg/mcp` and `pkg/mcp.stdio` (zero C sources, zero `.Net` capability), isolating inner command output via `std.sys.Stdio.Null` so `stdout` carries strictly valid JSON-RPC frames.
  - Exposes 8 MCP tools (`zpkg_doctor`, `zpkg_list_stacks`, `zpkg_show_stack`, `zpkg_diff`, `zpkg_cache_list`, `zpkg_new`, `zpkg_apply`, `zpkg_update`) and 2 static resources (`zpkg://config`, `zpkg://taps`).
  - Supports `--read-only` (blocking live `new`/`apply`/`update` writes while permitting `dry_run: true`) and operator-only `--trust`.
- **Interactive Fuzzy TUI Stack Picker (`pkg/tui`)**
  - Full-screen terminal fuzzy stack picker built on Blood's `pkg/tui`, `pkg/terminal`, and `pkg/fuzzy`, wired into `zpkg list -i/--interactive` and interactive `zpkg new` when stdin and stdout are TTYs (`TERM != "dumb"`).
  - Supports live fuzzy ranking, UTF-8 query editing and backspace, `Ctrl+N`/`Ctrl+P`/arrow navigation, `Ctrl+U` query clearing, viewport scrolling, dynamic terminal resize clamping, and `Esc`/`Ctrl+C` cancellation.
  - Tested deterministically offline via `tui.TestApp`.

### Security

- **Operator-Only MCP Trust Boundary**: Added `require_explicit_trust` enforcement on scaffolding and update pipelines in MCP mode so `zpkg serve` without `--trust` never auto-trusts local directories or cached Git trees — closing 2-step remote-to-local and cache-reuse hook execution bypasses.
- **Strict Read-Only Config Loading**: Added `zpkg.config.load_readonly` so `zpkg serve --read-only`, `zpkg doctor`, and read-only MCP tools/resources never create `ZPKG_HOME` or write `config.toml` on disk.
- **Strict MCP Input Validation**: Verified that decoded MCP tool arguments are JSON objects before dispatch, rejecting array/scalar payloads with structured tool errors and returning JSON-RPC `-32002` (`resource_not_found`) on unknown resource URIs.
- **Terminal Escape Neutralization**: Routed all untrusted tap/stack text in the TUI picker through `v.text_untrusted`, preventing ANSI/OSC terminal escape injection from third-party catalogs.

### Verification

- 93 offline unit, integration, security regression, MCP stdio, TUI `TestApp`, and end-to-end CLI tests passing (`blood test`), clean `blood check`, zero `blood lint` warnings, and verified native binary build (`blood build zpkg.main -o ./zpkg`).

## [v0.0.1] - 2026-12-31

Initial native Blood (`v0.0.24`) release of **zpkg** — a zero-hardcoded, directory-based composable project scaffolder and Copier-style 3-way merge drift engine.

### Added

- **Zero-Hardcoded Stack Architecture**
  - Directory-based stacks defined declaratively via `stack.toml` + `template/`, with zero built-in templates, zero hardcoded default tap URLs, and zero hardcoded language or package-manager detection.
  - Starter stack generator (`zpkg init-stack <name> [--kind project|layer] [--dir <path>]`) for authoring new stacks and reusable bricks in seconds.
- **Unified Source Resolution & Decentralized Git Taps**
  - Supports local paths (`./`, `../`, `/`, `~/`, `file://`), Git host shorthands (`gh:`, `gl:`, `cb:`), full Git URLs with `//subdir` and `#ref` selectors, and named tap aliases (`<tap>/<name>` or unambiguous `<name>`).
  - Decentralized tap catalog management (`zpkg tap add|list|update|remove`) reading `catalog.toml` from any Git repository or local directory, with fuzzy search (`zpkg list --query`), category/kind filtering, and ambiguity detection.
- **Native Blood Template Engine**
  - Full mustache/Jinja-inspired template syntax (`{{ var | filter }}`, `{% if %}` / `{% elif %}` / `{% else %}` / `{% endif %}`, whitespace trim markers `{{-` / `-}}`, and `{% raw %}...{% endraw %}` blocks) with chained casing and string filters (`snake`, `kebab`, `pascal`, `camel`, `upper`, `lower`, `title`, `replace`, `trim`).
  - Strict undefined-variable diagnostics reporting exact file name and 1-based line numbers.
  - Dynamic filename and directory rendering (`render_rel_path`) with automatic binary file pass-through (`is_binary_bytes`).
- **Composable Layer DAG & Virtual Overlays**
  - Post-order DAG composition (`[[layers]]`) supporting conditional `when` expressions, forwarded `[layers.vars]`, diamond dependency deduplication, and cycle detection with full dependency traces.
  - File overlay strategies (`replace`, `append`, `json_merge`, `skip_if_exists`) applied deterministically in memory before writing to disk, preserving POSIX executable bits.
- **Scaffolding, Brick Application & Interactive Prompts**
  - `zpkg new` scaffolds new projects, records provenance in `zpkg.json`, and saves BLAKE3 content-addressed base snapshots in `~/.zpkg/cache/snapshots/`.
  - `zpkg apply` overlays reusable bricks onto existing projects (including non-zpkg repositories), refusing silent overwrites unless `--force` is passed.
  - `zpkg show` inspects stack metadata, resolved layers, variables, planned files, installers, and hooks with per-source trust status.
  - Interactive TTY stack picker (fuzzy-filtered) and variable prompting across root and nested child layers, with `--yes` and `--dry-run` modes.
- **Copier-Style 3-Way Merge Drift & Upgrade Engine**
  - `zpkg diff [--exit-code]` computes unified diffs and classifies upstream additions, updates, removals, merges, and conflicts (returning exit code `2` when drift is detected with `--exit-code`).
  - `zpkg update` performs non-destructive 3-way line merges via Blood's native `pkg/diff` alongside semantic 3-way JSON object merges (`json_merge`) and line-delta merges (`append`) for standalone `apply` overlays.
  - Configurable conflict modes (`inline`, `rej`, `keep-local`, `take-upstream`) returning exit code `3` when unresolved conflicts remain.
  - Cross-machine resilience: automatically reconstructs 3-way merge baselines from recorded Git commit SHAs (and pinned layer revisions) when the local snapshot cache is missing, and falls back safely to non-destructive 2-way diffs for uncached local-directory stacks.
  - SemVer tag auto-advancement skipping prereleases unless `--prerelease` is passed, plus automatic preservation of root and child-layer answers across updates.
- **Trust-Gated Execution, Cache Management & Machine-Readable CLI**
  - Safe `sh -c` lifecycle hooks (`pre_create`, `post_create`, `pre_apply`, `post_apply`, `post_update`) and data-driven `[[install]]` candidate resolution passing variables strictly via `ZPKG_VAR_*` environment variables (never shell-interpolating user input).
  - Per-source trust isolation: local stacks and stacks inside `--trusted` taps run cleanly; remote stacks, remote composed layers, and external URLs inside trusted taps stay untrusted until explicitly approved interactively or via `--trust`.
  - Local cache inspection and pruning (`zpkg cache list`, `zpkg cache clean [--repos|--snapshots|--all] [--force]`) that spares active `./zpkg.json` base snapshots by default.
  - Structured `--json` output envelopes across all 9 subcommands and global flags (`--json`, `--offline`, `--home <path>`, `--help`, `--version`).

### Security

- Enforced strict Git URL scheme allowlist (`https://`, `http://`, `ssh://`, `git://`, `file://`, `git@host:path`), rejected leading-`-` URLs/refs, inserted `--` positional separators on Git invocations, and disabled `protocol.ext` and `protocol.fd` helpers.
- Blocked path traversal in rendered template paths, `[template].root`, tap catalog relative sources, `zpkg.json` `subdir` / `base_snapshot`, and snapshot `manifest.json` blob and file paths.
- Rejected symlinks across `template/` roots, nested template files, `stack.toml`, and remote relative layer directories.
- Blocked remote taps from referencing local filesystem paths (preventing local-trust escalation), detected recursive tap alias cycles, and enforced strict tap naming rules.

### Verification

- 75 offline unit, integration, security regression, and end-to-end CLI tests passing (`blood test`), clean `blood check`, zero `blood lint` warnings, and verified native binary build (`blood build zpkg.main -o ./zpkg`).
