# catbook-workspace

Reusable mdBook workspace for publishing Markdown from multiple GitHub repositories as static pages with the Catppuccin theme. The theme source and example structure are adapted from [catppuccin/mdBook](https://github.com/catppuccin/mdBook).

## Prerequisites

- Node.js and npm (for `npx`)
- pnpm 10.28.0, pinned by this repository's `package.json` (or use the `npx` commands below)
- The bundled `tools/mdbook` executable is Linux x86_64. On other platforms, install mdBook separately and replace `./tools/mdbook` with `mdbook` in the commands.

## Build and preview the template

From the repository root:

```bash
npx --yes pnpm@10.28.0 install
npx --yes pnpm@10.28.0 run build
./tools/mdbook build template
./tools/mdbook serve template --hostname 127.0.0.1 --port 3000
```

Open `http://127.0.0.1:3000`. Stop the preview with Ctrl+C.

The template's `book.toml` sets Latte as the default light theme and Mocha as the preferred dark theme. `template/theme/catppuccin.css` links to the generated `dist/catppuccin.css`; build the stylesheet before running mdBook.

## Reuse for another repository

Use `template/` as the starter book structure. Replace its sample chapters and edit `template/src/SUMMARY.md` to list each chapter. Update the book title, author, repository/edit links, and any deployment hostname in `template/book.toml`. Keep `additional-css`, `default-theme`, and `preferred-dark-theme` under `[output.html]`, and retain `template/theme/index.hbs` to expose Latte, Frappé, Macchiato, and Mocha in the theme picker.

Build a selected book with `./tools/mdbook build <book-directory>`. mdBook writes the static site to that book's `book/` subdirectory. Publish the generated directory using the chosen static host; deployment is not part of the local build.

## Theme development

The Catppuccin CSS is generated from `src/catppuccin.scss` by the `build` script in `package.json`. Dependencies are pinned in `pnpm-lock.yaml`; generated `dist/` and installed `node_modules/` are ignored by Git.
