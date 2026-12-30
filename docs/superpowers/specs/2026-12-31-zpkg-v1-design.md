# `zpkg` v1 Design Specification

**Date:** 2026-12-31  
**Status:** Ready for Approval (Builder Check Completed)  
**Target Language & Toolchain:** Native Blood `v0.0.24`  
**Scope:** V1 — Zero-Hardcoded Composable Scaffolding & 3-Way Drift Engine

---

## 1. Intent & Why

`zpkg` is a native Blood CLI and cleaner successor to [`onpkg`](https://github.com/aswin402/onpkg).

`onpkg` proved the value of fast, developer- and agent-friendly project scaffolding, but accumulated structural pain points:
- ~1.6 MB of stack templates compiled directly into source code (`react_vite.rs` alone is 1.3 MB), duplicating 30+ files across minor variants (`react-vite`, `react-vite-full`, `react-vite-gsap`).
- Overlapping commands and mismatched schemas (`stack` vs `template` vs `init`).
- Custom templates packed as escaped triple-quoted strings inside monolithic `.toml` files (painful to edit, lint, or store binary assets).
- Hardcoded language/package-manager detection (`bun`/`npm`/`uv`/`flutter`/`cargo`) with no Blood support.
- Destructive 2-way `diff --apply` that overwrote user edits instead of merging upstream template changes.

`zpkg` v1 rebuilds the **scaffolding & drift** core natively in Blood with zero hardcoded templates, directory-based composable stacks, decentralized Git taps, and Copier-style 3-way merge updates — establishing a clean foundation for v2 capabilities (`sync`, `map`, `pack`, `serve` MCP, skills, and package registries).

---

## 2. Goals, Non-Goals, and Anti-Goals

### Goals
1. **Zero hardcoded stacks, taps, or installers:** The `zpkg` binary contains 0 KB of built-in templates, zero hardcoded default tap URLs, and zero hardcoded runtime `if/else` installer chains. Every stack is a normal directory (`stack.toml` + `template/`), fetched from local paths, Git repos/subpaths, or user-registered Git taps.
2. **Composable layers & bricks:** Stacks can compose other stacks/layers via an ordered DAG (`[[layers]]`) with cycle detection and per-file overlay strategies (`replace`, `append`, `json_merge`, `skip_if_exists`). Standalone layer bricks can also be applied onto any existing project and tracked independently.
3. **True 3-way merge drift & upgrades:** Every scaffolded project records its provenance (`source`, pinned `rev`/snapshot, `answers`, and tracked file hashes) in `zpkg.json`. `zpkg diff` and `zpkg update` compute a 3-way merge (Base vs Local vs Upstream Target) using Blood's native `pkg/diff` (plus semantic 3-way overlay merge for standalone `append`/`json_merge` bricks), preserving local edits and clearly surfacing real conflicts.
4. **Clean, strict native template engine:** Supports variable interpolation (`{{ var }}`), chained casing/string filters, `{% if %}`/`{% elif %}`/`{% else %}`/`{% endif %}` conditionals, `{% raw %}` blocks, dynamic file/folder paths, binary pass-through, and strict undefined-variable errors.
5. **Safe by default:** Path-traversal and symlink-escape protection on all rendered outputs, `--dry-run` previews, environment-variable-only hook context (no shell-interpolated template vars), and per-source trust-gated execution of hooks and install commands (`--trust` required for remote sources; `--no-hooks` / `--no-install` opt-outs).
6. **Human + AI-agent friendly CLI:** Structured `--json` output across commands, non-interactive `--var key=val` / `--yes` operation for agents and CI, plus interactive stdio prompts and fuzzy stack lookup (`pkg/fuzzy`) for humans.

### Non-Goals (Deferred to v2+)
- Project intelligence & agent context commands: `sync`, `sync --watch`, `AGENTS.md`, SDD workflow docs (`zpkg_docs/`), `map`, `pack`, and `serve` (MCP server).
- Skill manager (`skill`), multi-runtime `pkg` registry client, hosted HTTP registry (`registry.onpkg.dev`), AI generation (`ai`), environment `doctor`, and self-`update`.
- Compiled single-file `.zpkg` archives (`pkg/tar`), static HTTP JSON registries (`pkg/http.tls`), and full-screen/raw-mode `pkg/tui` / `pkg/terminal` interactive wizards.
- Backwards compatibility with `onpkg.json`, `~/.onpkg/`, or `onpkg`'s escaped single-TOML template format.

### Anti-Goals
- Embedding any project template files, default tap URLs, or language-specific install commands in `zpkg` source code.
- Silently overwriting user-modified files during `update`.
- Executing arbitrary shell commands from remote Git templates (including remote composed layers) without explicit user trust.
- Splitting stack/template creation across redundant subcommands.
- Relying on Blood's unaudited pre-alpha `pkg/http.tls` / `pkg/tls` for v1 workflows.

---

## 3. Constraints

- **Language & Toolchain:** Native Blood `v0.0.24`, built with `blood build`, verified via `blood check`, `blood lint`, and `blood test`.
- **Blood Packages:** Blood stdlib (`std.json`, `std.path`, `std.sys.*`, `std.text`, `std.bytes`, `std.hash`, `cli`) plus first-party Blood packages (`toml`, `diff`, `walk`, `fuzzy`, `semver`, `regex`), declared with explicit Blood `caps` and `grants`.
- **Remote Transport:** Remote Git repos and taps are fetched via the system `git` binary through `std.sys.Process`. This provides HTTPS, SSH, credential helpers, private repos, branches, tags, and commit SHAs without relying on Blood's pre-alpha `pkg/http.tls` (Blood's `pkg/git` is read-only). Local-directory stacks work without `git` installed.
- **Platform:** Primary target Linux (`x86_64` / `arm64`), using `std.path` and `std.sys.*` cleanly so macOS/Windows support remains straightforward.

