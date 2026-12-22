# Set up or update this Mac or Linux machine from the repo. See README.md.

install:
	./bootstrap.sh

link:
	./bootstrap.sh link

fonts:
	./bootstrap.sh fonts

check:
	./bootstrap.sh check
	brew bundle check --file=Brewfile --no-upgrade --verbose

# shellcheck the scripts and the shell config (the sourced files have no shebang)
lint:
	shellcheck tests/*.sh
	shellcheck bootstrap.sh bin/install_neovim.sh bin/claude-settings claude/statusline-command.sh
	shellcheck --shell=bash shell/bashrc shell/bash_profile shell/env shell/aliases shell/funcs

test:
	bash tests/link.sh
	bash tests/neovim.sh

# Copy settings Claude Code changed (/config, plugins, ...) back into the repo
claude-save:
	bin/claude-settings save

# Upgrade everything: Homebrew, mise runtimes, Neovim and its plugins, Claude Code
update:
	brew update
	brew upgrade
	brew cleanup
	mise upgrade
	bash bin/install_neovim.sh
	nvim --headless "+Lazy! sync" +qa
	claude update
	@git diff --quiet -- nvim/lazy-lock.json || echo "nvim/lazy-lock.json changed: commit it to keep the plugin versions"

# Refresh the Brewfile from what is installed now (npm/cargo CLIs live in mise;
# App Store apps stay out, they need an Apple ID sign-in)
dump:
	{ sed -n '1,3p' Brewfile; brew bundle dump --file=- | grep -vE '^(npm|cargo|mas) '; } > Brewfile.new
	@echo "Wrote Brewfile.new; merge it by hand, Brewfile keeps its 'if OS.mac?' block"

.PHONY: install link fonts check lint test claude-save update dump
