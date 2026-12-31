# Changelog

All notable changes to **zpkg** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.5.0] - 2026-12-31

Delivers a 3-iteration benchmark-driven performance overhaul across template rendering, 3-way drift, packed snapshots, diagnostics, and parallel catalog validation, alongside high-value zero-hardcoded template, variable, compatibility-contract, and answer-file features.

### Added

- **Template Loops & New Filters (`src/template.blood`)**
  - Added `{% for <item> in <list_var> %}...{% endfor %}` iterating comma- or newline-separated lists with nested loop scoping and built-in loop metadata (`loop_index`, `loop_index1`, `loop_first`, `loop_last`).
  - Added `json` (RFC 8259 string escaping), `title` (Title Case), `default("fallback")`, and `indent("  ")` template filters.
- **Conditional & Computed Variables (`src/manifest.blood`, `src/layers.blood`)**
  - Added optional `when = "<expr>"` on `[[vars]]` (skipping prompts and `required` when false, enabling Copier-style derived/computed variables with `when = "false"`).
  - Added dynamic template interpolation in `[[vars]].default` evaluated sequentially in declaration order against previously resolved variables (e.g. `default = "{{ project_name | snake }}"`).
- **Stack Compatibility Contracts (`src/manifest.blood`, `src/layers.blood`, `src/scaffold.blood`, `src/cli_args.blood`, `src/mcp_server.blood`)**
  - Added optional top-level `min_zpkg_version`, `provides`, `requires` (supporting applied stack IDs, provided capability tags, and `file:<relpath>` presence checks with symlink safety), and `conflicts` fields in `stack.toml`.
  - Persists `provides` into `zpkg.json` (backward-compatible, omitted when empty), enforces `min_zpkg_version` across composition, enforces `requires`/`conflicts` on `zpkg apply` (overridable with `--force`), and surfaces contracts in `zpkg show` and `zpkg_show_stack`.
- **Reproducible Answer Files (`--vars-file`, `src/manifest.blood`, `src/cli_args.blood`)**
  - Added `--vars-file <PATH>` on `new`, `apply`, `diff`, and `update` supporting both TOML (including 1-level scoped `[layer]` tables) and flat JSON objects, with explicit `-v`/`--var` flags taking precedence.
- **Native Micro-Benchmark Suite (`src/perf_bench.blood`)**
  - Added 6 `blood bench` (`-O3`) kernels covering large template rendering, static 64 KB tag scanning, deep glob matching, deep JSON merging, 3-way JSON merging, and 3-way append merging.

### Performance

- **Template Engine (`3.26x` faster large render / `-91.5%` allocs; `3.02x` faster 64 KB static scan / `-88.9%` allocs):** Single-pass `find_from("{")` tag lexer, zero-copy byte spans across lexing/parsing, boxed `If`/`For` AST nodes (shrinking `Node` ~2.75×), per-render expression & condition caches outside loops, and fused single-pass NUL+tag scanning in `layers.blood`.
- **3-Way JSON Merge (`7.14x` faster / `-95.6%` allocs):** Zero-alloc structural equality short-circuits in `json_eq_semantic` and `merge_json_3way_at` before allocating hash maps or recursing into unchanged nested subtrees.
- **Glob Matcher (`2.20x` faster / `-78.1%` allocs):** Zero-alloc ASCII byte segment matching, literal fast path, and single path split in `matches_any`.
- **Packed Base Snapshots & Zero-Blob Verification (`3.04x` faster `diff`, `2.86x` faster `doctor`):** Packed all snapshot payloads into a single contiguous `pack.bin` with `(offset, len)` bounds-checked indices (100% backward-compatible with legacy per-file `blobs/`), metadata-only `verify_snapshot` for `doctor`, and untouched-file disk read skipping in `drift.blood`.
- **Parallel Multi-Core Catalog Validation (`2.38x` faster `validate --catalog`):** Added `.Scheduler` capability (`package.blood`) and structured `std.tasks.PoolTasks` `scope`/`fork` parallelism in `validate_catalog_dir` with deterministic catalog-order issue aggregation.
- **Fast Scaffolding, Layering & `zdocs/` (`1.56x` faster large `new`, `1.45x` faster `apply+remove`, `1.24x` faster `docs sync`):** Direct symlink-safe `O_CREAT|O_EXCL` file creation on fresh `run_new`, zero-copy `composed.files.remove` move into snapshots, preflight merge caching in `run_apply`, streaming single-buffer heading extraction & search in `zdocs.blood`, `DirEntry.kind` tree walks, and single-fetch `git merge --ff-only @{u}` in `tap.blood`.

