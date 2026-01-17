# Nvim-GPG

This is a neovim configuration for reading and writing gpg-encrypted files.

It is intended to be stored outside of your normal neovim cofig, such as `$XDG_CONFIG_HOME/nvim-gpg` (where `$XDG_CONFIG_HOME` is usually `$HOME/.config`).

With this setup, you can use this configuration with `$NVIM_APPNAME=nvim-gpg nvim` (useful to alias in your shell).

## WARNINGS

Since neovim does not provide a good way to capture interactive-program output, proper functionality of this config relies on a non-tty pinentry setup such as `pinentry-mac` or `pinentry-gtk`. There is also `pinentry-tmux` to stay in the terminal.