---

## 4. Approaches Considered

| Approach | Summary | Trade-offs |
|---|---|---|
| **A — Copier + Giget Core** | Single-stack directory engine (`stack.toml` + `template/`), local/Git/tap sources, native template engine, trust-gated hooks, and 3-way merge updates via `pkg/diff`. | Simplest v1; leaves stack variants duplicated (same monolith flaw as `onpkg`). |
| **B — Approach A + Composable Layers & Bricks *(Chosen)*** | Everything in A, plus DAG layer composition (`[[layers]]`), per-file overlay strategies (`replace`/`append`/`json_merge`/`skip_if_exists`), and standalone `zpkg apply` bricks tracked in `zpkg.json`. | Adds moderate layer-graph & per-entry manifest bookkeeping, but eliminates template duplication from day one and proves the real `zpkg` differentiator using only mature Blood packages. |
| **C — Full Registry & Bundle Platform** | Approach B + `.zpkg` tarballs (`pkg/tar`), static HTTP JSON registries (`pkg/http.tls`), and a `pkg/tui` visual configurator. | Much larger v1 surface area and early dependency on pre-alpha `pkg/http.tls` before the core template/merge format is proven. |

**Decision:** **Approach B** was selected and confirmed.

---

## 5. System Architecture & Specifications

### 5.1 Global State & Cache Layout

Root directory defaults to `~/.zpkg` and can be overridden via `$ZPKG_HOME` or `--home <path>`. `~/.zpkg/` is **stateless with respect to user project directories** (no global project tracking database — *design call*).

```text
~/.zpkg/
├── config.toml            # Global config (registered taps, trust policy, defaults)
├── taps/
│   └── <tap-name>/        # Git clone of tap repo (local-path taps stay referenced in place)
│       └── catalog.toml
└── cache/
    ├── repos/             # Cached Git clones keyed by normalized URL hash
    └── snapshots/         # Content-addressed base snapshots (BLAKE3) for offline & local-dir 3-way merge
```

**Fresh install behavior:** On first run when `~/.zpkg/config.toml` does not exist, `zpkg` initializes an **empty** tap list (`default_trust = false`, `taps = []`) — zero hardcoded tap URLs. Running `zpkg list` with no taps prints a helpful hint (`zpkg tap add <name> <source>` or pass any local/Git source directly to `zpkg new`).

**Example `~/.zpkg/config.toml` (after user runs `zpkg tap add`):**
```toml
default_trust = false

[[taps]]
name = "my-stacks"
source = "gh:username/my-zpkg-stacks"
trusted = false
```

### 5.2 Unified Source Specifiers

Every command accepting `<source>` parses these forms uniformly:

1. **Local directory:** starts with `./`, `../`, `/`, `~`, or `file://` (e.g. `./my-stack`, `/opt/stacks/blood-cli`).
2. **Git host shorthand:**
   - `gh:owner/repo[/subpath][#ref]` (alias `github:`)
   - `gl:owner/repo[/subpath][#ref]` (alias `gitlab:`)
   - `cb:owner/repo[/subpath][#ref]` (alias `codeberg:`)
   - Expands to `https://<host>/<owner>/<repo>.git` with optional `subpath` (segments after `owner/repo`) and `ref` (branch, tag, or commit SHA).
3. **Full Git URL:** `https://...[.git][//subpath][#ref]`, `ssh://...`, `git@host:owner/repo.git[//subpath][#ref]`, or `git+https://...`. Double-slash `//` separates repository URL from subpath.
4. **Tap alias:** `<stack-name>[#ref]` (searched across configured taps in registration order; ambiguous matches across multiple taps error and list `<tap>/<stack>` candidates) or `<tap-name>/<stack-name>[#ref]`.

CLI flags `--subdir <path>` and `--ref <ref>` override any inline subpath/ref on any Git or tap source.

**Caching, Tap Freshness & `--offline`** *(design call)*:
- Remote Git repos are cloned/fetched into `~/.zpkg/cache/repos/<url-hash>/`.
- **Taps are local-first:** `zpkg list`, `zpkg show`, and `zpkg new` read the already-cloned tap on disk without hidden network fetches; users refresh taps explicitly via `zpkg tap update [name]`.
- **Stack fetches:** `zpkg new` / `zpkg apply` / `zpkg diff` / `zpkg update` fetch the underlying Git remote when resolving a remote Git source (unless `--offline` or pinned to a 40-char commit SHA already present locally).
- With `--offline`, `zpkg` never invokes network operations and fails cleanly if the requested repo/rev is not cached.
- For reproducible 3-way merges, `zpkg` always resolves a Git source to its exact 40-character commit SHA (`git rev-parse <ref>^{commit}`).

### 5.3 Tap Catalog Format (`catalog.toml`)

A tap is any Git repository or local directory containing `catalog.toml` at its root:

```toml
name = "my-stacks"
description = "Curated zpkg stacks and layers"

[[stacks]]
name = "blood-cli"
kind = "project"                  # "project" | "layer"
description = "Native Blood CLI application starter"
categories = ["blood", "cli"]
source = "./stacks/blood-cli"     # Relative to tap root, OR any valid external source specifier
```

Relative `source` paths inside a tap resolve inside the tap's own Git repository (sharing its commit SHA and subpath cleanly). External `source` URLs inside a tap are resolved independently and evaluated under their own per-source trust boundary.

### 5.4 Stack Manifest Format (`stack.toml`)

Every stack is a directory containing `stack.toml` and an optional `template/` directory (a pure meta-stack composing layers may omit `template/`):

```toml
name = "blood-cli"
version = "0.1.0"                 # SemVer (validated via pkg/semver)
kind = "project"                  # "project" (default) | "layer"
description = "Native Blood CLI starter"
categories = ["blood", "cli"]

# Optional layers composed in order BEFORE this stack's own template/
[[layers]]
source = "./layers/git-hygiene"   # Relative to stack dir, tap alias, or Git source
alias = "git-hygiene"             # Optional override for layer id
when = "use_git"                  # Optional conditional expression over this stack's vars
[layers.vars]                     # Optional variable mappings passed to the layer (rendered with parent vars)
license = "{{ license }}"

# Typed variables
[[vars]]
name = "project_name"
type = "string"                   # "string" | "bool" | "choice"
prompt = "Project name"
default = "my-app"
required = true
validate = "^[a-z][a-z0-9_-]*$"   # Optional regex (validated via pkg/regex)

[[vars]]
name = "license"
type = "choice"
prompt = "License"
options = ["MIT", "Apache-2.0", "None"]
default = "MIT"

[[vars]]
name = "use_git"
type = "bool"
prompt = "Initialize git repository?"
default = true

[template]
root = "template"                 # Default: "template"
skip = ["assets/**", "*.png"]     # Glob patterns copied verbatim (no template parsing)
exclude = [".DS_Store"]           # Glob patterns omitted from rendering

# Per-path conditional inclusion and layer merge rules
[[files]]
glob = ".github/**"
when = "use_ci"                   # Optional condition; omitted if false

[[files]]
glob = ".gitignore"
merge = "append"                  # "replace" (default) | "append" | "json_merge" | "skip_if_exists"

[[files]]
glob = "package.json"
merge = "json_merge"

# Data-driven dependency installers (skipped with --no-install; subject to per-source trust)
[[install]]
name = "Install dependencies"
when_file = "package.json"        # Optional: only run if file exists in target dir
when = "install_deps"             # Optional: condition over vars
# Either a single `command` OR prioritized `candidates` (first binary found on PATH wins; --manager <bin> overrides)
candidates = [
  { bin = "bun",  cmd = "bun install" },
  { bin = "pnpm", cmd = "pnpm install" },
  { bin = "yarn", cmd = "yarn install" },
  { bin = "npm",  cmd = "npm install" },
]

# Lifecycle hooks (skipped with --no-hooks; subject to per-source trust)
[[hooks]]
phase = "post_create"             # "pre_create" | "post_create" | "pre_apply" | "post_apply" | "post_update"
name = "Initialize git repo"
command = "git init"
when = "use_git"
```