### Verification

- 136 offline unit, integration, security regression, MCP stdio, TUI `TestApp`, and end-to-end CLI tests passing (`blood test`), clean `blood check`, zero `blood lint` warnings/errors, `blood bench` (`-O3`) regression-free, and verified portable native release binary build (`BLOOD_CPU=generic blood build zpkg.main --release -o ./zpkg`).

## [v0.4.0] - 2026-12-31

Adds safe, reversible stack/layer un-installation (`zpkg remove <id>` and `zpkg_remove` MCP tool), improves nested JSON 3-way key removal so sibling keys are preserved without false conflicts, and upgrades CI/Release GitHub Actions off Node 20.

### Added

- **Reversible `zpkg remove <ID>` (`src/drift.blood`, `src/cli_args.blood`)**
  - Safely un-applies any applied stack or layer recorded in `zpkg.json` (`--dir`, `--force`, `--dry-run`, `--json`, `--offline`).
  - Reverses `replace` / `skip_if_exists` files only when their BLAKE3 hash matches the recorded template hash (or `--force` is passed), refusing locally modified files atomically *before* touching any file on disk (`conflict_refused`) and never deleting files still tracked by another applied entry (`kept_shared`).
  - Reverses `json_merge` overlays by stripping only brick-owned keys (preserving user/sibling keys and failing cleanly on modified brick values unless `--force` is passed) and reverses `append` overlays by removing exact base-owned lines while keeping user lines.
  - Prunes newly emptied parent directories strictly inside the project root (deepest-first, verified regular dirs via `lstat` + empty via `list_lossless`), updates `zpkg.json` atomically, and resyncs `zdocs/INDEX.md` while preserving `<!-- zpkg:local -->` team notes.
- **13th Native MCP Tool (`zpkg_remove`, `src/mcp_server.blood`)**
  - Exposes `zpkg_remove` over stdio MCP, honoring `--read-only` (blocking writes while permitting `dry_run: true`) and `--root` symlink-aware workspace jailing.

### Changed & Fixed

- **Nested 3-Way JSON Key Removal (`merge_json_3way_at`)**
  - When upstream removes a JSON object key (`base` and `local` are objects, `target` omits the key), 3-way merge now recurses into the nested object instead of flagging the whole parent object as a conflict — cleanly removing brick-owned nested entries (e.g. `dependencies.ioredis`) while preserving sibling keys (e.g. `dependencies.hono`) and pruning now-empty parent objects.
- **GitHub Actions CI & Release Workflows**
  - Upgraded `actions/checkout` (`v7`), `actions/cache` (`v6`), `actions/upload-artifact` (`v7`), and `actions/download-artifact` (`v8`) to eliminate Node 20 deprecation warnings.

### Verification

- 131 offline unit, integration, security regression, MCP stdio, TUI `TestApp`, and end-to-end CLI tests passing (`blood test`), clean `blood check`, zero `blood lint` warnings/errors, and verified portable native release binary build (`BLOOD_CPU=generic blood build zpkg.main --release -o ./zpkg`).

## [v0.3.1] - 2026-12-31

Adds a single-command SHA-256-verified binary installer (`install.sh`), GitHub Actions CI and cross-platform native binary release automation (`linux-x86_64`, `linux-arm64`, `macos-arm64`), and completes a full-codebase algorithmic, parser, security, and zero-hardcoding audit.

### Added

