#!/usr/bin/env python3
"""Write Mac/Generated/Shared.yml: the XcodeGen source list of the macOS `Shared` framework.

The list is read from upstream's HomeAssistant.xcodeproj (the files the `Shared-iOS` target
compiles, synchronized folders and their exception sets included), so it follows upstream
without hand edits. Files in Mac/shared-excludes.txt are left out (iOS/watch-only code).

Usage: generate_shared_sources.py [repo root]
"""
import fnmatch
import os
import re
import sys

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", ".."))
PBX = os.path.join(ROOT, "HomeAssistant.xcodeproj", "project.pbxproj")
TARGET = "Shared-iOS"
ID = r"[0-9A-F]{24}"
BUNDLE_SUFFIXES = (".xcassets", ".lproj", ".bundle", ".xcdatamodeld", ".ckcomplication")


def parse_objects(text):
    objs = {}
    for m in re.finditer(r"(?m)^\t\t(" + ID + r") (?:/\* (.*?) \*/ )?= \{", text):
        i, depth = m.end(), 1
        while depth:
            c = text[i]
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
            elif c == '"':
                i += 1
                while text[i] != '"':
                    if text[i] == "\\":
                        i += 1
                    i += 1
            i += 1
        objs[m.group(1)] = (m.group(2) or "", text[m.end():i - 1])
    return objs


def main():
    objs = parse_objects(open(PBX).read())
    parent = {}
    for oid, (_, body) in objs.items():
        m = re.search(r"children = \((.*?)\);", body, re.S)
        if m:
            for child in re.findall(ID, m.group(1)):
                parent[child] = oid

    def path(oid):
        parts = []
        while oid in objs:
            body = objs[oid][1]
            p = re.search(r'\bpath = ("?)(.*?)\1;', body)
            if p:
                parts.append(p.group(2))
            st = re.search(r'sourceTree = ("?)(.*?)\1;', body)
            if st and st.group(2) == "SOURCE_ROOT":
                break
            oid = parent.get(oid)
        return "/".join(reversed(parts))

    tid = next(i for i, (n, b) in objs.items() if "isa = PBXNativeTarget" in b and n == TARGET)
    tbody = objs[tid][1]
    files = set()

    for gid, (_, body) in objs.items():
        if "isa = PBXFileSystemSynchronizedRootGroup" not in body:
            continue
        gpath = path(gid)
        listed = re.search(r"fileSystemSynchronizedGroups = \([^;]*?" + gid, tbody, re.S) is not None
        exceptions = []
        ex = re.search(r"exceptions = \((.*?)\);", body, re.S)
        if ex:
            for eid in re.findall(ID, ex.group(1)):
                ebody = objs[eid][1]
                if re.search(r"target = " + tid, ebody):
                    m2 = re.search(r"membershipExceptions = \((.*?)\);", ebody, re.S)
                    if m2:
                        exceptions += [f.strip().rstrip(",").strip('"') for f in m2.group(1).split("\n") if f.strip()]
        if listed:
            base = os.path.join(ROOT, gpath)
            excluded = set(exceptions)
            for dirpath, dirnames, filenames in os.walk(base):
                leaves = [d for d in dirnames if d.endswith(BUNDLE_SUFFIXES)]
                for d in leaves:
                    rel = os.path.relpath(os.path.join(dirpath, d), base)
                    if rel not in excluded:
                        files.add(os.path.join(gpath, rel))
                dirnames[:] = [d for d in dirnames if d not in leaves]
                for f in filenames:
                    rel = os.path.relpath(os.path.join(dirpath, f), base)
                    if rel in excluded or any(rel.startswith(e.rstrip("/") + "/") for e in excluded):
                        continue
                    files.add(os.path.join(gpath, rel))
        else:
            # A folder the target does not list: its exception set *adds* files to the target.
            for e in exceptions:
                files.add(os.path.join(gpath, e.lstrip("/")))

    for phase in re.findall("(" + ID + r") /\* (?:Sources|Resources) \*/", tbody):
        fm = re.search(r"files = \((.*?)\);", objs[phase][1], re.S)
        for bf in re.findall(ID, fm.group(1)) if fm else []:
            ref = re.search(r"fileRef = (" + ID + ")", objs[bf][1])
            if ref:
                files.add(path(ref.group(1)))

    patterns = []
    with open(os.path.join(ROOT, "Mac", "shared-excludes.txt")) as fh:
        for line in fh:
            line = line.split("#", 1)[0].strip()
            if line:
                patterns.append(line)

    def keep(f):
        return not any(fnmatch.fnmatch(f, p) for p in patterns)

    swift = sorted(f for f in files if f.endswith(".swift") and keep(f))
    xcassets = sorted(f for f in files if f.endswith(".xcassets") and keep(f))
    # Localized string tables (listed upstream as variant groups, e.g. "Localized/Core.strings").
    tables = sorted({os.path.basename(f) for f in files if f.endswith(".strings")})

    out_dir = os.path.join(ROOT, "Mac", "Generated")
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "Shared.yml"), "w") as out:
        out.write("# Generated by Mac/Tools/generate_shared_sources.py from HomeAssistant.xcodeproj — do not edit.\n")
        out.write("targets:\n  Shared:\n    sources:\n")
        for f in swift + xcassets:
            out.write(f"      - path: \"../../{f}\"\n")
        with open(os.path.join(ROOT, "Mac", "shared-extra-sources.txt")) as fh:
            for line in fh:
                line = line.split("#", 1)[0].strip()
                if line.endswith(".h"):
                    out.write(f'      - path: "../../{line}"\n        headerVisibility: public\n')
                elif line:
                    out.write(f'      - path: "../../{line}"\n')
        if tables:
            out.write("      - path: ../../Sources/App/Resources\n        buildPhase: resources\n        includes:\n")
            for t in tables:
                out.write(f'          - "*.lproj/{t}"\n')
    print(f"Shared: {len(swift)} Swift files, {len(xcassets)} asset catalogs, string tables {tables}")
    write_app_sources(out_dir, set(swift))


