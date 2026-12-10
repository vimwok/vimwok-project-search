# vimwok-project-search

Find files and text, browse recent files and apply reviewed replacements to buffers.

```lua
require("nvim_project_search").setup()
```

Requires vimwok-editor-core. The native backend provides `find()`, `recent()`, `grep()` and `replace()`. It lists replacement candidates in quickfix and asks before editing buffers. The Telescope backend uses ripgrep and can replace a reviewed subset. `apply(entries, search, replacement, cwd)` uses the same buffer-only engine.

<!-- package-keys -->
## Developer profile shortcuts

`<leader>` is Space.

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>ff` | n | Find files |
| `<leader>fg` | n | Search project text |
| `<leader>fG` | n | Search including ignored files |
| `<leader>fo` | n | Recent files |
| `<leader>fr` | n | Find and replace in project |
| `<leader>fR` | n | Find and replace including ignored files |
| `<leader>fw` | n | Replace current word in project |
| `<leader>xt` | n | Find TODO comments |
| `<leader>xT` | n | Find TODO / FIXME |
| `]t` | n | Next TODO |
| `[t` | n | Previous TODO |

#### Project replacement results

| Key | Mode | Action |
| --- | --- | --- |
| `<C-r>` | i | Project replacement: replace selected / collected result lines |
| `r` | n | Project replacement: replace selected / collected result lines |
<!-- /package-keys -->