### 5.5 Native Blood Template Engine

A pure-Blood lexer, parser, and evaluator with predictable semantics:

- **Interpolation:** `{{ expr }}` where `expr` is a variable identifier optionally piped through filters: `{{ project_name | snake | upper }}`.
- **Built-in filters:**
  - `snake` (`myApp-CLI` -> `my_app_cli`)
  - `kebab` (`myApp_CLI` -> `my-app-cli`)
  - `pascal` (`my-app_cli` -> `MyAppCli`)
  - `camel` (`my-app_cli` -> `myAppCli`)
  - `upper`, `lower`, `trim`
  - `replace("old", "new")`
- **Conditionals:** `{% if cond %}...{% elif cond %}...{% else %}...{% endif %}`
  - `cond` supports: `var` (truthy: `"true"` for bool, non-empty for string), `not cond`, `var == "lit"`, `var != "lit"`, `cond and cond`, `cond or cond`, parentheses `(cond)`.
  - Whitespace trim markers (`{%-` / `-%}`) strip adjacent newline/indentation to avoid blank lines.
- **Raw blocks:** `{% raw %}...{% endraw %}` outputs literal text untouched (critical for JSX, GitHub Actions `${{ }}`, Go/Jinja templates).
- **Dynamic paths:** Relative file and directory paths under `template/` are rendered through the same interpolation engine (e.g. `src/{{ project_name | snake }}/main.blood`). If a rendered path contains `..`, starts with `/`, or escapes `target_dir` after normalization, rendering fails immediately with a path-traversal error.
- **Symlinks & file modes** *(design call)*:
  - **Symlinks inside `template/` are rejected** with a security error (prevents symlink escape out of the template root).
  - Executable permission (`+x`) is preserved if Blood `v0.0.24`'s `std.sys.Fs` exposes POSIX mode metadata without C FFI; otherwise deferred (and `[[files]]` may optionally accept `executable = true` in a later pass once Fs mode APIs exist).
- **Binary pass-through:** Files matching `[template].skip` OR containing a `0x00` byte within the first 8192 bytes are treated as binary and copied verbatim.
- **Strict errors:** Undefined variables, unclosed tags, or invalid filter names return structured errors with template file path and 1-based line number.

### 5.6 Composable Layer Resolution & Overlay Rules

When scaffolding or rendering a root stack `R`:

1. **Variable Resolution:**
   - Resolve `R`'s variables first (from `--var`, interactive prompt if TTY and not `--yes`, or `default`; validate `type`, `options`, `required`, and `validate` regex).
   - For each `[[layers]]` entry in `R`: evaluate its `when` condition (if present). If false, skip the layer.
   - Render `[layers.vars]` mappings with `R`'s variables, pass them to the child layer, and fill any remaining child variables from `--var <layer_alias>.<var>=<val>` / child defaults / prompts.
2. **DAG Ordering & Cycle Detection:**
   - Recursively resolve nested layers depth-first, post-order (dependencies before parents).
   - Track the active resolution stack; if a canonical `(source, subdir)` repeats on the stack, fail with a clear cycle path (`a -> b -> a`).
   - If the same layer is reached twice via a diamond dependency with compatible source, apply it once at its earliest topological position.
