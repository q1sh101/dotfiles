#!/usr/bin/env bash
# q1sh101 - dotfiles symlink deployer

set -euo pipefail

_dotfiles="$(cd "$(dirname "$0")" && pwd -P)"
_backup=''

link() {
  local src="$1" dst="$2" backup_file
  mkdir -p "$(dirname "$dst")" || { echo "  error: mkdir failed for $dst" >&2; return 1; }
  # backup real files (not symlinks) before overwriting
  if [[ -e "$dst" && ! -L "$dst" ]]; then
    if [[ -z "$_backup" ]]; then
      mkdir -p -- "$HOME/.dotfiles-backup"
      _backup=$(mktemp -d "$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S).XXXXXX")
    fi
    backup_file="$_backup/${dst#"$HOME"/}"
    mkdir -p -- "$(dirname "$backup_file")"
    mv -T -- "$dst" "$backup_file" || { echo "  error: backup failed for $dst" >&2; return 1; }
    echo "  backup: $dst -> $backup_file"
  fi
  ln -sfnT -- "$src" "$dst" || { echo "  error: link failed: $dst" >&2; return 1; }
  echo "  $dst"
}

echo "dotfiles: $_dotfiles"
echo ""

# --- root (~/.dotfiles -> repo, convenience shortcut) ---
root_link="$HOME/.dotfiles"
if [[ ! "$root_link" -ef "$_dotfiles" ]]; then
  if [[ -d "$root_link" && ! -L "$root_link" && "$_dotfiles" == "$(realpath -- "$root_link")/"* ]]; then
    echo "  error: $root_link contains this checkout" >&2
    exit 1
  fi
  link "$_dotfiles" "$root_link"
fi

# --- identity/shell ---
link "$_dotfiles/identity/shell/.zshenv"    "$HOME/.zshenv"
link "$_dotfiles/identity/shell/.zshrc"     "$HOME/.zshrc"
link "$_dotfiles/identity/shell/.paths"     "$HOME/.paths"
link "$_dotfiles/identity/shell/.aliases"   "$HOME/.aliases"
link "$_dotfiles/identity/shell/.functions" "$HOME/.functions"

# --- identity/git ---
link "$_dotfiles/identity/git/config"           "$HOME/.config/git/config"
link "$_dotfiles/identity/git/ignore"           "$HOME/.config/git/ignore"
link "$_dotfiles/identity/git/hooks/pre-commit" "$HOME/.config/git/hooks/pre-commit"

# --- identity/gpg ---
link "$_dotfiles/identity/gpg/gpg.conf"       "$HOME/.gnupg/gpg.conf"
link "$_dotfiles/identity/gpg/gpg-agent.conf" "$HOME/.gnupg/gpg-agent.conf"

# --- identity/ssh ---
link "$_dotfiles/identity/ssh/config" "$HOME/.ssh/config"

# --- identity/tmux ---
link "$_dotfiles/identity/tmux/tmux.conf" "$HOME/.tmux.conf"
link "$_dotfiles/identity/tmux/workspace" "$HOME/.local/bin/tmux-workspace"
link "$_dotfiles/identity/shell/git-status" "$HOME/.local/bin/git-status"

# --- theme ---
link "$_dotfiles/theme/alacritty" "$HOME/.local/bin/theme"
mkdir -p "$HOME/.cache/dotfiles"
touch "$HOME/.cache/dotfiles/alacritty-host.toml" "$HOME/.cache/dotfiles/tmux-host.conf"

# --- apps/alacritty ---
link "$_dotfiles/apps/alacritty/alacritty.toml" "$HOME/.config/alacritty/alacritty.toml"

# --- apps/ranger ---
link "$_dotfiles/apps/ranger/rc.conf" "$HOME/.config/ranger/rc.conf"

# --- apps/ripgrep ---
link "$_dotfiles/apps/ripgrep/config" "$HOME/.config/ripgrep/config"

# --- permissions ---
chmod 700 "$HOME/.gnupg" 2>/dev/null || true
chmod 700 "$HOME/.ssh" 2>/dev/null || true
chmod +x "$_dotfiles/identity/git/hooks/pre-commit"
chmod +x "$_dotfiles/identity/shell/git-status"
chmod +x "$_dotfiles/identity/tmux/workspace"
chmod +x "$_dotfiles/theme/build"
chmod +x "$_dotfiles/theme/alacritty"
chmod +x "$_dotfiles/uninstall.sh"

echo ""
echo "done. reload: exec zsh"
