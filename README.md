<a id="readme-top"></a>

<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/hero-dark.jpg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/hero-light.jpg">
  <img alt="zpkg — Native Blood Composable Scaffolder & 3-Way Drift Engine" src="./assets/hero-dark.jpg" width="100%">
</picture>

<br /><br />

[![Release][release-shield]][release-url]
[![Blood][blood-shield]][quickstart-url]
[![Tests][tests-shield]][changelog-url]
[![Stars][stars-shield]][stars-url]
[![License][license-shield]][license-url]

</div>

---

### Zero-hardcoded project scaffolding that stays cleanly upgradable long after Day 1.

> *Templates should not rot the second you generate a project — and a scaffolder should never bake someone else's stacks, registries, or package managers into its binary.*

**zpkg** is a native **Blood (`v0.0.24`)** composable project scaffolder and Copier-style 3-way merge drift engine. Every stack and reusable layer lives purely as data (`stack.toml` + `template/`) in local folders or decentralized Git taps, composes into a deterministic virtual file tree, and upgrades live projects non-destructively via 3-way line, JSON, and append merges.

---

## Highlights

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Zero Hardcoded Stacks or Taps</h3>
      <p>No built-in templates, no central registry lock-in, and no hardcoded language installer chains. Point <code>zpkg</code> at any local directory, Git URL, <code>gh:</code>/<code>gl:</code>/<code>cb:</code> shorthand, or decentralized Git tap catalog.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Composable Layer DAG &amp; Overlays</h3>
      <p>Compose stacks from reusable <code>[[layers]]</code> with diamond deduplication, cycle detection, conditional <code>when</code> rules, and virtual file overlays (<code>replace</code>, <code>append</code>, <code>json_merge</code>, <code>skip_if_exists</code>).</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Copier-Style 3-Way Drift &amp; Upgrades</h3>
      <p>Track applied stacks in <code>zpkg.json</code> with BLAKE3 base snapshots and Git revisions. Run <code>zpkg diff --exit-code</code> in CI and <code>zpkg update</code> to 3-way merge upstream improvements without clobbering local edits.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Defense-in-Depth Trust &amp; Native Speed</h3>
      <p>Compiled natively in Blood with a minimal capability set. Hooks receive variables strictly via <code>ZPKG_VAR_*</code> environment variables, remote sources stay untrusted by default, and symlinks, path traversal, and Git flag injection are blocked.</p>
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

Prerequisites: **Blood `v0.0.24`** (`blood` on `PATH`), **Clang 16+**, and **`git`**.

```sh
git clone https://github.com/aswin402/zpkg.git
cd zpkg
blood build zpkg.main -o ./zpkg

# Create your first stack, inspect it, and scaffold a project
./zpkg init-stack starter
./zpkg show ./starter
./zpkg new ./starter ./demo-app --yes
```

Now edit a file in `./demo-app`, edit `./starter/template/README.md`, and watch 3-way drift work live:

```sh
./zpkg diff --dir ./demo-app --exit-code
./zpkg update --dir ./demo-app --yes
```

> [!TIP]
> Register any Git repository containing a `catalog.toml` as a tap via `./zpkg tap add <name> <source>`, then search it with `./zpkg list --query <text>`.

### For AI Coding Agents & LLMs

> [!NOTE]
> **Agent Entrypoint:** Before modifying this repository, read [`package.blood`](./package.blood) (capabilities & Blood dependencies), [`docs/superpowers/specs/2026-12-31-zpkg-v1-design.md`](./docs/superpowers/specs/2026-12-31-zpkg-v1-design.md) (binding v1 design spec), and [`CHANGELOG.md`](./CHANGELOG.md).

**One-Line Setup Prompt** *(paste into Claude Code, Antigravity, or Cursor)*:

```text
Inspect zpkg via package.blood and src/, run `blood test && blood check && blood lint && blood build zpkg.main -o ./zpkg`, and keep every change zero-hardcoded with offline TDD tests.
```

**Structured JSON Automation** *(supported across all 9 subcommands)*:

```sh
./zpkg --json show ./starter
./zpkg --json new ./starter ./demo-app --var project_name=demo --yes --dry-run
./zpkg --json diff --dir ./demo-app --exit-code
./zpkg --json update --dir ./demo-app --conflict rej --yes
```

---

## Architecture & Execution Pipeline

```mermaid
flowchart LR
    A["CLI & Source Specifier<br/>local | git | gh:/gl:/cb: | tap"] --> B["Source Resolver & Tap Catalog<br/>git bare cache + trust tag"]
    B --> C["Layer DAG & Template Engine<br/>topological sort + filters + overlays"]
    C --> D["Scaffold / Apply / 3-Way Drift<br/>pkg/diff + JSON/append merge"]
    D --> E[("Atomic Disk Output<br/>project files + zpkg.json + BLAKE3 snapshots")]
```

| Stage | Module | Strategy |
| :--- | :---: | :--- |
| Source & Tap Resolution | `src/source_parse.blood`, `src/source.blood`, `src/tap.blood` | Strict scheme allowlist, immutable per-commit Git trees, fuzzy catalog search (`pkg/fuzzy`) |
| Template & Layer DAG | `src/template.blood`, `src/glob.blood`, `src/layers.blood` | Native lexer/AST with 1-based line diagnostics, diamond dedup, symlink-rejecting walk, in-memory overlays |
| Scaffolding & Hooks | `src/scaffold.blood` | Atomic writes, POSIX `+x` preservation, per-source trust gating, env-only `ZPKG_VAR_*` shell execution |
| 3-Way Merge Drift | `src/drift.blood`, `src/digest.blood` | `pkg/diff` 3-way line merge, semantic 3-way JSON & line-delta append merges, cross-machine Git rev fallback |

