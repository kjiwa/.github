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
  patch or minor bump. The caller's required checks gate the merge; a major
  bump is left for manual review.
- `scripts/`, the checks the reusable workflows run, as POSIX sh. The
  workflows check out this repository at the called commit to run them. They
  are tested by `scripts/tests`; a contributor runs `shellcheck -s sh -x
  scripts/*.sh` and `pytest scripts/tests` (`pip install -r
  requirements-dev.txt` provides both).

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

The auto-merge caller is a `pull_request` workflow whose job needs
`contents: write` and `pull-requests: write`, and the repo needs
`allow_auto_merge` on (managed in terraform-github).

Callers pin a full commit SHA of `main` with a `# main` comment, like every
other action, and Dependabot's `github-actions` ecosystem raises the bump.
