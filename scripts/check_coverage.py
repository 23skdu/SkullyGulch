#!/usr/bin/env python3
"""Enforce 100% public-API unit-test coverage for scripts/core/**.

Every production module must have tests/unit/test_<module>.gd, and every
public function and signal must be referenced by that test. The GUT suite
then executes those tests; a gap here is a build failure.
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path

FUNC_RE = re.compile(r"^\s*(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", re.MULTILINE)
SIGNAL_RE = re.compile(r"^\s*signal\s+([A-Za-z_][A-Za-z0-9_]*)\s*", re.MULTILINE)


def public_api(source: str) -> tuple[list[str], list[str]]:
    functions = [name for name in FUNC_RE.findall(source) if not name.startswith("_")]
    signals = SIGNAL_RE.findall(source)
    return functions, signals


def strip_comments(source: str) -> str:
    return "\n".join(line for line in source.splitlines() if not line.lstrip().startswith("#"))


def check_core(root: Path) -> tuple[list[str], int]:
    core_dir = root / "scripts" / "core"
    tests_dir = root / "tests" / "unit"
    gaps: list[str] = []
    modules = sorted(core_dir.glob("*.gd")) if core_dir.is_dir() else []
    checked = 0
    for module in modules:
        test_path = tests_dir / f"test_{module.stem}.gd"
        if not test_path.is_file():
            gaps.append(f"{module.relative_to(root)}: missing {test_path.relative_to(root)}")
            continue
        functions, signals = public_api(module.read_text(encoding="utf-8"))
        test_source = strip_comments(test_path.read_text(encoding="utf-8"))
        if "assert_" not in test_source:
            gaps.append(f"{test_path.relative_to(root)}: no assertions found")
        for name in functions + signals:
            if not re.search(rf"\b{re.escape(name)}\b", test_source):
                gaps.append(
                    f"{test_path.relative_to(root)}: does not exercise {name}()"
                    if name in functions
                    else f"{test_path.relative_to(root)}: does not exercise signal {name}"
                )
        checked += 1
    return gaps, checked


def check_python_tools(root: Path) -> list[str]:
    gaps: list[str] = []
    tools = sorted((root / "scripts").glob("check_*.py"))
    test_file = root / "tests" / "python" / "test_verification_scripts.py"
    if not test_file.is_file():
        return [f"missing {test_file.relative_to(root)}"] if tools else []
    contents = strip_comments(test_file.read_text(encoding="utf-8"))
    for tool in tools:
        stem = tool.stem
        if stem not in contents:
            gaps.append(f"{test_file.relative_to(root)}: no tests for {tool.name}")
    return gaps


def main(argv: list[str] | None = None) -> int:
    root = Path(os.environ.get("PROJECT_ROOT", Path.cwd())).resolve()
    gaps, checked = check_core(root)
    gaps.extend(check_python_tools(root))
    if gaps:
        print(f"check_coverage: FAILED ({checked} core modules checked)", file=sys.stderr)
        for gap in gaps:
            print(f"  - {gap}", file=sys.stderr)
        return 1
    print(f"check_coverage: 100% ({checked} core modules, all public APIs tested)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
