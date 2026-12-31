<a id="readme-top"></a>

<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/hero-dark.jpg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/hero-light.jpg">
  <img alt="zpkg — Native Blood Composable Scaffolder & 3-Way Drift Engine" src="./assets/hero-dark.jpg" width="100%">
</picture>

<br /><br />

[![Release][release-shield]][release-url]
[![CI][ci-shield]][ci-url]
[![Tests][tests-shield]][changelog-url]
[![Stars][stars-shield]][stars-url]
[![License][license-shield]][license-url]

</div>

---

### Zero-hardcoded project scaffolding that stays cleanly upgradable long after Day 1.

> *Templates should not rot the second you generate a project — and a scaffolder should never bake someone else's stacks, registries, or package managers into its binary.*

**zpkg** is a native **Blood (`v0.0.24`)** composable project scaffolder, Copier-style 3-way merge drift engine, composable `zdocs/` knowledge pack engine, and native stdio MCP server. Every stack, layer, approved package list, and Blood-style `zdocs/` guide lives purely as data (`stack.toml` + `template/`) in local folders or decentralized Git taps, composes into a deterministic project tree with an auto-maintained `zdocs/INDEX.md`, and upgrades live projects non-destructively via 3-way line, JSON, and append merges.

---

## Highlights

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Zero Hardcoded Stacks or Taps</h3>
      <p>No built-in templates, no central registry lock-in, and no hardcoded language installer chains. Point <code>zpkg</code> at any local directory, Git URL, <code>gh:</code>/<code>gl:</code>/<code>cb:</code> shorthand, or decentralized Git tap catalog.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Composable Layer DAG, Contracts &amp; <code>zdocs/</code></h3>
      <p>Compose stacks from reusable <code>[[layers]]</code> with diamond dedup, cycle detection, <code>min_zpkg_version</code>/<code>provides</code>/<code>requires</code>/<code>conflicts</code> contracts, virtual overlays (<code>replace</code>, <code>append</code>, <code>json_merge</code>, <code>skip_if_exists</code>), merged <code>[context]</code> briefs, and Blood-style <code>zdocs/</code> guides.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Copier-Style 3-Way Drift &amp; Upgrades</h3>
      <p>Track applied stacks in <code>zpkg.json</code> with BLAKE3 base snapshots and Git revisions. Run <code>zpkg diff --exit-code</code> in CI and <code>zpkg update</code> to 3-way merge upstream template and <code>zdocs/</code> improvements without clobbering local edits.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Native MCP Server, Reversible <code>remove</code> &amp; Defense-in-Depth</h3>
      <p>Ships with a 13-tool native <code>pkg/mcp</code> stdio server (<code>zpkg serve --root</code> workspace jail + operator-only <code>--trust</code>), safe reversible <code>zpkg remove &lt;id&gt;</code>, a live <code>pkg/tui</code> fuzzy stack picker (<code>zpkg list -i</code>), <code>zpkg validate</code>, and <code>zpkg doctor</code>.</p>
    </td>
  </tr>
</table>

<div align="center">
  <img src="./assets/logo.png" alt="zpkg Japanese Kigumi Joinery Emblem" width="220">
  <br />
  <sub>Japanese <em>kigumi</em> interlocking joinery crest — modular layers locked together with flowing 3-way merge currents.</sub>
</div>

---

## Quick Start

### Human Quick Start (30 Seconds)

Install the prebuilt single native binary (Linux `x86_64` / `arm64`, macOS `arm64` — **SHA-256 verified**, zero runtime dependencies beyond `git` and `sh`):

```sh
curl -fsSL https://raw.githubusercontent.com/aswin402/zpkg/main/install.sh | sh
```

Verify your environment, optionally register the curated Rust-powered tap (or create your own stack), and scaffold a project:

```sh
# 1. Verify environment health
zpkg doctor

# 2. Option A: Register the optional curated tap (or any tap repo of your own)
zpkg tap add official gh:aswin402/zpkg-stacks
zpkg list -i
zpkg new official/react-vite ./demo-app

# 2. Option B: Author and validate your own local stack with Blood-style zdocs/
zpkg init-stack starter
zpkg validate ./starter
zpkg new ./starter ./demo-app --yes

# 3. Read the merged Turn-1 context brief and look up zdocs/ topics on demand
zpkg context --dir ./demo-app
zpkg docs show conventions --dir ./demo-app
```

