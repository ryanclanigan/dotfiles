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

Run `./link-dotfiles.sh` to create symlinks without installing packages. It respects `ZDOTDIR` for `.zshrc`, uses `XDG_CONFIG_HOME` for i3 and Neovim, and puts `slep` in `~/.local/bin`. Shell, Vim, tmux, and X11 dotfiles live in your home directory. Existing files and links are kept. Move an existing config to a backup name to adopt its version from the repo. `settings.zip` is an IntelliJ settings archive for manual import.

Run `./install-lazyvim.sh` to link the repo's Neovim config and install the plugins immediately. It installs editor dependencies with Homebrew on macOS, or uses the tools on your Linux system. Pass `--skip-packages` to use tools already installed on macOS. Pass `--replace` to back up existing Neovim config, data, state, and cache before installing. The installer restores backups if setup fails. With the config linked, edits and LazyVim lockfile updates appear in this checkout.

Run `./bootstrap.sh --config-only` if you manage packages separately. Install Git, curl, zsh, Neovim 0.11.2 or newer with LuaJIT, fzf, ripgrep, fd, the Tree-sitter CLI (0.26.1 or newer), and a C compiler. Lazygit is optional. On x86-64 and ARM64 Linux, the full bootstrap can use upstream binaries when a compatible version of Neovim or Tree-sitter is unavailable.
