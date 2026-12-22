#!/usr/bin/env bash
# Install the latest stable prebuilt Neovim release into ~/.local.
# Re-run to upgrade.
set -euo pipefail

prefix="${HOME}/.local"
base_url="https://github.com/neovim/neovim/releases/download/stable"
api_url="https://api.github.com/repos/neovim/neovim/releases/tags/stable"

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) asset="nvim-linux-x86_64" ;;
  Linux-aarch64 | Linux-arm64) asset="nvim-linux-arm64" ;;
  Darwin-arm64) asset="nvim-macos-arm64" ;;
  Darwin-x86_64) asset="nvim-macos-x86_64" ;;
  *)
    echo "Unsupported platform: $(uname -s)-$(uname -m)" >&2
    exit 1
    ;;
esac

command -v jq >/dev/null || { echo "jq is needed to check the download (brew install jq)" >&2; exit 1; }

# sha256 of a file: macOS has shasum, most Linux distros have sha256sum
sha256() {
  if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

# Stage on the destination filesystem so each directory move is a rename.
mkdir -p "$prefix/opt" "$prefix/bin"
target="$prefix/opt/$asset"
launcher="$prefix/bin/nvim"
if [ -d "$launcher" ] && [ ! -L "$launcher" ]; then
  echo "$launcher is a directory" >&2
  exit 1
fi
workdir="$(mktemp -d "$prefix/opt/.nvim.XXXXXXXX")"
staged="$workdir/extract/$asset"
swapping=false
cleanup() {
  if "$swapping"; then
    # If restoring fails, leave the work directory intact for recovery.
    if [ ! -e "$staged" ]; then
      mv "$target" "$workdir/failed" || return 1
    fi
    if [ -e "$workdir/old" ] || [ -L "$workdir/old" ]; then
      mv "$workdir/old" "$target" || return 1
    fi
  fi
  rm -rf "$workdir"
}
trap cleanup EXIT
tarball="${workdir}/${asset}.tar.gz"
curl -fL --proto '=https' --tlsv1.2 -o "${tarball}" "${base_url}/${asset}.tar.gz"

# `stable` is a moving tag, so there is no checksum to pin here: compare with
# the digest GitHub publishes for the asset. That catches a broken or swapped
# download, not a compromised release.
expected="$(curl -fsSL --proto '=https' --tlsv1.2 "${api_url}" |
  jq -r --arg name "${asset}.tar.gz" '.assets[] | select(.name == $name) | .digest // empty')"
expected="${expected#sha256:}"
if [ -z "${expected}" ]; then
  echo "No published sha256 for ${asset}.tar.gz, not installed" >&2
  exit 1
fi
if [ "$(sha256 "${tarball}")" != "${expected}" ]; then
  echo "Neovim: checksum mismatch, not installed" >&2
  exit 1
fi

mkdir "${workdir}/extract"
tar -xzf "${tarball}" -C "${workdir}/extract"
"$staged/bin/nvim" --version >/dev/null

swapping=true
if [ -e "$target" ] || [ -L "$target" ]; then
  mv "$target" "$workdir/old"
fi
mv "$staged" "$target"
# Check the final location before replacing the launcher or discarding the backup.
version="$("$target/bin/nvim" --version)"
ln -sfn "$target/bin/nvim" "$launcher"
swapping=false
echo "Installed: ${version%%$'\n'*}"
