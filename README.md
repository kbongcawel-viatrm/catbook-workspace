<h3 align="center">
  Chatbook Workspace
</h3>
<a href=#banner>
<p align="center">
  <img width="15%" src="./assets/tech/official-catbook-ws-logo-colored-no-bg.png" alt="catbooks-workspace" />
</p>

<h1></h1>
<a href="#banner" >
  
[![Build and deploy Catbook](https://github.com/kbongcawel-viatrm/catbook-workspace/actions/workflows/catbook-deploy.yml/badge.svg)](https://github.com/kbongcawel-viatrm/catbook-workspace/actions/workflows/catbook-deploy.yml)
[![GitHub repository](https://img.shields.io/badge/GitHub-Repository-181717?logo=github&logoColor=white)](https://github.com/kbongcawel-viatrm/catbook-workspace)
[![GitHub Pages](https://img.shields.io/badge/GitHub%20Pages-Live-222222?logo=githubpages&logoColor=white)](https://kbongcawel-viatrm.github.io/catbook-workspace/)

</a>

<a href="#banner" >
<img width="100%" alt="catbook-workspace" src="./assets/tech/banner.png" />
</a>

<a href="#banner" >
  
![mdBook](https://img.shields.io/badge/mdBook-0.5.4-cba6f7?logo=rust&logoColor=white) ![Rust](https://img.shields.io/badge/Rust-CI%20Testing-DEA584?logo=rust&logoColor=white) ![Node.js](https://img.shields.io/badge/Node.js-Runtime-5FA04E?logo=nodedotjs&logoColor=white) ![pnpm](https://img.shields.io/badge/pnpm-10.28.0-F69220?logo=pnpm&logoColor=white) ![scss](https://img.shields.io/badge/scss-%20Compiler-CC6699?logo=sass&logoColor=white) ![Catppuccin](https://img.shields.io/badge/theme-Catppuccin-f5c2e7) ![GitHub Actions](https://img.shields.io/badge/CI%2FCD-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)
  
</a>

<a href="#logo" >
<h1>
   A Reusable static webpage template \ (´∀`) / 
</h1>
</a>

<a href="#banner" >
<p align="left">
  <a href="https://github.com/rust-lang/mdBook"><img src="https://img.shields.io/badge/mdBook-0.5.4-cba6f7?style=for-the-badge&labelColor=1e1e2e" alt="mdBook 0.5.4" /></a>
  <a href="https://github.com/catppuccin/mdBook"><img src="https://img.shields.io/badge/theme-Catppuccin-f5c2e7?style=for-the-badge&labelColor=1e1e2e" alt="Catppuccin theme" /></a>
  <a href="https://www.cloudflare.com/developer-platform/products/pages/"><img src="https://img.shields.io/badge/deploy-Cloudflare%20Pages-89b4fa?style=for-the-badge&labelColor=1e1e2e" alt="Cloudflare Pages ready" /></a>
</p>
</a>

<a href="#banner" >
  
> [!IMPORTANT]
>
> <i>Reusable workspace for creating and publishing Github pages and static weboage content using <b>mdBook</b> and <b>Catppuccin</b></i>
>
> <p align="center">
>  <img src="https://raw.githubusercontent.com/catppuccin/mdBook/main/assets/mocha.webp" alt="Catppuccin Mocha theme preview" width="100%" />
> </p>
>
> Catbook Workspace adapts the structure and workflow of [Catppuccin for mdBook](https://github.com/catppuccin/mdBook) for building consistent static documentation from multiple GitHub repositories. This README uses a **Mocha-inspired** dark palette; the book template defaults to Latte with Mocha as its preferred dark theme.

<a href=#author>
<h1> 
  Author's message
</h1>  
</a>

<a href=#tags>

![tinker](https://img.shields.io/badge/tinker-fcb103)
![author](https://img.shields.io/badge/role-author-267326)
![developer](https://img.shields.io/badge/works_as-developer-ffffff)

</a>

<a href=#none >
  
> [!TIP]
>
>  <a href="#author"><img width="99" height="99" alt="tinker" src="https://github.com/kbongcawel-viatrm/shadow-fiend/blob/main/dev.png" /></a>
>  
> *"We have acquired a new skill! Let's maximize the usage of this repository and use it as template for creating web pages. This also will standardize the web sites codes and technology stack."  - Tinker*

<br>


# Prerequisites

> [!CAUTION]
>
> - Node.js and npm (for `npx`)
> - pnpm 10.28.0, pinned by this repository's `package.json` (or use the `npx` commands below)
> - The bundled `tools/mdbook` executable is Linux x86_64. On other platforms, install mdBook separately and replace `./tools/mdbook` with `mdbook` in the commands.

# Build and preview the template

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

# CSS Theme development

The Catppuccin CSS is generated from `src/catppuccin.scss` by the `build` script in `package.json`. Dependencies are pinned in `pnpm-lock.yaml`; generated `dist/` and installed `node_modules/` are ignored by Git.

# GitHub CICD and automation (wip)

`index.html` is a lightweight Catppuccin Mocha landing page for GitHub Pages. The `Build and deploy Catbook` GitHub Actions workflow installs the precompiled mdBook v0.5.4 Linux binary, builds the Catppuccin CSS and template, runs `mdbook test template`, and assembles the Pages artifact with the book under `/template/`. It deploys on pushes to `main` and manual runs; pull requests build and test without deploying. Rust is installed in CI because `mdbook test` invokes `rustdoc` for Rust code blocks.

In repository settings, choose **Settings → Pages → Build and deployment → Source → GitHub Actions**.
</a>
