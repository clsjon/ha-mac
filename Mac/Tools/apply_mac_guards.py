#!/usr/bin/env python3
"""Make upstream's Mac Catalyst compile-time checks also mean "native macOS".

Rewrites every `targetEnvironment(macCatalyst)` in a `#if`/`#elseif` line into
`(targetEnvironment(macCatalyst) || os(macOS))`. On iOS and on Catalyst nothing changes; on the
macosx SDK the Mac branches are taken and the iOS-only branches drop out.

With --ios-means-mac, a bare `os(iOS)` (on a line that does not mention Catalyst, where it means
"iOS or Catalyst") becomes `(os(iOS) || os(macOS))` too. Use it for shared code, where native
macOS should follow the Catalyst path; UIKit-only pieces then get an explicit `!os(macOS)`.

Idempotent: run it again after merging upstream (the Mac build fails loudly on a missed guard).

Usage: apply_mac_guards.py [--ios-means-mac] <file or dir>...
"""
import os
import re
import sys

IOS_MEANS_MAC = False
OLD = "targetEnvironment(macCatalyst)"
NEW = "(targetEnvironment(macCatalyst) || os(macOS))"


GENERATED_SKIP = ("/SwiftGen/", "Assets/Assets.swift")  # SwiftGen output: regenerated upstream


def fix(path):
    if any(s in path for s in GENERATED_SKIP):
        return 0
    with open(path) as fh:
        text = fh.read()
    out = []
    changed = 0
    for line in text.split("\n"):
        if re.match(r"\s*#(if|elseif)\b", line) and OLD in line and NEW not in line:
            line = line.replace(OLD, NEW)
            changed += 1
        elif (
            IOS_MEANS_MAC
            and re.match(r"\s*#(if|elseif)\b", line)
            and "os(iOS)" in line
            and "macCatalyst" not in line
            and "os(macOS)" not in line
        ):
            line = line.replace("os(iOS)", "(os(iOS) || os(macOS))")
            changed += 1
        out.append(line)
    if changed:
        with open(path, "w") as fh:
            fh.write("\n".join(out))
    return changed


def main():
    global IOS_MEANS_MAC
    args = sys.argv[1:]
    if "--ios-means-mac" in args:
        IOS_MEANS_MAC = True
        args.remove("--ios-means-mac")
    total = files = 0
    for arg in args:
        paths = [arg] if os.path.isfile(arg) else [
            os.path.join(d, f) for d, _, fs in os.walk(arg) for f in fs if f.endswith(".swift")
        ]
        for p in paths:
            n = fix(p)
            if n:
                total += n
                files += 1
    print(f"{total} guards in {files} files")


if __name__ == "__main__":
    main()
