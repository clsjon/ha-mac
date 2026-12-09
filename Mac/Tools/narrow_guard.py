#!/usr/bin/env python3
"""Mark one widened guard as iOS-only again: on <file>:<line>, `(os(iOS) || os(macOS))` becomes
`os(iOS) && !os(macOS)`, which apply_mac_guards.py leaves alone (same meaning as upstream's os(iOS)).

Usage: narrow_guard.py <file>:<line>...
"""
import sys

for arg in sys.argv[1:]:
    path, line = arg.rsplit(":", 1)
    lines = open(path).read().split("\n")
    i = int(line) - 1
    if "(os(iOS) || os(macOS))" not in lines[i]:
        sys.exit(f"{arg}: no widened guard on that line: {lines[i]!r}")
    lines[i] = lines[i].replace("(os(iOS) || os(macOS))", "os(iOS) && !os(macOS)")
    open(path, "w").write("\n".join(lines))
    print(f"{arg}: {lines[i].strip()}")
