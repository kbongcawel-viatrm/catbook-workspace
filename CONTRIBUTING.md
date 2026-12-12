# Contributing

All changes must be submitted through a pull request. Keep changes focused, run the local checks before pushing, and resolve every failed or pending required status check before merge.

## Development setup

Install the repository's pinned Node.js and pnpm toolchain, Python 3, and mdBook 0.5.4.

Install pre-commit using your preferred Python environment manager. For example:

```bash
python -m pip install --user pre-commit
pre-commit install
```

Run the same hooks used by CI before opening or updating a pull request:

```bash
pre-commit run --all-files
```

The hooks check whitespace, file endings, YAML/JSON/TOML syntax, merge-conflict markers, case collisions, private-key material, and line endings.

## Build and test

From the repository root:

```bash
pnpm install --frozen-lockfile
pnpm run build
./tools/mdbook build template
./tools/mdbook test template
```

If the bundled mdBook executable is not compatible with your platform, install mdBook 0.5.4 separately and use `mdbook` in place of `./tools/mdbook`.

## Pull request requirements

Every pull request must pass at least these three GitHub Actions checks:

1. **Scan for leaked secrets** — Gitleaks scans the repository history for exposed credentials and secrets.
2. **Scan dependencies and repository files** — Trivy scans for vulnerabilities, secrets, and misconfigurations.
3. **build** — runs the project build commands, including the Catppuccin CSS build, mdBook build, and Rust documentation tests.

The **Pre-commit** job is an additional code-quality gate. Contributors must also run `pre-commit run --all-files` locally before submitting or updating a pull request.

The repository's default-branch protection must mark the three checks above as required. A pull request must not be merged while any required check is failing, pending, or missing. Do not bypass security findings; fix the issue or document and review a narrowly scoped, justified exception.
