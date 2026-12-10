# Contributing

This file is the default contributing guide for kjiwa's public repositories
that do not define their own. See each repo's own `README.md` or
`CONTRIBUTING.md` if it has one; it names the checks that repo actually runs
and takes precedence over this one.

## General expectations

- For anything beyond a trivial fix, open an issue first to discuss the
  change before writing code.
- CI must pass on the pull request. Each repo's checks are its source of
  truth for what "passing" means; there is no account-wide test suite.
- Keep changes scoped to the repo and files the issue or PR is about.

## This repo specifically

Besides default community files, this repo holds code other repos run: the
reusable workflows in `.github/workflows`, the composite actions in
`actions`, the scripts they call in `scripts`, and the hook in
`.pre-commit-hooks.yaml`. A caller on `@main` picks up a change on merge; one
pinned to a commit SHA picks it up with its next version bump. Treat every
change to that code as security-relevant.
