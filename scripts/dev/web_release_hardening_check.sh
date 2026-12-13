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
for required in index.html index.js index.pck index.wasm; do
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
[[ ! -e "${asset_fixture}/assets_web/sentinel.txt" ]]

echo "Web release hardening check: ok"
