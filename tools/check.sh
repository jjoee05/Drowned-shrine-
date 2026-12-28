#!/bin/bash
# type/API check of all Luau in src with the Roblox definitions. usage: tools/check.sh [path filter]
cd "$(dirname "$0")/.."
B=../bin
$B/rojo sourcemap default.project.json -o build/sourcemap.$$.json >/dev/null 2>&1
$B/luau-lsp analyze --definitions=$B/globalTypes.d.luau --sourcemap=build/sourcemap.$$.json --no-strict-dm-types --ignore='**/gen/**' src 2>&1 | grep -E "${1:-.}" | grep -vE "LocalShadow|LocalUnused|ImportUnused|FunctionUnused|SameLineStatement|MultiLineStatement"
rm -f build/sourcemap.$$.json
