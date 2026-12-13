#!/usr/bin/env bash
set -euo pipefail
# Use the official image with bundled definitions. No sample uploads or network during scanning.
image=clamav/clamav:stable
{ date -u; echo "$GITHUB_SHA"; } > scan.txt
docker pull "$image"
digest=$(docker image inspect --format '{{index .RepoDigests 0}}' "$image")
echo "$digest" >> scan.txt
scanner=(docker run --rm --network none --cap-drop ALL --security-opt no-new-privileges --entrypoint clamscan -v "$PWD/files:/samples:ro" "$digest")
"${scanner[@]}" --version | tee -a scan.txt
"${scanner[@]}" -r --max-filesize=500M --max-scansize=1500M --alert-exceeds-max=yes --fail-if-cvd-older-than=3 /samples 2>&1 | tee -a scan.txt
grep -Eq '^Scanned files: [1-9]' scan.txt
grep -qx 'Infected files: 0' scan.txt
if grep -Ei '(warning:|error:|^Total errors: [1-9])' scan.txt; then exit 1; fi
