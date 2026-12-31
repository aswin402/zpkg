# Contributing to zpkg

Thank you for contributing to **zpkg**!

## Core Principles

1. **Zero Hardcoding:** Never hardcode built-in templates, default tap URLs, language toolchains, or package managers into `zpkg`. Stacks and layers belong in external tap repositories such as [`aswin402/zpkg-stacks`](https://github.com/aswin402/zpkg-stacks).
2. **Offline-Testable Code:** Write business logic against Blood's capability effects (`std.sys.Fs`, `std.sys.Stdio`, `std.sys.Env`, `std.sys.Process`) so every behavior is tested deterministically offline without network access.
3. **Defense-in-Depth:** Validate all relative paths, reject symlinks across templates/docs/project roots, never shell-interpolate user variables, and preserve operator-only MCP trust boundaries.

## Development Workflow

Prerequisites: **Blood `v0.0.24`**, **Clang 16+**, and **Git**.

```sh
blood pkg fetch
blood test --timeout 30
blood check
blood lint
BLOOD_CPU=generic blood build zpkg.main --release -o ./zpkg
```

All PRs must pass `blood test`, `blood check`, zero `blood lint` warnings/errors, and a release binary build.
