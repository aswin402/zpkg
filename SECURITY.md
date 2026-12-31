# Security Policy

## Supported Versions

Security fixes are released on the latest `0.x` release line on `main`.

## Security Model

`zpkg` treats third-party stack templates, tap catalogs, and MCP client arguments as untrusted inputs:

- **Trust-Gated Execution:** Remote stacks, remote composed layers, and external URLs inside trusted taps never execute lifecycle hooks or installers without explicit approval (`--trust` or interactive TTY confirmation). Under `zpkg serve`, hooks and installers are disabled unless the server operator explicitly starts `zpkg serve --trust`.
- **Workspace Isolation:** `zpkg serve --root <PATH>` enforces canonical, symlink-aware path containment for all project and target directories.
- **No Shell Interpolation:** Template variables are passed to hook/installer subprocesses strictly through `ZPKG_VAR_*` environment variables with stdin detached (`exec </dev/null`) and bounded timeouts.
- **Path & Symlink Rejection:** Path traversal (`..`, absolute paths, NUL bytes) and symlinks are rejected across template trees, `stack.toml`, `catalog.toml`, `zdocs/`, snapshot blobs, and project files during `apply` and `update`.
- **Verified Binary Distribution:** Official release binaries are published with `SHA256SUMS.txt` and verified by `install.sh` prior to installation.

## Reporting a Vulnerability

Please report suspected vulnerabilities privately via GitHub Security Advisories at `https://github.com/aswin402/zpkg/security/advisories/new` rather than opening a public issue. Include reproduction steps and affected versions.
