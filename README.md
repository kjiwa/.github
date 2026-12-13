# .github

Default community health files and shared GitHub Actions workflows for
[kjiwa](https://github.com/kjiwa)'s public repositories.

## What this provides

- Default community profile files (`SECURITY.md`, `CONTRIBUTING.md`, issue and
  pull request templates) that any repo without its own copy inherits
  automatically. A repo's own `.github/ISSUE_TEMPLATE` still overrides this
  one's.
- `.github/workflows/privacy.yml`, a reusable (`workflow_call`) workflow that
  fails the run if the working tree holds a machine-local home directory path
  (`/Users/<name>/...`, `/home/<name>/...`, or a Windows `C:\Users\<name>\...`),
  a home-relative path (`~/` or `$HOME/`) that contains the repo owner's handle,
  or a `com.<owner>.` identifier, the same class of leak pentimento's own
  privacy tests guard against. On pull requests opened by the repo owner it
  also fails if any commit's author or committer email is not a GitHub noreply
  address. It also runs gitleaks over the full history (a pinned release,
  checked against its published sha256); a value that is not a secret is
  listed in the caller's `.gitleaksignore`. It also has an opt-in `denylist`
  job: the `denylist` input (boolean, default false) with the
  `PRIVACY_DENYLIST` secret (one fixed string per line) scans the tree and the
  full history for those strings. The job is skipped for Dependabot pull
  requests, whose runs get no repository secrets, and reports as
  `privacy / denylist` when the caller's job is named `privacy`.
- `.github/workflows/one-language.yml`, a reusable workflow that fails the run
  if a workflow or an action file (`action.yml`, `action.yaml`) holds a
  multi-line `run:` block, or a `.sh` file holds a multi-line `jq` or `awk`
  program. A caller opts in by calling it.
- `.github/workflows/dependabot-automerge.yml`, a reusable workflow that
  enables squash auto-merge on a Dependabot pull request when its update is a
  patch or minor bump, a git submodule bump, or a bump of a single dependency
  named by a repo URL under the caller's owner, such as this repository's
  pre-commit hook (a commit-to-commit bump counts as major or has no update
  type). The caller's required checks gate the merge; any other major bump is
  left for manual review.
- Composite actions `actions/privacy` and `actions/one-language`, the steps of
  the `privacy` and `one-language` jobs above (not `denylist`), for a caller
  that runs them as steps of its own job.
- `.pre-commit-hooks.yaml`, a `denylist` pre-push hook that runs the same
  tree and history scans as the `denylist` job, before a push.
- `scripts/`, the checks the composite actions, the `denylist` job and the
  hook run, as POSIX sh. The workflows check out this repository at the called
  commit to run them. They are tested by `scripts/tests`; a contributor runs
  `shellcheck -s sh -x scripts/*.sh`, `pytest scripts/tests` and
  `zizmor --offline .`
  (`pip install -r requirements-dev.txt` provides all three).

## Using a shared workflow from another repo

```yaml
jobs:
  privacy:
    uses: kjiwa/.github/.github/workflows/privacy.yml@<commit SHA> # main
    with:
      denylist: true
    secrets:
      PRIVACY_DENYLIST: ${{ secrets.PRIVACY_DENYLIST }}
  one-language:
    uses: kjiwa/.github/.github/workflows/one-language.yml@<commit SHA> # main
```

As steps of the caller's own job, after a full-history checkout:

```yaml
steps:
  - uses: actions/checkout@<commit SHA> # v7
    with:
      fetch-depth: 0
  - uses: kjiwa/.github/actions/one-language@<commit SHA> # main
  - uses: kjiwa/.github/actions/privacy@<commit SHA> # main
```

The auto-merge caller is a `pull_request` workflow. It merges with a GitHub App
token, so the merge triggers the caller's `push` workflows. The repo needs the
App installed, its private key in the `AUTOMERGE_PRIVATE_KEY` Dependabot
secret, and `allow_auto_merge` on (the secret and the setting are managed in
terraform-github).

```yaml
on: pull_request

permissions: {}

jobs:
  automerge:
    uses: kjiwa/.github/.github/workflows/dependabot-automerge.yml@<commit SHA> # main
    secrets:
      AUTOMERGE_PRIVATE_KEY: ${{ secrets.AUTOMERGE_PRIVATE_KEY }}
```

Callers pin a full commit SHA of `main` with a `# main` comment, like every
other action, and Dependabot's `github-actions` ecosystem raises the bump.

## Using the pre-push hook from another repo

Add the hook to `.pre-commit-config.yaml` (pre-commit 4.4.0 or later):

```yaml
default_install_hook_types: [pre-commit, pre-push]
repos:
  - repo: https://github.com/kjiwa/.github
    rev: <commit SHA> # main
    hooks:
      - id: denylist
```

Run `pre-commit install`, and set `PRIVACY_DENYLIST_FILE` to the path of a
list kept outside the repository: one fixed string per line, with blank and
`#` lines ignored. A push is refused when the variable is unset, the file is
unreadable, or a listed string is in the tracked files or the history. The
output is file and line locations and commit hashes, not the matched line.
