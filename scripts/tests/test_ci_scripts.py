import os
import subprocess
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[1]
PATH_SCRIPTS = ("ci-home-paths.sh", "ci-owner-paths.sh")
OWNER = "acme-invented"
NOREPLY = "1+dev@users.noreply.github.com"
# Assembled so this file passes ci-home-paths.sh in its own repository.
HOME_PATH = "/" + "home/zyxwv"


def git(root, *args, env=None):
    return subprocess.run(
        ["git", "-C", str(root), "-c", "commit.gpgsign=false", *args],
        check=True,
        capture_output=True,
        text=True,
        env=env,
    ).stdout.strip()


def make_repo(root, files, email=NOREPLY):
    subprocess.run(["git", "init", "-q", str(root)], check=True)
    for name, text in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    git(root, "add", "-A")
    commit(root, email)


def commit(root, email):
    git(
        root,
        "-c", "user.name=Dev",
        "-c", f"user.email={email}",
        "commit", "-q", "--allow-empty", "-m", "change",
    )


def run(script, cwd, **env):
    return subprocess.run(
        ["sh", str(SCRIPTS / script)],
        cwd=cwd,
        capture_output=True,
        text=True,
        env={**os.environ, "OWNER": OWNER, **env},
    )


def test_path_scripts_outside_a_repository_fail(tmp_path):
    for script in PATH_SCRIPTS:
        assert run(script, tmp_path).returncode != 0, script


def test_commit_emails_with_unknown_base_fails(tmp_path):
    make_repo(tmp_path, {"a.txt": "x\n"})
    head = git(tmp_path, "rev-parse", "HEAD")
    result = run("ci-commit-emails.sh", tmp_path, BASE_SHA="0" * 40, HEAD_SHA=head)
    assert result.returncode != 0


def test_commit_emails_outside_a_repository_fails(tmp_path):
    result = run("ci-commit-emails.sh", tmp_path, BASE_SHA="a" * 40, HEAD_SHA="b" * 40)
    assert result.returncode != 0


def test_clean_repository_passes_path_scripts(tmp_path):
    make_repo(tmp_path, {"a.txt": "nothing here\n", "b.txt": "/home/runner\n"})
    for script in PATH_SCRIPTS:
        result = run(script, tmp_path)
        assert result.returncode == 0, script
        assert result.stdout == ""


def test_home_path_fails_with_annotation(tmp_path):
    make_repo(tmp_path, {"a.txt": f"see {HOME_PATH}/notes\n"})
    result = run("ci-home-paths.sh", tmp_path)
    assert result.returncode == 1
    assert result.stdout == f"::error::machine-local path found: a.txt:1:{HOME_PATH}\n"


def test_owner_path_fails_with_annotation(tmp_path):
    make_repo(tmp_path, {"a.txt": f"cd ~/src/{OWNER}\n"})
    result = run("ci-owner-paths.sh", tmp_path)
    assert result.returncode == 1
    assert result.stdout.startswith(
        "::error::owner-specific path or identifier found: a.txt:1:"
    )


def test_noreply_commits_pass(tmp_path):
    make_repo(tmp_path, {"a.txt": "x\n"})
    base = git(tmp_path, "rev-parse", "HEAD")
    commit(tmp_path, NOREPLY)
    head = git(tmp_path, "rev-parse", "HEAD")
    result = run("ci-commit-emails.sh", tmp_path, BASE_SHA=base, HEAD_SHA=head)
    assert result.returncode == 0
    assert result.stdout == ""


def test_non_noreply_commit_fails_with_annotation(tmp_path):
    make_repo(tmp_path, {"a.txt": "x\n"})
    base = git(tmp_path, "rev-parse", "HEAD")
    commit(tmp_path, "dev@example.invalid")
    head = git(tmp_path, "rev-parse", "HEAD")
    result = run("ci-commit-emails.sh", tmp_path, BASE_SHA=base, HEAD_SHA=head)
    assert result.returncode == 1
    assert result.stdout.startswith("::error::commit uses a non-noreply email: ")
    assert "dev@example.invalid" in result.stdout


TERM = "zyxwv-invented-term"


def run_denylist(cwd, secret):
    return run("ci-denylist.sh", cwd, PRIVACY_DENYLIST=secret)


def test_denylist_with_empty_secret_fails_with_message(tmp_path):
    make_repo(tmp_path, {"a.txt": "x\n"})
    result = run_denylist(tmp_path, "")
    assert result.returncode == 1
    assert result.stderr == "PRIVACY_DENYLIST secret is empty\n"


def test_denylist_clean_repository_passes(tmp_path):
    make_repo(tmp_path, {"a.txt": "nothing here\n"})
    result = run_denylist(tmp_path, TERM)
    assert (result.returncode, result.stdout, result.stderr) == (0, "", "")


def test_denylist_tree_hit_fails_without_printing_the_term(tmp_path):
    make_repo(tmp_path, {"a.txt": f"see {TERM}\n"})
    result = run_denylist(tmp_path, TERM)
    assert result.returncode == 1
    assert result.stdout.startswith("a.txt:1\n")
    assert TERM not in result.stdout + result.stderr


def test_denylist_history_only_hit_fails(tmp_path):
    make_repo(tmp_path, {"a.txt": f"see {TERM}\n"})
    git(tmp_path, "rm", "-q", "a.txt")
    commit(tmp_path, NOREPLY)
    removed = git(tmp_path, "rev-parse", "HEAD")
    added = git(tmp_path, "rev-parse", "HEAD~1")
    result = run_denylist(tmp_path, TERM)
    assert result.returncode == 1
    assert result.stdout.split() == [removed, added]


def test_denylist_reports_both_scans(tmp_path):
    make_repo(tmp_path, {"a.txt": f"see {TERM}\n"})
    result = run_denylist(tmp_path, TERM)
    assert result.stdout.split() == ["a.txt:1", git(tmp_path, "rev-parse", "HEAD")]


def test_denylist_outside_a_repository_is_an_error(tmp_path):
    result = run_denylist(tmp_path, TERM)
    assert result.returncode == 2
