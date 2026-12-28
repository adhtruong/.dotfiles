# .dotfiles

Repository for managing development environment configuration.

## Apps

Configuration included:

- Brew applications
- VSCode setup - emulating nvim motions
- Terminal/tmux/shell setup

## Setup

Requires [Homebrew](https://brew.sh).

```bash
brew install mise
mise trust
mise run setup
```

Setup asks for your git name and email. Then:

- Set `OBSIDIAN_VAULT` in `~/.zshrc.local`, open a new shell and run
  `mise run apply` to copy the Obsidian settings into the vault.
- In tmux, press prefix + `I` to install the plugins.
- With Rex running, run `mise run rex-settings` to set its theme and settings.

## Everyday commands

- `mise run apply`: re-apply everything except Homebrew packages, e.g. after a pull
- `mise run check`: check for drift
- `mise run import`: copy edits made in the Obsidian vault back into the repo
- `mise tasks`: list the rest

## Local Configuration

Created by setup, outside the repo:

- `~/.zshrc.local`: machine-specific shell settings
- `~/.gitconfig_local`: git name and email