Now edit a file in `./demo-app`, update the upstream stack, and watch 3-way drift work live:

```sh
zpkg diff --dir ./demo-app --exit-code
zpkg update --dir ./demo-app --yes
```

> [!TIP]
> Pin a specific release or custom directory with `ZPKG_VERSION=v0.5.0 ZPKG_INSTALL_DIR=~/.local/bin curl -fsSL https://raw.githubusercontent.com/aswin402/zpkg/main/install.sh | sh`. Pass reproducible answers from CI or config files with `--vars-file answers.toml` (or `.json`) and override individual keys with `-v key=value`. Nothing is hardcoded in `zpkg` — remove, fork, or mix your own private/team taps freely.

### For AI Coding Agents & LLMs

> [!NOTE]
> **Agent Entrypoint:** Before modifying this repository, read [`package.blood`](./package.blood) (capabilities & Blood dependencies), [`docs/superpowers/specs/2026-12-31-zpkg-v1-design.md`](./docs/superpowers/specs/2026-12-31-zpkg-v1-design.md) (v1 core spec), [`docs/superpowers/specs/2026-12-31-zpkg-v0.2.0-design.md`](./docs/superpowers/specs/2026-12-31-zpkg-v0.2.0-design.md) (`v0.2.0` doctor/MCP/TUI spec), [`docs/superpowers/specs/2026-12-31-zpkg-v0.3.0-design.md`](./docs/superpowers/specs/2026-12-31-zpkg-v0.3.0-design.md) (`v0.3.0` `zdocs/`/`[context]`/`validate`/`--root` spec), and [`CHANGELOG.md`](./CHANGELOG.md).

**One-Line Setup Prompt** *(paste into Claude Code, Antigravity, or Cursor)*:

```text
Inspect zpkg via package.blood and src/, run `blood test && blood check && blood lint && blood build zpkg.main -o ./zpkg`, and keep every change zero-hardcoded with offline TDD tests.
```

**Native MCP Server Configuration (`zpkg serve`)** *(connect any MCP client over stdio; `--root` jails all project/target paths to one workspace, drop `--read-only` to enable workspace-jailed scaffolding/updates)*:

```json
{
  "mcpServers": {
    "zpkg": {
      "command": "/path/to/zpkg",
      "args": ["serve", "--root", "/path/to/workspace", "--read-only"]
    }
  }
}
```

**Structured JSON Automation** *(supported across all 15 CLI subcommands)*:

```sh
./zpkg --json doctor
./zpkg --json validate ./starter
./zpkg --json context --dir ./demo-app
./zpkg --json docs search Pitfalls --dir ./demo-app
./zpkg --json diff --dir ./demo-app --exit-code
./zpkg --json update --dir ./demo-app --conflict rej --yes
./zpkg --json remove redis-cache --dir ./demo-app --dry-run
```

---

## Visual Benchmark Breakdown

Measured on Linux `x86_64` comparing native Blood `v0.4.0` against `v0.5.0` back-to-back (`blood bench` `-O3` micro-benchmarks and paired 13-workload CLI macro-benchmarks against the 24-stack `zpkg-stacks` catalog and a 167-file / 600 KB project):

```text
Core Engine Micro-Benchmarks (median ns/iter, lower is better)

3-Way JSON Merge (allocs: 90 -> 4, -95.6%)
  v0.4.0  | ████████████████████████████████████████  10,897 ns
  v0.5.0  | ██████                                     1,526 ns  (7.14x faster)

Large Template Render — 150 sections (allocs: 12,936 -> 1,100, -91.5%)
  v0.4.0  | ████████████████████████████████████████ 686,308 ns
  v0.5.0  | ████████████                             210,418 ns  (3.26x faster)

Static 64 KB File Scan (allocs: 9 -> 1, -88.9%)
  v0.4.0  | ████████████████████████████████████████  23,364 ns
  v0.5.0  | █████████████                              7,729 ns  (3.02x faster)

Deep Glob Match (allocs: 187 -> 41, -78.1%)
  v0.4.0  | ████████████████████████████████████████   5,142 ns
  v0.5.0  | ██████████████████                         2,338 ns  (2.20x faster)
```

