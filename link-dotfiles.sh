#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}

link_config() {
  local source="$repo_dir/$1" target=$2
  if [[ -L $target && $target -ef $source ]]; then
    printf 'Already linked %s\n' "$target"
  elif [[ -e $target || -L $target ]]; then
    printf 'Keeping existing %s\n' "$target"
  else
    mkdir -p -- "$(dirname -- "$target")"
    ln -s -- "$source" "$target"
    printf 'Linked %s\n' "$target"
  fi
}

case "${1:-}" in
  "") ;;
  --nvim-only) link_config .config/nvim "$config_dir/nvim"; exit 0 ;;
  -h|--help) printf 'Usage: ./link-dotfiles.sh [--nvim-only]\n'; exit 0 ;;
  *) printf 'Usage: ./link-dotfiles.sh [--nvim-only]\n' >&2; exit 2 ;;
esac

link_config .zshrc "${ZDOTDIR:-$HOME}/.zshrc"
for file in .sh_aliases .p10k.zsh .fzf.zsh .vimrc .tmux.conf .Xmodmap .i3blocks.conf .xbindkeysrc; do
  link_config "$file" "$HOME/$file"
done
link_config .config/i3 "$config_dir/i3"
link_config .config/nvim "$config_dir/nvim"
link_config slep "$HOME/.local/bin/slep"
