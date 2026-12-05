#!/usr/bin/env bash
# Fetches the pictures and facts of each system that Cyber keeps (forma-theme-cyber's
# public/systems/: info.json, logos, photos, best sellers' boxes, art.json; and Batocera's list of
# systems with each one's kind, scripts/batocera-systems.tsv) into systems/, at the
# commit pinned in scripts/cyber-systems.pin, so the two themes share one set of them. Run before
# packing; again after changing the pin.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
pin="$(tr -d '[:space:]' < "$here/scripts/cyber-systems.pin")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git -C "$work" init -q
git -C "$work" remote add origin https://github.com/RAMRaiders/forma-theme-cyber.git
git -C "$work" sparse-checkout set --no-cone /public/systems/ /scripts/batocera-systems.tsv
git -C "$work" fetch -q --depth 1 --filter=blob:none origin "$pin"
git -C "$work" checkout -q FETCH_HEAD

rm -rf "$here/systems"
mv "$work/public/systems" "$here/systems"
mv "$work/scripts/batocera-systems.tsv" "$here/systems/batocera-systems.tsv"
echo "systems: $(find "$here/systems" -mindepth 1 -maxdepth 1 -type d | wc -l) systems from Cyber $pin"
