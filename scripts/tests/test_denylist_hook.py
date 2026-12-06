import os
import subprocess
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parents[1] / "denylist-hook.sh"
TERM = "zyxwv-invented-term"


def env(**extra):
    base = {k: v for k, v in os.environ.items() if k != "PRIVACY_DENYLIST_FILE"}
    return {
        **base,
        "GIT_CONFIG_GLOBAL": os.devnull,
        "GIT_CONFIG_NOSYSTEM": "1",
        **extra,
    }


def git(root, *args):
    ident = ("-c", "user.name=t", "-c", "user.email=t@example.com")
    done = subprocess.run(
        ["git", *ident, *args],
        cwd=root,
        env=env(),
        check=True,
        capture_output=True,
        text=True,
    )
    return done.stdout.strip()


def commit(root, text):
    (root / "a.txt").write_text(text)
    git(root, "add", "a.txt")
    git(root, "commit", "-q", "--allow-empty", "-m", "change")
    return git(root, "rev-parse", "HEAD")


@pytest.fixture
def repo(tmp_path):
    root = tmp_path / "repo"
    root.mkdir()
    git(root, "init", "-q", "-b", "main")
    (tmp_path / "list").write_text(f"{TERM}\n")
    return root


def run(cwd, **extra):
    return subprocess.run(
        ["sh", str(SCRIPT)], cwd=cwd, env=env(**extra), capture_output=True, text=True
    )


def test_the_hook_is_executable():
    assert os.access(SCRIPT, os.X_OK)


@pytest.mark.parametrize("extra", [{}, {"PRIVACY_DENYLIST_FILE": ""}])
def test_unset_variable_exits_two_with_message(repo, extra):
    commit(repo, "clean\n")
    done = run(repo, **extra)
    assert (done.returncode, done.stdout) == (2, "")
    assert done.stderr == "PRIVACY_DENYLIST_FILE is not set\n"


@pytest.mark.parametrize("path", ["../missing", ".."])
def test_unreadable_list_exits_two_with_message(repo, path):
    commit(repo, "clean\n")
    done = run(repo, PRIVACY_DENYLIST_FILE=path)
    assert (done.returncode, done.stdout) == (2, "")
    assert done.stderr == "PRIVACY_DENYLIST_FILE is not a readable file\n"


def test_clean_repository_passes(repo):
    commit(repo, "nothing here\n")
    done = run(repo, PRIVACY_DENYLIST_FILE="../list")
    assert (done.returncode, done.stdout, done.stderr) == (0, "", "")


def test_hit_reports_both_scans_without_printing_the_term(repo):
    head = commit(repo, f"see {TERM}\n")
    done = run(repo, PRIVACY_DENYLIST_FILE="../list")
    assert done.returncode == 1
    assert done.stdout.split() == ["a.txt:1", head]
    assert TERM not in done.stdout + done.stderr


def test_history_only_hit_fails(repo):
    added = commit(repo, f"see {TERM}\n")
    removed = commit(repo, "clean\n")
    done = run(repo, PRIVACY_DENYLIST_FILE="../list")
    assert done.returncode == 1
    assert done.stdout.split() == [removed, added]


def test_outside_a_repository_is_an_error(tmp_path):
    (tmp_path / "list").write_text(f"{TERM}\n")
    assert run(tmp_path, PRIVACY_DENYLIST_FILE="list").returncode == 2
