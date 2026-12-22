#!/usr/bin/env bash
# Exercise upgrades with a tiny local archive and no network calls.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" PATH="$tmp:$PATH"
asset=nvim-linux-x86_64
mkdir -p "$tmp/$asset/bin"
cat > "$tmp/uname" <<'SH'
#!/bin/sh
case "$1" in -s) echo Linux ;; -m) echo x86_64 ;; esac
SH
cat > "$tmp/curl" <<'SH'
#!/bin/sh
case "$1" in
  -fL) cp "$HOME/archive" "$6" ;;
  -fsSL) printf '{"assets":[{"name":"nvim-linux-x86_64.tar.gz","digest":"sha256:%s"}]}' "$digest" ;;
  *) exit 1 ;;
esac
SH
cat > "$tmp/$asset/bin/nvim" <<'SH'
#!/bin/sh
case "$0" in */extract/*) ;; *) [ -z "$FAIL_FINAL" ] || exit 1 ;; esac
echo new
SH
chmod +x "$tmp/uname" "$tmp/curl" "$tmp/$asset/bin/nvim"
tar -czf "$tmp/archive" -C "$tmp" "$asset"
digest=$(shasum -a 256 "$tmp/archive" | cut -d' ' -f1)
export digest
target="$tmp/.local/opt/$asset"
launcher="$tmp/.local/bin/nvim"
mkdir -p "$target/bin" "$tmp/.local/bin"
printf '#!/bin/sh\necho old\n' > "$target/bin/nvim"
chmod +x "$target/bin/nvim"
ln -s "$target/bin/nvim" "$launcher"

if FAIL_FINAL=yes bash bin/install_neovim.sh; then
  echo 'Expected upgrade to fail' >&2
  exit 1
fi
test "$("$launcher")" = old
bash bin/install_neovim.sh
test "$("$launcher")" = new
