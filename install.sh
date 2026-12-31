#!/bin/sh
set -eu

# zpkg single-binary installer (Linux x86_64/arm64, macOS arm64)
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/aswin402/zpkg/main/install.sh | sh
#
# Optional environment variables:
#   ZPKG_VERSION          Release tag to install (default: latest)
#   ZPKG_INSTALL_DIR      Destination bin directory (default: $HOME/.local/bin)
#   ZPKG_REPO             GitHub repo slug (default: aswin402/zpkg)
#   ZPKG_ARCHIVE_BASE_URL Override download base URL (for mirrors or offline tests)

REPO="${ZPKG_REPO:-aswin402/zpkg}"
INSTALL_DIR="${ZPKG_INSTALL_DIR:-${XDG_BIN_HOME:-$HOME/.local/bin}}"
REQUESTED_VERSION="${ZPKG_VERSION:-latest}"
BASE_URL_OVERRIDE="${ZPKG_ARCHIVE_BASE_URL:-}"

say() {
  printf '%s\n' "$*"
}

err() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || err "required command '$1' not found on PATH"
}

detect_target() {
  os="$(uname -s)"
  arch="$(uname -m)"
  case "$os:$arch" in
    Linux:x86_64 | Linux:amd64)
      printf 'linux-x86_64'
      ;;
    Linux:aarch64 | Linux:arm64)
      printf 'linux-arm64'
      ;;
    Darwin:arm64 | Darwin:aarch64)
      printf 'macos-arm64'
      ;;
    *)
      err "no prebuilt zpkg binary for $os/$arch — build from source: https://github.com/$REPO#source-specifiers--building-from-source"
      ;;
  esac
}

resolve_version() {
  if [ "$REQUESTED_VERSION" != "latest" ]; then
    case "$REQUESTED_VERSION" in
      v*) printf '%s' "$REQUESTED_VERSION" ;;
      *) printf 'v%s' "$REQUESTED_VERSION" ;;
    esac
    return
  fi

  # Follow the GitHub /releases/latest redirect (avoids unauthenticated API rate limits)
  effective="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")" ||
    err "failed to resolve latest release tag for https://github.com/$REPO"
  tag="${effective##*/}"
  case "$tag" in
    v[0-9]*) printf '%s' "$tag" ;;
    *) err "could not determine latest release tag from '$effective' (pass ZPKG_VERSION=vX.Y.Z explicitly)" ;;
  esac
}

verify_sha256() {
  checksums_file="$1"
  archive_name="$2"
  archive_dir="$3"

  expected_hash="$(awk -v target="$archive_name" '{ f=$2; sub(/^\.\//, "", f); if (f == target) { print $1; exit } }' "$checksums_file")"
  [ -n "$expected_hash" ] || err "checksum entry for '$archive_name' not found in SHA256SUMS.txt"

  if command -v sha256sum >/dev/null 2>&1; then
    actual_hash="$(sha256sum "$archive_dir/$archive_name" | awk '{print $1}')"
  elif command -v shasum >/dev/null 2>&1; then
    actual_hash="$(shasum -a 256 "$archive_dir/$archive_name" | awk '{print $1}')"
  else
    err "neither 'sha256sum' nor 'shasum' is installed — cannot verify binary checksum"
  fi

  if [ "$actual_hash" != "$expected_hash" ]; then
    err "SHA-256 mismatch for $archive_name (expected $expected_hash, got $actual_hash)"
  fi
}

main() {
  need_cmd curl
  need_cmd tar
  need_cmd mktemp
  need_cmd chmod
  need_cmd mv

  [ -n "${HOME:-}" ] || err "HOME is not set"

  target="$(detect_target)"
  version="$(resolve_version)"
  archive="zpkg-${version}-${target}.tar.gz"

  if [ -n "$BASE_URL_OVERRIDE" ]; then
    base_url="${BASE_URL_OVERRIDE%/}"
  else
    base_url="https://github.com/$REPO/releases/download/$version"
  fi

  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/zpkg-install.XXXXXX")"
  cleanup() {
    rm -rf "$tmp_dir"
  }
  trap cleanup EXIT INT TERM

  say "Installing zpkg $version ($target)..."
  curl -fsSL "$base_url/$archive" -o "$tmp_dir/$archive" ||
    err "failed to download $base_url/$archive"
  curl -fsSL "$base_url/SHA256SUMS.txt" -o "$tmp_dir/SHA256SUMS.txt" ||
    err "failed to download $base_url/SHA256SUMS.txt"

  verify_sha256 "$tmp_dir/SHA256SUMS.txt" "$archive" "$tmp_dir"
  say "Verified SHA-256 checksum."

  mkdir -p "$tmp_dir/extract"
  tar -xzf "$tmp_dir/$archive" -C "$tmp_dir/extract" ||
    err "failed to extract $archive"

  [ -f "$tmp_dir/extract/zpkg" ] || err "archive did not contain expected 'zpkg' binary"
  chmod 755 "$tmp_dir/extract/zpkg"

  mkdir -p "$INSTALL_DIR"
  staged="$INSTALL_DIR/.zpkg.install.$$"
  cp "$tmp_dir/extract/zpkg" "$staged"
  chmod 755 "$staged"
  mv -f "$staged" "$INSTALL_DIR/zpkg"

  installed_ver="$("$INSTALL_DIR/zpkg" --version 2>/dev/null || true)"
  say "Installed zpkg ${installed_ver:-$version} -> $INSTALL_DIR/zpkg"

  case ":${PATH:-}:" in
    *":$INSTALL_DIR:"*) ;;
    *)
      say ""
      say "Add $INSTALL_DIR to your PATH:"
      say "  export PATH=\"$INSTALL_DIR:\$PATH\""
      ;;
  esac

  say ""
  say "Quick start:"
  say "  zpkg doctor"
  say "  zpkg tap add official gh:aswin402/zpkg-stacks   # optional curated stacks"
  say "  zpkg list -i"
}

main "$@"