---

## Configuration & Secrets Contract

> [!CAUTION]
> Never pass secrets via untrusted remote hooks or commit credentials into `stack.toml` or `zpkg.json`. Remote stacks, remote composed layers, and external URLs inside trusted taps stay untrusted by default until explicitly approved interactively or via `--trust`. Template variables are passed to hooks strictly through `ZPKG_VAR_*` environment variables and are never shell-interpolated.

| Environment Variable | Type | Default | Sensitive | Validation / Notes |
| :--- | :---: | :--- | :---: | :--- |
| `ZPKG_HOME` | `Path` | `~/.zpkg` | No | Overridden by `--home <PATH>`; stores `config.toml`, `taps/`, and `cache/` |
| `HOME` / `USERPROFILE` | `Path` | OS user home | No | Used to expand `~/` sources and default `~/.zpkg` when `ZPKG_HOME` is unset |
| `PATH` | `PathList` | Inherited | No | Searched (following symlinks, requiring `+x`) to resolve `[[install]].candidates` |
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
| `zpkg new [SOURCE] [TARGET_DIR]` | Scaffold a new project from any stack source (supports `--var`, `--ref`, `--subdir`, `--manager`, `--id`, `--force`, `--trust`, `--no-hooks`, `--no-install`, `--dry-run`, `--yes`) |
| `zpkg apply <SOURCE>` | Overlay a composable layer/brick onto an existing project (`--dir`, `--id`, `--var`, `--force`, `--trust`, `--dry-run`, `--yes`) |
| `zpkg list` | List and fuzzy-search stacks across registered taps (`--tap`, `--kind`, `--category`, `--query`) |
| `zpkg show <SOURCE>` | Inspect stack metadata, layers, variables, planned files, installers, hooks, and trust status |
| `zpkg diff [ID]` | Show 3-way drift against upstream templates (`--dir`, `--ref`, `--prerelease`, `--var`, `--exit-code`) |
| `zpkg update [ID]` | Non-destructive 3-way merge upgrade (`--dir`, `--ref`, `--prerelease`, `--var`, `--conflict inline\|rej\|keep-local\|take-upstream`, `--force`, `--dry-run`, `--trust`, `--no-hooks`, `--yes`) |
| `zpkg init-stack <NAME>` | Generate a starter `stack.toml` and `template/` directory (`--kind project\|layer`, `--dir`) |
| `zpkg tap add\|list\|update\|remove` | Manage decentralized Git or local stack catalogs (`--trusted` on `add`) |
| `zpkg cache list\|clean` | Inspect or prune cached Git repos and BLAKE3 base snapshots (`--repos`, `--snapshots`, `--all`, `--force`, `--dir`) |

**Exit Codes:** `0` success &middot; `1` error or usage failure &middot; `2` `zpkg diff --exit-code` detected drift &middot; `3` `zpkg update` completed with unresolved conflicts.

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
- [ ] `v0.1.0` — Starter community tap, CI release builds, and minor UX polish
- [ ] `v0.2.0` — AI/Agent extensions (`zpkg skill`, `zpkg map`, `zpkg pack`, `zpkg sync --watch`, native `pkg/mcp` server, `zpkg doctor`)

**Contributing:** Fork the repo, create a feature branch (`feat/your-change`), add offline tests, verify `blood test && blood check && blood lint`, and open a pull request.

</details>

---

<div align="center">

[![Blood](https://img.shields.io/badge/Blood_v0.0.24-0d090a?style=for-the-badge&logoColor=ff2414)](https://github.com/anomalyco/blood)
[![BLAKE3](https://img.shields.io/badge/BLAKE3-0d090a?style=for-the-badge&logoColor=ff8c42)](https://github.com/aswin402/zpkg)
[![TOML](https://img.shields.io/badge/TOML-0d090a?style=for-the-badge&logoColor=ffd07b)](https://toml.io/)
[![Git](https://img.shields.io/badge/Git-0d090a?style=for-the-badge&logo=git&logoColor=5ee6b0)](https://git-scm.com/)
[![JSON](https://img.shields.io/badge/JSON-0d090a?style=for-the-badge&logo=json&logoColor=78dcff)](https://www.json.org/)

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
[release-shield]: https://img.shields.io/badge/RELEASE-v0.0.1-ff2414?style=for-the-badge&labelColor=0d090a
[release-url]: https://github.com/aswin402/zpkg/releases
[blood-shield]: https://img.shields.io/badge/BLOOD-v0.0.24-ff8c42?style=for-the-badge&labelColor=0d090a
[quickstart-url]: #quick-start
[tests-shield]: https://img.shields.io/badge/TESTS-75_PASSING-5ee6b0?style=for-the-badge&labelColor=0d090a
[changelog-url]: ./CHANGELOG.md
[stars-shield]: https://img.shields.io/github/stars/aswin402/zpkg?style=for-the-badge&labelColor=0d090a&color=ffd07b
[stars-url]: https://github.com/aswin402/zpkg/stargazers
[license-shield]: https://img.shields.io/badge/LICENSE-MIT-78dcff?style=for-the-badge&labelColor=0d090a
[license-url]: ./LICENSE
