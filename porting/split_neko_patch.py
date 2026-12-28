#!/usr/bin/env python3
"""Split the Neko 23.2 aggregate patches into per-repository patches.

The aggregate files are `repo diff` output. They contain repeated markers of
the form:

    project <repo path>/
    diff --git a/... b/...

This helper tracks those markers and groups each diff section into the exact
repository named by the marker. A path-based fallback is only used if a diff
appears before any marker.

Usage:
    split_neko_patch.py <aggregate.patch> <output-dir>
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

PROJECT_RE = re.compile(r"^project (.+)/\s*$")
DIFF_RE = re.compile(r"^diff --git a/(\S+) b/\S+")


def fallback_repo(path: str) -> str:
    if path.startswith("libc/"):
        return "bionic"
    if path.startswith("keystore2/"):
        return "system/security"
    if path.startswith("common/") or path.startswith("qcom/vendor/") or path == "tests/sepolicy_tests.py":
        return "device/lineage/sepolicy"
    if path.startswith("sdk/") or path.startswith("lineage/lib/") or path == "Android.bp":
        return "lineage-sdk"
    if path == "AndroidManifest.xml" or path.startswith("res/") or path.startswith("src/org/lineageos/lineageparts/"):
        return "packages/apps/LineageParts"
    if path.startswith("root/"):
        return "packages/modules/adb"
    if path.startswith(("cmds/", "core/", "libs/androidfw/", "services/")):
        return "frameworks/base"
    if path.startswith(("compatibility_matrices/", "health/", "ir/")):
        return "hardware/lineage/interfaces"
    if path.startswith("aidl/touch/") or path.startswith("vintf/"):
        return "hardware/xiaomi"
    if path.startswith("src/com/android/settings/") or path.startswith("res/"):
        return "packages/apps/Settings"
    raise SystemExit(f"unmapped patch path: {path}")


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2

    patch = Path(sys.argv[1])
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)

    lines = patch.read_text(encoding="utf-8").splitlines(keepends=True)
    sections: list[tuple[str | None, str]] = []
    current_project: str | None = None
    current_lines: list[str] | None = None

    def flush() -> None:
        if current_lines is not None:
            sections.append((current_project, "".join(current_lines)))

    for line in lines:
        m = PROJECT_RE.match(line)
        if m:
            flush()
            current_lines = None
            current_project = m.group(1)
            continue
        if line.startswith("diff --git "):
            flush()
            current_lines = [line]
        elif current_lines is not None:
            current_lines.append(line)
    flush()

    if not sections:
        raise SystemExit(f"no diff sections found in {patch}")

    grouped: dict[str, list[str]] = {}
    for project, section in sections:
        if project is None:
            m = DIFF_RE.search(section)
            if not m:
                raise SystemExit("diff section without path")
            project = fallback_repo(m.group(1))
        grouped.setdefault(project, []).append(section)

    for repo, parts in sorted(grouped.items()):
        target = out / repo / "all.patch"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("".join(parts), encoding="utf-8")
        print(f"{repo}: {len(parts)} sections -> {target}")
    print(f"total: {len(sections)} sections")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
