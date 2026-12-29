#!/usr/bin/env bash
set -euo pipefail
# Use the official image with bundled definitions. No sample uploads or network during scanning.
image=clamav/clamav:stable
{ date -u; echo "$GITHUB_SHA"; } > scan.txt
docker pull "$image"
digest=$(docker image inspect --format '{{index .RepoDigests 0}}' "$image")
echo "$digest" >> scan.txt
# Refresh definitions in an isolated volume before attaching any build files.
db=$(docker volume create)
trap 'docker volume rm "$db" >/dev/null' EXIT
for attempt in 1 2 3; do
  if docker run --rm -v "$db:/var/lib/clamav" --entrypoint freshclam "$digest" --stdout; then
    break
  fi
  if [[ $attempt == 3 ]]; then exit 1; fi
  sleep 15
done
scanner=(docker run --rm --network none -v "$db:/var/lib/clamav:ro" --cap-drop ALL --security-opt no-new-privileges --entrypoint clamscan -v "$PWD/files:/samples:ro" "$digest")
"${scanner[@]}" --version | tee -a scan.txt
"${scanner[@]}" -r --max-filesize=500M --max-scansize=1500M --bytecode-timeout=180000 --alert-exceeds-max=yes --fail-if-cvd-older-than=3 /samples 2>&1 | tee -a scan.txt
grep -Eq '^Scanned files: [1-9]' scan.txt
grep -qx 'Infected files: 0' scan.txt
if grep -Ei '(warning:|error:|^Total errors: [1-9])' scan.txt; then exit 1; fi
