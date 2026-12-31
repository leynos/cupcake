# Agent instructions

`CLAUDE.md` describes the architecture and the policy engine. Read it first. This
file covers how to work in the repository.

## Following upstream

This repository follows `eqtylab/cupcake`. Prefer additions to edits of
upstream files, so that later merges from upstream stay clean.

## Gates

Run these before committing, one at a time:

- `make check-fmt`
- `make lint`
- `make test` (needs `opa` on `PATH`)
- `make markdownlint`, which also runs `make spelling`
- `make nixie`, when a Mermaid diagram changes

The `justfile` holds the development recipes, including the Python and
TypeScript binding tests.

`make lint` starts with `make yamllint` and `make actionlint`, which need
`yamllint`, `actionlint` and ShellCheck on `PATH`. The `Lint` workflow runs only
those two targets. Upstream's files with findings are ignored in
`.yamllint.yml` and `.github/actionlint.yaml` rather than edited.

## Documentation

Follow `docs/documentation-style-guide.md` and write British English with Oxford
spelling. `docs/contents.md` lists the documents this repository maintains.

The Markdown and spelling checks cover those documents only. Upstream's
documentation is left as upstream writes it. Add a new repository-maintained
document to `OWNED_MARKDOWN` in the
`Makefile`. The gates fail if a listed file is missing.