3. **Virtual Tree Composition:**
   - Render every layer in topological order into an in-memory virtual file tree (`OrderedMap<str, VirtualFile>`), followed by `R`'s own `template/`.
   - When a later layer emits a path already present in the virtual tree, apply the later layer's matching `[[files]].merge` policy:
     - `replace` *(default)*: later file replaces earlier file.
     - `append`: concatenates text with newline boundary (skipping exact duplicate block if already present).
     - `json_merge`: deep-merges JSON objects (later keys override scalar/array values; nested objects merge recursively; fails cleanly if either side is invalid JSON).
     - `skip_if_exists`: keeps the earlier file.
4. **Composed Layer Hooks & Installers** *(design call)*:
   - Composed `[[layers]]` **do** contribute their declared `[[install]]` and `[[hooks]]` steps to the execution plan.
   - Ordering: topological order (base layers first, root stack last) per phase (`pre_create` -> render/write files -> `install` -> `post_create` on `new`; `pre_apply` -> overlay files -> `install` -> `post_apply` on `apply`; `post_update` on `update`).
   - Each step carries its **originating layer's source** so trust is checked strictly per source (Section 5.10).
5. **Applying a Standalone Layer (`zpkg apply`)** *(design call)*:
   - Works on **any** existing project directory — if `zpkg.json` does not exist yet, initializes a minimal `zpkg.json` (`project.name` inferred from directory basename) before recording the applied entry.
   - Renders the layer's effective virtual tree and overlays it onto disk:
     - Missing target file -> create and track with its merge policy in `zpkg.json`.
     - Existing target file ->
       - `append`: appends rendered fragment (tracking `mode: "append"`).
       - `json_merge`: deep-merges rendered JSON fragment into existing file on disk (tracking `mode: "json_merge"`).
       - `skip_if_exists`: leaves file untouched and **does not** record it in `entry.files` (so later `diff`/`update` will never claim ownership).
       - `replace`: refuses unless `--force` is passed, listing conflicting files.
   - Appends a tracked entry to `zpkg.json`'s `applied` array. If an entry with the same `id` already exists in `applied[]`, errors and suggests `zpkg update <id>` unless `--id <custom-id>` is explicitly given.

### 5.7 Project Lock Manifest (`zpkg.json`)

Written at the project root on `zpkg new` and updated on `zpkg apply` / `zpkg update`:

```json
{
  "schema_version": 1,
  "project": {
    "name": "my-app"
  },
  "applied": [
    {
      "id": "blood-cli",
      "kind": "project",
      "source": "gh:username/my-zpkg-stacks/stacks/blood-cli",
      "tap": "my-stacks",
      "ref": "v0.1.0",
      "rev": "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b",
      "subdir": "stacks/blood-cli",
      "stack_version": "0.1.0",
      "base_snapshot": "blake3:...",
      "answers": {
        "project_name": "my-app",
        "license": "MIT",
        "use_git": "true"
      },
      "layers": [
        {
          "id": "git-hygiene",
          "source": "gh:username/my-zpkg-stacks/layers/git-hygiene",
          "ref": "",
          "rev": "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b",
          "stack_version": "0.1.0",
          "answers": {
            "license": "MIT"
          }
        }
      ],
      "files": {
        "package.blood": { "hash": "blake3:...", "mode": "replace" },
        "src/main.blood": { "hash": "blake3:...", "mode": "replace" }
      }
    }
  ]
}
```

- **Base Snapshot Guarantee:**
  - Every `new` / `apply` / `update` saves the rendered base tree (or rendered overlay fragments for `append`/`json_merge` entries) under `~/.zpkg/cache/snapshots/<base_snapshot>/` **and** records exact Git `rev`s for Git sources.
  - During `diff` / `update`:
    1. If `~/.zpkg/cache/snapshots/<base_snapshot>/` exists locally -> load Base instantly (works offline and for local-dir templates).
    2. Else if the entry has Git `rev`s -> fetch/checkout the exact recorded `rev`s and re-render Base with recorded `answers` (works across machines in team Git repos).
    3. Else -> warn that Base is unavailable and fall back to read-only 2-way diff (Local vs Target) without destructively overwriting modified files.
- **Note on `std.hash`:** Content digests use Blood's built-in `std.hash` BLAKE3 strictly as non-cryptographic content fingerprints for change detection and cache addressing.

### 5.8 3-Way Drift & Update Engine (`zpkg diff` & `zpkg update`)

