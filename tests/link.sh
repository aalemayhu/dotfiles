#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" GIT_CONFIG_NOSYSTEM=1
unset GIT_CONFIG_GLOBAL GIT_DIR GIT_WORK_TREE
mkdir -p "$HOME/.ssh" "$tmp/repo/claude" "$tmp/tools"
# Keep mise trust and all file writes within the fixture.
printf '#!/bin/sh\nexit 0\n' >"$tmp/tools/mise"
chmod +x "$tmp/tools/mise"
export PATH="$tmp/tools:$PATH"
cp -R bootstrap.sh bin ssh git shell nvim ghostty zellij mise kanji "$tmp/repo/"
cp -R claude/. "$tmp/repo/claude/"
cd "$tmp/repo"
git init -q
printf '{"rules":["shared","both"]}\n' >claude/settings.json
git add claude/settings.json
umask 022
./bootstrap.sh link
./bootstrap.sh check
test "$(find "$HOME/.shell/local" -perm 0600)" != ""
git config --file "$tmp/git-local" user.email local@example.invalid
git config --file "$tmp/git-local" --add include.path "$PWD/git/gitconfig"
echo 'Host local-test' >"$tmp/ssh-local"
ln -sf "$tmp/git-local" "$HOME/.gitconfig"
ln -sf "$tmp/ssh-local" "$HOME/.ssh/config"
live="$HOME/.claude/settings.json"
private="$HOME/.claude/settings.private.json"
echo '{"local":true}' >"$live"
echo '{"rules":["both","private"]}' >"$private"
./bootstrap.sh link
test "$(git config --global --includes user.email)" = local@example.invalid
grep -qx 'Host local-test' "$HOME/.ssh/config"
test -L "$HOME"/.gitconfig.*.bak
test -L "$HOME"/.ssh/config.*.bak
jq -e '.local' "$live" >/dev/null
cp "$HOME/.gitconfig" "$tmp/before"
./bootstrap.sh link
./bootstrap.sh check
cmp "$tmp/before" "$HOME/.gitconfig"
bin/claude-settings build
jq -e '.local' "$live".bak.* >/dev/null
jq -e '.rules == ["shared","both","private"]' "$live" >/dev/null
bin/claude-settings save
jq -e '.rules == ["shared","both"]' claude/settings.json >/dev/null