- **Single-Binary Distribution & CI/CD**
  - Added POSIX `install.sh` (`curl -fsSL https://raw.githubusercontent.com/aswin402/zpkg/main/install.sh | sh`) supporting `linux-x86_64`, `linux-arm64`, and `macos-arm64` with automatic latest-tag resolution, `SHA256SUMS.txt` verification, and atomic staging into `~/.local/bin/zpkg`.
  - Added GitHub Actions CI (`.github/workflows/ci.yml` across Linux x86_64 and macOS arm64 running `blood test`, `blood check`, zero-warning `blood lint`, and portable release builds) and automated multi-platform release packaging (`.github/workflows/release.yml`).
  - Added repository hygiene files (`CONTRIBUTING.md`, `SECURITY.md`, Dependabot, PR template, and issue forms).

### Changed & Hardened

- **Zero-Hardcoding Cleanup**
  - Removed the hardcoded `"blood"` toolchain probe from `zpkg doctor` and `zpkg_doctor` MCP metadata (`doctor` now probes only universal runtime deps `git` and `sh`).
  - Replaced the 4-scheme URL allowlist in `zpkg validate` with an algorithmic RFC 3986 URI scheme detector.
  - Derived initial TUI dimensions dynamically from `term_winsize` instead of hardcoded constants.
- **Algorithmic & Parser Upgrades**
  - Replaced exponential recursive `**` glob matching with an iterative two-pointer `O(P*S)` matcher and Unicode `Char` scalar `?`.
  - Rewrote the template lexer/evaluator for single-pass lexing, quote-aware close-delimiter scanning, true short-circuit `and`/`or`, strict filter comma/arity/escape parsing, UTF-8-preserving `split_words`, `RawText` trim isolation, and `MAX_EVAL_DEPTH = 64` recursion guards.
  - Replaced `O(B*O)` JSON merging and formatting-sensitive JSON equality with `O(N)` `Map` indexing and semantic order-/numeric-aware 3-way JSON comparison.
  - Replaced `Set`-based `trim()` 3-way `append` merges with exact-line multiplicity- and indentation-preserving line merges.
  - Replaced ad-hoc markdown link scanning in `zpkg validate` with a CommonMark-aware scanner handling YAML frontmatter, backtick/tilde code fences, inline code spans, balanced parentheses, `<angle>` URLs, and link titles.
  - Hardened CLI `--json` detection to stop at `--` and skip option values, and eliminated double `cli.matches` parsing.

### Security

- Upgraded `write_file_bytes` executable writes to atomic `CreateNew` sibling staging (`0o755`) + `rename`, preventing leaf symlink following.
- Enforced full parent-segment `lstat` symlink checks across `run_new`, `run_apply`, `drift`, `doctor`, `zdocs`, `layers` relative Git children, snapshot blobs, and tap `catalog.toml`.
- Hardened Git invocations with `-c credential.interactive=never -c core.askPass=/bin/false`, 120s timeout, strict `validate_git_ref`, unique `temp_seed()` staging dirs, length-prefixed BLAKE3 snapshot framing, and non-destructive error propagation in `clean_cache`.
- Detached stdin (`exec </dev/null`) and added a 300s timeout on shell hooks/installers; sanitized `<!-- zpkg:local -->` injection in `zdocs/INDEX.md`; rejected C1 control scalars in TUI input, wrong TOML types, duplicate `[[vars]]`/taps, short `base_snapshot` hashes, and non-canonical `..` file keys.

### Verification

- 126 offline unit, integration, security regression, MCP stdio, TUI `TestApp`, and end-to-end CLI tests passing (`blood test`), clean `blood check`, zero `blood lint` warnings/errors, and verified portable native release binary build (`BLOOD_CPU=generic blood build zpkg.main --release -o ./zpkg`).

## [v0.3.0] - 2026-12-31

Adds composable Blood-style `zdocs/` AI knowledge packs (`zpkg docs`), declarative `[context]` project briefs (`zpkg context`), offline stack and tap catalog validation (`zpkg validate`) with `doctor` `zdocs/` health checks, and MCP `docs`/`context` primitives plus a canonical `--root <PATH>` workspace jail.