| End-to-End CLI Workload (Paired Median) | `v0.4.0` | `v0.5.0` | Speedup | Key Optimization |
| :--- | ---: | ---: | :---: | :--- |
| `zpkg diff` (167-file / 600 KB project) | `90.9 ms` | **`29.9 ms`** | **`3.04x`** | Packed single-file `pack.bin` snapshots + skip untouched disk reads |
| `zpkg doctor --json` (167-file project) | `42.8 ms` | **`15.0 ms`** | **`2.86x`** | Metadata-only `verify_snapshot` (zero blob payload reads) + shared lock |
| `zpkg validate --catalog` (24-stack tap) | `82.3 ms` | **`34.6 ms`** | **`2.38x`** | Multi-core `std.tasks.PoolTasks` parallel catalog validation (deterministic order) |
| `zpkg new` (167-file / 600 KB project) | `83.3 ms` | **`53.5 ms`** | **`1.56x`** | Direct `O_CREAT\|O_EXCL` fresh writes, boxed span AST + expr cache, zero-copy snapshot move |
| `zpkg apply` + `zpkg remove` lifecycle | `32.7 ms` | **`22.5 ms`** | **`1.45x`** | Preflight merge cache + lock reuse for `zdocs/INDEX.md` resync |
| `zpkg docs sync` (45 markdown topics) | `9.0 ms` | **`7.3 ms`** | **`1.24x`** | Streaming single-buffer heading scanner + `DirEntry.kind` walk |

---

## Architecture & Execution Pipeline

```mermaid
flowchart LR
    A["CLI, Fuzzy TUI & MCP Stdio<br/>cli_args | pkg/tui | pkg/mcp (--root)"] --> B["Source Resolver, Tap Catalog & Validator<br/>git bare cache + validate + trust tag"]
    B --> C["Layer DAG, Template & Context Engine<br/>topological sort + overlays + [context]/[docs]"]
    C --> D["Scaffold / Apply / 3-Way Drift / zdocs / Doctor<br/>pkg/diff + JSON/append merge + zdocs sync"]
    D --> E[("Atomic Disk Output<br/>project files + zpkg.json + zdocs/INDEX.md + BLAKE3 snapshots")]
```

| Stage | Module | Strategy |
| :--- | :---: | :--- |
| CLI, MCP & TUI Surfaces | `src/cli_args.blood`, `src/mcp_server.blood`, `src/tui_picker.blood` | Typed CLI spec (15 commands), `pkg/mcp.stdio` server (`Stdio.Null` isolation, `--root` symlink-aware jail), `pkg/tui` picker with `text_untrusted` |
| `zdocs/` & Project Context | `src/zdocs.blood` | Auto-maintained `zdocs/INDEX.md` preserving `<!-- zpkg:local -->`, fuzzy topic search (`pkg/fuzzy`), folded multi-entry `[context]` brief |
| Validation & Diagnostics | `src/validate.blood`, `src/doctor.blood` | Parallel `std.tasks.PoolTasks` catalog & CommonMark `zdocs/` link validator, bounded 5s tool probes (`git`/`sh`), zero-blob `verify_snapshot` health checks |
| Source & Tap Resolution | `src/source_parse.blood`, `src/source.blood`, `src/tap.blood` | Strict scheme allowlist, immutable per-commit Git trees, packed `pack.bin` BLAKE3 snapshots, fuzzy catalog search (`pkg/fuzzy`) |
| Template & Layer DAG | `src/template.blood`, `src/glob.blood`, `src/layers.blood` | Zero-copy span lexer, boxed AST (`{% for %}`, `{% if %}`, filters) with per-render expr cache, conditional/computed `[[vars]]`, diamond dedup & `[context]`/`[docs]` fold |
| Scaffolding & Hooks | `src/scaffold.blood` | Direct `CreateNew`/atomic writes, stack contracts (`min_zpkg_version`, `provides`, `requires`, `conflicts`), preflight merge cache, env-only `ZPKG_VAR_*` execution |
| 3-Way Merge Drift | `src/drift.blood`, `src/digest.blood` | `pkg/diff` 3-way line merge, structural fast-path semantic 3-way JSON & line-delta append merges, reversible `remove`, cross-machine Git rev fallback |

---

