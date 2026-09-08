#!/usr/bin/env python3
"""Regression tests for the tracked-Markdown GLM dispatch census."""

from __future__ import annotations

import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[3]
CHECKER_PATH = REPO_ROOT / "scripts/test/family/check_glm_dispatch_docs.py"


def load_checker():
    spec = importlib.util.spec_from_file_location("check_glm_dispatch_docs", CHECKER_PATH)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"cannot load {CHECKER_PATH}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class MarkdownDispatchCensusTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.checker = load_checker()

    def errors(self, text: str, name: str = "fixture.md") -> list[str]:
        return [str(error) for error in self.checker.scan_text(Path(name), text)]

    def assert_rejected(self, text: str, needle: str) -> None:
        errors = self.errors(text)
        self.assertTrue(errors, "unsafe fixture was accepted")
        self.assertTrue(
            any(needle in error for error in errors),
            f"expected diagnostic containing {needle!r}; got {errors!r}",
        )

    def test_indented_backtick_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
- Dispatch:
   ```bash
   skill/scripts/glm-dispatch.sh --sync \\
     --task t --branch family/pascard-t --base "$BASE" \\
     --controller-root "$CTRL"
   ```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_indented_tilde_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
  ~~~~sh
  ./glm-dispatch.sh --sync --task t --branch b --base "$BASE" \\
    --controller-root "$CTRL"
  ~~~~
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_bounded_start_without_wait_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base "$BASE" --controller-root "$CTRL"
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_complete_start_and_matching_wait_is_accepted(self) -> None:
        text = """\
```bash
source "$skill/scripts/glm-bounded-sync.sh"
glm_bounded_start 10 "$skill/scripts/glm-dispatch.sh" --sync \\
  --task "$task" --branch "$branch" --base "$base" \\
  --controller-root "$controller_root"
set +e
glm_bounded_wait
dispatch_ec=$?
set -e
test "$dispatch_ec" -eq 0
```
"""
        self.assertEqual([], self.errors(text))

    def test_identity_flags_must_be_on_dispatch_command(self) -> None:
        self.assert_rejected(
            """\
```bash
printf '%s' --task --branch --base --controller-root
glm_bounded_start 10 ./glm-dispatch.sh --sync
glm_bounded_wait
```
""",
            "dispatch command lacks --task --branch --base --controller-root",
        )

    def test_identity_flags_in_comment_are_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  # --task t --branch b --base "$BASE" --controller-root "$CTRL"
glm_bounded_wait
```
""",
            "dispatch command lacks --task --branch --base --controller-root",
        )

    def test_identity_flags_after_semicolon_are_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync; \\
  echo --task t --branch b --base "$BASE" --controller-root "$CTRL"
glm_bounded_wait
```
""",
            "dispatch command lacks --task --branch --base --controller-root",
        )

    def test_wait_in_comment_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base "$BASE" --controller-root "$CTRL" \\
  # glm_bounded_wait
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_quoted_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base "$BASE" --controller-root "$CTRL"
printf '%s\\n' "glm_bounded_wait"
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_echoed_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base "$BASE" --controller-root "$CTRL"
echo glm_bounded_wait
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_bash_c_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
bash -c './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_bash_xec_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
bash -xec './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_command_bash_lc_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
command bash -lc './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_eval_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
eval './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_static_variable_eval_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
cmd='./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
eval "$cmd"
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_command_static_variable_eval_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
cmd='./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
command eval "$cmd"
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_static_variable_bash_c_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
cmd='./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
bash -c "$cmd"
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_conditional_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
true || glm_bounded_wait
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_newline_or_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
true ||
  glm_bounded_wait
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_newline_and_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
false &&
  glm_bounded_wait
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_bash_O_before_c_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
bash -O extglob -c './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_bash_rcfile_before_c_direct_dispatch_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
bash --rcfile /dev/null -c './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_indented_commonmark_heredoc_does_not_hide_dispatch(self) -> None:
        self.assert_rejected(
            """\
- Run:
   ```bash
   cat <<'EOF'
   harmless
   EOF
   ./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c
   ```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_assignment_then_printf_reference_is_accepted(self) -> None:
        text = """\
```bash
dispatcher=./glm-dispatch.sh
printf '%s\\n' "$dispatcher"
```
"""
        self.assertEqual([], self.errors(text))

    def test_wait_definition_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
glm_bounded_wait() { :; }
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_if_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
if true; then glm_bounded_wait; fi
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_multiline_false_if_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
if false; then
  glm_bounded_wait
fi
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_multiline_false_while_wait_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
while false; do
  glm_bounded_wait
