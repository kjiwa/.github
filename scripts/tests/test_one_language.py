import subprocess
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "one-language.sh"

WORKFLOW_BLOCK = "jobs:\n  a:\n    steps:\n      - run: |\n          echo hi\n"
WORKFLOW_FOLDED = "jobs:\n  a:\n    steps:\n      - name: x\n        run: >\n          echo hi\n"
WORKFLOW_ONE_LINE = "jobs:\n  a:\n    steps:\n      - run: sh scripts/a.sh\n"
SHELL_MULTILINE = "#!/bin/sh\nx=$(\n  jq '\n  .a\n' f)\n"
SHELL_ONE_LINE = "#!/bin/sh\nx=$(\n  jq '.a' f)\n"
SHELL_COMMENT = "#!/bin/sh\n# jq 'unterminated\n"


def make_repo(root, files):
    subprocess.run(["git", "init", "-q", str(root)], check=True)
    for name, text in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    subprocess.run(["git", "-C", str(root), "add", "-A"], check=True)


def run(target):
    return subprocess.run(
        ["sh", str(SCRIPT), str(target)], capture_output=True, text=True
    )


def test_workflow_block_scalar_fails(tmp_path):
    make_repo(tmp_path, {".github/workflows/ci.yml": WORKFLOW_BLOCK})
    result = run(tmp_path)
    assert result.returncode == 1
    assert result.stdout.startswith(".github/workflows/ci.yml:4: ")


def test_workflow_folded_scalar_fails(tmp_path):
    make_repo(tmp_path, {".github/workflows/ci.yaml": WORKFLOW_FOLDED})
    result = run(tmp_path)
    assert result.returncode == 1
    assert ".github/workflows/ci.yaml:5: " in result.stdout


def test_workflow_one_line_passes(tmp_path):
    make_repo(tmp_path, {".github/workflows/ci.yml": WORKFLOW_ONE_LINE})
    result = run(tmp_path)
    assert result.returncode == 0
    assert result.stdout == ""


def test_action_file_block_scalar_fails(tmp_path):
    make_repo(tmp_path, {"tools/x/action.yml": WORKFLOW_BLOCK})
    result = run(tmp_path)
    assert result.returncode == 1
    assert "tools/x/action.yml:4: " in result.stdout


def test_root_action_file_block_scalar_fails(tmp_path):
    make_repo(tmp_path, {"action.yml": WORKFLOW_BLOCK})
    assert run(tmp_path).returncode == 1


def test_shell_multiline_program_fails(tmp_path):
    make_repo(tmp_path, {"scripts/a.sh": SHELL_MULTILINE})
    result = run(tmp_path)
    assert result.returncode == 1
    assert result.stdout.startswith("scripts/a.sh:3: ")


def test_shell_one_line_program_passes(tmp_path):
    make_repo(tmp_path, {"scripts/a.sh": SHELL_ONE_LINE})
    result = run(tmp_path)
    assert result.returncode == 0
    assert result.stdout == ""


def test_shell_comment_passes(tmp_path):
    make_repo(tmp_path, {"scripts/a.sh": SHELL_COMMENT})
    assert run(tmp_path).returncode == 0


def test_shell_program_opened_after_punctuation_fails(tmp_path):
    openings = ("x=$(awk '", "cat f |jq '", "/usr/bin/awk '", 'awk -v s="it\'s" \'')
    for opening in openings:
        root = tmp_path / str(openings.index(opening))
        make_repo(root, {"a.sh": f"#!/bin/sh\n{opening}\n  body\n' f\n"})
        result = run(root)
        assert result.returncode == 1, opening
        assert result.stdout.startswith("a.sh:2: "), opening


def test_shell_apostrophe_in_double_quotes_passes(tmp_path):
    lines = (
        'awk "{ print \\"don\'t\\" }" f',
        "jq '.a' f; echo \"it's\"",
        "gawk 'x",
        "x=report.awk 'x",
    )
    make_repo(tmp_path, {"a.sh": "#!/bin/sh\n" + "\n".join(lines) + "\n"})
    result = run(tmp_path)
    assert result.stdout == ""
    assert result.returncode == 0


def test_action_yaml_block_scalar_fails(tmp_path):
    make_repo(tmp_path, {"tools/x/action.yaml": WORKFLOW_BLOCK})
    result = run(tmp_path)
    assert result.returncode == 1
    assert "tools/x/action.yaml:4: " in result.stdout


def test_block_scalar_outside_workflows_passes(tmp_path):
    make_repo(tmp_path, {"config/other.yml": WORKFLOW_BLOCK})
    assert run(tmp_path).returncode == 0


def test_not_a_repository_exits_2(tmp_path):
    result = run(tmp_path)
    assert result.returncode == 2
    assert result.stdout == ""


def test_missing_directory_exits_2(tmp_path):
    assert run(tmp_path / "absent").returncode == 2
