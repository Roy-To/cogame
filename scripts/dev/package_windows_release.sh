#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_DIR="${ROOT_DIR}/build/windows"
RELEASE_DIR="${ROOT_DIR}/build/releases"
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
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cogame-windows-package.XXXXXX")"
trap 'rm -rf "${STAGING_DIR}"' EXIT
mkdir -p "${STAGING_DIR}/CoGame/licenses"
cp "${BUILD_DIR}/CoGame.exe" "${STAGING_DIR}/CoGame/"
cp "${BUILD_DIR}/THIRD_PARTY_NOTICES.txt" "${STAGING_DIR}/CoGame/"
cp "${BUILD_DIR}/licenses/OFL-NotoSansJP.txt" "${STAGING_DIR}/CoGame/licenses/"
cp "${BUILD_DIR}/licenses/x12y16pxMaruMonica_LICENSE.txt" "${STAGING_DIR}/CoGame/licenses/"

ditto -c -k --sequesterRsrc --keepParent "${STAGING_DIR}/CoGame" "${PACKAGE_PATH}"
(
  cd "${RELEASE_DIR}"
  shasum -a 256 "$(basename "${PACKAGE_PATH}")" >"$(basename "${CHECKSUM_PATH}")"
)

unzip -tq "${PACKAGE_PATH}" >/dev/null
echo "Windows release package: ${PACKAGE_PATH}"
echo "Checksum: ${CHECKSUM_PATH}"
