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

# Download and extract in a fresh, empty directory.
workdir="$(mktemp -d)"
trap 'rm -rf "${workdir}"' EXIT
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
# Don't swap in a build that can't start.
"${workdir}/extract/${asset}/bin/nvim" --version >/dev/null

mkdir -p "${prefix}/opt" "${prefix}/bin"
# Replace any previous install of this asset with the new one.
old=
if [ -d "${prefix}/opt/${asset}" ]; then
  old="${prefix}/opt/${asset}.old.$$"
  mv "${prefix}/opt/${asset}" "${old}"
fi
mv "${workdir}/extract/${asset}" "${prefix}/opt/${asset}"
ln -sfn "${prefix}/opt/${asset}/bin/nvim" "${prefix}/bin/nvim"

echo "Installed: $("${prefix}/bin/nvim" --version | head -1)"
# The new one runs, so the previous install can go.
[ -z "${old}" ] || rm -rf "${old}"
