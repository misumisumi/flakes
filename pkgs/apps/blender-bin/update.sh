#!/usr/bin/env nix-shell
#!nix-shell -i bash -p bash curl jq nix
set -eu -o pipefail

pname=$1
aur=$2

# Fetch version from AUR for a single package
fetch_aur_version() {
  local package="$1"
  local url="https://aur.archlinux.org/rpc/?v=5&type=info&arg[]=${package}"

  response=$(curl -fsSL --max-time 30 "$url")
  version=$(jq -er '.results[0].Version' <<< "$response")
  # Drop the AUR pkgrel suffix (e.g. "5.3.0-1" -> "5.3.0")
  printf '%s\n' "${version%%-*}"
}

# When run via nix-update --use-update-script the script is copied into the
# store, so BASH_SOURCE no longer points at the package directory. nix-update
# runs it with cwd set to the flake root, hence the repo-relative fallback.
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "${script_dir}/versions.json" ]; then
  json_file="${script_dir}/versions.json"
else
  json_file="pkgs/apps/blender-bin/versions.json"
fi

version=$(fetch_aur_version "$aur")
major_minor="${version%.*}"
url="https://ftp.nluug.nl/pub/graphics/blender/release/Blender${major_minor}/blender-${version}-linux-x64.tar.xz"
hash=$(nix store prefetch-file --json --hash-type sha256 "$url" | jq -r '.hash')

# Update only this package's entry, so the stable and LTS versions cannot
# clobber each other as they did when both lived as literals in default.nix.
tmp="$(mktemp)"
jq --arg pname "$pname" --arg version "$version" --arg hash "$hash" \
  '.[$pname].version = $version | .[$pname].hash = $hash' \
  "$json_file" > "$tmp"
mv "$tmp" "$json_file"
