#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: ./bootstrap.sh [--config-only]"
  echo "Install zsh and LazyVim dependencies, then set up the dotfiles."
  echo "--config-only skips package installation and uses the tools on PATH."
}

config_only=false
case "${1:-}" in
  "") ;;
  --config-only) config_only=true ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac
if (( $# > 1 )); then usage >&2; exit 2; fi

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}
data_dir=${XDG_DATA_HOME:-"$HOME/.local/share"}
local_bin=$HOME/.local/bin
export PATH="$local_bin:$PATH"

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

exists() {
  [[ -e $1 || -L $1 ]]
}

as_root() {
  if (( EUID == 0 )); then "$@"; else sudo "$@"; fi
}

download() {
  curl --fail --silent --show-error --location --retry 2 --output "$2" "$1"
}

usable_nvim() {
  "$1" --headless -u NONE -i NONE -l /dev/stdin <<'LUA' >/dev/null 2>&1
if not jit or vim.fn.has("nvim-0.11.2") == 0 then
  vim.cmd("cquit")
end
LUA
}

usable_tree_sitter() {
  local version
  version=$("$1" --version 2>/dev/null) || return 1
  [[ $version =~ ^tree-sitter\ ([0-9]+)\.([0-9]+)\.([0-9]+) ]] || return 1
  (( BASH_REMATCH[1] > 0 || BASH_REMATCH[2] > 26 ||
     (BASH_REMATCH[2] == 26 && BASH_REMATCH[3] >= 1) ))
}

install_linux_nvim() {
  local archive
  case "$(uname -m)" in
    x86_64) archive=nvim-linux-x86_64 ;;
    aarch64|arm64) archive=nvim-linux-arm64 ;;
    *) die "Install Neovim 0.11.2 or newer with LuaJIT for this architecture, then rerun." ;;
  esac

  local install_dir="$data_dir/dotfiles/$archive"
  if [[ ! -x $install_dir/bin/nvim ]]; then
    exists "$install_dir" && die "Repair the Neovim installation in $install_dir, then rerun."
    download "https://github.com/neovim/neovim/releases/latest/download/$archive.tar.gz" "$scratch/nvim.tar.gz"
    tar -xzf "$scratch/nvim.tar.gz" -C "$scratch"
    usable_nvim "$scratch/$archive/bin/nvim" || die "The downloaded Neovim does not run on this system."
    mkdir -p -- "$data_dir/dotfiles"
    mv -- "$scratch/$archive" "$install_dir"
  fi
  ln -s -- "$install_dir/bin/nvim" "$local_bin/nvim"
}

install_linux_tree_sitter() {
  local arch
  case "$(uname -m)" in
    x86_64) arch=x64 ;;
    aarch64|arm64) arch=arm64 ;;
    *) die "Install the tree-sitter CLI for this architecture, then rerun." ;;
  esac
  download "https://github.com/tree-sitter/tree-sitter/releases/download/v0.27.2/tree-sitter-cli-linux-$arch.zip" "$scratch/tree-sitter.zip"
  unzip -p "$scratch/tree-sitter.zip" tree-sitter > "$scratch/tree-sitter"
  chmod +x "$scratch/tree-sitter"
  usable_tree_sitter "$scratch/tree-sitter" || die "The downloaded tree-sitter CLI does not run on this system."
  cp -- "$scratch/tree-sitter" "$local_bin/tree-sitter"
}

install_packages() {
  case "$os" in
    Darwin)
      local brew
      if command -v brew >/dev/null; then brew=$(command -v brew)
      elif [[ -x /opt/homebrew/bin/brew ]]; then brew=/opt/homebrew/bin/brew
      elif [[ -x /usr/local/bin/brew ]]; then brew=/usr/local/bin/brew
      else die "Install Homebrew from https://brew.sh, then rerun."
      fi
      eval "$("$brew" shellenv)"
      brew install git zsh neovim fzf ripgrep fd lazygit tree-sitter-cli
      ;;
    Linux)
      if command -v apt-get >/dev/null; then
        as_root apt-get update
        as_root apt-get install git zsh curl ca-certificates fzf ripgrep fd-find build-essential unzip
      elif command -v dnf >/dev/null; then
        as_root dnf install git zsh curl ca-certificates neovim fzf ripgrep fd-find gcc make tree-sitter-cli unzip
      elif command -v pacman >/dev/null; then
        as_root pacman -S --needed git zsh curl ca-certificates neovim fzf ripgrep fd lazygit base-devel tree-sitter-cli unzip
      else
        die "Install the dependencies listed in README.md, then rerun with --config-only."
      fi
      if ! command -v fd >/dev/null && command -v fdfind >/dev/null && ! exists "$local_bin/fd"; then
        ln -s -- "$(command -v fdfind)" "$local_bin/fd"
      fi
      if ! usable_nvim nvim; then
        exists "$local_bin/nvim" && die "Replace the older $local_bin/nvim with Neovim 0.11.2 or newer, then rerun."
        install_linux_nvim
      fi
      if ! usable_tree_sitter tree-sitter; then
        exists "$local_bin/tree-sitter" && die "Replace $local_bin/tree-sitter with version 0.26.1 or newer, then rerun."
        install_linux_tree_sitter
      fi
      hash -r
      ;;
    *) die "Install the dependencies listed in README.md, then rerun with --config-only." ;;
  esac
}

link_config() {
  local source=$1 target=$2
  if [[ -L $target && $target -ef $source ]]; then
    printf 'Already linked %s\n' "$target"
  elif exists "$target"; then
    printf 'Keeping existing %s\n' "$target"
  else
    ln -s -- "$source" "$target"
    printf 'Linked %s\n' "$target"
  fi
}

os=$(uname -s)
mkdir -p -- "$config_dir" "$local_bin"
scratch=$(mktemp -d "$config_dir/.dotfiles.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT

if ! $config_only; then install_packages; fi
for tool in git zsh; do
  command -v "$tool" >/dev/null || die "Install $tool and rerun."
done
usable_nvim nvim || die "Install Neovim 0.11.2 or newer with LuaJIT on PATH, then rerun."

if ! exists "$config_dir/antigen.zsh"; then
  command -v curl >/dev/null || die "Install curl and rerun."
  download "https://raw.githubusercontent.com/zsh-users/antigen/v2.2.3/bin/antigen.zsh" "$scratch/antigen.zsh"
  [[ -s $scratch/antigen.zsh ]] || die "The Antigen download was empty."
  zsh -n "$scratch/antigen.zsh"
  ln -- "$scratch/antigen.zsh" "$config_dir/antigen.zsh"
  printf 'Installed %s\n' "$config_dir/antigen.zsh"
fi

mkdir -p -- "${ZDOTDIR:-$HOME}"
link_config "$repo_dir/.zshrc" "${ZDOTDIR:-$HOME}/.zshrc"
link_config "$repo_dir/.sh_aliases" "$HOME/.sh_aliases"
link_config "$repo_dir/.p10k.zsh" "$HOME/.p10k.zsh"

if exists "$config_dir/nvim"; then
  printf 'Keeping existing %s\n' "$config_dir/nvim"
else
  cp -R -- "$repo_dir/.config/nvim" "$scratch/nvim"
  mv -- "$scratch/nvim" "$config_dir/nvim"
  printf 'Installed LazyVim config in %s\n' "$config_dir/nvim"
fi

printf '\nRun zsh -l to start zsh, then nvim. Plugins install on first launch.\n'
