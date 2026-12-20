#!/usr/bin/env bash
# Packages livelabs/stack/ as a Resource Manager zip (files at the zip root):
#   bash livelabs/make-stack-zip.sh  ->  livelabs/dist/financial-fraud-agent-26ai-stack.zip
# Attach it to a GitHub release so the workshop's download link resolves:
#   gh release create <tag> livelabs/dist/financial-fraud-agent-26ai-stack.zip
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
out="$here/dist/financial-fraud-agent-26ai-stack.zip"
mkdir -p "$here/dist"
rm -f "$out"
cd "$here/stack"
zip -q -X "$out" ./*.tf schema.yaml cloud-init.sh.tftpl
unzip -l "$out"