## Configuration & Secrets Contract

> [!CAUTION]
> Never pass secrets via untrusted remote hooks or commit credentials into `stack.toml` or `zpkg.json`. Remote stacks, remote composed layers, and external URLs inside trusted taps stay untrusted by default until explicitly approved interactively or via `--trust`. In `zpkg serve` (MCP mode), hook and installer execution requires the operator to start the server with `--trust` explicitly — tool arguments cannot escalate trust, and local/cached sources are never auto-trusted without `--trust`. Template variables are passed to hooks strictly through `ZPKG_VAR_*` environment variables and are never shell-interpolated.

| Environment Variable | Type | Default | Sensitive | Validation / Notes |
| :--- | :---: | :--- | :---: | :--- |
| `ZPKG_HOME` | `Path` | `~/.zpkg` | No | Overridden by `--home <PATH>`; stores `config.toml`, `taps/`, and `cache/` |
| `HOME` / `USERPROFILE` | `Path` | OS user home | No | Used to expand `~/` sources and default `~/.zpkg` when `ZPKG_HOME` is unset |
| `PATH` | `PathList` | Inherited | No | Searched (requiring `+x`) to resolve `[[install]].candidates` and `zpkg doctor` tool probes |
| `TERM` | `String` | Inherited | No | Setting `TERM=dumb` disables the full-screen `pkg/tui` picker (falls back to non-TUI flow) |
| `ZPKG_TARGET_DIR` | `Path` | Project dir | No | Injected automatically into hook and installer child processes |
| `ZPKG_PHASE` | `Enum` | Hook phase | No | Injected as `pre_create`, `post_create`, `pre_apply`, `post_apply`, `post_update`, or `install` |
| `ZPKG_STACK_NAME` | `String` | Stack name | No | Injected automatically from the resolved stack's `stack.toml` |
| `ZPKG_STACK_VERSION` | `SemVer` | Stack version | No | Injected automatically from the resolved stack's `stack.toml` |
| `ZPKG_VAR_<NAME>` | `String` | Resolved var | Maybe | Uppercase snake-case variable values passed safely to hooks without shell interpolation |

---

## Deep-Dive Accordion

<details>
<summary><strong>Commands, Global Flags &amp; Exit Codes</strong></summary>
<br />

Global flags (accepted before or after any subcommand): `--json`, `--offline`, `--home <PATH>`, `-h`/`--help`, `-V`/`--version`.

| Command | Purpose |
| :--- | :--- |
| `zpkg new [SOURCE] [TARGET_DIR]` | Scaffold a new project from any stack source (supports `--var`, `--vars-file`, `--ref`, `--subdir`, `--manager`, `--id`, `--force`, `--trust`, `--no-hooks`, `--no-install`, `--dry-run`, `--yes`) |
| `zpkg apply <SOURCE>` | Overlay a composable layer/brick onto an existing project (`--dir`, `--id`, `--var`, `--vars-file`, `--force`, `--trust`, `--dry-run`, `--yes`) |
| `zpkg list` | List and fuzzy-search stacks across registered taps (`--tap`, `--kind`, `--category`, `--query`, `-i`/`--interactive` TUI picker) |
| `zpkg show <SOURCE>` | Inspect stack metadata, compatibility contracts, layers, variables, planned files, installers, hooks, and trust status |
| `zpkg diff [ID]` | Show 3-way drift against upstream templates (`--dir`, `--ref`, `--prerelease`, `--var`, `--vars-file`, `--exit-code`) |
| `zpkg update [ID]` | Non-destructive 3-way merge upgrade (`--dir`, `--ref`, `--prerelease`, `--var`, `--vars-file`, `--conflict inline\|rej\|keep-local\|take-upstream`, `--force`, `--dry-run`, `--trust`, `--no-hooks`, `--yes`) |
| `zpkg remove <ID>` | Safely un-apply a stack or layer recorded in `zpkg.json`, reversing owned files, `json_merge` keys, `append` lines, empty directories, and `zdocs/INDEX.md` (`--dir`, `--force`, `--dry-run`) |
| `zpkg init-stack <NAME>` | Generate a starter `stack.toml` (with `[docs]`/`[context]`), `template/README.md`, and Blood-style `template/zdocs/` (`--kind project\|layer`, `--dir`) |
| `zpkg tap add\|list\|update\|remove` | Manage decentralized Git or local stack catalogs (`--trusted` on `add`) |
| `zpkg cache list\|clean` | Inspect or prune cached Git repos and BLAKE3 base snapshots (`--repos`, `--snapshots`, `--all`, `--force`, `--dir`) |
| `zpkg doctor` | Diagnose `git`/`sh`, `ZPKG_HOME`/`config.toml`, taps, cache, project `zpkg.json`, and `zdocs/` health (`--dir`) |
| `zpkg serve` | Run the native Blood MCP server over stdio (`--root <PATH>`, `--read-only`, `--trust`, global `--offline` / `--home`) |
| `zpkg docs list\|show\|search\|sync` | List (`--tag`), read on demand, fuzzy-search, or regenerate `zdocs/INDEX.md` while preserving `<!-- zpkg:local -->` notes (`--dir`) |
| `zpkg context` | Print the merged Turn-1 project context brief (applied stacks, paths, commands, approved packages, notes, and `zdocs/` topics) (`--dir`) |
| `zpkg validate <SOURCE>` | Offline validation for a `stack.toml` stack or `catalog.toml` tap (manifests, dry template render, `zdocs/` links, symlink safety; `--ref`, `--subdir`, `--catalog`) |

