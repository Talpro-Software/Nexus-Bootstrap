#!/usr/bin/env bash
# Xceed365 Nexus - one-shot setup for Kilo Code (macOS / Linux).
#
# Detects and installs git, GitHub CLI, and Kilo; signs you into GitHub; clones or
# updates the shared config into ~/.config/kilo; and stores your NEXUS_API_KEY.
# Safe to re-run (idempotent). Run it:
#     curl -fsSL https://raw.githubusercontent.com/Talpro-Software/Nexus-Bootstrap/main/setup.sh -o /tmp/nexus-setup.sh && bash /tmp/nexus-setup.sh
set -euo pipefail

REPO_HTTPS="https://github.com/Talpro-Software/Nexus.git"
CONFIG_DIR="$HOME/.config/kilo"

head(){ printf '\n\033[1;35m== %s ==\033[0m\n' "$1"; }
step(){ printf '\n\033[1;36m[%s] %s\033[0m\n' "$1" "$2"; }
info(){ printf '    %s\n' "$1"; }
ok(){   printf '    \033[32m[ok]\033[0m %s\n' "$1"; }
warn(){ printf '    \033[33m[!]\033[0m  %s\n' "$1"; }
have(){ command -v "$1" >/dev/null 2>&1; }

pkg_install(){ # $1 = package name (same across managers here)
  if   have brew;    then brew install "$1"
  elif have apt-get; then sudo apt-get update -y && sudo apt-get install -y "$1"
  elif have dnf;     then sudo dnf install -y "$1"
  elif have pacman;  then sudo pacman -Sy --noconfirm "$1"
  else return 1; fi
}

head "Xceed365 Nexus setup"

# 1) Prerequisites: git + GitHub CLI
step 1 "Prerequisites (git, GitHub CLI)"
if have git; then ok "git present"; else info "installing git..."; pkg_install git || { warn "install git manually, then re-run"; exit 1; }; ok "git installed"; fi
if have gh;  then ok "GitHub CLI present"; else info "installing GitHub CLI..."; pkg_install gh || warn "install GitHub CLI (https://cli.github.com), or rely on a git credential helper"; fi

# 2) GitHub sign-in
step 2 "GitHub sign-in"
if have gh && gh auth status >/dev/null 2>&1; then
  ok "already signed in to GitHub"
elif have gh; then
  info "a browser will open - sign in with an account that has access to Talpro-Software/Nexus"
  gh auth login --hostname github.com --git-protocol https --web
  gh auth setup-git 2>/dev/null || true
  ok "signed in"
else
  info "no gh - the clone below will use your git credential helper"
fi

# 3) Clone / update / back up the config folder
step 3 "Config at $CONFIG_DIR"
if [ -d "$CONFIG_DIR/.git" ]; then
  info "existing git checkout found - pulling latest"
  git -C "$CONFIG_DIR" pull --autostash --rebase
  ok "updated"
else
  if [ -e "$CONFIG_DIR" ]; then
    bak="$CONFIG_DIR.bak.$(date +%Y%m%d-%H%M%S)"
    warn "folder exists but isn't a git checkout - backing it up to $bak"
    mv "$CONFIG_DIR" "$bak"
  fi
  mkdir -p "$(dirname "$CONFIG_DIR")"
  info "cloning $REPO_HTTPS"
  git clone "$REPO_HTTPS" "$CONFIG_DIR"
  ok "cloned"
fi
[ -f "$CONFIG_DIR/kilo.jsonc" ] || { warn "kilo.jsonc missing after clone - check that your GitHub account has repo access"; exit 1; }
ok "kilo.jsonc present"

# 4) Gateway key
step 4 "Gateway key (NEXUS_API_KEY)"
case "${SHELL:-}" in *zsh) RC="$HOME/.zshrc" ;; *) RC="$HOME/.bashrc" ;; esac
if [ -n "${NEXUS_API_KEY:-}" ] || grep -qs 'NEXUS_API_KEY' "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.profile" 2>/dev/null; then
  ok "NEXUS_API_KEY already configured"
else
  printf '    Paste your NEXUS_API_KEY (input hidden): '
  read -rs KEY </dev/tty || KEY=""
  echo
  if [ -z "$KEY" ]; then
    warn "no key entered - set it later in $RC, then open a new terminal"
  else
    printf '\n# Xceed365 Nexus gateway key\nexport NEXUS_API_KEY=%q\n' "$KEY" >> "$RC"
    export NEXUS_API_KEY="$KEY"; unset KEY
    ok "added NEXUS_API_KEY to $RC"
  fi
fi

# 5) Kilo Code (VS Code extension, else CLI)
step 5 "Kilo Code"
if have code; then
  info "installing the VS Code extension kilocode.Kilo-Code"
  if code --install-extension kilocode.Kilo-Code --force >/dev/null 2>&1; then ok "extension installed"; else warn "add 'Kilo Code' from the Extensions panel"; fi
elif have npm; then
  info "no VS Code on PATH - installing the Kilo CLI"
  if npm install -g @kilocode/cli >/dev/null 2>&1; then ok "kilo CLI installed"; else warn "run manually: npm install -g @kilocode/cli"; fi
else
  warn "no VS Code or Node found. Install VS Code + the 'Kilo Code' extension, or Node 18+ then 'npm i -g @kilocode/cli'."
fi

head "Done"
info "Open a NEW terminal (so NEXUS_API_KEY loads), then open VS Code or run 'kilo'."
info "You should see the gateway/* models; try /review or switch to the reviewer mode."
info "Update later: re-run this, or  git -C \"$CONFIG_DIR\" pull --autostash --rebase"