#### Multi-Entry Selection *(design call)*
- If `[id]` is given: operate on that single entry in `applied[]` (error if not found).
- If `[id]` is omitted: operate sequentially across **all** entries in `applied[]`. If `--ref` or `--var` is supplied while `applied[]` has more than one entry, fail with an ambiguity error asking for `[id]`.

#### Target Upstream Revision Resolution *(design call)*
When `--ref` is omitted on `zpkg diff` / `zpkg update`:
- **SemVer tag ref** (entry's recorded `ref` parses as SemVer, e.g. `v0.1.0` or `0.1.0`): enumerate Git tags on the remote (`git tag --list`), select the highest SemVer tag via `pkg/semver` (ignoring prereleases unless the current `ref` is itself a prerelease or `--prerelease` is passed).
- **Branch ref** (e.g. `main` or empty default branch): advance to the latest commit on that branch (`origin/<branch>`).
- **Raw 40-char commit SHA ref**: stay pinned unless `--ref` is explicitly passed.
- **Local directory source**: resolve against the current files in that local directory.
- **Floating composed layers:** if a composed `[[layers]]` entry points to an external unpinned Git source (no explicit `#ref`), `zpkg update` also checks and updates that layer's latest commit alongside the root stack (re-rendering `T` if either root or any composed layer changed).

#### Per-Path 3-Way Classification & Merge Strategy *(design call)*
For each tracked entry, reconstruct Base (`B`), Local (`L`), and Target (`T`):

1. **Standard full files (`mode: "replace"` — including all files from `zpkg new` and composed `[[layers]]`):**
   - `B == T`: **No upstream change** -> leave `L` untouched (even if locally edited or deleted).
   - `B` exists, `T` absent:
     - `L == B` -> **Upstream removed** (delete file on `update`).
     - `L != B` -> **Delete/Modify conflict**.
   - `B` absent, `T` exists:
     - `L` absent -> **Upstream added** (create file on `update`).
     - `L == T` -> **Already matches** (no-op).
     - `L != T` -> **Add/Add conflict**.
   - `B` exists, `T` exists, `B != T`:
     - `L` absent -> **Modify/Delete conflict**.
     - `L == B` -> **Clean fast-forward** (write `T`).
     - `L == T` -> **Already matches** (no-op).
     - `L != B` and `L != T`:
       - **Text files:** run Blood's native **`pkg/diff` 3-way merge** `(B, L, T)`. Clean merge writes merged output; overlapping hunks produce a **Conflict**.
       - **Binary files:** **Binary conflict**.

2. **Semantic overlay files from standalone `zpkg apply` (`mode: "json_merge"` / `"append"`):**
   - Because `B` and `T` are partial overlay fragments while `L` is the whole merged file on disk, full-file line diffing is avoided:
   - **`json_merge`:** Structural 3-way JSON object merge on `(B_frag, L_full, T_frag)`:
     - Keys added in `T_frag` (absent in `B_frag`): insert into `L_full` (conflict if key already exists in `L_full` with a different value).
     - Keys removed in `T_frag` (present in `B_frag`): remove from `L_full` only if `L_full[k] == B_frag[k]`, else conflict.
     - Keys changed in `B_frag -> T_frag`: update in `L_full` if `L_full[k] == B_frag[k]`; recurse for nested objects; otherwise conflict.
   - **`append`:** Line-delta overlay on `(B_frag, L_full, T_frag)`:
     - Non-empty lines removed in `B_frag -> T_frag` are removed from `L_full` if present; non-empty lines added in `B_frag -> T_frag` are appended to `L_full` if not already present.

#### Conflict Resolution Modes (`--conflict`)
- `inline` *(default)*: writes Git-style conflict markers (`<<<<<<< local`, `=======`, `>>>>>>> upstream`) for text conflicts; leaves local untouched for binary/delete/JSON conflicts and reports them clearly.
- `rej`: keeps local file intact and writes `<file>.zpkg.rej` with the upstream diff/fragment.
- `keep-local`: keeps local file for all conflicts.
- `take-upstream`: takes upstream value/file for all conflicts.

#### Exit Codes
- `0`: success (clean diff or clean update).
- `1`: operational, usage, or validation error.
- `2`: `zpkg diff --exit-code` detected upstream drift.
- `3`: `zpkg update` completed with unresolved conflicts requiring manual resolution.

#### Manifest Update on `update`
- Updates `ref`, `rev`, `stack_version`, `base_snapshot`, `answers`, `layers`, and `files` in `zpkg.json` once files are written.
- Skips `post_update` hooks if unresolved conflicts remain (unless `--force` is passed).

### 5.9 CLI Command Reference

Global flags (available on all commands):
- `--json`: emit structured JSON to stdout (suppresses ANSI decorations; errors emitted cleanly as structured JSON).
- `--offline`: disallow all network operations (use cached repos/taps/snapshots only).
- `--home <path>`: override `~/.zpkg` directory.

Subcommands:
1. **`zpkg new [source] [target-dir]`**
   - Flags: `--var <k=v>` (repeatable), `--ref <ref>`, `--subdir <path>`, `--manager <bin>`, `--force`, `--trust`, `--no-hooks`, `--no-install`, `--dry-run`, `--yes`
   - If `[source]` is omitted on a TTY *(design call)*: lists stacks across registered taps and opens a lightweight **line-buffered stdio search/number prompt** ranked by `pkg/fuzzy` (zero raw-mode TUI in v1).
   - If `[target-dir]` is omitted: defaults to `./<project_name>` (when `project_name` variable exists) or errors asking for `[target-dir]`.
   - Refuses to scaffold into a non-empty target directory unless `--force` is passed.
2. **`zpkg apply <source>`**
   - Flags: `--dir <path>` (default `.`), `--id <custom-id>`, `--var <k=v>`, `--ref <ref>`, `--subdir <path>`, `--manager <bin>`, `--force`, `--trust`, `--no-hooks`, `--no-install`, `--dry-run`, `--yes`
   - Applies a layer/brick onto any existing project directory and updates/creates `zpkg.json`.
3. **`zpkg list`**
   - Flags: `--tap <name>`, `--kind project|layer`, `--category <cat>`, `--query <text>` (fuzzy filter via `pkg/fuzzy`)
4. **`zpkg show <source>`**
   - Flags: `--ref <ref>`, `--subdir <path>`
   - Prints stack metadata, resolved layer chain, declared variables, file count/list, installers, and hooks (flagging each hook's source trust status).
5. **`zpkg diff [id]`**
   - Flags: `--dir <path>` (default `.`), `--ref <ref>`, `--prerelease`, `--var <k=v>`, `--exit-code`
   - Shows categorized 3-way drift and unified diffs via `pkg/diff`.
6. **`zpkg update [id]`**
   - Flags: `--dir <path>` (default `.`), `--ref <ref>`, `--prerelease`, `--var <k=v>`, `--conflict inline|rej|keep-local|take-upstream`, `--force`, `--dry-run`, `--trust`, `--no-hooks`, `--yes`
   - Applies 3-way merge upgrade and updates `zpkg.json`.
7. **`zpkg init-stack <name>`**
   - Flags: `--kind project|layer` (default `project`), `--dir <path>`
   - Creates a clean editable `<dir>/stack.toml` + `<dir>/template/` starter so authors can immediately build and test stacks locally.
8. **`zpkg tap <add|list|update|remove>`**
   - `tap add <name> <source> [--trusted]`
   - `tap list`
   - `tap update [name]`
   - `tap remove <name>`
9. **`zpkg cache <list|clean>`** *(design call)*
   - `cache list`: shows cached repos and base snapshots with disk sizes.
   - `cache clean [--repos | --snapshots | --all] [--force]`: by default prunes `cache/repos/` (always safe to re-fetch). Pruning `cache/snapshots/` requires `--snapshots` or `--all` (prints a warning that local-dir projects rely on snapshots for 3-way merge; if run inside a project containing `zpkg.json`, its active `base_snapshot` hashes are spared unless `--force` is passed).

### 5.10 Trust & Hook Execution Contract

- **Per-source trust evaluation** *(design call)*:
  - Trust is determined strictly by the **originating source** of each hook/installer step (never inherited upward from a local root stack or downward from a trusted tap pointing to an external third-party URL):
    - **Auto-trusted:** local directory sources (`./...`, `/...`, `file://...`) and stacks living inside a tap repo explicitly marked `trusted = true` in `~/.zpkg/config.toml`.
    - **Untrusted:** all other remote Git URLs, shorthands, and untrusted taps.
  - Untrusted steps never execute silently:
    - With `--trust`: execute normally.
    - Without `--trust` on an interactive TTY: print the exact command + originating source and prompt `[y/N]` to trust for this run.
    - Without `--trust` in non-interactive / `--yes` / `--json` mode: skip the untrusted steps and emit a clear warning listing skipped commands.
- **Execution semantics** *(design call)*:
  - Hook `command` and installer `cmd` strings run via `sh -c <cmd>` with `cwd = target_dir`.
  - Command strings are **not** template-interpolated (eliminates shell-injection hazards from user variable values). Resolved variables are passed exclusively as environment variables:
    - `ZPKG_VAR_<UPPER_SNAKE_NAME>` for every resolved variable of that stack/layer
    - `ZPKG_TARGET_DIR`, `ZPKG_PHASE`, `ZPKG_STACK_NAME`, `ZPKG_STACK_VERSION`
  - `pre_create` runs immediately after `target_dir` is created; if `pre_create` fails and `zpkg` created `target_dir`, the empty directory is removed on cleanup.
- **Dry Run (`--dry-run`):** Computes and reports the full file operation plan, resolved variables, and planned install/hook commands (with trust status) without touching disk or spawning any hook/install process.

---

## 6. Blood Codebase Architecture

Single Blood package at repository root:

```text
zpkg/
├── package.blood              # Package { name: "zpkg", entry: "zpkg.main", deps: [...], caps: [...] }
├── package.lock
├── docs/superpowers/specs/
└── src/
    ├── main.blood             # Entrypoint, Host provision, top-level dispatch & exit code mapping
    ├── cli_args.blood         # CLI schema & parsing (using stdlib `cli`), human/JSON output helpers
    ├── config.blood           # ~/.zpkg/config.toml load/save, $ZPKG_HOME resolution
    ├── source.blood           # Source specifier parser, Git CLI transport, repo & snapshot cache
    ├── tap.blood              # catalog.toml parsing, tap CRUD, fuzzy search across taps
    ├── manifest.blood         # stack.toml & zpkg.json data types, TOML/JSON codecs, SemVer/regex checks
    ├── template.blood         # Lexer, parser, evaluator, filters, path renderer, binary & traversal guard
    ├── layers.blood           # Layer DAG resolution, cycle detection, virtual tree & overlay merges
    ├── scaffold.blood         # `new`, `apply`, `init-stack`, prompting, dry-run planner, hook/install runner
    ├── drift.blood            # Base/Local/Target 3-way classifier, pkg/diff merge/diff, JSON/append delta merge
    └── *_tests.blood          # Unit + integration tests (MemFs, TempDir, local git repo 3-way tests)
```

### Capability & Dependency Profile (`package.blood`)
- **Direct Blood deps:** `toml`, `diff`, `walk`, `fuzzy`, `semver`, `regex` (all `.Blood` first-party packages matching `v0.0.24`).
- **Host capabilities:** `.Fs`, `.Env`, `.Stdio`, `.Process`, `.Clock` (no `.Net`, no `.Tty`, no `.Db`, no `std.Unsafe`).
- **Testability:** Core pure subsystems (`source` parser, `manifest` codecs, `template` engine, `layers` composer, `drift` 3-way & semantic overlay mergers) require zero host effects or only `std.sys.Fs`, making them fast and deterministic to test under `std.sys.MemFs` and `std.r#test.TempDir`. End-to-end Git tap, SemVer tag upgrade, and 3-way merge tests use local bare Git repositories inside `TempDir` (zero network required for `blood test`).

---

## 7. Left to the Builder

The implementation plan and builder may settle these details directly:
- Exact internal struct/enum names, error type hierarchies, and helper sub-module splits (e.g. splitting `template.blood` into `template/lexer.blood`, `template/parser.blood`, `template/eval.blood` if it exceeds ~400 lines).
- Exact API wiring against Blood `v0.0.24`'s `cli`, `pkg/toml`, `pkg/diff`, `pkg/walk`, `pkg/fuzzy`, `pkg/semver`, and `pkg/regex` after inspecting their live signatures via `blood map --sig`.
- Terminal styling, table alignment, progress output, and exact JSON field formatting details for human vs `--json` outputs.
- Exact `.zpkg.rej` formatting conventions and conflict summary presentation.
- Cache directory hashing layout and atomic manifest write mechanics (temp file + rename).
