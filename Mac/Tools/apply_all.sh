#!/bin/bash
# After merging upstream: regenerate the Mac source lists and re-apply the mechanical edits
# (guards, imports) to every upstream file the Mac build compiles. Idempotent.
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 Mac/Tools/generate_shared_sources.py
list() {
  grep -ho 'path: "\.\./\.\./[^"]*\.swift"' Mac/Generated/Shared.yml Mac/Generated/App.yml \
    | sed 's#path: "../../##; s#"$##' | grep -v '^Sources/Mac' | tr '\n' '\0'
}
list | xargs -0 python3 Mac/Tools/apply_mac_imports.py
list | xargs -0 python3 Mac/Tools/apply_mac_guards.py --ios-means-mac
python3 Mac/Tools/apply_mac_imports.py Sources/HAIconic/Sources Sources/HAUtilities/Sources Sources/HADesignSystem/Sources
python3 Mac/Tools/apply_mac_guards.py --ios-means-mac Sources/HAIconic/Sources Sources/HAUtilities/Sources Sources/HADesignSystem/Sources
