# T3 Code Neovim Setup

Custom Neovim themes, keybindings, and web frontend patch for T3 Code:

- `themes/neovim*.{json,png}` — Neovim themes (`neovim-catppuccin`, `neovim-gruvbox`, `neovim-kanagawa`, `neovim-mifwar`, `neovim-rosepine`, `neovim`) with single statusline, `VIM OFF` styling, and active right-pane border.
- `keybindings.json` — T3 Code keybindings.
- `frontend.patch` — Older Vim-only diff, used by `sync-frontend.sh`.
- `custom-frontend.patch` — The full custom web frontend as one diff against `v0.1.18-nightly.20261226.6805`. It includes [Sidebar Profiles](https://github.com/1bye/t3code/tree/profiles) and everything below.

  Vim:
  - Modal Vim composer (`jk` / `Esc` to normal mode, `v`/`V`, `<Space>ya`/`<Space>yy` with yank highlight flash, `<Space>d` black-hole delete, `<Space>w"`/`'`/`(`/etc. wrap selection, visual `J`/`K` line move, clickable statusline Vim toggle).
  - Pane navigation (`Ctrl+h/j/k/l`, `Ctrl+w` + `h/j/k/l/w/W`, `Esc` back to composer).
  - Sidebar Vim navigation (`j`/`k`/`h`/`l`/`g`/`G`).
  - Outside text fields: `f` click hints, `J`/`K` next / previous thread, `j`/`k`/`d`/`u`/`gg`/`G` chat scroll, `i` focus the composer. `f`, `J` and `K` also work in Normal mode.

  Sidebar profiles:
  - Distance-scaled horizontal `translateX` animation for Sidebar Profiles.
  - Icon picker for Sidebar Profiles.

  Sidebar status tools:
  - Toggle between project folders and status groups with `Cmd+Opt+G` (Needs you, Failed, Working, Waiting, Done, Idle).
  - Sort menu: recent activity, newest first, oldest first.
  - Toggle between detailed rows and quiet rows with `Cmd+Opt+R`: one line with the project icon, title, and time or status icon.
  - Each profile remembers its own view, sort, row style and collapsed groups.
  - `]a` / `[a` opens the next / previous thread that needs you, failed, or finished unread.
  - Thread counts in the statusline; clicking one opens the next thread in that status.

  Quickfix list of finished threads that ended on a question:
  - Open with `<Space>q` in Normal mode or the checklist icon in the statusline.
  - `<Space>` then `g`/`s`/`r`/`m`/`l`/`t` sends a canned reply, `i` types one, `u` takes it back within 4 seconds, `Enter` opens the thread.
  - Closing the list sends any replies still waiting.
- `sync-frontend.sh` — One-command sync for the Neovim custom frontend on another machine.
- `sync-profiles-frontend.sh` — Builds/rebuilds the combined [Sidebar Profiles](https://github.com/1bye/t3code/tree/profiles) + Neovim custom web frontend into `~/T3CodeFrontends/t3code-profiles/apps/web/dist` for the installed T3 Code version.

## Sync on another machine

```bash
bash ~/code/dotfiles/t3code/sync-frontend.sh
```

Then reload T3 Code (`Cmd+R`) or restart the desktop app.

## Rebuild Sidebar Profiles frontend

```bash
bash ~/code/dotfiles/t3code/sync-profiles-frontend.sh 0.1.18-nightly.20261226.6805
```

The patch is made for that version. Without an argument the script targets the installed T3 Code version, which may need a rebase first.

The script stops if the folder has uncommitted changes. To build in another folder, set `T3_PROFILES_REPO=<folder>`.

Then open **T3 Code → View → Use Custom Frontend…**, select `~/T3CodeFrontends/t3code-profiles/apps/web/dist`, and click **Trust and Use**.
