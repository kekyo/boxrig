#!/bin/bash
# Check the documentation and licenses shared by the desktop SDKs.
set -euo pipefail
repository=$(pwd)
sdk=$1
name=$(basename "$sdk")
cmp "$repository/README_pack.md" "$sdk/README.md"
cmp "$repository/LICENSE" "$sdk/LICENSE"
cmp "$repository/packaging/licenses/README.md" "$sdk/share/licenses/boxrig/README.md"
cmp "$repository/deps/utf8proc/LICENSE.md" "$sdk/share/licenses/boxrig/utf8proc-LICENSE.md"
cmp "$repository/deps/libpng/LICENSE" "$sdk/share/licenses/boxrig/libpng-LICENSE"
cmp "$repository/deps/zlib/LICENSE" "$sdk/share/licenses/boxrig/zlib-LICENSE"
if [ -e "$sdk/share/boxrig/examples" ]; then
    echo "FAIL example sources in $name" >&2
    exit 1
fi
if find "$sdk" \( -name '*_ja.md' -o -name '*.ja.md' -o -name ja \) -print | rg .; then
    echo "FAIL Japanese documentation in $name" >&2
    exit 1
fi