**Exit Codes:** `0` success &middot; `1` error, validation/diagnostic failure, or usage failure &middot; `2` `zpkg diff --exit-code` detected drift &middot; `3` `zpkg update` completed with unresolved conflicts.

</details>

<details>
<summary><strong>Native MCP Tools &amp; Resources Reference</strong></summary>
<br />

Start with `zpkg serve --root /path/to/workspace` (add `--read-only` to disallow live writes while keeping `dry_run: true` plans available).

| Primitive | Name / URI | Mode | Purpose |
| :--- | :--- | :---: | :--- |
| Tool | `zpkg_doctor` | Read-only | Run environment, tap, cache, `zpkg.json`, and `zdocs/` diagnostics for `dir` |
| Tool | `zpkg_list_stacks` | Read-only | List or fuzzy-filter stacks across registered taps (`tap`, `kind`, `category`, `query`) |
| Tool | `zpkg_show_stack` | Read-only | Inspect a stack's manifest, layers, variables, files, installers, and hooks |
| Tool | `zpkg_diff` | Read-only | Compute 3-way upstream drift for a project directory (`dir`, `id`, `ref`, `prerelease`, `vars`) |
| Tool | `zpkg_cache_list` | Read-only | List cached Git repositories and BLAKE3 base snapshots |
| Tool | `zpkg_context` | Read-only | Return merged `[context]` brief (paths, commands, packages, notes) and `zdocs/` topic index for `dir` |
| Tool | `zpkg_docs_list` | Read-only | List composable `zdocs/` topics with titles, summaries, and tags (`dir`, `tag`) |
| Tool | `zpkg_docs_read` | Read-only | Read one `zdocs/` topic on demand by id, path, or unique stem (`topic`, `dir`) |
| Tool | `zpkg_docs_search` | Read-only | Fuzzy-search `zdocs/` metadata and markdown lines with 1-based line snippets (`query`, `dir`) |
| Tool | `zpkg_new` | Mutating (`dry_run` supported) | Scaffold a project from `source` into `target_dir` (jailed inside `--root`) |
| Tool | `zpkg_apply` | Mutating (`dry_run` supported) | Apply a composable layer/brick onto an existing `dir` (jailed inside `--root`) |
| Tool | `zpkg_update` | Mutating (`dry_run` supported) | Perform a 3-way merge upgrade on an existing `dir` (jailed inside `--root`) |
| Tool | `zpkg_remove` | Mutating (`dry_run` supported) | Safely un-apply a stack or layer recorded in `zpkg.json` inside `dir` (jailed inside `--root`) |
| Resource | `zpkg://config` | Read-only | Read current `config.toml` settings and active `--root` without mutating disk |
| Resource | `zpkg://taps` | Read-only | Read registered tap metadata and indexed stack listings |
| Resource | `zpkg://context` | Read-only | Read merged project context brief JSON for the active workspace root |
| Resource | `zpkg://zdocs` | Read-only | Read `zdocs/INDEX.md` markdown knowledge index for the active workspace root |

