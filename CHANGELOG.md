# Changelog

All notable changes to **zpkg** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
