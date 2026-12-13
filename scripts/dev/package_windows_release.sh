#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_DIR="${COGAME_WINDOWS_BUILD_DIR:-${ROOT_DIR}/build/windows}"
RELEASE_DIR="${COGAME_WINDOWS_RELEASE_DIR:-${ROOT_DIR}/build/releases}"
PACKAGE_NAME="${COGAME_WINDOWS_PACKAGE_NAME:-CoGame-Windows-x86_64-pixel}"
PACKAGE_PATH="${RELEASE_DIR}/${PACKAGE_NAME}.zip"
CHECKSUM_PATH="${PACKAGE_PATH}.sha256"

required_files=(
  "${BUILD_DIR}/CoGame.exe"
  "${BUILD_DIR}/THIRD_PARTY_NOTICES.txt"
  "${BUILD_DIR}/licenses/OFL-NotoSansJP.txt"
  "${BUILD_DIR}/licenses/x12y16pxMaruMonica_LICENSE.txt"
)

for required_file in "${required_files[@]}"; do
  if [[ ! -s "${required_file}" ]]; then
    echo "Missing Windows release file: ${required_file}" >&2
    exit 1
  fi
done

mkdir -p "${RELEASE_DIR}"
command -v zip >/dev/null 2>&1 || {
  echo "zip is required" >&2
  exit 1
}
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cogame-windows-package.XXXXXX")"
trap 'rm -rf "${STAGING_DIR}"' EXIT
mkdir -p "${STAGING_DIR}/CoGame/licenses"
cp "${BUILD_DIR}/CoGame.exe" "${STAGING_DIR}/CoGame/"
cp "${BUILD_DIR}/THIRD_PARTY_NOTICES.txt" "${STAGING_DIR}/CoGame/"
cp "${BUILD_DIR}/licenses/OFL-NotoSansJP.txt" "${STAGING_DIR}/CoGame/licenses/"
cp "${BUILD_DIR}/licenses/x12y16pxMaruMonica_LICENSE.txt" "${STAGING_DIR}/CoGame/licenses/"

python3 "${ROOT_DIR}/scripts/dev/pck_manifest_audit.py" "${STAGING_DIR}/CoGame/CoGame.exe" --verify-texts "$ROOT_DIR" >/dev/null
cmp "${ROOT_DIR}/THIRD_PARTY_NOTICES.txt" "${STAGING_DIR}/CoGame/THIRD_PARTY_NOTICES.txt"
for license in OFL-NotoSansJP.txt x12y16pxMaruMonica_LICENSE.txt; do
  cmp "${ROOT_DIR}/assets/fonts/$license" "${STAGING_DIR}/CoGame/licenses/$license"
done

rm -f "${PACKAGE_PATH}" "${CHECKSUM_PATH}"
(
  cd "${STAGING_DIR}"
  zip -q -r "${PACKAGE_PATH}" CoGame
)
(
  cd "${RELEASE_DIR}"
  shasum -a 256 "$(basename "${PACKAGE_PATH}")" >"$(basename "${CHECKSUM_PATH}")"
)

unzip -tq "${PACKAGE_PATH}" >/dev/null
echo "Windows release package: ${PACKAGE_PATH}"
echo "Checksum: ${CHECKSUM_PATH}"