</details>

<details>
<summary><strong>Source Specifiers &amp; Building From Source</strong></summary>
<br />

| Source Format | Example |
| :--- | :--- |
| **Local Directory** | `./my-stack`, `../layers/ci`, `/abs/stack`, `~/stacks/cli`, `file:///abs/stack` |
| **Git Host Shorthand** | `gh:owner/repo`, `gh:owner/repo/stacks/cli#v1.0.0`, `gl:org/repo`, `cb:org/repo` |
| **Full Git URL** | `https://github.com/org/repo.git//stacks/cli#main`, `git@github.com:org/repo.git#v0.2.0`, `git+file:///tmp/repo` |
| **Registered Tap Alias** | `my-tap/starter`, `starter#v0.1.0` (unambiguous across taps) |

**Build &amp; Verify From Source:**

```sh
git clone https://github.com/aswin402/zpkg.git
cd zpkg
blood test
blood check
blood lint
blood build zpkg.main -o ./zpkg
```

</details>

<details>
<summary><strong>Manifest &amp; Configuration Schema Reference</strong></summary>
<br />

**Stack manifest (`stack.toml`):**

```toml
name = "blood-cli"
version = "0.1.0"
kind = "project" # or "layer"
description = "Starter Blood CLI stack"
categories = ["blood", "cli"]
min_zpkg_version = "0.5.0"
provides = ["blood-app"]
requires = [] # capability names or "file:<relpath>"
conflicts = []

[[layers]]
source = "../layers/git-hygiene"
alias = "git"
when = "use_git"
vars = { license = "{{ license }}" }

[[vars]]
name = "project_name"
type = "string" # string | bool | choice
prompt = "Project name"
default = "my-app"
required = true
validate = "^[a-z][a-z0-9_-]*$"

[[vars]]
name = "module_name"
type = "string"
when = "false" # computed/derived var — never prompted
default = "{{ project_name | snake }}"

[template]
root = "template"
skip = ["assets/**"]
exclude = [".DS_Store"]

[[files]]
glob = "package.json"
merge = "json_merge" # replace | append | json_merge | skip_if_exists

[[install]]
name = "dependencies"
when_file = "package.json"
candidates = [
  { bin = "bun", cmd = "bun install" },
  { bin = "npm", cmd = "npm install" },
]

[[hooks]]
phase = "post_create" # pre_create | post_create | pre_apply | post_apply | post_update
name = "init-git"
command = "git init -b main"

[docs]
dir = "zdocs"
auto_index = true

[[docs.topics]]
path = "conventions.md"
title = "Coding Conventions"
summary = "Write-this / Not-that idioms and pitfalls"
tags = ["conventions", "style"]

[context]
summary = "{{ project_name }} native Blood CLI"
paths = { entry = "src/main.blood", docs = "zdocs/INDEX.md" }
commands = { test = "blood test", build = "blood build" }
packages = { toml = "Manifest parsing" }
notes = ["Read zdocs/INDEX.md before adding new patterns"]
```

**Tap catalog (`catalog.toml`):**

```toml
name = "my-tap"
description = "Team project stacks and layers"

[[stacks]]
name = "blood-cli"
kind = "project"
description = "Starter Blood CLI stack"
categories = ["blood", "cli"]
source = "./stacks/blood-cli"
```

</details>

<details>
<summary><strong>Roadmap, Changelog &amp; Contributing</strong></summary>
<br />

See [`CHANGELOG.md`](./CHANGELOG.md) for detailed release notes.

