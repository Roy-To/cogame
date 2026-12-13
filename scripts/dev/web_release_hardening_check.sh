#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture_root="$(mktemp -d)"
trap 'rm -rf "${fixture_root}"' EXIT

if [[ -z "${COGAME_NODE_MODULES:-}" ]]; then
  local_modules="${ROOT_DIR}/node_modules"
  bundled_modules="/Applications/ChatGPT.app/Contents/Resources/cua_node/lib/node_modules"
  if [[ -s "${local_modules}/sharp/package.json" ]]; then
    export COGAME_NODE_MODULES="${local_modules}"
  elif [[ -s "${bundled_modules}/sharp/package.json" ]]; then
    export COGAME_NODE_MODULES="${bundled_modules}"
  else
    echo "Web release hardening check requires sharp in node_modules or COGAME_NODE_MODULES." >&2
    exit 1
  fi
fi

mkdir -p "${fixture_root}/build/web" "${fixture_root}/build/releases" "${fixture_root}/inputs"
python3 "${ROOT_DIR}/scripts/dev/packed_text_contract.py" --web-fixture "$fixture_root"
find "${fixture_root}" -type f -exec touch -t 202001010000 {} +
for required in index.html index.js index.wasm index.audio.worklet.js index.audio.position.worklet.js; do
  printf 'fixture\n' >"${fixture_root}/build/web/${required}"
done
printf 'input\n' >"${fixture_root}/inputs/runtime.gd"
printf 'data/cards.json\t1\t0\n' >"${fixture_root}/manifest.tsv"
touch -t 202001010000 "${fixture_root}/inputs/runtime.gd"
touch -t 202001010001 "${fixture_root}/build/web/index.pck"

package_fixture() {
  env \
    COGAME_PROJECT_ROOT="${fixture_root}" \
    COGAME_WEB_DIR="${fixture_root}/build/web" \
    COGAME_WEB_RELEASE_DIR="${fixture_root}/build/releases" \
    COGAME_WEB_RELEASE_INPUTS="${fixture_root}/inputs" \
    COGAME_WEB_MANIFEST_PATH="${fixture_root}/manifest.tsv" \
    COGAME_WEB_REQUIRED_ASSETS="data/cards.json" \
    COGAME_RELEASE_DATE=fixture \
    bash "${ROOT_DIR}/scripts/dev/package_web_release.sh"
}

package_fixture >/dev/null
[[ -s "${fixture_root}/build/releases/CoGame-Web-trial-fixture.zip" ]]
for suffix in "" "-itch"; do
  archive="${fixture_root}/build/releases/CoGame-Web-trial-fixture${suffix}.zip"
  prefix="web-current/"
  [[ -z "$suffix" ]] || prefix=""
  unzip -p "$archive" "${prefix}THIRD_PARTY_NOTICES.txt" | cmp - "${fixture_root}/THIRD_PARTY_NOTICES.txt"
  for license in OFL-NotoSansJP.txt x12y16pxMaruMonica_LICENSE.txt; do
    unzip -p "$archive" "${prefix}licenses/$license" | cmp - "${fixture_root}/assets/fonts/$license"
  done
done
[[ ! -e "${fixture_root}/build/web/licenses" ]]
mv "${fixture_root}/build/web/index.audio.position.worklet.js" "${fixture_root}/audio.js"
if package_fixture >"${fixture_root}/audio.log" 2>&1; then
  echo "Expected a missing audio worklet to prevent packaging." >&2
  exit 1
fi
rg -q 'missing .*index.audio.position.worklet.js' "${fixture_root}/audio.log"
mv "${fixture_root}/audio.js" "${fixture_root}/build/web/index.audio.position.worklet.js"

# A supplied manifest must not hide an actual missing ending in the pack.
mv "${fixture_root}/build/web/index.pck" "${fixture_root}/good.pck"
cp "${fixture_root}/missing.pck" "${fixture_root}/build/web/index.pck"
if package_fixture >"${fixture_root}/ending.log" 2>&1; then
  echo "Expected the missing ending to prevent packaging." >&2
  exit 1
fi
rg -q 'missing packed text: docs/ED_FIXTURE.txt' "${fixture_root}/ending.log"
mv "${fixture_root}/good.pck" "${fixture_root}/build/web/index.pck"

# An old manifest cannot stand in for the actual WebP payload.
mv "${fixture_root}/build/web/index.pck" "${fixture_root}/good.pck"
cp "${fixture_root}/no-images.pck" "${fixture_root}/build/web/index.pck"
if package_fixture >"${fixture_root}/image.log" 2>&1; then
  echo "Expected a missing WebP to prevent packaging." >&2
  exit 1