### Added

- **Composable `zdocs/` Knowledge Packs (`[docs]` & `zpkg docs`)**
  - Optional `[docs]` (`dir`, `auto_index`) and `[[docs.topics]]` (`path`, `title`, `summary`, `tags`) sections in `stack.toml`, with template variable rendering, post-order layer composition, and backward-compatible `zpkg.json` persistence.
  - Auto-maintained compact `zdocs/INDEX.md` regenerated automatically on `zpkg new`, `zpkg apply`, `zpkg update`, and `zpkg docs sync` while preserving team notes below a standalone `<!-- zpkg:local -->` marker line and excluding auto-generated `INDEX.md` from false 3-way drift.
  - On-demand CLI lookup commands (`zpkg docs list [--tag]`, `zpkg docs show <topic>`, `zpkg docs search <query>` with `pkg/fuzzy` ranking and 1-based line snippets, and `zpkg docs sync`).
  - Upgraded `zpkg init-stack` to scaffold a Blood-style starter `template/zdocs/` pack (`architecture.md`, `conventions.md` with a *Write This / Not That* table, and `packages.md`) alongside `[docs]` and `[context]` in `stack.toml`.
- **Declarative Project Context Brief (`[context]` & `zpkg context`)**
  - Optional zero-hardcoded `[context]` section in `stack.toml` supporting arbitrary author-defined `summary`, `paths`, `commands`, `packages`, and `notes` maps that fold deterministically across composed layers and applied entries in `zpkg.json`.
  - `zpkg context [--dir <PATH>]` emits a compact Turn-1 brief for humans and AI coding agents (human text + `--json`).
- **Offline Stack & Tap Validation (`zpkg validate`) & `doctor` `zdocs/` Check**
  - `zpkg validate <source> [--ref] [--subdir] [--catalog]` validates `stack.toml` and `catalog.toml` manifests, dry-renders every template and `when` expression, verifies declared `[[docs.topics]]` paths and relative markdown links inside `zdocs/`, detects duplicate catalog stack names, and checks symlink safety offline without creating `config.toml`.
  - Added an 8th check (`zdocs`) to `zpkg doctor` verifying project `zdocs/` integrity, declared topic existence, `INDEX.md` presence, and symlink rejection.
- **MCP `v0.3.0` Tools, Resources & `--root <PATH>` Workspace Jail**
  - Added 4 read-only MCP tools (`zpkg_context`, `zpkg_docs_list`, `zpkg_docs_read`, `zpkg_docs_search` — 12 tools total) and 2 static resources (`zpkg://context`, `zpkg://zdocs` — 4 resources total), with tightened `open_world_hint` annotations on local tools.
  - Added `zpkg serve --root <PATH>` enforcing canonical, symlink-aware path containment across all project/target arguments (`dir`, `target_dir`, including omitted `target_dir` and nested non-existent paths) while still allowing stack `source` resolution from taps and Git repos.

### Security

- Rejected path-traversal and collapsing/dot relative paths (`..`, `.`, `a/..`, absolute paths) across `[docs].dir`, `[[docs.topics]].path`, rendered topic paths, `zpkg.json` `files` keys, and omitted MCP `target_dir` defaults.
- Enforced symlink rejection across `zdocs/` directory segments, `zdocs/INDEX.md`, topic `.md` files, `zpkg.json`, and local relative stack directories inside `catalog.toml` during `zpkg validate`.
- Verified MCP `--root` workspace jail against parent traversal, sibling-prefix paths, absolute escapes, symlink escapes inside `--root`, dangling symlinks, and valid symlinked `--root` directories.

### Verification

- 110 offline unit, integration, security regression, MCP stdio, TUI `TestApp`, and end-to-end CLI tests passing (`blood test`), clean `blood check`, zero `blood lint` warnings, and verified native binary build (`blood build zpkg.main -o ./zpkg`).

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