- [x] `v0.0.1` — Native Blood zero-hardcoded scaffolder, layer DAG, decentralized Git taps, template engine, trust-gated hooks, 3-way drift/update engine, `--json` CLI, and 75 offline tests
- [x] `v0.2.0` — Environment & project diagnostics (`zpkg doctor`), native Blood `pkg/mcp` stdio server (`zpkg serve`), interactive `pkg/tui` fuzzy stack picker (`zpkg list -i` / `zpkg new`), operator-only MCP trust hardening, and 93 offline tests
- [x] `v0.3.0` — Composable Blood-style `zdocs/` knowledge packs (`zpkg docs` + auto-maintained `zdocs/INDEX.md`), declarative `[context]` project briefs (`zpkg context`), offline `zpkg validate` + `doctor` `zdocs/` health checks, MCP `docs`/`context` primitives + `--root` workspace jail, and 110 offline tests
- [x] `v0.3.1` — Deep-audit hardening (126 offline tests, zero lint warnings, zero hardcoded toolchains), single-command SHA-256-verified `install.sh`, GitHub Actions CI & multi-platform native releases, and companion curated tap [`aswin402/zpkg-stacks`](https://github.com/aswin402/zpkg-stacks)
- [x] `v0.4.0` — Reversible `zpkg remove <id>` CLI command + `zpkg_remove` 13th MCP tool (atomic conflict checks, recursive nested `json_merge` key removal, line-accurate `append` reversal, safe empty-dir pruning, and `zdocs/INDEX.md` resync), Node-24-ready GitHub Actions CI/Release upgrades, and 131 offline tests
- [x] `v0.5.0` — Iterative benchmark-driven performance overhaul (`7.14x` faster 3-way JSON merge with `-95.6%` allocs, `3.26x` faster template rendering with `-91.5%` allocs, `3.04x` faster `diff`, `2.86x` faster `doctor`, `2.38x` faster parallel `validate --catalog`, packed `pack.bin` snapshots), template `{% for %}` loops & `json`/`title`/`default`/`indent` filters, conditional/computed `[[vars]]`, stack compatibility contracts (`min_zpkg_version`, `provides`, `requires`, `conflicts`), `--vars-file` (TOML/JSON), and 136 offline tests
- [ ] `Next` — Companion `zgraph` native codegraph project and Windows prebuilt release evaluation

**Contributing:** Fork the repo, create a feature branch (`feat/your-change`), add offline tests, verify `blood test && blood check && blood lint`, and open a pull request.

</details>

---

<div align="center">

[![Blood](https://img.shields.io/badge/Blood_v0.0.24-0d090a?style=for-the-badge&logoColor=ff2414)](https://github.com/anomalyco/blood)
[![MCP](https://img.shields.io/badge/MCP_Stdio-0d090a?style=for-the-badge&logoColor=ff8c42)](https://modelcontextprotocol.io/)
[![BLAKE3](https://img.shields.io/badge/BLAKE3-0d090a?style=for-the-badge&logoColor=ffd07b)](https://github.com/aswin402/zpkg)
[![Git](https://img.shields.io/badge/Git-0d090a?style=for-the-badge&logo=git&logoColor=5ee6b0)](https://git-scm.com/)
[![TOML](https://img.shields.io/badge/TOML-0d090a?style=for-the-badge&logoColor=78dcff)](https://toml.io/)

<br />

<sub>Built with Kurohi craftsmanship &middot; Distributed under the <strong>MIT License</strong> &middot; <a href="#readme-top">Back to top ↑</a></sub>

<br /><br />
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/footer-kurohi-sumie-waves-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="./assets/footer-kurohi-sumie-waves-light.png">
  <img alt="Kurohi Sumi-e Ink & Watercolor Waves Footer" src="./assets/footer-kurohi-sumie-waves-dark.png" width="100%">
</picture>

</div>

<!-- MARKDOWN LINKS & IMAGES -->
[release-shield]: https://img.shields.io/github/v/release/aswin402/zpkg?style=for-the-badge&labelColor=0d090a&color=ff2414&include_prereleases
[release-url]: https://github.com/aswin402/zpkg/releases
[ci-shield]: https://img.shields.io/github/actions/workflow/status/aswin402/zpkg/ci.yml?style=for-the-badge&labelColor=0d090a&color=ff8c42&label=CI
[ci-url]: https://github.com/aswin402/zpkg/actions
[tests-shield]: https://img.shields.io/badge/TESTS-136_PASSING-5ee6b0?style=for-the-badge&labelColor=0d090a
[changelog-url]: ./CHANGELOG.md
[stars-shield]: https://img.shields.io/github/stars/aswin402/zpkg?style=for-the-badge&labelColor=0d090a&color=ffd07b
[stars-url]: https://github.com/aswin402/zpkg/stargazers
[license-shield]: https://img.shields.io/badge/LICENSE-MIT-78dcff?style=for-the-badge&labelColor=0d090a
[license-url]: ./LICENSE
