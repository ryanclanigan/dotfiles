# Dotfiles

## Set up a new machine

On macOS, install [Homebrew](https://brew.sh/) first. On Debian, Ubuntu, Fedora, or Arch Linux, the bootstrap uses the distribution's package manager. Run it as your user. It uses `sudo` for Linux system packages when needed.

```sh
git clone https://github.com/ryanclanigan/dotfiles.git ~/personal/dotfiles
cd ~/personal/dotfiles
./bootstrap.sh
exec zsh -l
```

Open `nvim` to install the LazyVim plugins on first launch. The starter includes Yanky, Dial, Inc Rename, and Clojure support. Clojure projects still need their own runtime and tools. Use `:LazyHealth` to check the installation. A [Nerd Font](https://www.nerdfonts.com/) is optional for icons in the terminal.

Zsh loads the existing Oh My Zsh plugins through Antigen and includes Powerlevel10k, syntax highlighting, Tab completion, and fzf key bindings. Antigen downloads its plugins on the first zsh launch. To make zsh your login shell, use `chsh -s "$(command -v zsh)"` with a zsh binary listed in `/etc/shells`.

## Existing machines

The bootstrap symlinks the shell files to this checkout and copies the LazyVim starter into `${XDG_CONFIG_HOME:-$HOME/.config}/nvim`. It keeps existing files and symlinks, including custom prompts and Neovim configurations. To adopt a repo config where one already exists, move the current file or directory to a backup name and rerun. The copied Neovim config can evolve independently on each machine.

Run `./bootstrap.sh --config-only` if you manage packages separately. Install Git, curl, zsh, Neovim 0.11.2 or newer with LuaJIT, fzf, ripgrep, fd, the Tree-sitter CLI (0.26.1 or newer), and a C compiler. Lazygit is optional. On x86-64 and ARM64 Linux, the full bootstrap can use upstream binaries when a compatible version of Neovim or Tree-sitter is unavailable.