fi
rg -q 'missing packed image: assets_web/images/cards/test.webp' "${fixture_root}/image.log"
mv "${fixture_root}/good.pck" "${fixture_root}/build/web/index.pck"
image="${fixture_root}/assets_web/images/cards/test.webp"
cp "$image" "${fixture_root}/good.webp"
printf '\001' | dd of="$image" bs=1 seek=28 conv=notrunc 2>/dev/null
if package_fixture >"${fixture_root}/changed.log" 2>&1; then
  echo "Expected different WebP bytes of the same length to prevent packaging." >&2
  exit 1
fi
rg -q 'packed image differs from source: assets_web/images/cards/test.webp' "${fixture_root}/changed.log"
printf 'version https://git-lfs.github.com/spec/v1\n' >"$image"
if package_fixture >"${fixture_root}/pointer.log" 2>&1; then
  echo "Expected a Git LFS pointer to prevent packaging." >&2
  exit 1
fi
rg -q 'invalid WebP file:' "${fixture_root}/pointer.log"
mv "${fixture_root}/good.webp" "$image"

# Runtime builders must invalidate a package even with the default input list.
mkdir -p "${fixture_root}/scripts/ui/builders"
printf 'extends RefCounted\n' >"${fixture_root}/scripts/ui/builders/title_builder.gd"
if COGAME_PROJECT_ROOT="${fixture_root}" COGAME_WEB_RELEASE_INPUTS="" \
  bash "${ROOT_DIR}/scripts/dev/package_web_release.sh" >"${fixture_root}/ui-stale.log" 2>&1; then
  echo "Expected a newer UI builder to invalidate the Web package." >&2
  exit 1
fi
rg -q 'stale index.pck.*scripts/ui/builders/title_builder.gd' "${fixture_root}/ui-stale.log"

touch -t 202001010002 "${fixture_root}/inputs/runtime.gd"
if package_fixture >"${fixture_root}/stale.log" 2>&1; then
  echo "Expected stale Web package to be rejected." >&2
  exit 1
fi
rg -q 'stale index.pck' "${fixture_root}/stale.log"

touch -t 202001010000 "${fixture_root}/inputs/runtime.gd"
printf 'other/file.txt\t1\t0\n' >"${fixture_root}/manifest.tsv"
if package_fixture >"${fixture_root}/missing.log" 2>&1; then
  echo "Expected Web package with a missing required asset to be rejected." >&2
  exit 1
fi
rg -q 'missing required asset' "${fixture_root}/missing.log"

printf 'data/cards.json\t1\t0\nscripts/dev/debug.gd\t1\t0\n' >"${fixture_root}/manifest.tsv"
if package_fixture >"${fixture_root}/development.log" 2>&1; then
  echo "Expected development-only files in Web package to be rejected." >&2
  exit 1
fi
rg -q 'development-only scripts' "${fixture_root}/development.log"

asset_fixture="${fixture_root}/asset-project"
mkdir -p "${asset_fixture}/assets/images/cards" "${asset_fixture}/assets_web"
cp "${ROOT_DIR}/assets/images/cards/atk_strike.png" "${asset_fixture}/assets/images/cards/test.png"
printf 'last-known-good\n' >"${asset_fixture}/assets_web/sentinel.txt"
if env \
  COGAME_PROJECT_ROOT="${asset_fixture}" \
  COGAME_WEB_SUPPLEMENTAL_ASSETS= \
  COGAME_WEB_ASSET_FAIL_AFTER=1 \
  node "${ROOT_DIR}/scripts/dev/build_web_assets.mjs" >"${fixture_root}/asset-failure.log" 2>&1; then
  echo "Expected injected Web image conversion failure." >&2
  exit 1
fi
[[ "$(<"${asset_fixture}/assets_web/sentinel.txt")" == "last-known-good" ]]
[[ ! -e "${asset_fixture}/assets_web/images/cards/test.webp" ]]

env \
  COGAME_PROJECT_ROOT="${asset_fixture}" \
  COGAME_WEB_SUPPLEMENTAL_ASSETS= \
  node "${ROOT_DIR}/scripts/dev/build_web_assets.mjs" >/dev/null
[[ -s "${asset_fixture}/assets_web/images/cards/test.webp" ]]
printf '[remap]\n\nimporter="keep"\n' | cmp - "${asset_fixture}/assets_web/images/cards/test.webp.import"
[[ ! -e "${asset_fixture}/assets_web/sentinel.txt" ]]

echo "Web release hardening check: ok"
