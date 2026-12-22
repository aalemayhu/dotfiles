# Everything Homebrew installs: `brew bundle` installs it, `make dump` refreshes
# this file from the current machine. Runtimes and npm CLIs are in mise/config.toml.

# Official Amazon AWS command-line interface
brew "awscli"
# Bourne-Again SHell, a UNIX command interpreter
brew "bash"
# Clone of cat(1) with syntax highlighting and Git integration
brew "bat"
# GNU File, Shell, and Text utilities
brew "coreutils"
# Command-line tool for DigitalOcean
brew "doctl"
# Modern, maintained replacement for ls
brew "eza"
# Simple, fast and user-friendly alternative to find
brew "fd"
# Play, record, convert, and stream select audio and video codecs
brew "ffmpeg"
# Command-line fuzzy finder written in Go
brew "fzf"
# GitHub command-line tool
brew "gh"
# Distributed revision control system
brew "git"
# GNU implementation of the famous stream editor
brew "gnu-sed"
# CLI email client written in Rust
brew "himalaya"
# Improved top (interactive process viewer)
brew "htop"
# Lightweight and flexible command-line JSON processor
brew "jq"
# Syntax-highlighting pager for git and diff output
brew "git-delta"
# Kubernetes command-line interface
brew "kubernetes-cli"
# Simple terminal UI for git commands
brew "lazygit"
# Language Server for the Lua language
brew "lua-language-server"
# Publisher CLI tool for the Official Model Context Protocol (MCP) Registry
brew "mcp-publisher"
# Polyglot runtime manager (asdf rust clone)
brew "mise"
# NCurses Disk Usage
brew "ncdu"
# Drop-in replacement for Terraform. Infrastructure as Code Tool
brew "opentofu"
# PDF rendering library (based on the xpdf-3.0 code base)
brew "poppler"
# Object-relational database system
brew "postgresql@16", restart_service: :changed, link: true
# Search tool like grep and The Silver Searcher
brew "ripgrep"
# Static analysis and lint tool, for (ba)sh scripts
brew "shellcheck"
# Autoformat shell script source code
brew "shfmt"
# Launcher to analyze a project with SonarQube
brew "sonar-scanner"
# Cross-shell prompt for astronauts
brew "starship"
# Opinionated Lua code formatter
brew "stylua"
# Display directories as trees (with optional color/HTML output)
brew "tree"
# Parser generator tool
brew "tree-sitter-cli"
# Extremely fast Python package installer and resolver, written in Rust
brew "uv"
# Executes a program periodically, showing output fullscreen
brew "watch"
# Internet file retriever
brew "wget"
# Process YAML, JSON, XML, CSV and properties documents from the CLI
brew "yq"
# Feature-rich command-line audio/video downloader
brew "yt-dlp"
# Pluggable terminal workspace, with terminal multiplexer as the base feature
brew "zellij"
# Shell extension to navigate your filesystem faster
brew "zoxide"
# Python language server (the brew formula would bring its own node)
uv "basedpyright"
uv "graphifyy"
uv "nwave-ai"
# Extremely fast Python linter and formatter, written in Rust
uv "ruff"

# macOS only: Xcode tooling, GUI apps
if OS.mac?
  # apps go to ~/Applications, so moving them in never needs sudo
  cask_args appdir: "~/Applications"
  tap "facebook/fb"
  # Dependency manager for Cocoa projects
  brew "cocoapods"
  # Easiest way to build and release mobile apps
  brew "fastlane"
  # Library to communicate with iOS devices natively
  brew "libimobiledevice"
  # Generate your Xcode project from a spec file and your folder structure
  brew "xcodegen"
  # Companion server for automating iOS Simulators
  brew "facebook/fb/idb-companion", trusted: true
  # Flashcard program
  cask "anki"
  # Application uninstaller
  cask "appcleaner"
  # Desktop password manager
  cask "bitwarden"
  # Screen recording software
  cask "cap"
  # Anthropic's official Claude AI desktop app
  cask "claude"
  # Ghostty-based terminal with vertical tabs for AI coding agents
  cask "cmux"
  # App to build and share containerised applications and microservices
  cask "docker-desktop"
  cask "font-jetbrains-mono-nerd-font"
  # Terminal emulator that uses platform-native UI and GPU acceleration
  cask "ghostty"
  # Game development engine
  cask "godot"
  # Web browser
  cask "google-chrome"
  # Utility to hide menu bar items
  cask "hiddenbar"
  # Web browser
  cask "microsoft-edge"
  # VPN client
  cask "nordvpn"
  # Control your tools with a few keystrokes
  cask "raycast"
  # Move and resize windows using keyboard shortcuts or snap areas
  cask "rectangle"
  # Companion app for RØDE microphones and interfaces
  cask "rode-central"
  # Team communication and collaboration software
  cask "slack"
  # Native desktop client for WhatsApp
  cask "whatsapp"
  # Video communication and virtual meeting platform
  cask "zoom"
end