done
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_heredoc_wait_data_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base x --controller-root c
cat <<'EOF'
glm_bounded_wait
EOF
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_second_start_before_wait_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base "$BASE" --controller-root "$CTRL"
glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t2 --branch b2 --base "$BASE" --controller-root "$CTRL"
glm_bounded_wait
```
""",
            "before the next glm_bounded_start",
        )

    def test_wait_before_start_does_not_satisfy_start(self) -> None:
        self.assert_rejected(
            """\
```bash
glm_bounded_wait; glm_bounded_start 10 ./glm-dispatch.sh --sync \\
  --task t --branch b --base "$BASE" --controller-root "$CTRL"
```
""",
            "bounded dispatch lacks matching glm_bounded_wait",
        )

    def test_document_preamble_can_classify_history(self) -> None:
        text = """\
# Completed dispatch record

> **Dispatch status:** Historical record only; not dispatchable.

```bash
./glm-dispatch.sh --sync
```
"""
        self.assertEqual([], self.errors(text))

    def test_late_history_marker_does_not_mask_active_section(self) -> None:
        self.assert_rejected(
            """\
# Current instructions

```bash
./glm-dispatch.sh --sync
```

## Old appendix

**Dispatch status:** Historical record only; not dispatchable.
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_historical_section_does_not_mask_later_active_section(self) -> None:
        self.assert_rejected(
            """\
# Mixed runbook

> **Dispatch status:** Historical record only; not dispatchable.

```bash
./glm-dispatch.sh --sync
```

## Current command

```bash
./glm-dispatch.sh --sync
```
""",
            "direct dispatch lacks glm_bounded_start",
        )

    def test_raw_write_capable_zcode_is_rejected(self) -> None:
        self.assert_rejected(
            """\
```zsh
ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZCODE_CJS" --mode yolo
```
""",
            "raw write-capable ZCode invocation",
        )

    def test_static_executable_dispatch_is_rejected(self) -> None:
        for word in ('"$dispatcher"', '"${dispatcher}"'):
            with self.subTest(word=word):
                self.assert_rejected(
                    '```bash\ndispatcher=./glm-dispatch.sh\n'
                    + word + ' --lane pascard --task x --cwd /tmp/x '
                    '--branch b --base c --controller-root /tmp/c --wo x.md --sync\n```\n',
                    "direct dispatch lacks glm_bounded_start",
                )

    def test_static_executable_reference_is_harmless(self) -> None:
        self.assertEqual([], self.errors(
            '```bash\nprinter=printf\n"$printer" "%s\\n" ./glm-dispatch.sh\n```\n'))

    def test_static_parameter_dispatch_forms(self) -> None:
        words = ('${dispatcher:?must-set}', '${dispatcher?must-set}',
                 '${dispatcher:-./unused}', '${dispatcher-./unused}',
                 '${dispatcher:+./glm-dispatch.sh}', '${dispatcher+./glm-dispatch.sh}')
        for word in words:
            with self.subTest(word=word):
                prefix = '```bash\ndispatcher=./glm-dispatch.sh\n'
                self.assert_rejected(prefix + '"' + word + '" --sync\n```\n',
                                     'direct dispatch lacks glm_bounded_start')
                self.assertEqual([], self.errors(prefix +
                    'glm_bounded_start 10 "' + word + '" --sync --task t '
                    '--branch b --base c --controller-root /tmp/c\n'
                    'glm_bounded_wait\n```\n'))

    def test_static_parameter_reference_and_empty_values(self) -> None:
        for word in ('${printer:?must-set}', '${printer:-false}', '${printer:+printf}'):
            with self.subTest(word=word):
                self.assertEqual([], self.errors('```bash\nprinter=printf\n"' +
                    word + '" "%s\\n" ./glm-dispatch.sh\n```\n'))
        self.assert_rejected('```bash\ndispatcher=\n"${dispatcher:-./glm-dispatch.sh}" --sync\n```\n',
                             'direct dispatch lacks glm_bounded_start')
        self.assertEqual([], self.errors('```bash\ndispatcher=\n"${dispatcher-./glm-dispatch.sh}" --sync\n```\n'))

    def test_possible_dispatch_parameter_transforms(self) -> None:
        for word in ('${dispatcher:=./unused}', '${dispatcher=./unused}',
                     '${dispatcher#not-a-prefix}', '${dispatcher%not-a-suffix}',
                     '${dispatcher/not-present/replacement}',
                     '${missing:-./glm-dispatch.sh}', '${missing-./glm-dispatch.sh}'):
            with self.subTest(word=word):
                prefix = '```bash\ndispatcher=./glm-dispatch.sh\n'
                self.assert_rejected(prefix + '"' + word + '" --sync\n```\n',
                                     'direct dispatch lacks glm_bounded_start')
                self.assertEqual([], self.errors(prefix +
                    'glm_bounded_start 10 "' + word + '" --sync --task t '
                    '--branch b --base c --controller-root /tmp/c\n'
                    'glm_bounded_wait\n```\n'))
        self.assertEqual([], self.errors('```bash\nprinter=printf\n'
            '"${printer:=false}" "%s\\n" ./glm-dispatch.sh\n```\n'))

    def test_static_dispatch_assignment_flow(self) -> None:
        prefixes = ('dispatcher=./glm-dispatch.sh\nalias="$dispatcher"\n',
                    'dispatcher=./glm-dispatch.sh\nalias="${dispatcher#not-a-prefix}"\n',
                    'dispatcher=./glm-dispatch.sh\nalias="${dispatcher%not-a-suffix}"\n',
                    'dispatcher=./glm-dispatch.sh\nalias="${dispatcher/not-present/replacement}"\n',
                    'dispatcher=./glm-dispatch.sh\nsecond="${dispatcher#not-a-prefix}"\nalias="$second"\n',
                    'dispatcher=./glm-dispatch.sh\nprintf "%s\\n" "${alias:=$dispatcher}"\n',
                    'printf "%s\\n" "${alias:=./glm-dispatch.sh}"\n',
                    'printf "%s\\n" "${alias=./glm-dispatch.sh}"\n')
        for prefix in prefixes:
            with self.subTest(prefix=prefix):
                self.assert_rejected('```bash\n' + prefix + '"$alias" --sync\n```\n',
                                     'direct dispatch lacks glm_bounded_start')
                self.assertEqual([], self.errors('```bash\n' + prefix +
                    'glm_bounded_start 10 "$alias" --sync --task t --branch b '
                    '--base c --controller-root /tmp/c\nglm_bounded_wait\n```\n'))
        self.assertEqual([], self.errors('```bash\nprinter=printf\nalias="$printer"\n'
            '"$alias" "%s\\n" ./glm-dispatch.sh\n```\n'))
        self.assertEqual([], self.errors('```bash\ndispatcher=./glm-dispatch.sh\n'
            'alias="${dispatcher#not-a-prefix}"\nalias=printf\n'
            '"$alias" "%s\\n" ./glm-dispatch.sh\n```\n'))

    def test_static_bounded_dispatch_is_accepted(self) -> None:
        self.assertEqual([], self.errors(
            '```bash\ndispatcher=./glm-dispatch.sh\n'
            'glm_bounded_start 10 "$dispatcher" --sync --task t --branch b '
            '--base c --controller-root /tmp/c\nglm_bounded_wait\n```\n'))

    def test_repo_inventory_includes_root_claude(self) -> None:
        with tempfile.TemporaryDirectory(prefix="glm-doc-census-") as tmp:
            root = Path(tmp)
            subprocess.run(["git", "init", "-q", str(root)], check=True)
            (root / "CLAUDE.md").write_text(
                "```bash\n./glm-dispatch.sh --sync\n```\n", encoding="utf-8"
            )
            nested = root / "lode/safe.md"
            nested.parent.mkdir(parents=True)
            nested.write_text("# Safe\n", encoding="utf-8")
            subprocess.run(
                ["git", "-C", str(root), "add", "CLAUDE.md", "lode/safe.md"],
                check=True,
            )
            errors = [str(error) for error in self.checker.scan_repo(root)]
            self.assertTrue(any("CLAUDE.md:2:" in error for error in errors), errors)

    def test_authoritative_work_order_requires_guard_identity(self) -> None:
        template = (REPO_ROOT / '.grok/skills/glm-lane/references/work-order-template.md').read_text()
        fields = dict(line.split(':', 1) for line in template.splitlines()
                      if line.startswith('**') and ':' in line)
        for key in ('**Task', '**Cwd / worktree', '**Branch',
                    '**Base tip (required)', '**Controller root'):
            with self.subTest(field=key):
                self.assertIn(key, fields)
        self.assertIn('cabol-<lane>-<task>', fields['**Cwd / worktree'])
        self.assertIn('family/<lane>-<task>', fields['**Branch'])
        self.assertIn('40-hex', fields.get('**Base tip (required)', ''))
        self.assertNotIn('family/*-dev', template)
        self.assertNotIn('Base tip (optional)', template)


if __name__ == "__main__":
    unittest.main()
