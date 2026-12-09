#!/usr/bin/env python3
"""Let upstream files that `import UIKit` compile on the macosx SDK.

An `import UIKit` (not already the first branch of this block) becomes

    #if canImport(UIKit)
    import UIKit
    #else
    import HAMacUIKit
    #endif

HAMacUIKit (Mac/Packages/UIKitShim) re-exports AppKit plus stand-ins for the UIKit types the
shared code uses. Nothing changes on iOS, watchOS or Catalyst. Idempotent.

Files that use UIKit types without importing UIKit (on iOS, SwiftUI re-exports it) get the
same block after their last top-level import.

Usage: apply_mac_imports.py <file or dir>...
"""
import os
import re
import sys

UI_TYPES = re.compile(r"\bUI(?!Kit\b)[A-Z][A-Za-z]+\b")

MAC_MISSING = {"import WatchConnectivity"}
BLOCK = ["#if canImport(UIKit)", "import UIKit", "#else", "import HAMacUIKit", "#endif"]


GENERATED_SKIP = ("/SwiftGen/", "Assets/Assets.swift")  # SwiftGen output: regenerated upstream


def fix(path):
    if any(s in path for s in GENERATED_SKIP):
        return 0
    with open(path) as fh:
        lines = fh.read().split("\n")
    depth = 0
    out = []
    changed = False
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("#if"):
            depth += 1
        elif stripped.startswith("#endif"):
            depth -= 1
        previous = out[-1].strip() if out else ""
        # `#if canImport(UIKit) / import UIKit / #endif` with no #else: add the Mac branch.
        if (
            stripped == "#endif"
            and previous == "import UIKit"
            and len(out) >= 2
            and out[-2].strip() == "#if canImport(UIKit)"
        ):
            indent = line[: len(line) - len(line.lstrip())]
            out.extend([f"{indent}#else", f"{indent}import HAMacUIKit", line])
            changed = True
            continue
        # Frameworks the macOS SDK lacks; Sources/MacShared declares stand-ins for what is used.
        if stripped in MAC_MISSING and previous != f"#if canImport({stripped.split()[1]})":
            out.extend([f"#if canImport({stripped.split()[1]})", stripped, "#endif"])
            changed = True
            continue
        if stripped == "import UIKit" and previous != "#if canImport(UIKit)":
            # Also inside other #if blocks: shared code says `#if os(iOS)` for "iOS or Catalyst",
            # which apply_mac_guards.py --ios-means-mac widens to native macOS.
            out.extend(BLOCK)
            changed = True
        else:
            out.append(line)
    text = "\n".join(out)
    if not changed and "HAMacUIKit" not in text and "import UIKit" not in text and UI_TYPES.search(
        re.sub(r"//.*", "", text)
    ):
        # After the last import at the outermost level that has imports (files are often
        # wrapped whole in `#if !os(watchOS)`).
        imports = []
        depth = 0
        for i, line in enumerate(out):
            s = line.strip()
            if s.startswith("#if"):
                depth += 1
            elif s.startswith("#endif"):
                depth -= 1
            elif re.match(r"(@\w+ )?import \w+", line):
                imports.append((depth, i))
        last = None
        if imports:
            top = min(d for d, _ in imports)
            last = max(i for d, i in imports if d == top)
        if last is not None:
            out[last + 1:last + 1] = BLOCK
            changed = True
    if changed:
        with open(path, "w") as fh:
            fh.write("\n".join(out))
    return changed


def main():
    n = 0
    for arg in sys.argv[1:]:
        paths = [arg] if os.path.isfile(arg) else [
            os.path.join(d, f) for d, _, fs in os.walk(arg) for f in fs if f.endswith(".swift")
        ]
        n += sum(fix(p) for p in paths)
    print(f"{n} files")


if __name__ == "__main__":
    main()
