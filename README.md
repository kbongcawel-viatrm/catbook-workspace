[![Build and deploy Catbook](https://github.com/kbongcawel-viatrm/catbook-workspace/actions/workflows/catbook-deploy.yml/badge.svg)](https://github.com/kbongcawel-viatrm/catbook-workspace/actions/workflows/catbook-deploy.yml)
[![GitHub repository](https://img.shields.io/badge/GitHub-Repository-181717?logo=github&logoColor=white)](https://github.com/kbongcawel-viatrm/catbook-workspace)
[![GitHub Pages](https://img.shields.io/badge/GitHub%20Pages-Live-222222?logo=githubpages&logoColor=white)](https://kbongcawel-viatrm.github.io/catbook-workspace/)


<h1 align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/logos/exports/1544x1544_circle.png" width="96" alt="Catppuccin logo" /><br />
  Catbook Workspace
</h1>

<p align="center">
  <strong>One reusable mdBook workspace for publishing repository docs with Catppuccin.</strong>
</p>

<p align="center">
  <a href="https://github.com/rust-lang/mdBook"><img src="https://img.shields.io/badge/mdBook-0.5.4-cba6f7?style=for-the-badge&labelColor=1e1e2e" alt="mdBook 0.5.4" /></a>
  <a href="https://github.com/catppuccin/mdBook"><img src="https://img.shields.io/badge/theme-Catppuccin-f5c2e7?style=for-the-badge&labelColor=1e1e2e" alt="Catppuccin theme" /></a>
  <a href="https://www.cloudflare.com/developer-platform/products/pages/"><img src="https://img.shields.io/badge/deploy-Cloudflare%20Pages-89b4fa?style=for-the-badge&labelColor=1e1e2e" alt="Cloudflare Pages ready" /></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/mdBook/main/assets/mocha.webp" alt="Catppuccin Mocha theme preview" width="100%" />
</p>

Catbook Workspace adapts the structure and workflow of [Catppuccin for mdBook](https://github.com/catppuccin/mdBook) for building consistent static documentation from multiple GitHub repositories. This README uses a **Mocha-inspired** dark palette; the book template defaults to Latte with Mocha as its preferred dark theme.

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

## GitHub Pages and CI

`index.html` is a lightweight Catppuccin Mocha landing page for GitHub Pages. The `Build and deploy Catbook` GitHub Actions workflow installs the precompiled mdBook v0.5.4 Linux binary, builds the Catppuccin CSS and template, runs `mdbook test template`, and assembles the Pages artifact with the book under `/template/`. It deploys on pushes to `main` and manual runs; pull requests build and test without deploying. Rust is installed in CI because `mdbook test` invokes `rustdoc` for Rust code blocks.

In repository settings, choose **Settings → Pages → Build and deployment → Source → GitHub Actions**.
