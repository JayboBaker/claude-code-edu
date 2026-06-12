#!/usr/bin/env bash
# Ensure the AWS CLI v2 is available — without needing root. Used by `make login`
# so a learner on a fresh laptop doesn't have to install anything by hand.
#
# Already have `aws`? This is a no-op. Otherwise we install per-OS into a
# user-writable location and (Linux) drop a launcher in ~/.local/bin.
set -euo pipefail

log()  { printf '\033[1;36m[aws-bootstrap]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[aws-bootstrap]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[aws-bootstrap]\033[0m %s\n' "$*" >&2; exit 1; }

if command -v aws >/dev/null 2>&1; then
  log "aws already installed: $(aws --version 2>&1)"
  exit 0
fi

OS="$(uname -s)"
ARCH="$(uname -m)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

case "$OS" in
  Linux)
    case "$ARCH" in
      x86_64)  A=x86_64 ;;
      aarch64) A=aarch64 ;;
      *) die "unsupported Linux arch: $ARCH" ;;
    esac
    command -v unzip >/dev/null 2>&1 || die "need 'unzip' (install it, then re-run: make login)"
    log "installing AWS CLI v2 ($A) into ~/.local ..."
    curl -fsSL -o "$TMP/awscliv2.zip" "https://awscli.amazonaws.com/awscli-exe-linux-${A}.zip"
    unzip -oq "$TMP/awscliv2.zip" -d "$TMP"
    "$TMP/aws/install" --install-dir "$HOME/.local/aws-cli" --bin-dir "$HOME/.local/bin" --update
    ;;
  Darwin)
    # Prefer Homebrew (most ATG laptops have it) — clean, no sudo.
    if command -v brew >/dev/null 2>&1; then
      log "installing AWS CLI v2 via Homebrew ..."
      brew install awscli
    else
      # Fall back to the official .pkg, installed into the user's home (no sudo).
      log "installing AWS CLI v2 into your home dir (no Homebrew found) ..."
      curl -fsSL -o "$TMP/AWSCLIV2.pkg" "https://awscli.amazonaws.com/AWSCLIV2.pkg"
      cat > "$TMP/choices.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><array><dict>
  <key>choiceAttribute</key><string>customLocation</string>
  <key>attributeSetting</key><string>HOME</string>
  <key>choiceIdentifier</key><string>default</string>
</dict></array></plist>
XML
      installer -pkg "$TMP/AWSCLIV2.pkg" -target CurrentUserHomeDir -applyChoiceChangesXML "$TMP/choices.xml"
      mkdir -p "$HOME/.local/bin"
      ln -sf "$HOME/aws-cli/aws" "$HOME/.local/bin/aws"
    fi
    ;;
  *)
    die "unsupported OS: $OS — install AWS CLI v2 manually: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html"
    ;;
esac

if ! command -v aws >/dev/null 2>&1; then
  warn "aws installed but not on PATH. Add ~/.local/bin to your PATH:"
  warn '  export PATH="$HOME/.local/bin:$PATH"'
  die "then re-run: make login"
fi

log "done: $(aws --version 2>&1)"