def write_app_sources(out_dir, shared_files):
    """Generated/App.yml: the Mac app target's sources from Mac/app-sources.txt, minus files the
    Shared framework already compiles (upstream puts a few App files there)."""
    includes, excludes = [], []
    with open(os.path.join(ROOT, "Mac", "app-sources.txt")) as fh:
        for line in fh:
            line = line.split("#", 1)[0].strip()
            if line.startswith("!"):
                excludes.append(line[1:].strip())
            elif line:
                includes.append(line)
    files = []
    for entry in includes:
        full = os.path.join(ROOT, entry)
        if os.path.isdir(full):
            for dirpath, dirnames, filenames in os.walk(full):
                dirnames.sort()
                for f in sorted(filenames):
                    if f.endswith(".swift"):
                        files.append(os.path.relpath(os.path.join(dirpath, f), ROOT))
        else:
            files.append(entry)
    files = [f for f in files if f not in shared_files and not any(fnmatch.fnmatch(f, p) for p in excludes)]
    with open(os.path.join(out_dir, "App.yml"), "w") as out:
        out.write("# Generated by Mac/Tools/generate_shared_sources.py from Mac/app-sources.txt — do not edit.\n")
        out.write("targets:\n  HomeAssistantMac:\n    sources:\n")
        for f in files:
            out.write(f'      - path: "../../{f}"\n')
        # The app's asset catalog: icon, accent colour, onboarding artwork (ImageResource symbols).
        out.write('      - path: "../../Sources/App/Resources/Assets.xcassets"\n')
        # As upstream's App target: Shared's catalogs too (the `.logo` ImageResource etc.).
        out.write('      - path: "../../Sources/Shared/Assets/SharedAssets.xcassets"\n')
        out.write('      - path: "../../Sources/Shared/Assets/Colors.xcassets"\n')
    print(f"HomeAssistantMac: {len(files)} Swift files")


if __name__ == "__main__":
    main()
