#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: ./install-lazyvim.sh [--replace] [--skip-packages]\n'
}

replace=false
skip_packages=false
for arg in "$@"; do
  case "$arg" in
    --replace) replace=true ;;
    --skip-packages) skip_packages=true ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

if [[ ${NVIM_APPNAME:-nvim} != nvim ]]; then
  printf '%s\n' 'Unset NVIM_APPNAME to install LazyVim as the default Neovim setup.' >&2
  exit 1
fi

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
export PATH="$HOME/.local/bin:$PATH"
config=${XDG_CONFIG_HOME:-"$HOME/.config"}/nvim
paths=("$config")
for path in \
  "${XDG_DATA_HOME:-$HOME/.local/share}/nvim" \
  "${XDG_STATE_HOME:-$HOME/.local/state}/nvim" \
  "${XDG_CACHE_HOME:-$HOME/.cache}/nvim"; do
  for previous in "${paths[@]}"; do
    [[ $path != "$previous" ]] || continue 2
  done
  paths+=("$path")
done

exists() {
  [[ -e $1 || -L $1 ]]
}

if ! $replace && exists "$config" && ! [[ -L $config && $config -ef "$repo_dir/.config/nvim" ]]; then
  printf 'Existing Neovim configuration at %s. Use --replace to back it up and install the repo configuration.\n' "$config" >&2
  exit 1
fi

if ! $skip_packages && [[ $(uname -s) == Darwin ]]; then
  if command -v brew >/dev/null; then brew=$(command -v brew)
  elif [[ -x /opt/homebrew/bin/brew ]]; then brew=/opt/homebrew/bin/brew
  elif [[ -x /usr/local/bin/brew ]]; then brew=/usr/local/bin/brew
  else printf 'Install Homebrew or run with --skip-packages.\n' >&2; exit 1
  fi
  eval "$("$brew" shellenv)"
  brew install neovim tree-sitter-cli ripgrep fd
  hash -r
fi

if ! nvim --headless -u NONE -i NONE \
  '+lua if not jit or vim.fn.has("nvim-0.11.2") == 0 then vim.cmd("cquit") end' +qa; then
  printf 'Install Neovim 0.11.2 or newer with LuaJIT, or run ./bootstrap.sh to install dependencies.\n' >&2
  exit 1
fi

mkdir -p -- "$(dirname -- "$config")"
stage=$(mktemp -d "${config}.install.XXXXXXXX")
suffix=${stage##*.}

finish() {
  local status=$? index path backup
  if (( status != 0 )); then
    for index in "${!paths[@]}"; do
      path=${paths[index]}
      backup="$path.pre-lazyvim-$suffix"
      if exists "$backup" || [[ -f "$stage/absent-$index" ]]; then
        if exists "$path"; then
          mv -- "$path" "$path.failed-lazyvim-$suffix" || continue
        fi
        if exists "$backup"; then
          mv -- "$backup" "$path" || printf 'Restore manually from %s\n' "$backup" >&2
        fi
      fi
    done
  fi
  rm -rf -- "$stage"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

for index in "${!paths[@]}"; do
  path=${paths[index]}
  if ! exists "$path"; then
    touch "$stage/absent-$index"
  elif $replace; then
    mv -- "$path" "$path.pre-lazyvim-$suffix"
  fi
done

"$repo_dir/link-dotfiles.sh" --nvim-only
[[ -L $config && $config -ef "$repo_dir/.config/nvim" ]]
nvim --headless -i NONE '+Lazy! install' \
  '+lua if vim.v.errmsg ~= "" or not package.loaded["lazy"] or not _G.LazyVim then vim.cmd("cquit") end' \
  '+lua for _, plugin in pairs(require("lazy.core.config").plugins) do if not plugin._.installed then vim.cmd("cquit") end end' +qa

printf 'LazyVim installed. Start it with nvim.\n'
for path in "${paths[@]}"; do
  backup="$path.pre-lazyvim-$suffix"
  if exists "$backup"; then
    printf 'Backup saved at %s\n' "$backup"
  fi
done
