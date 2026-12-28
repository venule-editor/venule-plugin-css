# venule-css

CSS, SCSS and Less for [Venule](https://github.com/venule-editor/venule).

```sh
ven plugin add venule-editor/venule-plugin-css
```

It needs a Venule with [this change](https://github.com/venule-editor/venule/pull/26).

It brings colours, a language server for completion, problems and documentation, and these commands:

| Keys | What they do |
| --- | --- |
| `Space a h` | write the colour here another way: `#89b4fa` as `rgb()`, `hsl()` or `oklch()`, and back. Also in Vue and HTML files |
| `Space a k` | check the project with Stylelint, if it is in `node_modules`. `]d` goes to the next problem, `Space d` lists them |
| `Space a j` | find where the class here is used, in templates and components |
| `Space a f` | format, with [Prettier](https://prettier.io) or Biome if the project has it, otherwise through the server |

`media`, `dark`, `calm`, `keyf`, `center`, `cols` and `cut` and then `Tab` are snippets.

## Language server

```sh
npm install -g vscode-langservers-extracted
```

These are the servers of VS Code. `Space l g` shows what the server says if it does not start. The package `@zed-industries/vscode-langservers-extracted` does not work for CSS at the moment, as its server is missing there.

Unknown rules such as Tailwind's `@apply` are not marked as problems.

## Settings

```toml
[plugins.venule-css]
server = "off"          # without the language server
```

Shortcuts can be changed too, see [Plugins](https://github.com/venule-editor/venule/blob/main/docs/plugins.md#your-settings).

## Work on it

```sh
ven plugin add ~/code/venule-plugin-css     # links your folder
ven plugin test ~/code/venule-plugin-css    # runs the tests
```
